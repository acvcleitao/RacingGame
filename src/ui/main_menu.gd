extends Control
## Front-end: a title screen (Quick Race, Realistic Career, Arcade Career, Settings, Quit), the new
## career starter-car choice, the event setup screen (track, mode, event, car or garage) and the
## career car shop (browse by maker, buy, free test drive), the career missions (M9) and story mode
## (world map, chapters and events, D-033).

var _track_buttons: Dictionary = {}
var _mode_buttons: Dictionary = {}
var _info: Label
var _event_buttons: Array[Button] = []
var _race_options: VBoxContainer
var _lap_slot: VBoxContainer
var _conditions: HBoxContainer
var _car_buttons: Array[Button] = []
var _car_paths: Array = []
var _car_info: Label
var _preview: CarPreview
var _center: CenterContainer
var _starter := ""
var _shop_maker := ""
var _shop_car := ""
var _shop_list: VBoxContainer
var _shop_status: Label
var _shop_money: Label
var _buy_button: Button
var _maker_buttons: Dictionary = {}
var _confirming := false
var _story_chapter := -1
var _story_event := ""
var _story_map: StoryMap
var _story_text: Label
var _story_events: VBoxContainer
var _story_detail: Label
var _story_chapter_buttons: Array[Button] = []
var _story_start: Button
var _story_car: Button
var _mission_id := ""
var _mission_buttons: Dictionary = {}
var _mission_detail: Label
var _mission_targets: VBoxContainer
var _footer_hint: Label
var _footer_info: Label


func _ready() -> void:
	InputSetup.setup()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	add_child(UiTheme.background())
	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.offset_bottom = -34
	add_child(_center)
	_build_footer()
	if GameSettings.test_drive:
		GameSettings.test_drive = false
		GameSettings.race_type = GameSettings._race_type_before_test as GameSettings.RaceType
		if _career():
			GameSettings.car_path = _career().active_car
	if GameSettings.story_event != "":
		_story_event = GameSettings.story_event
		_story_chapter = Story.chapter_of(_story_event)
		GameSettings.story_event = ""
		GameSettings.rival = false
		GameSettings.restore_event()
	if GameSettings.mission_id != "":
		_mission_id = GameSettings.mission_id
		GameSettings.mission_id = ""
		GameSettings.restore_event()
	if GameSettings.menu_screen == "story" and SaveGame.career(Story.MODE).started:
		GameSettings.career_mode = Story.MODE
		show_story()
	elif GameSettings.menu_screen == "missions" and _career() and _career().started:
		show_missions()
	elif GameSettings.menu_screen == "shop" and _career() and _career().started:
		show_shop()
	elif GameSettings.menu_screen == "setup" and (GameSettings.career_mode < 0 or _career() and _career().started):
		_show_setup()
	else:
		_show_title()


## The career being played, or null in Quick Race.
func _career() -> Career:
	return SaveGame.career(GameSettings.career_mode) if GameSettings.career_mode >= 0 else null


func _clear() -> void:
	for c in _center.get_children():
		c.queue_free()
		_center.remove_child(c)


## A page: a column of controls, on a dark panel unless `panel` is false.
func _page(panel := true) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	if panel:
		var p := PanelContainer.new()
		p.add_child(box)
		_center.add_child(p)
	else:
		_center.add_child(box)
	return box


## Bottom bar: control hints on the left, career money on the right.
func _build_footer() -> void:
	var bar := ColorRect.new()
	bar.color = Color(0.02, 0.03, 0.09, 0.92)
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -34
	add_child(bar)
	var line := ColorRect.new()
	line.color = UiTheme.YELLOW
	line.anchor_right = 1.0
	line.offset_bottom = 2
	bar.add_child(line)
	_footer_hint = Label.new()
	_footer_hint.position = Vector2(24, 6)
	_footer_hint.add_theme_font_size_override("font_size", 16)
	_footer_hint.add_theme_color_override("font_color", UiTheme.DIM)
	bar.add_child(_footer_hint)
	_footer_info = Label.new()
	_footer_info.anchor_left = 1.0
	_footer_info.anchor_right = 1.0
	_footer_info.offset_left = -500
	_footer_info.offset_right = -24
	_footer_info.offset_top = 6
	_footer_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_footer_info.add_theme_font_size_override("font_size", 16)
	_footer_info.add_theme_color_override("font_color", UiTheme.MONEY)
	bar.add_child(_footer_info)


func _set_footer(back_text: String) -> void:
	_footer_hint.text = "Arrows / D-pad  Move      Enter / A  Select      Esc / B  %s" % back_text
	var career := _career()
	var label := "STORY" if career and career.mode == Story.MODE else ("REALISTIC CAREER" if career and career.mode == Vehicle.Mode.REALISTIC else "ARCADE CAREER")
	_footer_info.text = "" if career == null or not career.started else "%s   ·   %s" % [label, Economy.format_money(career.money)]


