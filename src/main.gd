extends Node3D
## Entry point for the driving prototype: builds the test area, car, camera, HUD and controls.

const CAR_PATH := "res://data/cars/placeholder_coupe.tres"


func _ready() -> void:
	InputSetup.setup()
	_build_environment()

	var track := TestTrack.new()
	track.name = "TestTrack"
	add_child(track)

	var car := Vehicle.new()
	car.name = "PlayerCar"
	car.spec = load(CAR_PATH)
	car.transform = track.spawn_transform
	add_child(car)

	var cam := ChaseCamera.new()
	cam.target = car
	add_child(cam)
	cam.make_current()

	var hud := Hud.new()
	hud.vehicle = car
	hud.camera = cam
	add_child(hud)

	var controller := PlayerController.new()
	controller.vehicle = car
	controller.camera = cam
	controller.hud = hud
	controller.track = track
	add_child(controller)


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.25, 0.45, 0.8)
	sky_mat.sky_horizon_color = Color(0.95, 0.75, 0.55)
	sky_mat.ground_horizon_color = Color(0.6, 0.55, 0.45)
	sky_mat.ground_bottom_color = Color(0.3, 0.3, 0.25)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.75, 0.65)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)
