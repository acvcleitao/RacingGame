extends Node3D
## Driving scene: builds the selected track (or the test area), the car, camera, HUD, lap timer,
## tuning panel and controls, using the choices made in the menu (GameSettings).

var track_node: Node3D
var car: Vehicle
var lap_timer: LapTimer
var race: RaceManager
## Split screen co-op (D-064): player 2's car and time-trial timer, and both players' race entries.
var car2: Vehicle
var lap_timer2: LapTimer
var _entry1: RaceManager.Entry
var _entry2: RaceManager.Entry
const P2_PAINT := Color(0.95, 0.74, 0.08)
const P2_TRIM := Color(0.12, 0.12, 0.14)
## HUDs in the half-height views are drawn at this size so they fit.
const SPLIT_HUD_SCALE := 0.78


func _ready() -> void:
	InputSetup.setup()
	var path: String = GameSettings.TRACKS[GameSettings.track_id]["path"]
	# The test area borrows Hillcrest's sky and lighting.
	var look: TrackDefinition = load(path if path != "" else "res://data/tracks/hillcrest_circuit.tres")
	# Reverse layout (D-066): quick races only.
	if path != "" and GameSettings.reverse and _free_choice():
		look = look.reversed_copy()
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
	# D-071: the car's upgrades, paint, finish and decal.
	var mods := _player_mods(GameSettings.car_path)
	car.spec = CarMods.apply(car.spec, mods)
	CarMods.apply_look(car, mods)
	if car.spec.wonky:
		GameSettings.mode = Vehicle.Mode.ARCADE
	car.mode = GameSettings.mode
	car.uses_player_assists = true
	car.transform = spawn
	add_child(car)
	_add_audio(car, true)

	# Split screen co-op (D-064): quick races only; player 2 drives the same model in their own colour.
	var split := GameSettings.players == 2 and _free_choice()
	var split_info := ""
	if split:
		split_info = InputSetup.setup_split()
		car2 = Vehicle.new()
		car2.name = "Player2Car"
		# D-068: player 2 may pick their own car; the same car as player 1 is painted yellow.
		var spec2: CarSpec = load(GameSettings.car2_path) if GameSettings.car2_path != "" and ResourceLoader.exists(GameSettings.car2_path) else car.spec
		car2.spec = spec2
		car2.mode = car.mode
		car2.uses_player_assists = true
		if spec2 == car.spec or spec2.resource_path == GameSettings.car_path:
			car2.paint_color = P2_PAINT
			car2.trim_color = P2_TRIM
		else:
			CarMods.apply_look(car2, GameSettings.quick_looks.get(spec2.resource_path, {}))
		car2.transform = (track_node as Track).grid_transform(GameSettings.opponents + 1) if is_race else spawn.translated_local(Vector3(3.5, 0.0, 0.0))
		add_child(car2)
		_add_audio(car2, true)

	if track_node is Track:
		for v: Vehicle in ([car, car2] if split else [car]):
			var guide := DrivingLine.new()
			guide.name = "DrivingLine" if v == car else "DrivingLine2"
			guide.track = track_node
			guide.vehicle = v
			add_child(guide)
		var braking := BrakingGuide.new()
		braking.name = "BrakingGuide"
		braking.track = track_node
		braking.vehicle = car
		add_child(braking)
		var marks := SkidMarks.new()
		marks.name = "SkidMarks"
		add_child(marks)

	if is_race:
		_setup_race()
	elif track_node is Track and GameSettings.licence_test == "":
		lap_timer = LapTimer.new()
		lap_timer.track = track_node
		lap_timer.vehicle = car
		add_child(lap_timer)
		if split:
			lap_timer2 = LapTimer.new()
			lap_timer2.track = track_node
			lap_timer2.vehicle = car2
			add_child(lap_timer2)

	var cam := ChaseCamera.new()
	cam.target = car
	var hud := Hud.new()
	hud.vehicle = car
	hud.camera = cam
	hud.lap_timer = lap_timer
	hud.race = race
	var cam2: ChaseCamera
	var hud2: Hud
	if split:
		var views := _split_screen()
		hud.entry = _entry1
		views[0].add_child(cam)
		cam.make_current()
		views[0].add_child(hud)
		cam2 = ChaseCamera.new()
		cam2.target = car2
		views[1].add_child(cam2)
		cam2.make_current()
		hud2 = Hud.new()
		hud2.vehicle = car2
		hud2.camera = cam2
		hud2.lap_timer = _entry2.timer if _entry2 else lap_timer2
		hud2.race = race
		hud2.entry = _entry2
		views[1].add_child(hud2)
		hud.flash(split_info)
		hud2.flash(split_info)
		var w := get_node_or_null("Weather") as Weather
		if w:
			w.follow = cam
			var w2 := Weather.new()
			w2.name = "Weather2"
			w2.kind = w.kind
			w2.follow = cam2
			w2.secondary = true
			add_child(w2)
	else:
		add_child(cam)
		cam.make_current()
		add_child(hud)
	_setup_career(hud)
	if track_node is Track and ((GameSettings.hazards and _free_choice()) or _event_conditions().get("hazards", false)):
		var hz := Hazards.new()
		hz.name = "Hazards"
		hz.track = track_node
		hz.player = car
		hz.warning.connect(hud.flash)
		if split:
			hz.follow = cam
			hz.warning.connect(hud2.flash)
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
		if split:
			solo.append(car2)
		tunnel.cars = race.cars() if race else solo
		add_child(tunnel)

	if track_node is Track and (track_node as Track).definition.street_lights:
		var glints := CarGlints.new()
		glints.name = "CarGlints"
		glints.track = track_node
		var solo_g: Array[Vehicle] = [car]
		if split:
			solo_g.append(car2)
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
	if split:
		controller.prefix = "p1_"
		controller.entry = _entry1
		controller.pad = InputSetup.split_pad[0]
	add_child(controller)
	if split:
		var c2 := PlayerController.new()
		c2.name = "Player2Controller"
		c2.vehicle = car2
		c2.camera = cam2
		c2.hud = hud2
		c2.track = track_node
		c2.lap_timer = hud2.lap_timer
		c2.race = race
		c2.prefix = "p2_"
		c2.entry = _entry2
		c2.pad = InputSetup.split_pad[1]
		add_child(c2)


