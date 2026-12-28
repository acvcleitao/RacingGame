class_name EnvironmentBuilder
extends RefCounted
## Sky, clouds, sun, fog and ambient light for a track, from its TrackDefinition "Look" settings. The
## visible sky is a coarse gradient with a few low-poly clouds; a painted panorama of the surroundings
## is handed to the car paint shader so the cars reflect the scenery around them.

## `weather` is a Weather.Kind; -1 uses the track's own (rain or clear).
static func build(parent: Node, def: TrackDefinition, weather: int = -1) -> void:
	var panorama: Texture2D = load(def.sky_texture)
	var gt_sky := GtLook.sky_for(def)
	var sky_tex: Texture2D = gradient_sky(def.sky_top_color, def.sky_horizon_color, def.stars)
	if gt_sky != "":
		# M16 (D-056): the painted panorama is the visible sky (clouds and distant hills included).
		panorama = load(gt_sky)
		sky_tex = panorama
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = sky_tex
	sky_mat.filter = true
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
	if GameSettings.ps1_look:
		# Period look (D-055): no film-style tone curve, livelier colour, and depth-cue fog that
		# leaves the foreground crisp and closes in towards the draw distance, as on the console.
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.adjustment_saturation = lerpf(def.grade_saturation, 1.2, 0.5)
		env.adjustment_contrast = def.grade_contrast * 1.05
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_depth_begin = clampf(0.22 / def.fog_density, 40.0, 1500.0)
		env.fog_depth_end = clampf(1.7 / def.fog_density, 250.0, 6000.0)
		env.fog_depth_curve = 1.0
		if def.street_lights:
			env.tonemap_exposure = 0.72
	if GameSettings.gt_style:
		# M16 (D-056): full, clean colour as the enhanced period games show it; flat, slightly warm
		# ambient light (no blue cast from the sky); fog fades into the painted horizon haze.
		env.adjustment_saturation = maxf(def.grade_saturation, 1.0) * 1.05
		env.adjustment_brightness = 1.0 if def.grade_brightness < 1.0 else def.grade_brightness
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.86, 0.87, 0.9).lerp(def.sky_horizon_color, 0.25)
		env.ambient_light_energy = def.ambient_energy * 1.1
		if gt_sky != "":
			env.fog_light_color = GtLook.horizon_color(panorama)
		if def.rain:
			env.adjustment_saturation *= 0.8
			env.ambient_light_energy *= 0.85
		if GameSettings.gt_iter >= 2:
			# Iteration 2 (D-057): no global boost (colour is restrained per surface instead) and a
			# deeper haze, so distant scenery greys out into the painted horizon.
			env.adjustment_saturation = 0.98 if not def.rain else 0.85
			env.fog_depth_begin *= 0.55
			env.fog_depth_end *= 0.75
			env.fog_depth_curve = 0.8
	if def.street_lights:
		# Night: bright lamps and neon bloom into soft halos.
		env.glow_enabled = true
		env.glow_intensity = 0.7
		env.glow_strength = 1.2
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 0.8
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		for lv in 7:
			env.set_glow_level(lv, 1.0 if lv in [1, 3, 4] else 0.0)
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-def.sun_elevation_deg, def.sun_azimuth_deg, 0.0)
	sun.light_color = def.sun_color
	sun.light_energy = def.sun_energy
	if GameSettings.gt_style and def.rain:
		sun.light_energy *= 0.5
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 150.0
	parent.add_child(sun)

	if def.sun_disc:
		_build_sun_disc(parent, sun.global_transform.basis if sun.is_inside_tree() else sun.transform.basis, def.sun_color)
	CarModel.set_environment(panorama)
	PsxLook.set_scene(env, sun, load(gt_sky) if gt_sky != "" else panorama)
	if gt_sky == "":
		_build_clouds(parent, def)
	var kind: Weather.Kind = Weather.default_for(def) if weather < 0 else weather as Weather.Kind
	if kind != Weather.Kind.CLEAR:
		var w := Weather.new()
		w.name = "Weather"
		w.kind = kind
		w.env = env
		w.sun = sun
		parent.add_child(w)


## A smooth gradient panorama: blue at the top, fading linearly to near-white at the horizon.
## With `stars` the upper sky is sprinkled with stars (night races).
static func gradient_sky(top: Color, horizon: Color, stars: bool = false) -> ImageTexture:
	var h := 512
	var w := 2048 if stars else 4
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var e := 1.0 - (float(y) + 0.5) / (h * 0.5)
		var c: Color
		if e <= 0.0:
			c = horizon.darkened(0.06)
		else:
			var t := clampf(e / 0.55, 0.0, 1.0)
			c = horizon.lerp(top, t)
		img.fill_rect(Rect2i(0, y, w, 1), c)
	if stars:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		for s in 1400:
			var y := int(pow(rng.randf(), 1.4) * h * 0.46)
			var x := rng.randi() % w
			var b := rng.randf_range(0.45, 1.0)
			img.set_pixel(x, y, Color(b, b, b * 1.05))
			if b > 0.93:
				img.set_pixel((x + 1) % w, y, Color(b * 0.6, b * 0.6, b * 0.65))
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
	var top := Color(0.6, 0.62, 0.65) if def.rain else Color(1, 1, 1).lerp(def.sky_horizon_color, 0.25)
	mat.set_shader_parameter("top_color", top)
	mat.set_shader_parameter("under_color", def.sky_horizon_color.lerp(def.sky_top_color, 0.25).darkened(0.3 if def.rain else 0.12))
	puff.material = mat
	var xforms: Array[Transform3D] = []
	# Keep the clouds clear of the road: around the track's own extent and above its highest point.
	var mid := Vector2.ZERO
	var top_y := 0.0
	for q in def.points:
		mid += Vector2(q.x, q.z) / def.points.size()
		top_y = maxf(top_y, q.y)
	var reach := 0.0
	for q in def.points:
		reach = maxf(reach, Vector2(q.x, q.z).distance_to(mid))
	var ring := maxf(750.0, reach + 350.0)
	top_y = maxf(top_y, def.crater_rim_height - 60.0)
	for c in def.cloud_count:
		var ang := TAU * (c + rng.randf_range(-0.3, 0.3)) / def.cloud_count
		var dist := rng.randf_range(ring, ring + 500.0)
		var centre := Vector3(mid.x + cos(ang) * dist, top_y + rng.randf_range(110.0, 230.0), mid.y + sin(ang) * dist)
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


## A glowing sun disc far away, opposite the light direction, with a soft halo; unaffected by fog.
static func _build_sun_disc(parent: Node, light_basis: Basis, color: Color) -> void:
	var to_sun := light_basis.z.normalized()
	for layer in [[90.0, Color(1.0, 0.95, 0.8, 1.0)], [260.0, Color(color.r, color.g * 0.8, color.b * 0.5, 0.28)]]:
		var quad := QuadMesh.new()
		quad.size = Vector2(layer[0], layer[0])
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.disable_fog = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = layer[1]
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		grad.add_point(0.6 if layer[0] < 100.0 else 0.1, Color(1, 1, 1, 1.0 if layer[0] < 100.0 else 0.6))
		tex.gradient = grad
		mat.albedo_texture = tex
		quad.material = mat
		var mi := MeshInstance3D.new()
		mi.name = "SunDisc"
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = to_sun * 1800.0
		mi.custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))
		parent.add_child(mi)
