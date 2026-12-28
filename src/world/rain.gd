class_name Rain
extends Node3D
## Rain for wet tracks (TrackDefinition.rain): falling streaks in a box that follows the active camera,
## and a looped rain hiss on the SFX bus. Grip is handled separately (Vehicle.weather_grip).

const AREA := Vector3(70.0, 34.0, 70.0)
## GT look: a box turned with the camera, starting a few metres ahead so no drop passes the lens.
const GT_AREA := Vector3(34.0, 20.0, 22.0)

static var _hiss: AudioStreamWAV
var _particles: GPUParticles3D
## Thunderstorm: denser, faster, more slanted rain.
var heavy := false
## Split screen (D-064): the camera this rain follows (else the viewport's camera) and whether it
## is the second player's copy (no sound).
var follow: Camera3D
var secondary := false


func _ready() -> void:
	_particles = GPUParticles3D.new()
	_particles.name = "Drops"
	_particles.amount = 15000 if heavy else 9000
	_particles.lifetime = 1.4
	var area := AREA
	if GameSettings.gt_style:
		# M16 (D-056): period rain: fewer, thicker, brighter streaks close to the camera.
		_particles.amount = 2400 if heavy else 1500
		_particles.lifetime = 0.8
		area = GT_AREA
	_particles.preprocess = _particles.lifetime
	_particles.local_coords = false
	_particles.visibility_aabb = AABB(-area, area * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = area * 0.5
	pm.direction = Vector3(0.3, -1.0, 0.1) if heavy else Vector3(0.12, -1.0, 0.05)
	pm.spread = 2.0
	pm.initial_velocity_min = 30.0 if heavy else 24.0
	pm.initial_velocity_max = 36.0 if heavy else 28.0
	pm.gravity = Vector3.ZERO
	_particles.process_material = pm
	var streak := QuadMesh.new()
	streak.size = Vector2(0.03, 0.8)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.78, 0.84, 0.9, 0.32)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if GameSettings.gt_style:
		streak.size = Vector2(0.05, 1.3)
		m.albedo_color = Color(0.84, 0.88, 0.93, 0.3)
		m.disable_fog = true
	streak.material = m
	_particles.draw_pass_1 = streak
	add_child(_particles)
	if secondary:
		return

	if _hiss == null:
		_hiss = _make_hiss()
	var p := AudioStreamPlayer.new()
	p.name = "Hiss"
	p.stream = _hiss
	p.volume_db = -10.0 if heavy else -15.0
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	p.autoplay = true
	add_child(p)


func _process(_delta: float) -> void:
	var cam := follow if follow else get_viewport().get_camera_3d()
	if cam:
		var ahead := -cam.global_transform.basis.z
		ahead.y = 0.0
		if GameSettings.gt_style:
			ahead = ahead.normalized()
			_particles.global_basis = Basis.looking_at(ahead, Vector3.UP)
			_particles.global_position = cam.global_position + ahead * 15.0 + Vector3.UP * 5.0
		else:
			_particles.global_position = cam.global_position + ahead.normalized() * 18.0 + Vector3.UP * 10.0


## Rain hiss: high-passed noise with soft random droplet ticks.
static func _make_hiss() -> AudioStreamWAV:
	var rs := [517]
	var lp := 0.0
	var tick := 0.0
	var out := PackedFloat32Array()
	out.resize(CarAudio.LOOP_SAMPLES * 2)
	for i in out.size():
		var n := CarAudio._noise(rs)
		lp += 0.25 * (n - lp)
		if CarAudio._noise(rs) > 0.995:
			tick = 0.6
		tick *= 0.9
		out[i] = (n - lp) * 0.55 + lp * 0.25 + tick * CarAudio._noise(rs)
	return CarAudio._to_wav(out, 0.9)