func _show_title() -> void:
	_clear()
	GameSettings.menu_screen = "title"
	_set_footer("Quit")
	_footer_info.text = ""
	var box := _page(false)
	box.add_theme_constant_override("separation", 14)
	box.add_child(UiTheme.title("RACING GAME", 64))
	var tag := UiTheme.heading("REALISTIC  ·  ARCADE", 18, UiTheme.DIM)
	box.add_child(tag)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	box.add_child(gap)
	var story := SaveGame.career(Story.MODE)
	var story_sub := "A racing journey around the world"
	if story.started:
		var prog := Story.progress(story)
		story_sub = "Chapter %d: %s   ·   %d/%d events   ·   %s" % [Story.current_chapter(story) + 1, Story.CHAPTERS[Story.current_chapter(story)]["title"], prog.x, prog.y, Economy.format_money(story.money)]
	var first := _title_button(box, "Story Mode", story_sub, _open_story)
	_title_button(box, "Quick Race", "Any car, any track. Just drive.", func() -> void:
		GameSettings.career_mode = -1
		_show_setup())
	for m in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var c := SaveGame.career(m)
		var label := "Realistic Career" if m == Vehicle.Mode.REALISTIC else "Arcade Career"
		var sub := "%s   ·   %s   ·   %s   ·   %s" % [Economy.format_money(c.money), Economy.count(c.cars.size(), "car"), Economy.count(c.wins, "win"), Economy.count(c.medal_count(), "medal")] if c.started else "New career: pick a free starter car"
		_title_button(box, label, sub, _open_career.bind(m))
	_title_button(box, "Settings", "", _open_settings)
	_title_button(box, "Quit", "", func() -> void: get_tree().quit())
	if SaveGame.recovered:
		var warn := Label.new()
		warn.text = "The save file was damaged; the last good copy was restored."
		warn.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3))
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(warn)
	first.grab_focus()


func _title_button(box: VBoxContainer, text: String, sub: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text if sub == "" else "%s\n%s" % [text, sub]
	b.custom_minimum_size = Vector2(460, 64 if sub != "" else 44)
	b.add_theme_font_size_override("font_size", 20)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.pressed.connect(action)
	box.add_child(b)
	return b


func _open_career(mode: int) -> void:
	GameSettings.career_mode = mode
	if SaveGame.career(mode).started:
		_show_setup()
	else:
		_show_starter(mode)


## New career: choose one of the starter cars for free (D-030).
func _show_starter(mode: int) -> void:
	_clear()
	_set_footer("Back")
	var box := _page()
	box.add_child(_heading("NEW STORY" if mode == Story.MODE else "NEW %s CAREER" % ("REALISTIC" if mode == Vehicle.Mode.REALISTIC else "ARCADE")))
	var text := Label.new()
	text.text = "Choose your free starter car. You begin with %s." % Economy.format_money(Economy.STARTING_MONEY)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	_car_buttons = []
	_car_paths = Economy.STARTER_CARS.duplicate()
	for path in _car_paths:
		var spec: CarSpec = load(path)
		var b := _toggle(spec.display_name)
		b.custom_minimum_size = Vector2(260, 44)
		b.pressed.connect(_pick_starter.bind(path))
		row.add_child(b)
		_car_buttons.append(b)
	_preview = CarPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_preview)
	_car_info = Label.new()
	_car_info.custom_minimum_size = Vector2(560, 60)
	_car_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_car_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_car_info.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	box.add_child(_car_info)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	var start := Button.new()
	start.text = "Start career"
	start.custom_minimum_size = Vector2(220, 50)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(func() -> void: start_career(mode, _starter))
	buttons.add_child(start)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 50)
	back.pressed.connect(_show_title)
	buttons.add_child(back)
	_pick_starter(_car_paths[0])
	start.grab_focus()


func _pick_starter(path: String) -> void:
	_starter = path
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = _car_paths[i] == path
	var spec: CarSpec = load(path)
	_car_info.text = "%s\n%s" % [spec.summary(), spec.description]
	_preview.show_car(path)


## Creates the career with the chosen starter car, saves, and opens its setup screen.
func start_career(mode: int, starter: String) -> void:
	var c := SaveGame.career(mode)
	c.begin(starter)
	SaveGame.save_game()
	GameSettings.career_mode = mode
	GameSettings.car_path = starter
	if mode == Story.MODE:
		show_story()
	else:
		_show_setup()