## Split screen (D-064): two views of the same world, player 1 on top and player 2 below, each
## with its own camera and HUD (the HUD drawn a little smaller to fit the half-height view).
func _split_screen() -> Array[SubViewport]:
	var layer := CanvasLayer.new()
	layer.name = "SplitScreen"
	layer.layer = -1
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color.BLACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 4)
	layer.add_child(box)
	var out: Array[SubViewport] = []
	for i in 2:
		var holder := SubViewportContainer.new()
		holder.stretch = true
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(holder)
		var vp := SubViewport.new()
		vp.name = "Player%dView" % (i + 1)
		vp.world_3d = get_viewport().find_world_3d()
		vp.msaa_3d = get_viewport().msaa_3d
		vp.audio_listener_enable_3d = i == 0
		vp.size_2d_override_stretch = true
		holder.add_child(vp)
		holder.resized.connect(func() -> void:
			vp.size_2d_override = Vector2i(Vector2(holder.size) / SPLIT_HUD_SCALE))
		out.append(vp)
	return out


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
	# D-066: opponents in cars of a similar performance rating to the player's when there are
	# enough of them (fairer fields); the rest of the roster fills in otherwise.
	var pr := (load(GameSettings.car_path) as CarSpec).performance_rating()
	var close: Array = []
	var rest: Array = []
	for c: String in garage:
		var cpr := (load(c) as CarSpec).performance_rating()
		(close if absf(cpr - pr) <= pr * 0.22 else rest).append(c)
	rest.sort_custom(func(a: String, b: String) -> bool:
		return absf((load(a) as CarSpec).performance_rating() - pr) < absf((load(b) as CarSpec).performance_rating() - pr))
	garage = close + rest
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
	_entry1 = race.add_car(car, "Player 1" if car2 else "You")
	if car2:
		_entry2 = race.add_car(car2, "Player 2")
	race.difficulty = GameSettings.difficulty
	var all := race.cars()
	for e in race.entries:
		if e.ai:
			e.ai.opponents = all
	lap_timer = race.player.timer
	if not GameSettings.championship.is_empty() and _free_choice():
		race.race_over.connect(_championship_round_over)
	race.car_finished.connect(func(e: RaceManager.Entry) -> void:
		if e.is_player:
			var sig := e.vehicle.find_child("Signature", true, false) as CarSignature
			if sig:
				sig.say_finish()
			var cool := AutoDriver.new()
			cool.name = "CoolDownDriver" if e.vehicle == car else "CoolDownDriver2"
			cool.vehicle = e.vehicle
			cool.track = track
			cool.opponents = all
			cool.pace = 0.6
			add_child(cool))



