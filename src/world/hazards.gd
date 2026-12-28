class_name Hazards
extends Node3D
## Dynamic hazards during a race (M13, D-047), when switched on.
##   Earthquake (every track): the ground shakes for a few seconds: the camera trembles, cars are
##     jolted, and boulders tumble off the roadside onto the road ahead of the player.
##   Volcano eruption (tracks with a volcano, TrackDefinition.volcano): a volcano stands on the
##     horizon; it erupts with a glowing crater, a towering ash column and falling ash, and lava
##     bombs rain down round the road ahead of the player, bursting into fire and throwing cars
##     about (they take damage).
## A warning shows on the HUD when one starts. Events come every minute or so, the first about
## 30 s after the start.

signal warning(text: String)

enum Kind { EARTHQUAKE, VOLCANO }
const QUAKE_TIME := 6.0
const ERUPTION_TIME := 14.0
const BOULDER_LAYER := 1
const BOULDER_LIFETIME := 30.0
const BOMB_RADIUS := 9.0

## Camera shake strength right now (0..1), read by ChaseCamera.
static var shake := 0.0

## Split screen (D-064): the camera the ash follows (else the viewport's camera).
var follow: Camera3D
var track: Track
var player: Vehicle
var kinds: Array[Kind] = [Kind.EARTHQUAKE]
var quakes := 0
var eruptions := 0
var boulders := 0
var bombs := 0
var volcano_top := Vector3.ZERO
var _next := 30.0
var _active := -1
var _t := 0.0
var _jolt := 0.0
var _bomb_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _rumble: AudioStreamPlayer
var _glow: OmniLight3D
var _column: CPUParticles3D
var _fountain: CPUParticles3D
var _ash: GPUParticles3D
var _rock_mat: StandardMaterial3D
var _lava_mat: StandardMaterial3D

static var _rumble_wav: AudioStreamWAV
static var _boom_wav: AudioStreamWAV


func _ready() -> void:
	_rng.randomize()
	_next = _rng.randf_range(26.0, 36.0)
	_rock_mat = StandardMaterial3D.new()
	_rock_mat.albedo_texture = load("res://assets/env/rock.png")
	_rock_mat.albedo_color = Color(0.55, 0.52, 0.48)
	_rock_mat.uv1_triplanar = true
	_rock_mat.uv1_scale = Vector3.ONE * 0.5
	if _rumble_wav == null:
		_rumble_wav = _make_rumble()
		_boom_wav = _make_boom()
	_rumble = AudioStreamPlayer.new()
	_rumble.stream = _rumble_wav
	_rumble.volume_db = -80.0
	_rumble.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	add_child(_rumble)
	if track and track.definition.volcano:
		kinds.append(Kind.VOLCANO)
		_build_volcano()


## Starts a hazard now (also used by the tests).
func trigger(kind: Kind) -> void:
	_active = kind
	_t = 0.0
	_jolt = 0.0
	_bomb_timer = 0.5
	if kind == Kind.EARTHQUAKE:
		quakes += 1
		warning.emit("EARTHQUAKE!")
	else:
		eruptions += 1
		warning.emit("VOLCANO ERUPTION!")
		_column.emitting = true
		_fountain.emitting = true
		_ash.emitting = true
	_rumble.play()


func _process(delta: float) -> void:
	if _ash:
		var cam := follow if follow else get_viewport().get_camera_3d()
		if cam:
			_ash.global_position = cam.global_position + Vector3.UP * 14.0


func _physics_process(delta: float) -> void:
	if _active < 0:
		shake = maxf(shake - delta * 2.0, 0.0)
		_rumble.volume_db = maxf(_rumble.volume_db - delta * 40.0, -80.0)
		if _rumble.volume_db <= -79.0 and _rumble.playing:
			_rumble.stop()
		_next -= delta
		if _next <= 0.0:
			trigger(kinds[_rng.randi() % kinds.size()])
		return
	_t += delta
	var length := QUAKE_TIME if _active == Kind.EARTHQUAKE else ERUPTION_TIME
	var env := smoothstep(0.0, 0.8, _t) * (1.0 - smoothstep(length - 1.5, length, _t))
	if _active == Kind.EARTHQUAKE:
		shake = env
		_rumble.volume_db = lerpf(-30.0, 0.0, env)
		_jolt -= delta
		if _jolt <= 0.0:
			_jolt = _rng.randf_range(0.18, 0.32)
			_jolt_cars(env)
		if _t - delta < 1.2 and _t >= 1.2:
			_drop_boulders()
	else:
		shake = env * 0.35
		_rumble.volume_db = lerpf(-30.0, -6.0, env)
		_glow.light_energy = env * (6.0 + 2.0 * sin(_t * 9.0))
		_lava_mat.emission_energy_multiplier = 0.6 + env * 5.0
		_bomb_timer -= delta
		if _bomb_timer <= 0.0 and _t < length - 2.0:
			_bomb_timer = _rng.randf_range(0.35, 0.8)
			_launch_bomb()
	if _t >= length:
		_active = -1
		_next = _rng.randf_range(55.0, 85.0)
		if _column:
			_column.emitting = false
			_fountain.emitting = false
			_ash.emitting = false
			_glow.light_energy = 0.0
			_lava_mat.emission_energy_multiplier = 0.6