## The event setup screen: Quick Race (any car, any track, no money) or a career (owned cars only,
## prizes paid). Reached from the title screen.
func _show_setup() -> void:
	_clear()
	GameSettings.menu_screen = "setup"
	_track_buttons = {}
	_mode_buttons = {}
	_event_buttons = []
	_car_buttons = []
	var box := _page()
	var career := _career()
	_set_footer("Back")
	box.add_child(UiTheme.title("QUICK RACE" if career == null else ("REALISTIC CAREER" if career.mode == Vehicle.Mode.REALISTIC else "ARCADE CAREER"), 40))
	if career:
		box.add_child(UiTheme.heading("%s   ·   %s   ·   %s   ·   %s" % [Economy.format_money(career.money), Economy.count(career.races, "race"), Economy.count(career.wins, "win"), Economy.count(career.podiums, "podium")], 18, UiTheme.MONEY))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 48)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(620, 0)
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(380, 0)
	cols.add_child(right)

	left.add_child(_heading("TRACK"))
	var tracks := GridContainer.new()
	tracks.columns = 4
	tracks.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(tracks)
	for id in GameSettings.TRACKS:
		if career and id == GameSettings.TEST_AREA:
			continue
		var b := _toggle(GameSettings.TRACKS[id]["name"])
		b.custom_minimum_size = Vector2(150, 44)
		b.add_theme_font_size_override("font_size", 14)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(_select_track.bind(id))
		tracks.add_child(b)
		_track_buttons[id] = b
	_info = Label.new()
	_info.custom_minimum_size = Vector2(620, 52)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_info)

	var modes := HBoxContainer.new()
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	if career == null:
		left.add_child(_heading("DRIVING MODE"))
		left.add_child(modes)
	else:
		var rules := Label.new()
		rules.text = "Races pay prize money by finishing position. Time trials pay a bonus for a new best lap."
		rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rules.custom_minimum_size = Vector2(620, 0)
		rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rules.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
		left.add_child(rules)
	for m in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var b := _toggle("Realistic" if m == Vehicle.Mode.REALISTIC else "Arcade")
		b.pressed.connect(_select_mode.bind(m))
		modes.add_child(b)
		_mode_buttons[m] = b

	left.add_child(_heading("EVENT"))
	left.add_child(_choice_row("", ["Time Trial", "Race"], GameSettings.race_type, func(i: int) -> void:
		GameSettings.race_type = i as GameSettings.RaceType
		_refresh_race_options(), _event_buttons))
	if career == null and GameSettings.story_event == "" and GameSettings.mission_id == "":
		# Weather and hazards (M13, D-047): one compact row of buttons that cycle through the choices.
		var conds := HBoxContainer.new()
		conds.alignment = BoxContainer.ALIGNMENT_CENTER
		var wb := _toggle(_weather_label())
		wb.toggle_mode = false
		wb.custom_minimum_size = Vector2(200, 36)
		wb.pressed.connect(func() -> void:
			GameSettings.weather = (GameSettings.weather + 2) % (Weather.NAMES.size() + 1) - 1
			wb.text = _weather_label())
		conds.add_child(wb)
		var hb := _toggle(_hazards_label())
		hb.toggle_mode = false
		hb.custom_minimum_size = Vector2(170, 36)
		hb.pressed.connect(func() -> void:
			GameSettings.hazards = not GameSettings.hazards
			hb.text = _hazards_label())
		conds.add_child(hb)
		_conditions = conds
	_race_options = VBoxContainer.new()
	_race_options.add_theme_constant_override("separation", 6)
	left.add_child(_race_options)
	var opp_labels: Array = []
	for c in GameSettings.OPPONENT_CHOICES:
		opp_labels.append(str(c))
	_race_options.add_child(_choice_row("Opponents", opp_labels, GameSettings.OPPONENT_CHOICES.find(GameSettings.opponents),
		func(i: int) -> void: GameSettings.opponents = GameSettings.OPPONENT_CHOICES[i]))
	_lap_slot = VBoxContainer.new()
	_race_options.add_child(_lap_slot)
	_build_lap_row()
	_race_options.add_child(_choice_row("Difficulty", GameSettings.DIFFICULTY_NAMES, GameSettings.difficulty,
		func(i: int) -> void: GameSettings.difficulty = i))

	right.add_child(_heading("CAR" if career == null else "GARAGE"))
	_car_paths = GameSettings.CARS.duplicate() if career == null else career.cars.duplicate()
	if career == null and GameSettings.story_event == "" and GameSettings.mission_id == "":
		_car_paths.append_array(GameSettings.WONKY_CARS)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(400, mini(4, ceili(_car_paths.size() / 2.0)) * 40)
	right.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for path in _car_paths:
		var spec: CarSpec = load(path)
		var b := _toggle(spec.display_name)
		b.custom_minimum_size = Vector2(196, 34)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_select_car.bind(path))
		grid.add_child(b)
		_car_buttons.append(b)
	_car_info = Label.new()
	_car_info.custom_minimum_size = Vector2(380, 70)
	_car_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_car_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_car_info.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	_preview = CarPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(_preview)
	right.add_child(_car_info)
	if _conditions:
		right.add_child(UiTheme.heading("CONDITIONS", 20))
		right.add_child(_conditions)
		_conditions = null


	var drive := Button.new()
	drive.text = "DRIVE"
	drive.custom_minimum_size = Vector2(240, 56)
	drive.add_theme_font_size_override("font_size", 28)
	drive.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	drive.pressed.connect(_drive)
	box.add_child(drive)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 16)
	box.add_child(bottom)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(100, 0)
	back.pressed.connect(_show_title)
	bottom.add_child(back)
	if career:
		var shop := Button.new()
		shop.text = "Car Shop"
		shop.custom_minimum_size = Vector2(160, 0)
		shop.pressed.connect(show_shop)
		bottom.add_child(shop)
		var missions := Button.new()
		missions.text = "Missions"
		missions.custom_minimum_size = Vector2(160, 0)
		missions.pressed.connect(show_missions)
		bottom.add_child(missions)
	var settings := Button.new()
	settings.text = "Settings"
	settings.custom_minimum_size = Vector2(160, 0)
	settings.pressed.connect(_open_settings)
	bottom.add_child(settings)
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(100, 0)
	quit.pressed.connect(func() -> void: get_tree().quit())
	bottom.add_child(quit)

	if career:
		GameSettings.mode = career.mode as Vehicle.Mode
		GameSettings.car_path = career.active_car
		if GameSettings.track_id == GameSettings.TEST_AREA:
			GameSettings.track_id = "hillcrest_circuit"
	elif not GameSettings.car_path in _car_paths:
		GameSettings.car_path = _car_paths[0]
	_select_track(GameSettings.track_id)
	_select_mode(GameSettings.mode)
	_select_car(GameSettings.car_path)
	_refresh_race_options()
	drive.grab_focus()


