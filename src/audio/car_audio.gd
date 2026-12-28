class_name CarAudio
extends Node3D
## Car sound the way 90s racing games did it: a few short looped samples whose pitch and volume
## follow the car. The engine has four loops (low and high rpm, each on and off throttle) that are
## pitched with rpm and cross-faded, plus a tyre-squeal loop, a wind loop and a one-shot crunch for
## impacts and hard landings. The loops are synthesised once per engine type when a race loads, so
## there are no audio files to license and no per-sample work while driving.

## Engine firing pulses per crank revolution / 60 (a four-cylinder fires twice per revolution).
const FIRING_PER_RPM := 1.0 / 30.0
const RATE := 22050
## Loop length: 0.5 s holds a whole number of engine cycles at the base rpms below (multiples of 120).
const LOOP_SAMPLES := 11025
const LOW_RPM := 2400.0
const HIGH_RPM := 6000.0

var vehicle: Vehicle
## The player's own car is louder.
var is_player: bool = false

## Engine loops: [low off, low on, high off, high on].
var _engine: Array[AudioStreamPlayer3D] = []
var _squeal: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _impact: AudioStreamPlayer3D
var _load: float = 0.0
var _slip: float = 0.0
var _prev_vel: Vector3 = Vector3.ZERO
var _base_db: float = 0.0

## Engine loop sets by redline (rounded), so cars with the same engine share samples.
static var _engine_cache: Dictionary = {}
static var _squeal_loop: AudioStreamWAV
static var _wind_loop: AudioStreamWAV
static var _crunch: AudioStreamWAV


func _ready() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		GameSettings.apply_audio()
	_base_db = -2.0 if is_player else -6.0
	var unit := 10.0 if is_player else 6.0
	var redline := vehicle.spec.redline_rpm if vehicle else 7000.0
	var key := int(round(redline / 100.0))
	if vehicle and vehicle.spec.electric:
		key = -1
		if not _engine_cache.has(key):
			_engine_cache[key] = [
				_make_motor(LOW_RPM, 0.0), _make_motor(LOW_RPM, 1.0),
				_make_motor(HIGH_RPM, 0.0), _make_motor(HIGH_RPM, 1.0)]
	elif not _engine_cache.has(key):
		_engine_cache[key] = [
			_make_engine(LOW_RPM, 0.0, redline), _make_engine(LOW_RPM, 1.0, redline),
			_make_engine(HIGH_RPM, 0.0, redline), _make_engine(HIGH_RPM, 1.0, redline)]
	if _squeal_loop == null:
		_squeal_loop = _make_squeal()
		_wind_loop = _make_wind()
		_crunch = _make_crunch()
	for s in _engine_cache[key]:
		_engine.append(_voice(s, unit, true))
	_squeal = _voice(_squeal_loop, unit, true)
	_wind = _voice(_wind_loop, unit, true)
	_impact = _voice(_crunch, 10.0, false)
	if vehicle:
		_prev_vel = vehicle.linear_velocity


func _voice(stream: AudioStreamWAV, unit: float, looping: bool) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = stream
	p.unit_size = unit
	p.max_db = 3.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(p)
	if looping:
		p.volume_db = -80.0
		p.play(randf() * stream.get_length())
	return p


func _physics_process(delta: float) -> void:
	if vehicle == null:
		return
	var v := vehicle.linear_velocity
	var dv := v - _prev_vel
	_prev_vel = v
	var horiz := Vector3(dv.x, 0.0, dv.z).length()
	if horiz > 2.5:
		_bang(clampf((horiz - 2.5) / 10.0, 0.15, 1.0), 1.0)
	elif dv.y > 4.0 + 9.81 * delta:
		_bang(clampf((dv.y - 4.0) / 8.0, 0.1, 0.7), 0.6)


func _bang(strength: float, pitch: float) -> void:
	if _impact.playing and _impact.get_playback_position() < 0.12:
		return
	_impact.volume_db = linear_to_db(strength) + 2.0
	_impact.pitch_scale = pitch * randf_range(0.9, 1.1)
	_impact.play()


func _process(_delta: float) -> void:
	if vehicle == null or _engine.is_empty():
		return
	var rpm := vehicle.rpm
	var redline := vehicle.spec.redline_rpm
	_load = lerpf(_load, vehicle.eff_throttle, 0.35)
	var slip := 0.0
	var speed := vehicle.linear_velocity.length()
	for w in vehicle.wheels:
		if not w.grounded:
			continue
		var s := clampf((absf(w.slip_angle) - 0.18) / 0.35, 0.0, 1.0)
		if w.spinning or (w.sliding and speed > 4.0):
			s = maxf(s, 0.45)
		slip = maxf(slip, s)
	if speed < 3.0:
		slip = 0.0
	_slip = lerpf(_slip, slip, 0.3)

	# Equal-power cross-fades: low/high rpm loop by rpm, off/on throttle loop by load.
	var h := clampf((rpm - LOW_RPM) / (HIGH_RPM - LOW_RPM), 0.0, 1.0)
	var w_rpm := [cos(h * PI * 0.5), sin(h * PI * 0.5)]
	var w_load := [cos(_load * PI * 0.5), sin(_load * PI * 0.5)]
	var e_vol := (0.22 + 0.4 * _load + 0.25 * rpm / redline) * 0.7
	for i in 4:
		var p := _engine[i]
		var base := LOW_RPM if i < 2 else HIGH_RPM
		p.pitch_scale = clampf(rpm / base, 0.2, 3.0)
		p.volume_db = _db(e_vol * w_rpm[i / 2] * w_load[i % 2])
	_squeal.pitch_scale = 1.0 + 0.2 * _slip
	_squeal.volume_db = _db(_slip * 0.2 * 0.7)
	var wind := clampf(speed / 70.0, 0.0, 1.0)
	_wind.volume_db = _db(wind * wind * 0.5 * 0.7)


