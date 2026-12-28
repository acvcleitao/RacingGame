class_name CarSignature
extends Node3D
## Film-car extras (D-076), chosen by `CarSpec.signature`:
##   kitt         sweeping red scanner in the nose; a talking car computer for the player
##   ecto         flashing roof light bar; the ability key toggles a siren
##   timemachine  blue sparks building up near 88 mph, then a flash, a boom and two fire trails
##   batmobile    jet afterburner at the tail under throttle
##   interceptor  supercharger whine layered over the engine
##   bumblebee    the ability key plays a radio-tuning chatter
##   racer95 / towtruck / beetle53   the ability key sounds the car's own horn; the tow truck also
##                carries a modelled tow boom whose chain and hook swing with the car
##   agent        the ability key lays a smoke screen
## Lives under the car's body visual and is rebuilt with the car's look, like CarExtras.

const VOICE_DIR := "res://assets/audio/kitt/"
const VOICE_LINES := {
	"start": 3, "turbo": 3, "crash": 3, "fast": 2, "offroad": 2, "spin": 2, "quip": 4,
	"reset": 1, "finish": 1}
const TIME_SPEED := 39.34 ## 88 mph in m/s
const RATE := 22050

var vehicle: Vehicle
var kind := ""
var _t := 0.0
var _box: AABB
var _held := false
## KITT scanner lamps, left to right.
var _scan_mats: Array[StandardMaterial3D] = []
## Ecto light bar (two lamps) and its light.
var _bar_mats: Array[StandardMaterial3D] = []
var _bar_light: OmniLight3D
var _siren_on := false
var _loop: AudioStreamPlayer3D
var _shot: AudioStreamPlayer3D
var _flame: CPUParticles3D
var _sparks: CPUParticles3D
var _trails: Array[CPUParticles3D] = []
var _trail_t := 0.0
var _flash: OmniLight3D
var _cool := 0.0
var _smoke: CPUParticles3D
var _smoke_t := 0.0
# Tow truck: the chain and hook hang from this pivot and swing (x fore-aft, y sideways, radians).
var _hook_pivot: Node3D
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _prev_vel := Vector3.ZERO
# Voice (KITT, player car only).
var _voice: AudioStreamPlayer
var _voice_cool := 0.0
var _quip_t := 40.0
var _was_locked := true
var _fast_said := false
var _offroad_t := 0.0
var _last_pos := Vector3.ZERO
var _spin_cool := 0.0
var _last_line := {}
var _said := 0

static var _sounds: Dictionary = {}


## Replaces the signature extras of `v` (none when its car has no signature).
static func rebuild(v: Vehicle) -> void:
	if v._body_visual == null:
		return
	var old := v._body_visual.get_node_or_null("Signature")
	if old:
		v._body_visual.remove_child(old)
		old.queue_free()
	if v.spec.signature == "":
		return
	var s := CarSignature.new()
	s.name = "Signature"
	s.vehicle = v
	s.kind = v.spec.signature
	v._body_visual.add_child(s)
	s._build()


## The player's car talks (KITT) — set by the race before or after the look is built.
static func set_voice(v: Vehicle, on: bool) -> void:
	v.set_meta("voice", on)