func _heading(text: String) -> Label:
	return UiTheme.heading(text)


func _toggle(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(200, 44)
	b.add_theme_font_size_override("font_size", 18)
	return b


## A row of mutually exclusive buttons. `on_pick` receives the chosen index.
func _choice_row(title: String, labels: Array, current: int, on_pick: Callable, store: Array[Button] = []) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	if title != "":
		var l := Label.new()
		l.text = title
		l.custom_minimum_size = Vector2(120, 0)
		row.add_child(l)
	var buttons: Array[Button] = []
	for i in labels.size():
		var b := _toggle(labels[i])
		b.custom_minimum_size = Vector2(130 if title != "" else 200, 36)
		b.button_pressed = i == current
		row.add_child(b)
		buttons.append(b)
		store.append(b)
	for i in buttons.size():
		buttons[i].pressed.connect(func() -> void:
			for k in buttons.size():
				buttons[k].button_pressed = k == i
			on_pick.call(i))
	return row


func _weather_label() -> String:
	return "Weather: " + ("Track's own" if GameSettings.weather < 0 else Weather.NAMES[GameSettings.weather])


func _hazards_label() -> String:
	return "Hazards: " + ("On" if GameSettings.hazards else "Off")


func _refresh_race_options() -> void:
	var has_laps: bool = GameSettings.TRACKS[GameSettings.track_id]["path"] != ""
	if not has_laps and GameSettings.race_type == GameSettings.RaceType.RACE:
		GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	for i in _event_buttons.size():
		_event_buttons[i].button_pressed = i == GameSettings.race_type
		_event_buttons[i].disabled = i == GameSettings.RaceType.RACE and not has_laps
	_race_options.visible = GameSettings.race_type == GameSettings.RaceType.RACE
	_build_lap_row()


## The lap choices of the selected track (Azores offers 2 or 3, D-043).
func _build_lap_row() -> void:
	if _lap_slot == null:
		return
	for c in _lap_slot.get_children():
		c.queue_free()
	var choices := GameSettings.lap_choices(GameSettings.track_id)
	GameSettings.laps = GameSettings.laps_for(GameSettings.track_id)
	var labels: Array = []
	for c in choices:
		labels.append(str(c))
	_lap_slot.add_child(_choice_row("Laps", labels, choices.find(GameSettings.laps),
		func(i: int) -> void: GameSettings.laps = choices[i]))


func _select_track(id: String) -> void:
	GameSettings.track_id = id
	for k in _track_buttons:
		_track_buttons[k].button_pressed = k == id
	if _race_options:
		_refresh_race_options()
	var path: String = GameSettings.TRACKS[id]["path"]
	if path == "":
		_info.text = "Open test area: road loop, skid pad, cone slalom and jump ramps. No lap timing."
	else:
		var def: TrackDefinition = load(path)
		_info.text = def.description
		if _career() == null and def.intended_mode != TrackDefinition.IntendedMode.ANY:
			_select_mode(Vehicle.Mode.REALISTIC if def.intended_mode == TrackDefinition.IntendedMode.REALISTIC else Vehicle.Mode.ARCADE)


func _select_mode(m: Vehicle.Mode) -> void:
	GameSettings.mode = m
	if m == Vehicle.Mode.REALISTIC and GameSettings.car_path in GameSettings.WONKY_CARS and _car_buttons.size() > 0:
		_select_car(GameSettings.CARS[0])
	for k in _mode_buttons:
		_mode_buttons[k].button_pressed = k == m


func _drive() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		if GameSettings.menu_screen == "title":
			get_tree().quit()
		elif GameSettings.menu_screen == "shop":
			_back_from_shop()
		elif GameSettings.menu_screen == "missions":
			_show_setup()
		else:
			_show_title()
		get_viewport().set_input_as_handled()


func _select_car(path: String) -> void:
	GameSettings.car_path = path
	var career := _career()
	if career and career.active_car != path:
		career.active_car = path
		SaveGame.save_game()
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = _car_paths[i] == path
	var spec: CarSpec = load(path)
	_car_info.text = "%s\n%s" % [spec.summary(), spec.description]
	_preview.show_car(path)
	if spec.wonky and GameSettings.mode != Vehicle.Mode.ARCADE:
		_select_mode(Vehicle.Mode.ARCADE)


## Career car shop (M8): makers along the top, their cars on the left, the showroom on the right.
## Any car can be test driven for free; buying needs a second press to confirm.
func show_shop() -> void:
	_clear()
	GameSettings.menu_screen = "shop"
	_maker_buttons = {}
	var career := _career()
	_set_footer("Back")
	var box := _page()
	box.add_child(UiTheme.title("CAR SHOP", 40))
	_shop_money = Label.new()
	_shop_money.add_theme_font_size_override("font_size", 20)
	_shop_money.add_theme_color_override("font_color", Color(0.55, 0.95, 0.55))
	_shop_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_shop_money)
	var makers := HBoxContainer.new()
	makers.alignment = BoxContainer.ALIGNMENT_CENTER
	makers.add_theme_constant_override("separation", 6)
	box.add_child(makers)
	for m in Economy.makers():
		var b := _toggle(m)
		b.custom_minimum_size = Vector2(170, 40)
		b.pressed.connect(_pick_maker.bind(m))
		makers.add_child(b)
		_maker_buttons[m] = b
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cols)
	_shop_list = VBoxContainer.new()
	_shop_list.add_theme_constant_override("separation", 8)
	_shop_list.custom_minimum_size = Vector2(420, 0)
	cols.add_child(_shop_list)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(420, 0)
	cols.add_child(right)
	_preview = CarPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(_preview)
	_car_info = Label.new()
	_car_info.custom_minimum_size = Vector2(420, 70)
	_car_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_car_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_car_info.add_theme_color_override("font_color", Color(0.8, 0.85, 1.0))
	right.add_child(_car_info)
	_shop_status = Label.new()
	_shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	box.add_child(_shop_status)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	_buy_button = Button.new()
	_buy_button.custom_minimum_size = Vector2(300, 52)
	_buy_button.add_theme_font_size_override("font_size", 22)
	_buy_button.pressed.connect(_press_buy)
	buttons.add_child(_buy_button)
	var test := Button.new()
	test.text = "Test drive (free)"
	test.custom_minimum_size = Vector2(220, 52)
	test.add_theme_font_size_override("font_size", 20)
	test.pressed.connect(func() -> void: test_drive(_shop_car))
	buttons.add_child(test)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 52)
	back.pressed.connect(_back_from_shop)
	buttons.add_child(back)
	var start_car := _shop_car if _shop_car in Economy.catalogue() else career.active_car
	_pick_maker((load(start_car) as CarSpec).maker, start_car)
	test.grab_focus()


