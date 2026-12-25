class_name CarAudio
extends AudioStreamPlayer3D
## Synthesised car sound, positioned on the car: engine note from rpm and throttle, tyre squeal
## from sliding wheels, wind at speed, and one-shot crunches for impacts and hard landings.
## Everything is generated in code, so there are no audio files to license.

## Engine firing pulses per crank revolution / 60 (a four-cylinder fires twice per revolution).
const FIRING_PER_RPM := 1.0 / 30.0

var vehicle: Vehicle
## The player's own car is louder and uses a higher sample rate.
var is_player: bool = false

var _pb: AudioStreamGeneratorPlayback
var _rate: float = 22050.0
var _phase: float = 0.0
var _sub_phase: float = 0.0
var _sq_low: float = 0.0
var _sq_band: float = 0.0
var _lp: float = 0.0
var _wind_lp: float = 0.0
var _seed: int = 12345
var _t: float = 0.0
# Smoothed controls: previous and current frame values, interpolated across each audio buffer.
var _rpm: Vector2 = Vector2(900, 900)
var _load: Vector2 = Vector2.ZERO
var _slip: Vector2 = Vector2.ZERO
var _wind: Vector2 = Vector2.ZERO
var _prev_vel: Vector3 = Vector3.ZERO
var _impact: AudioStreamPlayer3D

static var _crunch: AudioStreamWAV


func _ready() -> void:
	_rate = 22050.0 if is_player else 11025.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _rate
	gen.buffer_length = 0.08
	stream = gen
	unit_size = 10.0 if is_player else 6.0
	volume_db = -2.0 if is_player else -6.0
	max_db = 3.0
	doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	play()
	_pb = get_stream_playback() as AudioStreamGeneratorPlayback
	if _crunch == null:
		_crunch = _make_crunch()
	_impact = AudioStreamPlayer3D.new()
	_impact.stream = _crunch
	_impact.unit_size = 10.0
	add_child(_impact)
	if vehicle:
		_prev_vel = vehicle.linear_velocity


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
	if vehicle == null or _pb == null:
		return
	var spec := vehicle.spec
	_rpm = Vector2(_rpm.y, vehicle.rpm)
	_load = Vector2(_load.y, lerpf(_load.y, vehicle.eff_throttle, 0.35))
	var slip := 0.0
	for w in vehicle.wheels:
		if not w.grounded:
			continue
		var s := clampf((absf(w.slip_angle) - 0.18) / 0.35, 0.0, 1.0)
		if w.spinning or (w.sliding and vehicle.linear_velocity.length() > 4.0):
			s = maxf(s, 0.45)
		slip = maxf(slip, s)
	if vehicle.linear_velocity.length() < 3.0:
		slip = 0.0
	_slip = Vector2(_slip.y, lerpf(_slip.y, slip, 0.3))
	_wind = Vector2(_wind.y, clampf(vehicle.linear_velocity.length() / 70.0, 0.0, 1.0))
	var n := _pb.get_frames_available()
	if n <= 0:
		return
	var redline := spec.redline_rpm
	for i in n:
		var k := float(i) / n
		var rpm := lerpf(_rpm.x, _rpm.y, k)
		var load := lerpf(_load.x, _load.y, k)
		var slipv := lerpf(_slip.x, _slip.y, k)
		var wind := lerpf(_wind.x, _wind.y, k)
		var f := rpm * FIRING_PER_RPM
		_phase = fmod(_phase + f / _rate, 1.0)
		_sub_phase = fmod(_sub_phase + f * 0.5 / _rate, 1.0)
		var p := _phase * TAU
		var saw := _phase * 2.0 - 1.0
		var engine := 0.5 * sin(p) + 0.22 * sin(2.0 * p + 0.4) + (0.12 + 0.3 * load) * saw + 0.3 * sin(_sub_phase * TAU)
		engine += _noise() * (0.04 + 0.12 * load)
		var cutoff := clampf(0.08 + 0.35 * load + 0.25 * rpm / redline, 0.05, 0.9)
		_lp += cutoff * (engine - _lp)
		var e_vol := 0.22 + 0.4 * load + 0.25 * rpm / redline
		_t += 1.0 / _rate
		var squeal := 0.0
		if slipv > 0.01:
			var fc := 1150.0 + 250.0 * slipv + 120.0 * _noise()
			var g := 2.0 * sin(PI * fc / _rate)
			_sq_low += g * _sq_band
			var high := _noise() - _sq_low - 0.18 * _sq_band
			_sq_band += g * high
			squeal = clampf(_sq_band * 0.5, -1.0, 1.0) * slipv * 0.2
		_wind_lp += 0.08 * (_noise() - _wind_lp)
		var s := clampf((_lp * e_vol + squeal + _wind_lp * wind * wind * 0.5) * 0.7, -1.0, 1.0)
		_pb.push_frame(Vector2(s, s))


## Cheap white noise in -1..1 (a linear congruential generator; called per audio sample).
func _noise() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / 1073741823.5 - 1.0


## A short metallic crunch: decaying, low-passed noise with a couple of clanks.
static func _make_crunch() -> AudioStreamWAV:
	var rate := 22050
	var length := int(rate * 0.45)
	var data := PackedByteArray()
	data.resize(length * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in length:
		var t := float(i) / rate
		var env := exp(-t * 9.0)
		lp += 0.35 * (rng.randf_range(-1.0, 1.0) - lp)
		var clank := sin(t * TAU * 310.0) * exp(-t * 25.0) + sin(t * TAU * 520.0) * exp(-maxf(t - 0.06, 0.0) * 30.0) * (1.0 if t > 0.06 else 0.0)
		var s := clampf((lp * 1.6 * env + clank * 0.35), -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