func _build() -> void:
	_box = vehicle._visual_meshes[0].mesh.get_aabb()
	_last_pos = vehicle.global_position
	match kind:
		"kitt":
			_build_scanner()
		"ecto":
			_build_light_bar()
			_loop = _player(_sound("siren"), 12.0)
		"timemachine":
			_sparks = _particles(Color(0.5, 0.8, 1.0), Color(0.3, 0.5, 1.0, 0.0), 30, 0.25, false)
			_sparks.position = _box.get_center()
			_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_sparks.emission_box_extents = _box.size * 0.5
			_sparks.initial_velocity_min = 0.5
			_sparks.initial_velocity_max = 2.0
			_sparks.scale_amount_min = 0.04
			_sparks.scale_amount_max = 0.09
			_flash = OmniLight3D.new()
			_flash.light_color = Color(0.7, 0.85, 1.0)
			_flash.omni_range = 14.0
			_flash.light_energy = 0.0
			_flash.position = _box.get_center()
			add_child(_flash)
			for side in [-1.0, 1.0]:
				var tr := _particles(Color(1.0, 0.75, 0.25), Color(1.0, 0.25, 0.05, 0.0), 90, 2.2, false)
				tr.local_coords = false
				tr.position = Vector3(side * _box.size.x * 0.36, _box.position.y + 0.05, _box.end.z - 0.6)
				tr.initial_velocity_min = 0.0
				tr.initial_velocity_max = 0.3
				tr.gravity = Vector3(0, 0.6, 0)
				tr.scale_amount_min = 0.25
				tr.scale_amount_max = 0.4
				_trails.append(tr)
			_shot = _player(_sound("boom"), 14.0, false)
		"batmobile":
			_flame = _particles(Color(1.0, 0.85, 0.5), Color(0.2, 0.4, 1.0, 0.0), 40, 0.25, true)
			_flame.position = Vector3(0.0, _box.position.y + _box.size.y * 0.4, _box.end.z + 0.05)
			_flame.direction = Vector3(0, 0, 1)
			_flame.spread = 6.0
			_flame.initial_velocity_min = 6.0
			_flame.initial_velocity_max = 9.0
			_flame.gravity = Vector3.ZERO
			_flame.scale_amount_min = 0.18
			_flame.scale_amount_max = 0.3
		"interceptor":
			_loop = _player(_sound("blower"), 8.0)
		"bumblebee":
			_shot = _player(_sound("radio"), 12.0, false)
		"racer95", "towtruck", "beetle53":
			_shot = _player(_sound("horn_" + kind), 14.0, false)
			if kind == "towtruck":
				_build_tow_boom()
		"agent":
			_smoke = _particles(Color(0.75, 0.75, 0.78, 0.9), Color(0.6, 0.6, 0.62, 0.0), 120, 3.5, false)
			_smoke.local_coords = false
			_smoke.position = Vector3(0.0, _box.position.y + 0.2, _box.end.z + 0.1)
			_smoke.direction = Vector3(0, 0.3, 1)
			_smoke.initial_velocity_min = 1.0
			_smoke.initial_velocity_max = 2.5
			_smoke.gravity = Vector3(0, 0.4, 0)
			_smoke.scale_amount_min = 0.8
			_smoke.scale_amount_max = 1.6
			_shot = _player(_sound("hiss"), 10.0, false)
	if kind == "kitt" and not vehicle.impacted.is_connected(_on_impact):
		vehicle.impacted.connect(_on_impact)


func _process(delta: float) -> void:
	if vehicle == null:
		return
	_t += delta
	_cool = maxf(_cool - delta, 0.0)
	var speed := vehicle.linear_velocity.length()
	var press := vehicle.ability_input and not vehicle.controls_locked and not _held
	_held = vehicle.ability_input
	match kind:
		"kitt":
			_update_scanner()
			_update_voice(delta, speed, press)
		"ecto":
			var on := fmod(_t * 3.0, 1.0) < 0.5
			_bar_mats[0].albedo_color = Color(1.0, 0.1, 0.1) if on else Color(0.25, 0.03, 0.03)
			_bar_mats[1].albedo_color = Color(0.25, 0.25, 0.25) if on else Color(1.0, 1.0, 1.0)
			_bar_light.light_color = Color(1.0, 0.15, 0.1) if on else Color(1.0, 1.0, 1.0)
			_bar_light.light_energy = 1.2 if _siren_on else 0.0
			if press:
				_siren_on = not _siren_on
			_loop.volume_db = 0.0 if _siren_on else -80.0
		"timemachine":
			_sparks.emitting = speed > TIME_SPEED * 0.85 or _trail_t > 0.0
			if speed >= TIME_SPEED and _cool <= 0.0 and not vehicle.has_meta("showroom"):
				_cool = 12.0
				_trail_t = 2.5
				_flash.light_energy = 8.0
				_shot.play()
			_flash.light_energy = maxf(_flash.light_energy - delta * 30.0, 0.0)
			_trail_t = maxf(_trail_t - delta, 0.0)
			for tr in _trails:
				tr.emitting = _trail_t > 0.0
		"batmobile":
			var burn := vehicle.eff_throttle > 0.5 and (speed > 2.0 or vehicle.has_meta("showroom"))
			_flame.emitting = burn or vehicle.has_meta("showroom")
		"interceptor":
			_loop.pitch_scale = clampf(vehicle.rpm / 4000.0, 0.3, 2.5)
			_loop.volume_db = linear_to_db(maxf(0.05 + 0.35 * vehicle.eff_throttle, 0.0001)) - 4.0
		"bumblebee", "racer95", "towtruck", "beetle53":
			if press and not _shot.playing:
				_shot.play()
			if kind == "towtruck":
				_update_hook(delta)
		"agent":
			if press and _cool <= 0.0:
				_cool = 10.0
				_smoke_t = 3.0
				_shot.play()
			_smoke_t = maxf(_smoke_t - delta, 0.0)
			_smoke.emitting = _smoke_t > 0.0