# --- Earthquake -----------------------------------------------------------------------------------

## A jolt for every car on the ground: up, and a little sideways. Counted as an assist (not a
## crash), so the quake itself does no damage.
func _jolt_cars(k: float) -> void:
	for n in get_tree().get_nodes_in_group("vehicles"):
		var v := n as Vehicle
		if v == null or v.grounded_count == 0:
			continue
		var kick := Vector3(_rng.randf_range(-1.0, 1.0) * 0.9, _rng.randf_range(0.5, 1.4), _rng.randf_range(-1.0, 1.0) * 0.9) * k
		v.set_assist_velocity(v.linear_velocity + kick)
		v.angular_velocity += Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.4, 0.4)) * k


## Boulders roll down off the roadside onto the road 40–140 m ahead of the player.
func _drop_boulders() -> void:
	if track == null:
		return
	var i := _player_sample()
	var n := track.sample_count()
	var half := track.half_width_total()
	for b in _rng.randi_range(3, 5):
		var j := (i + int(_rng.randf_range(40.0, 140.0) / Track.SPACING)) % n
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var right := track.rights[j]
		var p := track.samples[j] + right * side * (half + _rng.randf_range(3.0, 10.0)) + Vector3.UP * _rng.randf_range(6.0, 12.0)
		var vel := -right * side * _rng.randf_range(3.0, 7.0) + Vector3.DOWN * 2.0
		spawn_boulder(p, vel, _rng.randf_range(0.7, 1.4))


func spawn_boulder(at: Vector3, vel: Vector3, r: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.name = "Boulder"
	rb.mass = 900.0 * r * r * r
	rb.collision_layer = BOULDER_LAYER
	rb.collision_mask = 1
	rb.add_to_group("boulders")
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = r
	cs.shape = sph
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r * 1.08
	mesh.height = r * 1.9
	mesh.radial_segments = 6
	mesh.rings = 3
	mi.mesh = mesh
	mi.material_override = _rock_mat
	mi.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0.0)
	rb.add_child(mi)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.9
	mat.bounce = 0.2
	rb.physics_material_override = mat
	get_parent().add_child(rb)
	rb.global_position = at
	rb.linear_velocity = vel
	rb.angular_velocity = Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3), _rng.randf_range(-3, 3))
	get_tree().create_timer(BOULDER_LIFETIME).timeout.connect(rb.queue_free)
	boulders += 1
	return rb


func _player_sample() -> int:
	if track == null:
		return 0
	var p := player.global_position if player else Vector3.ZERO
	var best := 0
	var bd := INF
	for k in range(0, track.sample_count(), 2):
		var d := track.samples[k].distance_squared_to(p)
		if d < bd:
			bd = d
			best = k
	return best


# --- Volcano --------------------------------------------------------------------------------------

