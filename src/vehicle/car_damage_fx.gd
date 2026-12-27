class_name CarDamageFx
extends RefCounted
## Particle effects for car damage (M11 rework, D-046): soft billowing smoke puffs (white steam
## from a broken radiator, grey to black smoke from a damaged engine), flames from a wrecked engine,
## sparks while metal scrapes along a wall or another car, and a burst of debris on a hard hit.

static var _puff_tex: ImageTexture
static var _spark_mat: StandardMaterial3D


## A soft, cloudy puff: radial falloff broken up by a few octaves of noise.
static func puff_texture() -> ImageTexture:
	if _puff_tex:
		return _puff_tex
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.09
	noise.fractal_octaves = 3
	for y in size:
		for x in size:
			var d := Vector2(x - size * 0.5 + 0.5, y - size * 0.5 + 0.5).length() / (size * 0.5)
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf(1.0 - d * (0.75 + n * 0.5), 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			var shade := 0.82 + 0.18 * n
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	img.generate_mipmaps()
	_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


static func _puff_material(additive: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = puff_texture()
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 0.6
	mat.disable_receive_shadows = true
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


## Smoke or steam: big soft puffs that roll, grow and drift, left behind as the car drives on.
static func smoke(parent: Node3D, pos: Vector3, col: Color) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 36
	p.lifetime = 2.2
	p.local_coords = false
	p.emitting = false
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = Vector3.UP
	p.spread = 20.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0.0, 0.9, 0.0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -40.0
	p.angular_velocity_max = 40.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.35))
	curve.add_point(Vector2(0.35, 1.2))
	curve.add_point(Vector2(1.0, 2.6))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(col.r, col.g, col.b, 0.0))
	grad.set_color(1, Color(col.r * 1.15, col.g * 1.15, col.b * 1.15, 0.0))
	grad.add_point(0.08, Color(col.r, col.g, col.b, col.a))
	grad.add_point(0.45, Color(col.r * 1.08, col.g * 1.08, col.b * 1.08, col.a * 0.55))
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	quad.material = _puff_material(false)
	p.mesh = quad
	parent.add_child(p)
	return p


## Flickering flames licking out of the engine bay.
static func fire(parent: Node3D, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 28
	p.lifetime = 0.45
	p.local_coords = false
	p.emitting = false
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.35, 0.05, 0.3)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0.0, 2.0, 0.0)
	p.angle_max = 360.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.8
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.2))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
	grad.set_color(1, Color(0.6, 0.1, 0.02, 0.0))
	grad.add_point(0.4, Color(1.0, 0.45, 0.08, 0.75))
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	quad.material = _puff_material(true)
	p.mesh = quad
	parent.add_child(p)
	return p


static func _spark_material() -> StandardMaterial3D:
	if _spark_mat:
		return _spark_mat
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_spark_mat.vertex_color_use_as_albedo = true
	_spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_spark_mat.disable_receive_shadows = true
	return _spark_mat


## Bright streaks thrown off where metal grinds on concrete or on another car.
static func sparks(parent: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.35
	p.local_coords = false
	p.emitting = false
	p.top_level = true
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0.0, -14.0, 0.0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	grad.set_color(1, Color(1.0, 0.35, 0.05, 0.0))
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.025, 0.16)
	quad.material = _spark_material()
	p.mesh = quad
	parent.add_child(p)
	return p


## One-off burst of shards (paint, black plastic, glass) and sparks at a hard hit; frees itself.
static func debris_burst(world: Node, at: Vector3, push: Vector3, paint: Color, amount: float) -> void:
	var cols := [paint, Color(0.08, 0.08, 0.09), Color(0.75, 0.85, 0.9, 0.8)]
	for k in 3:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = int(clampf(6.0 + amount * 40.0, 6.0, 24.0))
		p.lifetime = 1.4
		p.local_coords = false
		p.direction = (push.normalized() + Vector3.UP * 0.8).normalized()
		p.spread = 55.0
		p.initial_velocity_min = 2.5
		p.initial_velocity_max = 6.0 + amount * 10.0
		p.gravity = Vector3(0.0, -9.8, 0.0)
		p.angular_velocity_min = -720.0
		p.angular_velocity_max = 720.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.015, 0.05) if k < 2 else Vector3(0.04, 0.01, 0.04)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cols[k]
		mat.roughness = 0.5 if k < 2 else 0.1
		if k == 2:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		box.material = mat
		p.mesh = box
		world.add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)
	var s := sparks(world)
	s.one_shot = true
	s.explosiveness = 1.0
	s.amount = 24
	s.global_position = at
	s.emitting = true
	s.finished.connect(s.queue_free)


## A window or lamp lens bursting: a spray of small glittering glass crumbs; frees itself.
static func glass_burst(world: Node, at: Vector3, push: Vector3, tint: Color = Color(0.8, 0.9, 0.95, 0.85)) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 40
	p.lifetime = 1.2
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = (push.normalized() + Vector3.UP * 0.7).normalized()
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0.0, -9.8, 0.0)
	p.angular_velocity_min = -900.0
	p.angular_velocity_max = 900.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2
	var box := BoxMesh.new()
	box.size = Vector3(0.035, 0.008, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	box.material = mat
	p.mesh = box
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
