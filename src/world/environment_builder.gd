class_name EnvironmentBuilder
extends RefCounted
## Sky, clouds, sun, fog and ambient light for a track, from its TrackDefinition "Look" settings. The
## visible sky is a coarse gradient with a few low-poly clouds; a painted panorama of the surroundings
## is handed to the car paint shader so the cars reflect the scenery around them.

static func build(parent: Node, def: TrackDefinition) -> void:
	var panorama: Texture2D = load(def.sky_texture)
	var sky_tex := gradient_sky(def.sky_top_color, def.sky_horizon_color)
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = sky_tex
	sky_mat.filter = false
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = def.ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = def.fog_color
	env.fog_density = def.fog_density
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = def.grade_saturation
	env.adjustment_brightness = def.grade_brightness
	env.adjustment_contrast = def.grade_contrast
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-def.sun_elevation_deg, def.sun_azimuth_deg, 0.0)
	sun.light_color = def.sun_color
	sun.light_energy = def.sun_energy
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 150.0
	parent.add_child(sun)

	CarModel.set_environment(panorama)
	_build_clouds(parent, def)


## A tiny banded gradient panorama: blue at the top, fading to near-white at the horizon, shown
## without filtering so the colour steps stay visible, like a 90s sky.
static func gradient_sky(top: Color, horizon: Color) -> ImageTexture:
	var h := 64
	var img := Image.create(4, h, false, Image.FORMAT_RGB8)
	var bands := 14.0
	for y in h:
		var e := 1.0 - (float(y) + 0.5) / (h * 0.5)
		var c: Color
		if e <= 0.0:
			c = horizon.darkened(0.06)
		else:
			var t := floorf(pow(clampf(e / 0.55, 0.0, 1.0), 0.75) * bands) / bands
			c = horizon.lerp(top, t)
		for x in 4:
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## A few clouds far around the track, each a clump of flat-shaded low-poly puffs, drawn in one batch.
static func _build_clouds(parent: Node, def: TrackDefinition) -> void:
	if def.cloud_count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(def.display_name)
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 7
	puff.rings = 3
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/world/cloud.gdshader")
	mat.set_shader_parameter("top_color", Color(1, 1, 1).lerp(def.sky_horizon_color, 0.25))
	mat.set_shader_parameter("under_color", def.sky_horizon_color.lerp(def.sky_top_color, 0.25).darkened(0.12))
	puff.material = mat
	var xforms: Array[Transform3D] = []
	for c in def.cloud_count:
		var ang := TAU * (c + rng.randf_range(-0.3, 0.3)) / def.cloud_count
		var dist := rng.randf_range(750.0, 1250.0)
		var centre := Vector3(cos(ang) * dist, rng.randf_range(110.0, 230.0), sin(ang) * dist)
		var size := rng.randf_range(60.0, 115.0)
		var along := Vector3(-sin(ang), 0.0, cos(ang))
		for p in rng.randi_range(3, 6):
			var off := along * rng.randf_range(-1.6, 1.6) * size + Vector3(rng.randf_range(-0.3, 0.3) * size, rng.randf_range(0.0, 0.25) * size, 0.0)
			var s := size * rng.randf_range(0.55, 1.0)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.3, s * 0.55, s))
			xforms.append(Transform3D(basis, centre + off))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = puff
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Clouds"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-2000, 0, -2000), Vector3(4000, 600, 4000))
	parent.add_child(mmi)