func _pick_maker(maker: String, car := "") -> void:
	_shop_maker = maker
	for k in _maker_buttons:
		_maker_buttons[k].button_pressed = k == maker
	for c in _shop_list.get_children():
		c.queue_free()
		_shop_list.remove_child(c)
	_car_buttons = []
	_car_paths = []
	var career := _career()
	for path in Economy.catalogue():
		var spec: CarSpec = load(path)
		if spec.maker != maker:
			continue
		var b := _toggle("%s      %s" % [spec.display_name, "Owned" if career.owns(path) else Economy.format_money(spec.price)])
		b.custom_minimum_size = Vector2(420, 44)
		b.pressed.connect(_pick_shop_car.bind(path))
		_shop_list.add_child(b)
		_car_buttons.append(b)
		_car_paths.append(path)
	_pick_shop_car(car if car in _car_paths else _car_paths[0])


func _pick_shop_car(path: String) -> void:
	_shop_car = path
	_confirming = false
	_shop_status.text = ""
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = _car_paths[i] == path
	var spec: CarSpec = load(path)
	_car_info.text = "%s\n%s" % [spec.summary(), spec.description]
	_preview.show_car(path)
	_refresh_shop()


func _refresh_shop() -> void:
	var career := _career()
	var spec: CarSpec = load(_shop_car)
	_shop_money.text = "Balance %s   ·   %s in garage" % [Economy.format_money(career.money), Economy.count(career.cars.size(), "car")]
	if career.owns(_shop_car):
		_buy_button.text = "Owned"
		_buy_button.disabled = true
	elif _confirming:
		_buy_button.text = "Confirm: pay %s" % Economy.format_money(spec.price)
		_buy_button.disabled = false
	else:
		_buy_button.text = "Buy for %s" % Economy.format_money(spec.price)
		_buy_button.disabled = spec.price > career.money
		if _buy_button.disabled:
			_shop_status.text = "You need %s more for this car." % Economy.format_money(spec.price - career.money)