func _db(amplitude: float) -> float:
	return maxf(linear_to_db(maxf(amplitude, 0.00001)), -80.0) + _base_db


# --- sample synthesis (runs once per engine type) ---------------------------------------------

## One engine loop at a fixed rpm and throttle: a firing-frequency tone with harmonics, a half-order
## rumble and a little combustion noise, through a low-pass that opens with throttle and rpm.
static func _make_engine(rpm: float, load: float, redline: float) -> AudioStreamWAV:
	var f := rpm * FIRING_PER_RPM
	var cutoff := clampf(0.08 + 0.35 * load + 0.25 * rpm / redline, 0.05, 0.9)
	var rs := [4242]
	var lp := 0.0
	var out := PackedFloat32Array()
	out.resize(LOOP_SAMPLES)
	# Two passes: the first lets the filter settle so the loop joins seamlessly.
	for pass_i in 2:
		for i in LOOP_SAMPLES:
			var t := float(i) / RATE
			var ph := fmod(f * t, 1.0)
			var p := ph * TAU
			var saw := ph * 2.0 - 1.0
			var e := 0.5 * sin(p) + 0.22 * sin(2.0 * p + 0.4) + (0.12 + 0.3 * load) * saw + 0.3 * sin(f * 0.5 * t * TAU)
			e += _noise(rs) * (0.04 + 0.12 * load)
			lp += cutoff * (e - lp)
			out[i] = lp
	return _to_wav(out, 1.0)


## One electric-motor loop: a rising whine (motor tone plus harmonics and an inverter overtone)
## over a soft gear hum, brighter and louder under power. Frequencies hold whole cycles per loop.
static func _make_motor(rpm: float, load: float) -> AudioStreamWAV:
	var f := rpm * 0.12
	var rs := [919]
	var out := PackedFloat32Array()
	out.resize(LOOP_SAMPLES)
	for i in LOOP_SAMPLES:
		var t := float(i) / RATE
		var p := f * t * TAU
		var e := 0.42 * sin(p) + (0.08 + 0.18 * load) * sin(2.0 * p) + (0.03 + 0.1 * load) * sin(3.5 * p)
		e += 0.18 * sin(p / 6.0) + _noise(rs) * 0.03
		out[i] = e * (0.55 + 0.45 * load)
	return _to_wav(out, 1.0)


## Tyre squeal: noise through a resonant band-pass around 1.2 kHz with a slowly wandering centre.
static func _make_squeal() -> AudioStreamWAV:
	var rs := [777]
	var low := 0.0
	var band := 0.0
	var out := PackedFloat32Array()
	out.resize(LOOP_SAMPLES)
	for pass_i in 2:
		for i in LOOP_SAMPLES:
			var t := float(i) / LOOP_SAMPLES
			var fc := 1250.0 + 90.0 * sin(t * TAU * 3.0) + 120.0 * _noise(rs)
			var g := 2.0 * sin(PI * fc / RATE)
			low += g * band
			var high := _noise(rs) - low - 0.18 * band
			band += g * high
			out[i] = clampf(band * 0.5, -1.0, 1.0)
	return _to_wav(out, 1.0)


## Wind: low-passed noise.
static func _make_wind() -> AudioStreamWAV:
	var rs := [99]
	var lp := 0.0
	var out := PackedFloat32Array()
	out.resize(LOOP_SAMPLES)
	for pass_i in 2:
		for i in LOOP_SAMPLES:
			lp += 0.08 * (_noise(rs) - lp)
			out[i] = lp
	return _to_wav(out, 1.0)


static func _to_wav(samples: PackedFloat32Array, gain: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples.size()
	return wav


## Cheap white noise in -1..1 (a linear congruential generator).
static func _noise(rs: Array) -> float:
	rs[0] = (rs[0] * 1103515245 + 12345) & 0x7fffffff
	return float(rs[0]) / 1073741823.5 - 1.0


## A short metallic crunch: decaying, low-passed noise with a couple of clanks.
static func _make_crunch() -> AudioStreamWAV:
	var length := int(RATE * 0.45)
	var out := PackedFloat32Array()
	out.resize(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in length:
		var t := float(i) / RATE
		var env := exp(-t * 9.0)
		lp += 0.35 * (rng.randf_range(-1.0, 1.0) - lp)
		var clank := sin(t * TAU * 310.0) * exp(-t * 25.0) + sin(t * TAU * 520.0) * exp(-maxf(t - 0.06, 0.0) * 30.0) * (1.0 if t > 0.06 else 0.0)
		out[i] = clampf(lp * 1.6 * env + clank * 0.35, -1.0, 1.0)
	var wav := _to_wav(out, 1.0)
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