## A volcano on the horizon, well clear of the track, with a crater glow and an ash column ready.
func _build_volcano() -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var top_y := 0.0
	for s in track.samples:
		lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.z))
		hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.z))
		top_y = maxf(top_y, s.y)
	var mid := (lo + hi) * 0.5
	var reach := (hi - lo).length() * 0.5
	var dir := Vector2(cos(track.definition.volcano_bearing), sin(track.definition.volcano_bearing))
	var base_c := mid + dir * (reach + 520.0)
	var height := 720.0
	var base := Vector3(base_c.x, minf(top_y, 0.0) - 20.0, base_c.y)
	var cone := MeshInstance3D.new()
	cone.name = "Volcano"
	var cone_h := height + top_y
	cone.mesh = _cone_mesh(760.0, 90.0, cone_h)
	var vm := StandardMaterial3D.new()
	vm.albedo_texture = load("res://assets/env/rock.png")
	vm.albedo_color = Color(0.32, 0.28, 0.27)
	vm.uv1_triplanar = true
	vm.uv1_scale = Vector3.ONE / 40.0
	cone.material_override = vm
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	cone.global_position = base
	volcano_top = base + Vector3.UP * cone_h
	# The crater's lava lake: a dull glow, bright while erupting.
	var lava := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 80.0
	disc.bottom_radius = 80.0
	disc.height = 2.0
	disc.radial_segments = 11
	lava.mesh = disc
	_lava_mat = StandardMaterial3D.new()
	_lava_mat.albedo_color = Color(0.25, 0.06, 0.02)
	_lava_mat.emission_enabled = true
	_lava_mat.emission = Color(1.0, 0.32, 0.05)
	_lava_mat.emission_energy_multiplier = 0.6
	_lava_mat.disable_fog = true
	lava.material_override = _lava_mat
	add_child(lava)
	lava.global_position = volcano_top + Vector3.UP * 0.5
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.35, 0.08)
	_glow.omni_range = 420.0
	_glow.light_energy = 0.0
	_glow.shadow_enabled = false
	add_child(_glow)
	_glow.global_position = volcano_top + Vector3.UP * 30.0
	_column = CarDamageFx.smoke(self, Vector3.ZERO, Color(0.13, 0.12, 0.12, 1.0))
	_column.top_level = true
	_column.amount = 70
	_column.lifetime = 14.0
	_column.emission_sphere_radius = 50.0
	_column.initial_velocity_min = 30.0
	_column.initial_velocity_max = 55.0
	_column.gravity = Vector3(4.0, 3.0, 0.0)
	_column.damping_min = 0.5
	_column.damping_max = 1.0
	(_column.mesh as QuadMesh).size = Vector2(170.0, 170.0)
	_column.global_position = volcano_top
	var mat := (_column.mesh as QuadMesh).material as StandardMaterial3D
	mat.disable_fog = true
	# Lava fountain: glowing blobs thrown high out of the crater.
	_fountain = CarDamageFx.fire(self, Vector3.ZERO)
	_fountain.top_level = true
	_fountain.amount = 140
	_fountain.lifetime = 3.2
	_fountain.emission_box_extents = Vector3(40.0, 5.0, 40.0)
	_fountain.spread = 28.0
	_fountain.initial_velocity_min = 50.0
	_fountain.initial_velocity_max = 95.0
	_fountain.gravity = Vector3(0.0, -35.0, 0.0)
	(_fountain.mesh as QuadMesh).size = Vector2(60.0, 60.0)
	((_fountain.mesh as QuadMesh).material as StandardMaterial3D).disable_fog = true
	_fountain.global_position = volcano_top
	_ash = GPUParticles3D.new()
	_ash.amount = 2500
	_ash.lifetime = 6.0
	_ash.local_coords = false
	_ash.emitting = false
	_ash.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(35, 8, 35)
	pm.direction = Vector3(0.3, -1.0, 0.1)
	pm.spread = 15.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 4.0
	pm.gravity = Vector3.ZERO
	_ash.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var am := StandardMaterial3D.new()
	am.albedo_texture = CarDamageFx.puff_texture()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.albedo_color = Color(0.22, 0.2, 0.2, 0.8)
	am.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = am
	_ash.draw_pass_1 = q
	add_child(_ash)