func _press_buy() -> void:
	if _buy_button.disabled:
		return
	if not _confirming:
		_confirming = true
		_shop_status.text = "Press again to confirm the purchase."
		_refresh_shop()
		return
	buy_car(_shop_car)


## Buys a car for the current career, makes it the active car and saves. Returns true on success.
func buy_car(path: String) -> bool:
	var career := _career()
	var spec: CarSpec = load(path)
	_confirming = false
	if not career.buy(path, spec.price):
		return false
	career.active_car = path
	GameSettings.car_path = path
	SaveGame.save_game()
	if _shop_list:
		_pick_maker(_shop_maker, path)
		_shop_status.text = "%s is now in your garage." % spec.display_name
	return true


## Free test drive of any shop car: a time trial on the selected track, nothing paid or recorded.
## Leaving the drive comes back to the shop.
func test_drive(path: String) -> void:
	if GameSettings.career_mode == Story.MODE:
		GameSettings.mode = Vehicle.Mode.REALISTIC
	GameSettings._race_type_before_test = GameSettings.race_type
	GameSettings.test_drive = true
	GameSettings.car_path = path
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.menu_screen = "shop"
	_drive()


func _back_from_shop() -> void:
	if GameSettings.career_mode == Story.MODE:
		show_story()
	else:
		_show_setup()


func _open_story() -> void:
	GameSettings.career_mode = Story.MODE
	if SaveGame.career(Story.MODE).started:
		show_story()
	else:
		_show_starter(Story.MODE)


## Story mode (D-033): the world map with the tour route on the left, the chosen chapter's story
## text and events on the right, the car to drive and the buttons to race, shop or go back.
func show_story() -> void:
	_clear()
	GameSettings.career_mode = Story.MODE
	GameSettings.menu_screen = "story"
	_set_footer("Back")
	var career := SaveGame.career(Story.MODE)
	if _story_chapter < 0 or not Story.chapter_unlocked(career, _story_chapter):
		_story_chapter = Story.current_chapter(career)
	var box := _page()
	box.add_child(UiTheme.title("STORY MODE", 36))
	var prog := Story.progress(career)
	box.add_child(UiTheme.heading("%d of %d events won   ·   rival: %s" % [prog.x, prog.y, Story.RIVAL], 17, UiTheme.MONEY))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	box.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	cols.add_child(left)
	_story_map = StoryMap.new()
	_story_map.career = career
	_story_map.custom_minimum_size = Vector2(520, 300)
	left.add_child(_story_map)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	left.add_child(row)
	_story_chapter_buttons = []
	for ci in Story.CHAPTERS.size():
		var b := _toggle("%d" % (ci + 1))
		b.custom_minimum_size = Vector2(100, 36)
		b.disabled = not Story.chapter_unlocked(career, ci)
		b.pressed.connect(_pick_chapter.bind(ci))
		row.add_child(b)
		_story_chapter_buttons.append(b)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(440, 0)
	cols.add_child(right)
	_story_text = Label.new()
	_story_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_text.custom_minimum_size = Vector2(440, 0)
	_story_text.add_theme_font_size_override("font_size", 16)
	right.add_child(_story_text)
	_story_events = VBoxContainer.new()
	_story_events.add_theme_constant_override("separation", 6)
	right.add_child(_story_events)
	_story_detail = Label.new()
	_story_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_detail.custom_minimum_size = Vector2(440, 0)
	_story_detail.add_theme_font_size_override("font_size", 16)
	_story_detail.add_theme_color_override("font_color", UiTheme.DIM)
	right.add_child(_story_detail)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)
	_story_start = Button.new()
	_story_start.text = "Race"
	_story_start.custom_minimum_size = Vector2(220, 50)
	_story_start.add_theme_font_size_override("font_size", 22)
	_story_start.pressed.connect(func() -> void: start_story_event(_story_event))
	buttons.add_child(_story_start)
	_story_car = Button.new()
	_story_car.custom_minimum_size = Vector2(300, 50)
	_story_car.pressed.connect(_next_story_car)
	buttons.add_child(_story_car)
	var shop := Button.new()
	shop.text = "Car Shop"
	shop.custom_minimum_size = Vector2(150, 50)
	shop.pressed.connect(show_shop)
	buttons.add_child(shop)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(110, 50)
	back.pressed.connect(_show_title)
	buttons.add_child(back)
	_refresh_story_car()
	_pick_chapter(_story_chapter)
	_story_start.grab_focus()