# --- KITT ---------------------------------------------------------------------------------------

func _build_scanner() -> void:
	var n := 8
	var width := _box.size.x * 0.5
	var y := _box.position.y + _box.size.y * 0.32
	for i in n:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width / n * 0.8, 0.035, 0.02)
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.15, 0.0, 0.0)
		m.material_override = mat
		m.position = Vector3(-width * 0.5 + (i + 0.5) * width / n, y, _box.position.z - 0.012)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_scan_mats.append(mat)


func _update_scanner() -> void:
	var n := _scan_mats.size()
	# A lamp sweeps left-right-left about once a second with a fading tail.
	var pos := (1.0 - cos(_t * PI * 1.1)) * 0.5 * (n - 1)
	for i in n:
		var k := clampf(1.0 - absf(i - pos) / 1.6, 0.0, 1.0)
		_scan_mats[i].albedo_color = Color(0.15 + 0.85 * k, 0.02 * k, 0.0)


func _update_voice(delta: float, speed: float, press: bool) -> void:
	if not vehicle.get_meta("voice", false):
		return
	_voice_cool = maxf(_voice_cool - delta, 0.0)
	_spin_cool = maxf(_spin_cool - delta, 0.0)
	# Start of the race: the countdown lets go of the car.
	if _was_locked and not vehicle.controls_locked:
		_say("start", true)
	_was_locked = vehicle.controls_locked
	if press and vehicle.spec.ability != WonkyAbility.Kind.NONE:
		_say("turbo", true)
	# A jump of position without speed is a reset.
	var pos := vehicle.global_position
	if pos.distance_to(_last_pos) > 8.0 and speed < 1.0 and not vehicle.controls_locked:
		_say("reset", true)
	_last_pos = pos
	if speed > 55.6 and not _fast_said:
		_fast_said = true
		_say("fast")
	elif speed < 35.0:
		_fast_said = false
	var off := 0
	for w in vehicle.wheels:
		if w.grounded and Surface.is_offroad(w.surface):
			off += 1
	_offroad_t = _offroad_t + delta if off >= 3 and speed > 8.0 else 0.0
	if _offroad_t > 1.5:
		_offroad_t = -20.0
		_say("offroad")
	if absf(vehicle.angular_velocity.y) > 2.6 and speed > 8.0 and _spin_cool <= 0.0:
		_spin_cool = 15.0
		_say("spin")
	_quip_t -= delta
	if _quip_t <= 0.0 and not vehicle.controls_locked:
		_quip_t = randf_range(35.0, 60.0)
		if _voice_cool <= 0.0 and speed > 10.0:
			_say("quip")


## The race calls this when the player crosses the finish line.
func say_finish() -> void:
	_say("finish", true)


func _on_impact(strength: float) -> void:
	if kind == "kitt" and strength > 6.0 and vehicle.get_meta("voice", false):
		_say("crash")


func _say(what: String, force := false) -> void:
	if not force and _voice_cool > 0.0:
		return
	var count: int = VOICE_LINES.get(what, 0)
	if count == 0:
		return
	var i := randi() % count + 1
	if count > 1 and _last_line.get(what, 0) == i:
		i = i % count + 1
	_last_line[what] = i
	var path := "%s%s_%d.wav" % [VOICE_DIR, what, i]
	if not ResourceLoader.exists(path):
		return
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.bus = "SFX"
		_voice.volume_db = 2.0
		add_child(_voice)
	_voice.stream = load(path)
	_voice.play()
	_said += 1
	_voice_cool = 8.0


## How many lines the car has said (tests).
func lines_said() -> int:
	return _said


# --- Ecto ---------------------------------------------------------------------------------------

func _build_light_bar() -> void:
	var roof := _roof_point()
	for side in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.09, 0.14)
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = mat
		m.position = roof + Vector3(side * 0.2, 0.05, -0.35)
		add_child(m)
		_bar_mats.append(mat)
	_bar_light = OmniLight3D.new()
	_bar_light.omni_range = 9.0
	_bar_light.position = roof + Vector3(0.0, 0.3, -0.35)
	add_child(_bar_light)