## Championship (D-066): points for this round, the standings, and the next round's track (pressing
## Enter to race again goes on to it). After the last round the champion is announced.
func _championship_round_over() -> void:
	var ch := GameSettings.championship
	var pts: Dictionary = ch["points"]
	for r in race.results():
		var pos: int = r["position"]
		var add: int = GameSettings.CHAMPIONSHIP_POINTS[pos - 1] if pos <= GameSettings.CHAMPIONSHIP_POINTS.size() and r["finished"] else 0
		pts[r["name"]] = int(pts.get(r["name"], 0)) + add
	var names := pts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return pts[a] > pts[b])
	var tracks: Array = ch["tracks"]
	var rnd: int = ch["round"]
	var lines: Array[String] = ["CHAMPIONSHIP  ·  after round %d of %d" % [rnd + 1, tracks.size()]]
	for i in mini(names.size(), 8):
		lines.append("%d. %-14s %3d pts" % [i + 1, names[i], pts[names[i]]])
	if rnd + 1 < tracks.size():
		ch["round"] = rnd + 1
		GameSettings.track_id = tracks[rnd + 1]
		lines.append("Enter: round %d  ·  %s" % [rnd + 2, GameSettings.TRACKS[tracks[rnd + 1]]["name"]])
	else:
		lines.append("CHAMPION: %s" % names[0])
		GameSettings.championship = {}
	var hud := find_children("*", "Hud", true, false)
	for h: Hud in hud:
		h.reward_text = "\n".join(lines)


func _add_audio(v: Vehicle, player: bool) -> void:
	var audio := CarAudio.new()
	audio.vehicle = v
	audio.is_player = player
	v.add_child(audio)
	CarSignature.set_voice(v, player)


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
	var run := {"crate": false, "roll": randf()}
	var judge := func(result: float) -> String:
		var first := not Story.passed(career, ev["id"])
		var paid := Story.record(career, ev, result)
		var joke := _joke_bonus(career, paid)
		var crate := ""
		if Story.goal_met(ev, result) and not run["crate"] and (first or run["roll"] < Loot.STORY_REPLAY_DROP):
			run["crate"] = true
			Inventory.add_crate("story", false)
			crate = "\nYou earned a %s!" % Loot.CRATES["story"]["name"]
		SaveGame.save_game()
		if Story.goal_met(ev, result):
			var line := "GOAL MET!  +%s%s   (balance %s)%s" % [Economy.format_money(paid), _joke_text(joke), Economy.format_money(career.money), crate]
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


## Licence test (D-068): the run places the car, times it and judges it; a result is recorded,
## paid and saved, and the licence bonus is paid when the third test is passed.
func _setup_licence(hud: Hud) -> void:
	var t := Licences.find(GameSettings.licence_test)
	var career := SaveGame.career(GameSettings.career_mode) if GameSettings.career_mode >= 0 else null
	if t.is_empty() or not track_node is Track:
		return
	var run := LicenceRun.new()
	run.name = "LicenceRun"
	run.track = track_node
	run.vehicle = car
	run.hud = hud
	run.test = t
	run.mode = car.mode
	add_child(run)
	run.finished.connect(func(time: float, failed: String) -> void:
		if failed != "" or career == null:
			return
		var res := Licences.record(career, t, time)
		SaveGame.save_game()
		var extra := ""
		if int(res[0]) > 0:
			extra = "   +%s" % Economy.format_money(int(res[0]))
		if res[1]:
			extra += "   %s EARNED!" % (Licences.LICENCE_NAMES[t["licence"]] as String).to_upper()
		run.result_text += extra)