func _pick_chapter(ci: int) -> void:
	var career := SaveGame.career(Story.MODE)
	_story_chapter = ci
	_story_map.selected = ci
	for k in _story_chapter_buttons.size():
		_story_chapter_buttons[k].button_pressed = k == ci
	var ch: Dictionary = Story.CHAPTERS[ci]
	var done := Story.chapter_done(career, ci)
	_story_text.text = "CHAPTER %d: %s\n%s\n\n%s" % [ci + 1, String(ch["title"]).to_upper(), ch["location"], ch["outro"] if done else ch["intro"]]
	for c in _story_events.get_children():
		c.queue_free()
		_story_events.remove_child(c)
	var first_open := ""
	for ei in ch["events"].size():
		var ev: Dictionary = ch["events"][ei]
		var open := Story.event_unlocked(career, ci, ei)
		var won := Story.passed(career, ev["id"])
		var mode_name := "Realistic" if ev["mode"] == Vehicle.Mode.REALISTIC else "Arcade"
		var b := _toggle("%s%s   ·   %s%s" % ["WON  " if won else "", ev["title"], mode_name, "   ·   RIVAL" if ev.get("rival", false) else ""])
		b.custom_minimum_size = Vector2(440, 38)
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = not open
		if won:
			b.add_theme_color_override("font_color", UiTheme.YELLOW)
		b.pressed.connect(_pick_story_event.bind(ev["id"], b))
		_story_events.add_child(b)
		if open and (first_open == "" or not won and Story.passed(career, first_open)):
			first_open = ev["id"]
	var keep := _story_event != "" and Story.chapter_of(_story_event) == ci and Story.event_unlocked(career, ci, _event_index(ci, _story_event))
	_pick_story_event(_story_event if keep else first_open, null)


func _event_index(ci: int, id: String) -> int:
	var evs: Array = Story.CHAPTERS[ci]["events"]
	for k in evs.size():
		if evs[k]["id"] == id:
			return k
	return 0


func _pick_story_event(id: String, _button: Button) -> void:
	_story_event = id
	var career := SaveGame.career(Story.MODE)
	for b in _story_events.get_children():
		(b as Button).button_pressed = false
	var ev := Story.event(id)
	if ev.is_empty():
		_story_detail.text = ""
		_story_start.disabled = true
		return
	_story_events.get_child(_event_index(Story.chapter_of(id), id)).button_pressed = true
	_story_start.disabled = false
	var what := "Time trial" if ev["kind"] == "time" else "Race  ·  %d laps  ·  %d rivals  ·  %s AI" % [ev["laps"], ev["opponents"], GameSettings.DIFFICULTY_NAMES[ev["difficulty"]]]
	var prize: int = ev["prize"] if not Story.passed(career, id) else int(round(ev["prize"] * Story.REPLAY_SHARE / 10.0)) * 10
	_story_detail.text = "%s  ·  %s\nGoal: %s   ·   Prize %s\nYour best: %s" % [what, GameSettings.TRACKS[ev["track"]]["name"], Story.goal_text(ev),
		Economy.format_money(prize), Story.result_text(ev, career.story_results.get(id, 0.0))]


func _refresh_story_car() -> void:
	var career := SaveGame.career(Story.MODE)
	if not career.owns(career.active_car) and not career.cars.is_empty():
		career.active_car = career.cars[0]
	var spec: CarSpec = load(career.active_car)
	_story_car.text = "Car: %s%s" % [spec.display_name, "  >" if career.cars.size() > 1 else ""]


func _next_story_car() -> void:
	var career := SaveGame.career(Story.MODE)
	if career.cars.size() < 2:
		return
	var i := career.cars.find(career.active_car)
	career.active_car = career.cars[(i + 1) % career.cars.size()]
	SaveGame.save_game()
	_refresh_story_car()


## Starts a story event with the active story car; leaving it comes back to the story screen.
func start_story_event(id: String) -> void:
	var ev := Story.event(id)
	if ev.is_empty():
		return
	var career := SaveGame.career(Story.MODE)
	GameSettings.stash_event()
	GameSettings.story_event = id
	GameSettings.rival = ev.get("rival", false)
	GameSettings.career_mode = Story.MODE
	GameSettings.track_id = ev["track"]
	GameSettings.car_path = career.active_car
	GameSettings.mode = ev["mode"] as Vehicle.Mode
	if ev["kind"] == "race":
		GameSettings.race_type = GameSettings.RaceType.RACE
		GameSettings.laps = ev["laps"]
		GameSettings.opponents = ev["opponents"]
		GameSettings.difficulty = ev["difficulty"]
	else:
		GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.menu_screen = "story"
	_drive()