## A stratovolcano: concave slopes rising to a crater rim, ridged and uneven, flat-shaded.
func _cone_mesh(r_base: float, r_top: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 16
	var rings := 6
	var pts := []
	for r in rings + 1:
		var t := float(r) / rings
		var row := []
		for s in seg:
			var a := TAU * s / seg
			var rad := lerpf(r_base, r_top, pow(t, 0.55)) * (1.0 + (_rng.randf() - 0.5) * 0.16 * (1.0 - t * 0.6))
			var y := h * t + (_rng.randf() - 0.5) * h * 0.03 * (1.0 - t)
			row.append(Vector3(cos(a) * rad, y if r < rings else h, sin(a) * rad))
		pts.append(row)
	for r in rings:
		for s in seg:
			var a: Vector3 = pts[r][s]
			var b: Vector3 = pts[r][(s + 1) % seg]
			var c: Vector3 = pts[r + 1][(s + 1) % seg]
			var d: Vector3 = pts[r + 1][s]
			for v in [a, c, b, a, d, c]:
				st.add_vertex(v)
	# crater floor a little below the rim
	var floor_c := Vector3(0.0, h - 25.0, 0.0)
	for s in seg:
		st.add_vertex(pts[rings][s])
		st.add_vertex(floor_c)
		st.add_vertex(pts[rings][(s + 1) % seg])
	st.generate_normals()
	return st.commit()


## A lava bomb falls from high up onto a spot round the road ahead of the player.
func _launch_bomb() -> void:
	if track == null:
		return
	var i := _player_sample()
	var j := (i + int(_rng.randf_range(30.0, 170.0) / Track.SPACING)) % track.sample_count()
	var target := track.samples[j] + track.rights[j] * _rng.randf_range(-1.0, 1.0) * (track.half_width_total() + 14.0)
	drop_bomb(target)


func drop_bomb(target: Vector3) -> void:
	bombs += 1
	var from := target + (volcano_top - target).normalized() * 160.0
	from.y = target.y + 90.0
	var bomb := Node3D.new()
	bomb.name = "LavaBomb"
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.9
	mesh.height = 1.6
	mesh.radial_segments = 6
	mesh.rings = 3
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.15, 0.05, 0.02)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.35, 0.05)
	m.emission_energy_multiplier = 3.0
	mi.material_override = m
	bomb.add_child(mi)
	var trail := CarDamageFx.fire(bomb, Vector3.ZERO)
	trail.amount = 40
	trail.lifetime = 0.7
	(trail.mesh as QuadMesh).size = Vector2(1.6, 1.6)
	get_parent().add_child(bomb)
	bomb.global_position = from
	trail.emitting = true
	var tw := bomb.create_tween()
	tw.tween_property(bomb, "global_position", target, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _bomb_impact(bomb, target))


## The bomb bursts: fire, smoke and a bang; cars close by are thrown away and damaged.
func _bomb_impact(bomb: Node3D, at: Vector3) -> void:
	bomb.queue_free()
	var world := get_parent()
	CarDamageFx.debris_burst(world, at + Vector3.UP * 0.5, Vector3.UP, Color(0.2, 0.1, 0.05), 0.6)
	var fire := CarDamageFx.fire(world, Vector3.ZERO)
	fire.global_position = at
	fire.amount = 60
	fire.lifetime = 0.9
	fire.one_shot = true
	fire.explosiveness = 0.8
	(fire.mesh as QuadMesh).size = Vector2(3.5, 3.5)
	fire.emitting = true
	fire.finished.connect(fire.queue_free)
	var smoke := CarDamageFx.smoke(world, Vector3.ZERO, Color(0.25, 0.23, 0.22, 0.8))
	smoke.global_position = at
	smoke.emitting = true
	smoke.one_shot = true
	smoke.explosiveness = 0.6
	(smoke.mesh as QuadMesh).size = Vector2(3.0, 3.0)
	smoke.finished.connect(smoke.queue_free)
	var p := AudioStreamPlayer3D.new()
	p.stream = _boom_wav
	p.unit_size = 25.0
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	world.add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)
	for n in get_tree().get_nodes_in_group("vehicles"):
		var v := n as Vehicle
		if v == null:
			continue
		var d := v.global_position - at
		var dist := d.length()
		if dist > BOMB_RADIUS:
			continue
		var k := 1.0 - dist / BOMB_RADIUS
		var flat := Vector3(d.x, 0.0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.RIGHT
		v.linear_velocity += flat * 14.0 * k + Vector3.UP * 5.0 * k
		v.angular_velocity += Vector3(_rng.randf_range(-2, 2), _rng.randf_range(-3, 3), _rng.randf_range(-2, 2)) * k


# --- Sounds ---------------------------------------------------------------------------------------

static func _make_rumble() -> AudioStreamWAV:
	var rs := [77]
	var lp := 0.0
	var lp2 := 0.0
	var out := PackedFloat32Array()
	out.resize(CarAudio.LOOP_SAMPLES * 2)
	for i in out.size():
		var n := CarAudio._noise(rs)
		lp += 0.01 * (n - lp)
		lp2 += 0.002 * (n - lp2)
		out[i] = lp * 4.0 + lp2 * 14.0
	return CarAudio._to_wav(out, 1.0)


static func _make_boom() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 1.6)
	var rs := [55]
	var lp := 0.0
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var noise := CarAudio._noise(rs)
		lp += 0.05 * (noise - lp)
		var v := (noise * exp(-t * 25.0) * 0.5 + lp * 5.0 * exp(-t * 3.0)) * 0.9
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
