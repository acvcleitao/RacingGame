extends Node3D
## Driving scene: builds the selected track (or the test area), the car, camera, HUD, lap timer,
## tuning panel and controls, using the choices made in the menu (GameSettings).

var track_node: Node3D
var car: Vehicle
var lap_timer: LapTimer
var race: RaceManager


func _ready() -> void:
	InputSetup.setup()
	var path: String = GameSettings.TRACKS[GameSettings.track_id]["path"]
	# The test area borrows Hillcrest's sky and lighting.
	var look: TrackDefinition = load(path if path != "" else "res://data/tracks/hillcrest_circuit.tres")
	# Time of day (M13, D-048): the player's choice in quick races, else the track's own.
	var ev := _event_conditions()
	var tod := TimeOfDay.default_for(look)
	if path != "" and GameSettings.time_of_day >= 0 and _free_choice():
		tod = GameSettings.time_of_day as TimeOfDay.Kind
	elif ev.has("time"):
		tod = ev["time"] as TimeOfDay.Kind
	look = TimeOfDay.apply(look, tod)
	# Weather (M13, D-047): the player's choice in quick races, else the track's own.
	var kind := Weather.default_for(look)
	if path != "" and GameSettings.weather >= 0 and _free_choice():
		kind = GameSettings.weather as Weather.Kind
	elif ev.has("weather"):
		kind = ev["weather"] as Weather.Kind
	if path == "":
		kind = Weather.Kind.CLEAR
	look = Weather.apply(look, kind)
	EnvironmentBuilder.build(self, look, kind)
	Vehicle.headlights_on = path != "" and (look.street_lights or Weather.needs_lights(kind) or TimeOfDay.needs_lights(tod))
	Vehicle.weather_grip = Weather.grip(look, kind)
	Vehicle.wind_strength = Weather.wind(kind)
	var wind_ang := randf() * TAU
	Vehicle.wind_dir = Vector3(cos(wind_ang), 0.0, sin(wind_ang))

	var spawn: Transform3D
	if path == "":
		var test_area := TestTrack.new()
		test_area.name = "TestTrack"
		track_node = test_area
		add_child(test_area)
		spawn = test_area.spawn_transform
	else:
		var track := Track.new()
		track.name = "Track"
		track.definition = look
		track_node = track
		add_child(track)
		spawn = track.spawn_transform
	# M16 look (D-062): the scenery converted to the HD console look, as on the visual benchmark.
	if GameSettings.gt_style:
		GtLook.apply(track_node)
	if PsxLook.active():
		PsxLook.apply(track_node)

	var is_race := track_node is Track and GameSettings.race_type == GameSettings.RaceType.RACE
	if is_race:
		spawn = (track_node as Track).grid_transform(GameSettings.opponents)

	car = Vehicle.new()
	car.name = "PlayerCar"
	car.spec = load(GameSettings.car_path)
	if car.spec.wonky:
		GameSettings.mode = Vehicle.Mode.ARCADE
	car.mode = GameSettings.mode
	car.uses_player_assists = true
	car.transform = spawn
	add_child(car)
	_add_audio(car, true)

	if track_node is Track:
		var guide := DrivingLine.new()
		guide.name = "DrivingLine"
		guide.track = track_node
		guide.vehicle = car
		add_child(guide)
		var marks := SkidMarks.new()
		marks.name = "SkidMarks"
		add_child(marks)

	if is_race:
		_setup_race()
	elif track_node is Track:
		lap_timer = LapTimer.new()
		lap_timer.track = track_node
		lap_timer.vehicle = car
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
	_setup_career(hud)
	if track_node is Track and ((GameSettings.hazards and _free_choice()) or _event_conditions().get("hazards", false)):
		var hz := Hazards.new()
		hz.name = "Hazards"
		hz.track = track_node
		hz.player = car
		hz.warning.connect(hud.flash)
		add_child(hz)
	var pause := PauseMenu.new()
	pause.name = "PauseMenu"
	pause.race = race
	add_child(pause)
	if track_node is Track and (track_node as Track).tunnel_length > 0:
		var tunnel := TunnelShade.new()
		tunnel.name = "TunnelShade"
		tunnel.track = track_node
		var solo: Array[Vehicle] = [car]
		tunnel.cars = race.cars() if race else solo
		add_child(tunnel)

	if track_node is Track and (track_node as Track).definition.street_lights:
		var glints := CarGlints.new()
		glints.name = "CarGlints"
		glints.track = track_node
		var solo_g: Array[Vehicle] = [car]
		glints.cars = race.cars() if race else solo_g
		add_child(glints)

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
	race.laps = GameSettings.laps_for(GameSettings.track_id)
	add_child(race)
	var lights := track.get_node_or_null("StartLine/StartLights") as StartLights
	if lights:
		lights.race = race
	var beeps := CountdownSound.new()
	beeps.name = "CountdownSound"
	beeps.race = race
	add_child(beeps)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var garage: Array = GameSettings.CARS.duplicate()
	garage.shuffle()
	for i in GameSettings.opponents:
		var d: Array = GameSettings.AI_DRIVERS[i % GameSettings.AI_DRIVERS.size()]
		var is_rival := GameSettings.rival and i == 0
		if is_rival:
			d = [Story.RIVAL, Story.RIVAL_PAINT, Story.RIVAL_TRIM]
		var v := Vehicle.new()
		v.name = "AI_%d" % (i + 1)
		v.spec = load(Story.RIVAL_CAR if is_rival else garage[i % garage.size()])
		v.mode = GameSettings.mode
		v.paint_color = d[1]
		v.trim_color = d[2]
		v.transform = track.grid_transform(i)
		add_child(v)
		_add_audio(v, false)
		var ai := AutoDriver.new()
		ai.name = "AIDriver_%d" % (i + 1)
		ai.vehicle = v
		ai.track = track
		ai.set_difficulty(GameSettings.difficulty, Story.RIVAL_PACE if is_rival else rng.randf_range(-0.02, 0.02))
		ai.start_delay = rng.randf_range(0.1, 0.45)
		add_child(ai)
		race.add_car(v, d[0], ai)
	race.add_car(car, "You")
	race.difficulty = GameSettings.difficulty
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