## Career missions (M9): the list with each medal on the left, the chosen mission's brief, car,
## track, targets and rewards on the right.
func show_missions() -> void:
	_clear()
	GameSettings.menu_screen = "missions"
	_set_footer("Back")
	_mission_buttons = {}
	var career := _career()
	var list := Missions.for_mode(career.mode)
	var box := _page()
	box.add_child(UiTheme.title("MISSIONS", 40))
	var golds := 0
	for m in list:
		if career.medal(m["id"]) == Missions.GOLD:
			golds += 1
	box.add_child(UiTheme.heading("%d of %d medals won   ·   %d gold" % [career.medal_count(), list.size(), golds], 18, UiTheme.MONEY))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(440, 0)
	cols.add_child(left)
	for m in list:
		var medal := career.medal(m["id"])
		var b := _toggle("%s      %s" % [m["title"], Missions.MEDAL_NAMES[medal] if medal > Missions.NONE else "—"])
		b.custom_minimum_size = Vector2(440, 46)
		if medal > Missions.NONE:
			b.add_theme_color_override("font_color", Missions.MEDAL_COLORS[medal])
		b.pressed.connect(_pick_mission.bind(m["id"]))
		left.add_child(b)
		_mission_buttons[m["id"]] = b
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(460, 0)
	cols.add_child(right)
	_mission_detail = Label.new()
	_mission_detail.custom_minimum_size = Vector2(460, 0)
	_mission_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_mission_detail)
	_mission_targets = VBoxContainer.new()
	_mission_targets.add_theme_constant_override("separation", 4)
	right.add_child(_mission_targets)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	var start := Button.new()
	start.text = "Start mission"
	start.custom_minimum_size = Vector2(260, 52)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(func() -> void: start_mission(_mission_id))
	buttons.add_child(start)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 52)
	back.pressed.connect(_show_setup)
	buttons.add_child(back)
	_pick_mission(_mission_id if _mission_buttons.has(_mission_id) else list[0]["id"])
	start.grab_focus()


func _pick_mission(id: String) -> void:
	_mission_id = id
	for k in _mission_buttons:
		_mission_buttons[k].button_pressed = k == id
	var m := Missions.find(id)
	var career := _career()
	var spec: CarSpec = load(m["car"])
	var what: String
	if m["kind"] == Missions.Kind.RACE:
		what = "Race  ·  %d laps  ·  %d rivals  ·  %s AI  ·  you start last" % [m["laps"], m["opponents"], GameSettings.DIFFICULTY_NAMES[m["difficulty"]]]
	else:
		what = "Time attack  ·  your best valid lap counts"
	_mission_detail.text = "%s\n\n%s\nCar: %s (lent for the mission)\nTrack: %s" % [
		m["brief"], what, spec.display_name, GameSettings.TRACKS[m["track"]]["name"]]
	for c in _mission_targets.get_children():
		c.queue_free()
		_mission_targets.remove_child(c)
	var t: Array = m["targets"]
	var r := Missions.rewards(m)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 28)
	_mission_targets.add_child(grid)
	for medal in [Missions.GOLD, Missions.SILVER, Missions.BRONZE]:
		var won: bool = career.medal(id) >= medal
		for text in ["WON" if won else "", Missions.MEDAL_NAMES[medal], Missions.format_target(m, t[medal - 1]), "+" + Economy.format_money(r[medal])]:
			var l := Label.new()
			l.text = text
			l.custom_minimum_size = Vector2(44 if text == "WON" or text == "" else 0, 0)
			l.add_theme_color_override("font_color", Missions.MEDAL_COLORS[medal])
			l.add_theme_font_size_override("font_size", 20)
			grid.add_child(l)
	var best := Label.new()
	best.text = "Your best: %s" % Missions.format_result(m, career.mission_best.get(id, 0.0))
	best.add_theme_color_override("font_color", UiTheme.DIM)
	_mission_targets.add_child(best)


## Starts a mission with its lent car, track and settings; leaving it returns to the missions.
func start_mission(id: String) -> void:
	var m := Missions.find(id)
	if m.is_empty():
		return
	GameSettings.stash_event()
	GameSettings.mission_id = id
	GameSettings.track_id = m["track"]
	GameSettings.car_path = m["car"]
	GameSettings.mode = _career().mode as Vehicle.Mode
	if m["kind"] == Missions.Kind.RACE:
		GameSettings.race_type = GameSettings.RaceType.RACE
		GameSettings.laps = m["laps"]
		GameSettings.opponents = m["opponents"]
		GameSettings.difficulty = m["difficulty"]
	else:
		GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.menu_screen = "missions"
	_drive()


## Settings overlay: volumes, driving line and CRT filter (the same panel as in the pause menu).
func _open_settings() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.8)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiTheme.title("SETTINGS", 32))
	box.add_child(SettingsPanel.new())
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(380, 46)
	close.add_theme_font_size_override("font_size", 20)
	close.pressed.connect(shade.queue_free)
	box.add_child(close)
	close.grab_focus()
