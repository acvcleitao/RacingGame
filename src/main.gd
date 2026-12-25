extends Node3D
## Driving scene: builds the selected track (or the test area), the car, camera, HUD, lap timer,
## tuning panel and controls, using the choices made in the menu (GameSettings).

var track_node: Node3D
var car: Vehicle
var lap_timer: LapTimer
var race: RaceManager


func _ready() -> void:
	InputSetup.setup()
	_build_environment()

	var spawn: Transform3D
	var path: String = GameSettings.TRACKS[GameSettings.track_id]["path"]
	if path == "":
		var test_area := TestTrack.new()
		test_area.name = "TestTrack"
		track_node = test_area
		add_child(test_area)
		spawn = test_area.spawn_transform
	else:
		var track := Track.new()
		track.name = "Track"
		track.definition = load(path)
		track_node = track
		add_child(track)
		spawn = track.spawn_transform

	var is_race := track_node is Track and GameSettings.race_type == GameSettings.RaceType.RACE
	if is_race:
		spawn = (track_node as Track).grid_transform(GameSettings.opponents)

	car = Vehicle.new()
	car.name = "PlayerCar"
	car.spec = load(GameSettings.car_path)
	car.mode = GameSettings.mode
	car.transform = spawn
	add_child(car)

	if is_race:
		_setup_race()
	elif track_node is Track:
		lap_timer = LapTimer.new()
		lap_timer.track = track_node
		lap_timer.vehicle = car
		lap_timer.enforce_track_limits = car.mode == Vehicle.Mode.REALISTIC
		car.mode_changed.connect(func(m: Vehicle.Mode) -> void:
			lap_timer.enforce_track_limits = m == Vehicle.Mode.REALISTIC)
		add_child(lap_timer)

	var cam := ChaseCamera.new()
	cam.target = car
	add_child(cam)
	cam.make_current()

	var hud := Hud.new()
	hud.vehicle = car
	hud.camera = cam
	hud.lap_timer = lap_timer
	hud.race = race
	add_child(hud)

	var tuning := TuningPanel.new()
	tuning.vehicle = car
	add_child(tuning)

	var controller := PlayerController.new()
	controller.vehicle = car
	controller.camera = cam
	controller.hud = hud
	controller.tuning_panel = tuning
	controller.track = track_node
	controller.lap_timer = lap_timer
	controller.race = race
	add_child(controller)


## Race against AI: opponents fill the grid ahead of the player, who starts at the back.
func _setup_race() -> void:
	var track := track_node as Track
	race = RaceManager.new()
	race.name = "Race"
	race.track = track
	race.laps = GameSettings.laps
	add_child(race)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in GameSettings.opponents:
		var d: Array = GameSettings.AI_DRIVERS[i % GameSettings.AI_DRIVERS.size()]
		var v := Vehicle.new()
		v.name = "AI_%d" % (i + 1)
		v.spec = car.spec
		v.mode = GameSettings.mode
		v.paint_color = d[1]
		v.trim_color = d[2]
		v.transform = track.grid_transform(i)
		add_child(v)
		var ai := AutoDriver.new()
		ai.name = "AIDriver_%d" % (i + 1)
		ai.vehicle = v
		ai.track = track
		ai.set_difficulty(GameSettings.difficulty, rng.randf_range(-0.02, 0.02))
		ai.start_delay = rng.randf_range(0.1, 0.45)
		add_child(ai)
		race.add_car(v, d[0], ai)
	race.add_car(car, "You")
	var all := race.cars()
	for e in race.entries:
		if e.ai:
			e.ai.opponents = all
	lap_timer = race.player.timer
	race.car_finished.connect(func(e: RaceManager.Entry) -> void:
		if e.is_player:
			var cool := AutoDriver.new()
			cool.name = "CoolDownDriver"
			cool.vehicle = car
			cool.track = track
			cool.opponents = all
			cool.pace = 0.6
			add_child(cool))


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