func _add_audio(v: Vehicle, player: bool) -> void:
	var audio := CarAudio.new()
	audio.vehicle = v
	audio.is_player = player
	v.add_child(audio)


## Story event (D-033): show the goal, judge the finishing place (race) or a valid lap (time
## event), pay the prize and save.
func _setup_story(hud: Hud) -> void:
	var ev := Story.event(GameSettings.story_event)
	if ev.is_empty() or not track_node is Track:
		return
	var career := SaveGame.career(Story.MODE)
	hud.mission_text = "STORY: %s\nGoal: %s" % [ev["title"], Story.goal_text(ev)]
	if ev.get("rival", false):
		hud.mission_text += "\nRival: %s" % Story.RIVAL
	var judge := func(result: float) -> String:
		var paid := Story.record(career, ev, result)
		SaveGame.save_game()
		if Story.goal_met(ev, result):
			var line := "GOAL MET!  +%s   (balance %s)" % [Economy.format_money(paid), Economy.format_money(career.money)]
			var ci := Story.chapter_of(ev["id"])
			if Story.chapter_done(career, ci) and ci + 1 < Story.CHAPTERS.size():
				line += "\nNext chapter unlocked: %s" % Story.CHAPTERS[ci + 1]["title"]
			return line
		return "Goal missed (%s). Try again!" % Story.result_text(ev, result)
	if race:
		race.car_finished.connect(func(e: RaceManager.Entry) -> void:
			if e.is_player:
				hud.reward_text = judge.call(float(race.finish_order.find(e) + 1)) + _repair_bill(career, e.vehicle))
	elif lap_timer:
		lap_timer.lap_completed.connect(func(_n: int, time: float, valid: bool) -> void:
			if valid:
				lap_timer.announce(judge.call(time), 5.0)
			else:
				lap_timer.announce("Lap invalid", 3.0))


## Career and story races (M11, D-044): the player pays to fix the damage the car took, 30 per
## point of health lost. Returns the line for the results screen ("" when there is nothing to pay).
func _repair_bill(career: Career, v: Vehicle) -> String:
	if not CarDamage.enabled or v == null or v.damage == null:
		return ""
	var cost := roundi((100.0 - v.damage.health()) * 3.0) * 10
	if cost <= 0:
		return ""
	career.earn(-cost)
	SaveGame.save_game()
	return "   ·   Repairs -%s" % Economy.format_money(cost)