## Career payouts (D-030): a race pays prize money when the player finishes; a time trial pays a
## bonus for a new best lap. Everything is saved at once. Quick Race pays nothing.
func _setup_career(hud: Hud) -> void:
	if GameSettings.story_event != "":
		_setup_story(hud)
		return
	if GameSettings.mission_id != "":
		_setup_mission(hud)
		return
	if GameSettings.licence_test != "":
		_setup_licence(hud)
		return
	if GameSettings.test_drive:
		if lap_timer:
			lap_timer.announce("TEST DRIVE  ·  Esc to return to the shop", 8.0)
		return
	if GameSettings.career_mode < 0 and race and not GameSettings.test_drive:
		_setup_quick_drops(hud)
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
			# D-063: harder conditions pay extra; the next race on this track rolls new ones.
			var cond: Dictionary = GameSettings.career_rolls.get(track_id, {})
			var extra := int(prize * Weather.career_bonus(cond))
			GameSettings.career_rolls.erase(track_id)
			if extra > 0:
				career.earn(extra)
			var bonus_text := ("  (+%s conditions)" % Economy.format_money(extra)) if extra > 0 else ""
			bonus_text += _joke_text(_joke_bonus(career, prize))
			var repairs := _repair_bill(career, e.vehicle)
			hud.reward_text = "Prize %s%s%s   ·   Balance %s" % [Economy.format_money(prize), bonus_text, repairs, Economy.format_money(career.money)]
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
	if GameSettings.licence_test != "":
		return {}
	if GameSettings.career_mode >= 0 and not GameSettings.test_drive:
		return GameSettings.career_rolls.get(GameSettings.track_id, {})
	return {}


## Quick Race (D-072): a chance of a Street Crate for each player who finishes, better for a
## higher place.
func _setup_quick_drops(hud: Hud) -> void:
	race.car_finished.connect(func(e: RaceManager.Entry) -> void:
		if not e.is_player:
			return
		var place := race.finish_order.find(e) + 1
		if randf() < Loot.quick_drop_chance(place):
			Inventory.add_crate("street")
			var line := "You found a %s! Open it from the title screen." % Loot.CRATES["street"]["name"]
			hud.reward_text = line if hud.reward_text == "" else hud.reward_text + "\n" + line)


## Joke parts (D-072): the extra prize they earn on top of `prize`, paid now. Returns it.
func _joke_bonus(career: Career, prize: int) -> int:
	if prize <= 0:
		return 0
	var mult := CarMods.prize_multiplier(career.car_mods(GameSettings.car_path)) if career.owns(GameSettings.car_path) else 1.0
	var extra := int(round(prize * (mult - 1.0) / 10.0)) * 10
	if extra > 0:
		career.earn(extra)
	return extra


func _joke_text(extra: int) -> String:
	return ("  (+%s joke parts)" % Economy.format_money(extra)) if extra > 0 else ""


## The player's car mods (D-071): the career's or story's garage, Quick Race looks; licences use
## stock lent cars and missions keep stock parts (their targets are set with stock cars).
func _player_mods(path: String) -> Dictionary:
	if GameSettings.licence_test != "":
		return {}
	var mods: Dictionary = GameSettings.quick_looks.get(path, {})
	var career: Career = null
	if GameSettings.story_event != "":
		career = SaveGame.career(Story.MODE)
	elif GameSettings.career_mode >= 0:
		career = SaveGame.career(GameSettings.career_mode)
	if career and career.owns(path):
		mods = career.car_mods(path)
	if GameSettings.mission_id != "":
		mods = mods.duplicate()
		for key: String in CarMods.PART_ORDER:
			mods[key] = 0
	return mods


## Quick races only: the player picks weather, time of day and hazards (career races keep the
## track's own; missions and story events set their own, D-051).
func _free_choice() -> bool:
	return GameSettings.career_mode < 0 and GameSettings.mission_id == "" and GameSettings.story_event == "" and GameSettings.licence_test == ""