func _roof_point() -> Vector3:
	var verts: PackedVector3Array = vehicle._visual_meshes[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var top := _box.end.y
	var sum := 0.0
	var n := 0
	for p in verts:
		if p.y > top - 0.05 and absf(p.x) < 0.4:
			sum += p.z
			n += 1
	return Vector3(0.0, top, sum / n if n > 0 else 0.0)


# --- Tow truck ----------------------------------------------------------------------------------

func _build_tow_boom() -> void:
	var rust := _metal(Color(0.42, 0.22, 0.1))
	var dark := _metal(Color(0.16, 0.15, 0.14))
	var steel := _metal(Color(0.55, 0.55, 0.56))
	var rear := _box.end.z
	var bed_y := _box.position.y + _box.size.y * 0.48
	var top := _box.end.y + 0.12
	# Two upright posts behind the cab, joined at the top.
	var post_z := rear - 1.05
	for side in [-1.0, 1.0]:
		_bar(Vector3(side * 0.32, bed_y, post_z), Vector3(side * 0.12, top, post_z - 0.1), 0.06, rust)
	_bar(Vector3(-0.14, top, post_z - 0.1), Vector3(0.14, top, post_z - 0.1), 0.07, rust)
	# The boom arm runs back past the tailgate, braced from the bed.
	var tip := Vector3(0.0, top - 0.12, rear + 0.42)
	_bar(Vector3(0.0, top, post_z - 0.1), tip, 0.09, rust)
	_bar(Vector3(0.0, bed_y, rear - 0.25), tip + Vector3(0.0, 0.0, -0.22), 0.06, rust)
	# Pulley at the tip.
	var pulley := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.08
	pm.height = 0.06
	pm.radial_segments = 8
	pulley.mesh = pm
	pulley.material_override = dark
	pulley.rotation = Vector3(0.0, 0.0, PI * 0.5)
	pulley.position = tip
	add_child(pulley)
	# Chain and hook hang from a pivot under the pulley.
	_hook_pivot = Node3D.new()
	_hook_pivot.position = tip + Vector3(0.0, -0.06, 0.0)
	add_child(_hook_pivot)
	var links := 6
	for i in links:
		var link := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.018
		tm.outer_radius = 0.04
		tm.rings = 6
		tm.ring_segments = 4
		link.mesh = tm
		link.material_override = dark
		link.position = Vector3(0.0, -0.06 - i * 0.065, 0.0)
		link.rotation = Vector3(0.0, (PI * 0.5) * (i % 2), PI * 0.5)
		_hook_pivot.add_child(link)
	var hook_y := -0.06 - links * 0.065 - 0.04
	_bar(Vector3(0.0, hook_y + 0.05, 0.0), Vector3(0.0, hook_y - 0.08, 0.0), 0.035, steel, _hook_pivot)
	var curve := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.05
	cm.outer_radius = 0.085
	cm.rings = 10
	cm.ring_segments = 5
	curve.mesh = cm
	curve.material_override = steel
	curve.rotation = Vector3(0.0, 0.0, PI * 0.5)
	curve.position = Vector3(0.0, hook_y - 0.14, 0.03)
	_hook_pivot.add_child(curve)
	_prev_vel = vehicle.linear_velocity


## A pendulum: the hook leans against the car's acceleration and swings back and forth.
func _update_hook(delta: float) -> void:
	if _hook_pivot == null or delta <= 0.0:
		return
	var vel := vehicle.linear_velocity
	var acc := vehicle.global_transform.basis.inverse() * ((vel - _prev_vel) / delta)
	_prev_vel = vel
	acc = acc.limit_length(40.0)
	# Car-local: forward is -z, right is +x. Lean back when speeding up, outwards in corners.
	var target := Vector2(atan2(-acc.z, 9.81), atan2(acc.x, 9.81)) * 0.9
	var bump := vehicle.angular_velocity.length() * 0.02
	_swing_v += ((target - _swing) * 30.0 - _swing_v * 2.2) * delta
	_swing_v += Vector2(randf_range(-bump, bump), randf_range(-bump, bump))
	_swing += _swing_v * delta
	_swing = _swing.clamp(Vector2(-1.1, -1.1), Vector2(1.1, 1.1))
	_hook_pivot.rotation = Vector3(_swing.x, 0.0, _swing.y)


## How far the hook is swinging (tests).
func hook_swing() -> float:
	return _swing.length()


func _metal(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	m.metallic = 0.3
	return m


## A square bar from a to b.
func _bar(a: Vector3, b: Vector3, thick: float, mat: Material, parent: Node3D = null) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var len := a.distance_to(b)
	bm.size = Vector3(thick, thick, len)
	m.mesh = bm
	m.material_override = mat
	(parent if parent else self).add_child(m)
	m.position = (a + b) * 0.5
	if len > 0.001:
		var up := Vector3.UP if absf((b - a).normalized().dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		m.basis = Basis.looking_at(b - a, up)


# --- helpers ------------------------------------------------------------------------------------

func _particles(c0: Color, c1: Color, amount: int, life: float, local: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = local
	p.emitting = false
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mesh.material = mat
	p.mesh = mesh
	var g := Gradient.new()
	g.set_color(0, c0)
	g.set_color(1, c1)
	p.color_ramp = g
	add_child(p)
	return p


func _player(stream: AudioStreamWAV, unit: float, looping := true) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.stream = stream
	p.unit_size = unit
	p.max_db = 3.0
	add_child(p)
	if looping:
		p.volume_db = -80.0
		if is_inside_tree():
			p.play()
		else:
			p.autoplay = true
	return p


## Synthesised once per kind, like the engine loops (no audio files to license).
static func _sound(id: String) -> AudioStreamWAV:
	if _sounds.has(id):
		return _sounds[id]
	var s := PackedFloat32Array()
	var looped := false
	match id:
		"siren":  # wailing rise and fall, 2 s loop
			looped = true
			var ph := 0.0
			for i in RATE * 2:
				var t := float(i) / RATE
				var f := 650.0 + 450.0 * (0.5 - 0.5 * cos(t * PI))
				ph += f / RATE
				s.append(0.45 * sin(ph * TAU) + 0.15 * sin(ph * 2.0 * TAU))
		"blower":  # supercharger whine, 0.5 s loop of whole cycles
			looped = true
			for i in RATE / 2:
				var t := float(i) / RATE
				s.append(0.3 * sin(t * 900.0 * TAU) + 0.12 * sin(t * 1800.0 * TAU) + 0.05 * sin(t * 2700.0 * TAU))
		"boom":  # sonic boom: low thump with a crackle tail
			var rs := 99
			for i in int(RATE * 1.4):
				var t := float(i) / RATE
				rs = (rs * 1103515245 + 12345) & 0x7fffffff
				var noise := float(rs) / 0x7fffffff * 2.0 - 1.0
				s.append(exp(-t * 4.0) * (0.8 * sin(t * 55.0 * TAU * (1.0 - t * 0.3))) + exp(-t * 2.5) * 0.35 * noise)
		"hiss":
			var rs := 7
			for i in int(RATE * 1.0):
				var t := float(i) / RATE
				rs = (rs * 1103515245 + 12345) & 0x7fffffff
				s.append((float(rs) / 0x7fffffff * 2.0 - 1.0) * 0.4 * minf(t * 10.0, 1.0) * exp(-t * 1.5))
		"radio":  # radio dial sweeping between stations: static, squeals and blips
			var rs := 31
			var ph := 0.0
			for i in int(RATE * 1.6):
				var t := float(i) / RATE
				rs = (rs * 1103515245 + 12345) & 0x7fffffff
				var noise := float(rs) / 0x7fffffff * 2.0 - 1.0
				var seg := int(t * 6.0)
				var f: float = [520.0, 880.0, 300.0, 1250.0, 660.0, 990.0, 440.0, 1500.0, 700.0, 350.0][seg % 10]
				ph += (f + 200.0 * sin(t * 37.0)) / RATE
				var tone := 0.35 * signf(sin(ph * TAU)) if seg % 3 != 1 else 0.0
				s.append(tone * 0.6 + noise * (0.25 if seg % 3 == 1 else 0.06))
		"horn_racer95":  # bright two-note horn
			for i in int(RATE * 0.6):
				var t := float(i) / RATE
				var f := 523.0 if t < 0.25 else 659.0
				var env := minf(t * 40.0, 1.0) * (1.0 if t < 0.5 else (0.6 - t) * 10.0)
				s.append(env * (0.4 * signf(sin(t * f * TAU)) * 0.5 + 0.25 * sin(t * f * 2.0 * TAU)))
		"horn_towtruck":  # old klaxon: a-oo-gah
			var ph := 0.0
			for i in int(RATE * 0.9):
				var t := float(i) / RATE
				var f := 260.0 + 140.0 * sin(clampf(t / 0.9, 0.0, 1.0) * PI)
				ph += f / RATE
				var saw := fmod(ph, 1.0) * 2.0 - 1.0
				var env := minf(t * 30.0, 1.0) * minf((0.9 - t) * 12.0, 1.0)
				s.append(env * 0.45 * saw)
		"horn_beetle53":  # small beep-beep
			for i in int(RATE * 0.5):
				var t := float(i) / RATE
				var on := t < 0.18 or (t > 0.25 and t < 0.43)
				s.append((0.4 * signf(sin(t * 740.0 * TAU)) * 0.6) if on else 0.0)
	var wav := CarAudio._to_wav(s, 1.0)
	if not looped:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_sounds[id] = wav
	return wav
