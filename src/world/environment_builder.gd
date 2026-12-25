class_name EnvironmentBuilder
extends RefCounted
## Sky, sun, fog and ambient light for a track, from its TrackDefinition "Look" settings. The sky
## panorama is also handed to the car paint shader so the cars reflect the scenery around them.

static func build(parent: Node, def: TrackDefinition) -> void:
	var panorama: Texture2D = load(def.sky_texture)
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = panorama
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