## Mission (M9): show the targets, give a medal for a valid lap (time attack) or the finishing
## place (race), pay for a better medal and save. Nothing else in the career changes.
func _setup_mission(hud: Hud) -> void:
	var m := Missions.find(GameSettings.mission_id)
	var career := SaveGame.career(GameSettings.career_mode) if GameSettings.career_mode >= 0 else null
	if m.is_empty() or career == null or not track_node is Track:
		return
	var t: Array = m["targets"]
	hud.mission_text = "MISSION: %s\nGold %s   Silver %s   Bronze %s" % [m["title"],
		Missions.format_target(m, t[2]), Missions.format_target(m, t[1]), Missions.format_target(m, t[0])]
	var award := func(result: float) -> String:
		var before := career.medal(m["id"])
		var paid := career.record_mission(m, result)
		SaveGame.save_game()
		var got := Missions.medal_for(m, result)
		if paid > 0:
			return "%s MEDAL!  +%s   (balance %s)" % [Missions.MEDAL_NAMES[got].to_upper(), Economy.format_money(paid), Economy.format_money(career.money)]
		if got > Missions.NONE:
			return "%s medal (best: %s)" % [Missions.MEDAL_NAMES[got], Missions.MEDAL_NAMES[maxi(before, got)]]
		return "No medal. Bronze needs %s" % Missions.format_target(m, t[0])
	if race:
		race.car_finished.connect(func(e: RaceManager.Entry) -> void:
			if e.is_player:
				hud.reward_text = award.call(float(race.finish_order.find(e) + 1)))
	elif lap_timer:
		lap_timer.lap_completed.connect(func(_n: int, time: float, valid: bool) -> void:
			if valid:
				lap_timer.announce(award.call(time), 5.0)
			else:
				lap_timer.announce("Lap invalid: no medal", 3.0))


## Career payouts (D-030): a race pays prize money when the player finishes; a time trial pays a
## bonus for a new best lap. Everything is saved at once. Quick Race pays nothing.
func _setup_career(hud: Hud) -> void:
	if GameSettings.story_event != "":
		_setup_story(hud)
		return
	if GameSettings.mission_id != "":
		_setup_mission(hud)
		return
	if GameSettings.test_drive:
		if lap_timer:
			lap_timer.announce("TEST DRIVE  ·  Esc to return to the shop", 8.0)
		return
	if GameSettings.career_mode < 0 or not track_node is Track:
		return
	var career := SaveGame.career(GameSettings.career_mode)
	if not career.started:
		return
	hud.career = career
	var track_id := GameSettings.track_id
	var car_path := GameSettings.car_path
	if race:
		race.player.timer.lap_completed.connect(func(_n: int, time: float, valid: bool) -> void:
			if valid:
				career.record_lap(track_id, car_path, time))
		race.car_finished.connect(func(e: RaceManager.Entry) -> void:
			if not e.is_player:
				return
			var place := race.finish_order.find(e) + 1
			var prize := career.record_race(place, race.entries.size(), race.laps, GameSettings.difficulty)
			var repairs := _repair_bill(career, e.vehicle)
			hud.reward_text = "Prize %s%s   ·   Balance %s" % [Economy.format_money(prize), repairs, Economy.format_money(career.money)]
			SaveGame.save_game())
	elif lap_timer:
		lap_timer.lap_completed.connect(func(_n: int, time: float, valid: bool) -> void:
			if not valid:
				return
			var bonus := career.record_lap(track_id, car_path, time)
			if bonus > 0:
				career.earn(bonus)
				lap_timer.announce("New best lap!  +%s   (balance %s)" % [Economy.format_money(bonus), Economy.format_money(career.money)])
			SaveGame.save_game())


## The fixed conditions of the mission or story event being run (D-051): optional "weather"
## (Weather.Kind), "time" (TimeOfDay.Kind) and "hazards" (bool); empty for other races.
func _event_conditions() -> Dictionary:
	if GameSettings.story_event != "":
		return Story.event(GameSettings.story_event)
	if GameSettings.mission_id != "":
		return Missions.find(GameSettings.mission_id)
	return {}


## Quick races only: the player picks weather, time of day and hazards (career races keep the
## track's own; missions and story events set their own, D-051).
func _free_choice() -> bool:
	return GameSettings.career_mode < 0 and GameSettings.mission_id == "" and GameSettings.story_event == ""
