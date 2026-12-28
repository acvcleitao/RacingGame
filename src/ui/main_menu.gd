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
var _car_buttons: Array[Button] = []
var _car_paths: Array = []
var _car_info: Label
var _preview: CarPreview
var _center: CenterContainer
var _starter := ""
var _shop_car := ""
var _shop_list: VBoxContainer
var _shop_status: Label
var _shop_money: Label
var _buy_button: Button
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
var _tab := 0
var _tab_buttons: Array[Button] = []
var _tab_area: Control
var _summary: Label
var _outline: TrackOutline
var _track_name: Label
var _track_facts: Label
var _car_name: Label
var _car_stats: VBoxContainer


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
	if GameSettings.licence_test != "":
		_licence_id = GameSettings.licence_test
		GameSettings.licence_test = ""
		GameSettings.restore_event()
	if GameSettings.menu_screen == "story" and SaveGame.career(Story.MODE).started:
		GameSettings.career_mode = Story.MODE
		show_story()
	elif GameSettings.menu_screen == "missions" and _career() and _career().started:
		show_missions()
	elif GameSettings.menu_screen == "licences" and _career() and _career().started:
		show_licences()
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
	var waiting := Inventory.total_crates()
	_title_button(box, "Crates", ("%s to open   ·   " % Economy.count(waiting, "crate") if waiting > 0 else "") + "%d / %d items collected" % [Inventory.items.size(), Loot.ITEMS.size()], show_crates)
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


## The event setup screen (D-048): three tabs, Track, Car and Race, above a one-line summary of
## the choices and the Drive button. Quick Race (any car, any track, no money) or a career (owned
## cars only, prizes paid). Q / E or the shoulder buttons switch tabs.
func _show_setup() -> void:
	if _is_quick():
		_show_quick()
		return
	_tab_area = null
	_clear()
	GameSettings.menu_screen = "setup"
	var career := _career()
	_set_footer("Back")
	_footer_hint.text += "      Q / E  Tabs"
	if career:
		GameSettings.mode = career.mode as Vehicle.Mode
		GameSettings.car_path = career.active_car
		if GameSettings.track_id == GameSettings.TEST_AREA:
			GameSettings.track_id = "hillcrest_circuit"
	else:
		var cars := _setup_cars()
		if not GameSettings.car_path in cars:
			GameSettings.car_path = cars[0]
		if GameSettings.mode == Vehicle.Mode.REALISTIC and (load(GameSettings.car_path) as CarSpec).wonky:
			GameSettings.mode = Vehicle.Mode.ARCADE
	var box := _page()
	box.custom_minimum_size = Vector2(1120, 0)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 24)
	box.add_child(head)
	head.add_child(UiTheme.title("QUICK RACE" if career == null else ("REALISTIC CAREER" if career.mode == Vehicle.Mode.REALISTIC else "ARCADE CAREER"), 34))
	if career:
		head.add_child(UiTheme.heading("%s   ·   %s   ·   %s" % [Economy.format_money(career.money), Economy.count(career.races, "race"), Economy.count(career.wins, "win")], 18, UiTheme.MONEY))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	box.add_child(tabs)
	_tab_buttons = []
	for i in 3:
		var b := _toggle(["1   TRACK", "2   CAR", "3   RACE"][i])
		b.custom_minimum_size = Vector2(250, 40)
		b.pressed.connect(_show_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	_tab_area = Control.new()
	_tab_area.custom_minimum_size = Vector2(1100, 404)
	box.add_child(_tab_area)
	_summary = Label.new()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_font_size_override("font_size", 17)
	_summary.add_theme_color_override("font_color", UiTheme.CYAN)
	_summary.clip_text = true
	_summary.custom_minimum_size = Vector2(1100, 0)
	box.add_child(_summary)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 14)
	box.add_child(bottom)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(110, 48)
	back.pressed.connect(_show_title)
	bottom.add_child(back)
	if career:
		var shop := Button.new()
		shop.text = "Car Shop"
		shop.custom_minimum_size = Vector2(150, 48)
		shop.pressed.connect(show_shop)
		bottom.add_child(shop)
		var garage := Button.new()
		garage.text = "Garage"
		garage.custom_minimum_size = Vector2(130, 48)
		garage.pressed.connect(show_garage)
		bottom.add_child(garage)
		var missions := Button.new()
		missions.text = "Missions"
		missions.custom_minimum_size = Vector2(150, 48)
		missions.pressed.connect(show_missions)
		bottom.add_child(missions)
		var lic := Button.new()
		lic.text = "Licences"
		lic.custom_minimum_size = Vector2(150, 48)
		lic.pressed.connect(show_licences)
		bottom.add_child(lic)
	var settings := Button.new()
	settings.text = "Settings"
	settings.custom_minimum_size = Vector2(150, 48)
	settings.pressed.connect(_open_settings)
	bottom.add_child(settings)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(40, 0)
	bottom.add_child(gap)
	var drive := Button.new()
	drive.text = "DRIVE"
	drive.custom_minimum_size = Vector2(260, 52)
	drive.add_theme_font_size_override("font_size", 28)
	drive.pressed.connect(_drive)
	bottom.add_child(drive)
	_fix_event()
	_show_tab(_tab, false)
	drive.grab_focus()


## Cars offered on the setup screen: every car in Quick Race (wonky ones too, outside story events
## and missions), the garage in a career.
func _setup_cars() -> Array:
	var career := _career()
	if career:
		return career.cars.duplicate()
	var cars: Array = GameSettings.CARS.duplicate()
	if GameSettings.story_event == "" and GameSettings.mission_id == "":
		cars.append_array(GameSettings.WONKY_CARS)
	return cars


func _show_tab(i: int, focus := true) -> void:
	_tab = i
	for k in _tab_buttons.size():
		_tab_buttons[k].button_pressed = k == i
	for c in _tab_area.get_children():
		c.queue_free()
		_tab_area.remove_child(c)
	_track_buttons = {}
	_car_buttons = []
	_event_buttons = []
	_mode_buttons = {}
	_info = null
	_car_info = null
	_preview = null
	_race_options = null
	_lap_slot = null
	_outline = null
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 30)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_area.add_child(row)
	match i:
		0:
			_build_track_tab(row)
		1:
			_build_car_tab(row)
		_:
			_build_race_tab(row)
	_refresh_summary()
	_scroll_to_selected()
	if focus:
		var first := _first_button(row)
		if i == 0 and _track_buttons.has(GameSettings.track_id):
			first = _track_buttons[GameSettings.track_id]
		elif i == 1 and GameSettings.car_path in _car_paths:
			first = _car_buttons[_car_paths.find(GameSettings.car_path)]
		if first:
			first.grab_focus()


## Scrolls a list so its selected row shows.
func _scroll_to_selected() -> void:
	for b in _car_buttons + _track_buttons.values():
		if (b as Button).button_pressed:
			var s := (b as Button).get_parent().get_parent() as ScrollContainer
			if s:
				s.ensure_control_visible.call_deferred(b)


func _first_button(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and not (c as Button).disabled:
			return c
		var b := _first_button(c)
		if b:
			return b
	return null


## Track tab: every track in a list (with its lap length), the selected one's map and facts.
func _build_track_tab(row: HBoxContainer) -> void:
	var career := _career()
	var l := MenuWidgets.scroll_list(Vector2(360, 404))
	row.add_child(l[0])
	var col: VBoxContainer = l[1]
	var tribute_head := false
	for id: String in GameSettings.TRACKS:
		if career and id == GameSettings.TEST_AREA:
			continue
		var path: String = GameSettings.TRACKS[id]["path"]
		if not tribute_head and path != "" and (load(path) as TrackDefinition).tribute:
			col.add_child(MenuWidgets.group_heading("Tribute tracks"))
			tribute_head = true
		var tag := "free roam" if path == "" else "%.1f km" % (TrackOutline.course_length(load(path)) / 1000.0)
		var b := MenuWidgets.row(GameSettings.TRACKS[id]["name"], tag, 340)
		b.pressed.connect(_select_track.bind(id))
		col.add_child(b)
		_track_buttons[id] = b
	_outline = TrackOutline.new()
	_outline.custom_minimum_size = Vector2(330, 330)
	_outline.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_outline)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	info.custom_minimum_size = Vector2(340, 0)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	_track_name = UiTheme.heading("", 24, UiTheme.YELLOW)
	_track_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(_track_name)
	_track_facts = MenuWidgets.wrap_label("", 340, 15, UiTheme.DIM)
	info.add_child(_track_facts)
	_info = MenuWidgets.wrap_label("", 340)
	info.add_child(_info)
	_select_track(GameSettings.track_id)


## Car tab: the cars grouped by maker (wonky cars last), the selected one in the showroom.
func _build_car_tab(row: HBoxContainer) -> void:
	var l := MenuWidgets.scroll_list(Vector2(360, 404))
	row.add_child(l[0])
	var col: VBoxContainer = l[1]
	_car_paths = _sorted_cars(_setup_cars())
	var last := ""
	for path: String in _car_paths:
		var spec: CarSpec = load(path)
		var group := "Wonky cars  ·  Arcade only" if spec.wonky else spec.maker
		if group != last:
			col.add_child(MenuWidgets.group_heading(group))
			last = group
		var b := MenuWidgets.row(spec.display_name, "%d hp" % roundi(spec.peak_power_hp()), 340)
		b.pressed.connect(_select_car.bind(path))
		col.add_child(b)
		_car_buttons.append(b)
	row.add_child(_showroom(_career() != null))
	_select_car(GameSettings.car_path)


## Cars ordered by maker then name, wonky cars last.
func _sorted_cars(paths: Array) -> Array:
	var out := paths.duplicate()
	out.sort_custom(func(a: String, b: String) -> bool:
		var sa: CarSpec = load(a)
		var sb: CarSpec = load(b)
		if sa.wonky != sb.wonky:
			return sb.wonky
		if sa.maker != sb.maker:
			return sa.maker < sb.maker
		return sa.display_name < sb.display_name)
	return out


## The showroom column: turntable, name, stat bars and description of the selected car.
func _showroom(garage_note: bool) -> VBoxContainer:
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(440, 0)
	_preview = CarPreview.new()
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(_preview)
	_car_name = UiTheme.heading("", 22, UiTheme.YELLOW)
	right.add_child(_car_name)
	_car_stats = VBoxContainer.new()
	_car_stats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(_car_stats)
	_car_info = MenuWidgets.wrap_label("", 440, 15)
	_car_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_car_info)
	if garage_note:
		var note := MenuWidgets.wrap_label("Your garage. Buy more cars in the Car Shop.", 440, 14, UiTheme.DIM)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		right.add_child(note)
	return right


func _show_car_details(path: String) -> void:
	var spec: CarSpec = load(path)
	if _preview:
		_preview.show_car(path, _look_for(path))
	if _car_name:
		_car_name.text = spec.display_name
	if _car_stats:
		for c in _car_stats.get_children():
			c.queue_free()
		_car_stats.add_child(MenuWidgets.car_stats(spec))
	if _car_info:
		_car_info.text = spec.description


## Race tab: driving mode, event, opponents, laps, difficulty and (Quick Race) weather and hazards.
func _build_race_tab(row: HBoxContainer) -> void:
	var career := _career()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	if career == null:
		var mb: Array[Button] = []
		col.add_child(_choice_row("Driving mode", ["Realistic", "Arcade"], GameSettings.mode, func(i: int) -> void:
			_select_mode(i as Vehicle.Mode), mb))
		_mode_buttons = {Vehicle.Mode.REALISTIC: mb[0], Vehicle.Mode.ARCADE: mb[1]}
	else:
		var rules := MenuWidgets.wrap_label("Races pay prize money by finishing position. Time trials pay a bonus for a new best lap.", 760)
		rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(rules)
	col.add_child(_choice_row("Event", ["Time Trial", "Race"], GameSettings.race_type, func(i: int) -> void:
		GameSettings.race_type = i as GameSettings.RaceType
		_refresh_race_options(), _event_buttons))
	_race_options = VBoxContainer.new()
	_race_options.add_theme_constant_override("separation", 12)
	col.add_child(_race_options)
	var opp_labels: Array = []
	for c in GameSettings.OPPONENT_CHOICES:
		opp_labels.append(str(c))
	_race_options.add_child(_choice_row("Opponents", opp_labels, GameSettings.OPPONENT_CHOICES.find(GameSettings.opponents),
		func(i: int) -> void:
			GameSettings.opponents = GameSettings.OPPONENT_CHOICES[i]
			_refresh_summary()))
	_lap_slot = VBoxContainer.new()
	_race_options.add_child(_lap_slot)
	_build_lap_row()
	if career == null and GameSettings.story_event == "" and GameSettings.mission_id == "":
		# Championship series (D-066): quick races only.
		_race_options.add_child(_choice_row("Series", ["Single race", "Championship (%d rounds)" % GameSettings.CHAMPIONSHIP_ROUNDS], 1 if GameSettings.series else 0,
			func(i: int) -> void:
				GameSettings.series = i == 1
				_refresh_summary()))
	_race_options.add_child(_choice_row("Difficulty", GameSettings.DIFFICULTY_NAMES, GameSettings.difficulty,
		func(i: int) -> void:
			GameSettings.difficulty = i
			_refresh_summary()))
	if career == null and GameSettings.story_event == "" and GameSettings.mission_id == "":
		# Weather and hazards (M13, D-047).
		var names: Array = ["Track's own"]
		names.append_array(Weather.NAMES)
		var times: Array = ["Track's own"]
		times.append_array(TimeOfDay.NAMES)
		col.add_child(_choice_row("Time of day", times, GameSettings.time_of_day + 1, func(i: int) -> void:
			GameSettings.time_of_day = i - 1
			_refresh_summary()))
		col.add_child(_choice_row("Weather", names, GameSettings.weather + 1, func(i: int) -> void:
			GameSettings.weather = i - 1
			_refresh_summary()))
		col.add_child(_choice_row("Hazards", ["Off", "On"], 1 if GameSettings.hazards else 0, func(i: int) -> void:
			GameSettings.hazards = i == 1
			_refresh_summary()))
		# Reverse layouts (D-066): quick races only.
		col.add_child(_choice_row("Direction", ["Normal", "Reverse"], 1 if GameSettings.reverse else 0, func(i: int) -> void:
			GameSettings.reverse = i == 1
			_refresh_summary()))
		# Split screen co-op (D-064): quick races only.
		col.add_child(_choice_row("Players", ["1", "2 (split screen)"], GameSettings.players - 1, func(i: int) -> void:
			GameSettings.players = i + 1
			_refresh_summary()))
	_align_rows(col)
	_refresh_race_options()


## Lines the option rows up on their labels.
func _align_rows(n: Node) -> void:
	for c in n.get_children():
		if c is HBoxContainer:
			(c as HBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
		elif c is VBoxContainer:
			_align_rows(c)


## One line with everything chosen on the three tabs.
func _refresh_summary() -> void:
	if _summary == null:
		return
	var parts: Array[String] = [GameSettings.TRACKS[GameSettings.track_id]["name"], (load(GameSettings.car_path) as CarSpec).display_name,
		"Realistic" if GameSettings.mode == Vehicle.Mode.REALISTIC else "Arcade"]
	if GameSettings.race_type == GameSettings.RaceType.RACE:
		parts.append("Race, %d laps, %d opponents, %s" % [GameSettings.laps_for(GameSettings.track_id), GameSettings.opponents, GameSettings.DIFFICULTY_NAMES[GameSettings.difficulty]])
	else:
		parts.append("Time Trial")
	if _career() == null and GameSettings.story_event == "" and GameSettings.mission_id == "":
		if GameSettings.time_of_day >= 0:
			parts.append(TimeOfDay.NAMES[GameSettings.time_of_day])
		if GameSettings.weather >= 0:
			parts.append(Weather.NAMES[GameSettings.weather])
		if GameSettings.hazards:
			parts.append("Hazards on")
		if GameSettings.reverse:
			parts.append("Reverse")
		if GameSettings.players == 2:
			var c2 := GameSettings.car2_path if GameSettings.car2_path != "" else GameSettings.car_path
			parts.append("Player 2: %s" % (load(c2) as CarSpec).display_name)
		if GameSettings.series and GameSettings.race_type == GameSettings.RaceType.RACE:
			parts.append("Championship")
	elif _career() != null and GameSettings.career_rolls.has(GameSettings.track_id):
		var line := Weather.conditions_text(GameSettings.career_rolls[GameSettings.track_id])
		if line != "":
			parts.append(line)
	_summary.text = "   ·   ".join(parts)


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
	row.add_theme_constant_override("separation", 6)
	if title != "":
		var l := Label.new()
		l.text = title
		l.custom_minimum_size = Vector2(150, 0)
		row.add_child(l)
	var buttons: Array[Button] = []
	for i in labels.size():
		var b := _toggle(labels[i])
		b.custom_minimum_size = Vector2(130 if title != "" else 200, 36)
		b.add_theme_font_size_override("font_size", 16)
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


## Tracks without lap timing (the test area) only offer a time trial.
func _fix_event() -> void:
	if GameSettings.TRACKS[GameSettings.track_id]["path"] == "" and GameSettings.race_type == GameSettings.RaceType.RACE:
		GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL


func _refresh_race_options() -> void:
	_fix_event()
	var has_laps: bool = GameSettings.TRACKS[GameSettings.track_id]["path"] != ""
	for i in _event_buttons.size():
		_event_buttons[i].button_pressed = i == GameSettings.race_type
		_event_buttons[i].disabled = i == GameSettings.RaceType.RACE and not has_laps
	if _race_options:
		var race := GameSettings.race_type == GameSettings.RaceType.RACE
		_race_options.modulate.a = 1.0 if race else 0.4
		_set_buttons_disabled(_race_options, not race)
	_build_lap_row()
	_refresh_summary()


func _set_buttons_disabled(n: Node, off: bool) -> void:
	for c in n.get_children():
		if c is Button:
			(c as Button).disabled = off
		_set_buttons_disabled(c, off)


## The lap choices of the selected track (Azores offers 2 or 3, D-043).
func _build_lap_row() -> void:
	if _lap_slot == null:
		return
	for c in _lap_slot.get_children():
		c.queue_free()
		_lap_slot.remove_child(c)
	var choices := GameSettings.lap_choices(GameSettings.track_id)
	GameSettings.laps = GameSettings.laps_for(GameSettings.track_id)
	var labels: Array = []
	for c in choices:
		labels.append(str(c))
	var lap_row := _choice_row("Laps", labels, choices.find(GameSettings.laps),
		func(i: int) -> void:
			GameSettings.laps = choices[i]
			_refresh_summary())
	lap_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_lap_slot.add_child(lap_row)
	if _race_options and GameSettings.race_type != GameSettings.RaceType.RACE:
		_set_buttons_disabled(_lap_slot, true)


func _select_track(id: String) -> void:
	GameSettings.track_id = id
	for k in _track_buttons:
		_track_buttons[k].button_pressed = k == id
	_fix_event()
	var path: String = GameSettings.TRACKS[id]["path"]
	var def: TrackDefinition = load(path) if path != "" else null
	if _outline:
		_outline.show_track(def)
		_track_name.text = GameSettings.TRACKS[id]["name"]
	if def == null:
		if _info:
			_info.text = "Open test area: road loop, skid pad, cone slalom and jump ramps. No lap timing."
			_track_facts.text = "Free driving  ·  time trial only"
	else:
		if _info:
			var facts: Array[String] = ["%.2f km lap" % (_outline.length_m / 1000.0)]
			var laps: Array[String] = []
			for c in GameSettings.lap_choices(id):
				laps.append(str(c))
			facts.append("races of %s laps" % " / ".join(laps))
			facts.append(Weather.NAMES[Weather.default_for(def)].to_lower() + " weather")
			if def.intended_mode != TrackDefinition.IntendedMode.ANY:
				facts.append("made for %s" % ("Realistic" if def.intended_mode == TrackDefinition.IntendedMode.REALISTIC else "Arcade"))
			if def.volcano:
				facts.append("volcano")
			if def.tribute:
				facts.append("Tribute track" + ((" after " + def.inspired_by) if def.inspired_by != "" else ""))
			elif def.inspired_by != "":
				facts.append("real circuit: " + def.inspired_by)
			var cond := _career_conditions(id, def)
			if not cond.is_empty():
				var line := Weather.conditions_text(cond)
				var extra := Weather.career_bonus(cond)
				facts.append("this race: %s%s" % [line if line != "" else "fine", ("  (+%d%% prize)" % roundi(extra * 100.0)) if extra > 0.0 else ""])
			_track_facts.text = "  ·  ".join(facts)
			_info.text = def.description
		if _career() == null and def.intended_mode != TrackDefinition.IntendedMode.ANY:
			_select_mode(Vehicle.Mode.REALISTIC if def.intended_mode == TrackDefinition.IntendedMode.REALISTIC else Vehicle.Mode.ARCADE)
	_refresh_cycles()
	_refresh_summary()


## Career races (D-063): the conditions of the next race on a track, rolled once and kept until
## that race is finished.
func _career_conditions(id: String, def: TrackDefinition) -> Dictionary:
	if _career() == null or GameSettings.story_event != "" or GameSettings.mission_id != "" or def == null:
		return {}
	if not GameSettings.career_rolls.has(id):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		GameSettings.career_rolls[id] = Weather.roll_career(def, rng)
	return GameSettings.career_rolls[id]


func _select_mode(m: Vehicle.Mode) -> void:
	GameSettings.mode = m
	if m == Vehicle.Mode.REALISTIC and GameSettings.car_path in GameSettings.WONKY_CARS:
		_select_car(GameSettings.CARS[0])
	for k in _mode_buttons:
		_mode_buttons[k].button_pressed = k == m
	if GameSettings.car2_path in GameSettings.WONKY_CARS and m == Vehicle.Mode.REALISTIC:
		GameSettings.car2_path = ""
	_refresh_cycles()
	_refresh_summary()


func _drive() -> void:
	GameSettings.championship = {}
	if GameSettings.series and _career() == null and GameSettings.story_event == "" and GameSettings.mission_id == "" \
			and GameSettings.race_type == GameSettings.RaceType.RACE and GameSettings.TRACKS[GameSettings.track_id]["path"] != "":
		GameSettings.start_championship()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if GameSettings.menu_screen == "setup" and _quick_area and is_instance_valid(_quick_area) and _is_quick() \
			and event.is_pressed() and not event.is_echo():
		var qstep := 0
		if event is InputEventKey:
			var qk := (event as InputEventKey).physical_keycode
			qstep = -1 if qk == KEY_Q else (1 if qk == KEY_E else 0)
		elif event is InputEventJoypadButton:
			var qb := (event as InputEventJoypadButton).button_index
			qstep = -1 if qb == JOY_BUTTON_LEFT_SHOULDER else (1 if qb == JOY_BUTTON_RIGHT_SHOULDER else 0)
		if qstep != 0:
			_show_step(GameSettings.quick_step + qstep)
			get_viewport().set_input_as_handled()
			return
	if GameSettings.menu_screen == "setup" and _tab_area and event.is_pressed() and not event.is_echo():
		var step := 0
		if event is InputEventKey:
			var k := (event as InputEventKey).physical_keycode
			step = -1 if k == KEY_Q else (1 if k == KEY_E else 0)
		elif event is InputEventJoypadButton:
			var jb := (event as InputEventJoypadButton).button_index
			step = -1 if jb == JOY_BUTTON_LEFT_SHOULDER else (1 if jb == JOY_BUTTON_RIGHT_SHOULDER else 0)
		if step != 0:
			_show_tab(posmod(_tab + step, 3))
			get_viewport().set_input_as_handled()
			return
	# D-064: B on a controller goes back too (but never quits the game from the title).
	var pad_back := event is InputEventJoypadButton and event.is_pressed() and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B
	if pad_back and GameSettings.menu_screen != "title":
		event = InputEventAction.new()
		event.action = "quit"
		event.pressed = true
	if event.is_action_pressed("quit"):
		if GameSettings.menu_screen == "title":
			get_tree().quit()
		elif GameSettings.menu_screen == "shop":
			_back_from_shop()
		elif GameSettings.menu_screen == "garage":
			_back_from_garage()
		elif GameSettings.menu_screen == "crates":
			if _crate_overlay and is_instance_valid(_crate_overlay):
				_close_reveal()
			else:
				_show_title()
		elif GameSettings.menu_screen == "missions" or GameSettings.menu_screen == "licences":
			_show_setup()
		elif GameSettings.menu_screen == "setup" and _is_quick():
			_quick_back()
		else:
			_show_title()
		get_viewport().set_input_as_handled()


func _select_car(path: String) -> void:
	if _choosing_p2 and _is_quick():
		GameSettings.car2_path = "" if path == GameSettings.car_path else path
	else:
		GameSettings.car_path = path
		if GameSettings.car2_path == path:
			GameSettings.car2_path = ""
	var career := _career()
	if career and career.active_car != path:
		career.active_car = path
		SaveGame.save_game()
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = _car_paths[i] == path
		var tag := _car_buttons[i].get_node_or_null("Tag") as Label
		if tag and _is_quick():
			tag.text = _car_tag(_car_paths[i])
	var spec: CarSpec = load(path)
	_show_car_details(path)
	if spec.wonky and GameSettings.mode != Vehicle.Mode.ARCADE:
		_select_mode(Vehicle.Mode.ARCADE)
	_refresh_summary()


## Career car shop (M8; D-048 layout): every car on sale in one list grouped by maker, the showroom
## on the right. Any car can be test driven for free; buying needs a second press to confirm.
func show_shop() -> void:
	_clear()
	GameSettings.menu_screen = "shop"
	var career := _career()
	_set_footer("Back")
	_summary = null
	_tab_area = null
	_car_name = null
	_car_stats = null
	var box := _page()
	box.custom_minimum_size = Vector2(1040, 0)
	box.add_child(UiTheme.title("CAR SHOP", 34))
	_shop_money = Label.new()
	_shop_money.add_theme_font_size_override("font_size", 18)
	_shop_money.add_theme_color_override("font_color", UiTheme.MONEY)
	_shop_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_shop_money)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	box.add_child(row)
	var l := MenuWidgets.scroll_list(Vector2(440, 430))
	row.add_child(l[0])
	_shop_list = l[1]
	row.add_child(_showroom(false))
	_shop_status = Label.new()
	_shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_status.add_theme_color_override("font_color", UiTheme.YELLOW)
	box.add_child(_shop_status)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	_buy_button = Button.new()
	_buy_button.custom_minimum_size = Vector2(300, 50)
	_buy_button.add_theme_font_size_override("font_size", 22)
	_buy_button.pressed.connect(_press_buy)
	buttons.add_child(_buy_button)
	var test := Button.new()
	test.text = "Test drive (free)"
	test.custom_minimum_size = Vector2(220, 50)
	test.add_theme_font_size_override("font_size", 20)
	test.pressed.connect(func() -> void: test_drive(_shop_car))
	buttons.add_child(test)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 50)
	back.pressed.connect(_back_from_shop)
	buttons.add_child(back)
	var start_car := _shop_car if _shop_car in Economy.catalogue() else career.active_car
	_fill_shop(start_car)
	test.grab_focus()


func _fill_shop(car: String) -> void:
	for c in _shop_list.get_children():
		c.queue_free()
		_shop_list.remove_child(c)
	_car_buttons = []
	_car_paths = []
	var career := _career()
	for maker: String in Economy.makers():
		_shop_list.add_child(MenuWidgets.group_heading(maker))
		for path: String in Economy.catalogue():
			var spec: CarSpec = load(path)
			if spec.maker != maker:
				continue
			var b := MenuWidgets.row(spec.display_name, "Owned" if career.owns(path) else Economy.format_money(spec.price), 420)
			b.pressed.connect(_pick_shop_car.bind(path))
			_shop_list.add_child(b)
			_car_buttons.append(b)
			_car_paths.append(path)
	_pick_shop_car(car if car in _car_paths else _car_paths[0])
	_scroll_to_selected()


func _pick_shop_car(path: String) -> void:
	_shop_car = path
	_confirming = false
	_shop_status.text = ""
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = _car_paths[i] == path
	_show_car_details(path)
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
		_fill_shop(path)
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
		b.custom_minimum_size = Vector2(floorf((520.0 - 4.0 * (Story.CHAPTERS.size() - 1)) / Story.CHAPTERS.size()), 36)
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
	var garage := Button.new()
	garage.text = "Garage"
	garage.custom_minimum_size = Vector2(130, 50)
	garage.pressed.connect(show_garage)
	buttons.add_child(garage)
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
	var cond := Weather.conditions_text(ev)
	_story_detail.text = "%s  ·  %s%s\nGoal: %s   ·   Prize %s\nYour best: %s" % [what, GameSettings.TRACKS[ev["track"]]["name"],
		("  ·  " + cond) if cond != "" else "", Story.goal_text(ev),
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
	var sl := MenuWidgets.scroll_list(Vector2(460, 420))
	cols.add_child(sl[0])
	var left: VBoxContainer = sl[1]
	left.add_theme_constant_override("separation", 6)
	for m in list:
		var medal := career.medal(m["id"])
		var b := _toggle("%s      %s" % [m["title"], Missions.MEDAL_NAMES[medal] if medal > Missions.NONE else "—"])
		b.custom_minimum_size = Vector2(440, 42)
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
	var cond := Weather.conditions_text(m)
	_mission_detail.text = "%s\n\n%s\nCar: %s (lent for the mission)\nTrack: %s%s" % [
		m["brief"], what, spec.display_name, GameSettings.TRACKS[m["track"]]["name"], ("  ·  " + cond) if cond != "" else ""]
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


# ---------------------------------------------------------------------------------------------
# Quick Race in steps (D-068): 1 Race (track and race settings) -> Next -> 2 Car (cars, players)
# -> Race! The race itself is the third step; quitting it returns to the Car step.

var _cycles: Array = []
var _choosing_p2 := false
var _quick_area: Control
var _step_labels: Array[Label] = []
var _next_button: Button


func _is_quick() -> bool:
	return _career() == null and GameSettings.story_event == "" and GameSettings.mission_id == ""


func _show_quick() -> void:
	_clear()
	GameSettings.menu_screen = "setup"
	_set_footer("Back")
	_footer_hint.text += "      Q / E  Steps"
	var cars := _setup_cars()
	if not GameSettings.car_path in cars:
		GameSettings.car_path = cars[0]
	if GameSettings.car2_path != "" and not GameSettings.car2_path in cars:
		GameSettings.car2_path = ""
	if GameSettings.mode == Vehicle.Mode.REALISTIC and (load(GameSettings.car_path) as CarSpec).wonky:
		GameSettings.mode = Vehicle.Mode.ARCADE
	var box := _page()
	box.custom_minimum_size = Vector2(1120, 0)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 28)
	box.add_child(head)
	head.add_child(UiTheme.title("QUICK RACE", 34))
	_step_labels = []
	for i in 3:
		var l := UiTheme.heading(["1  RACE", "2  CAR", "3  GO!"][i], 20, UiTheme.DIM)
		head.add_child(l)
		_step_labels.append(l)
	_quick_area = Control.new()
	_quick_area.custom_minimum_size = Vector2(1100, 430)
	box.add_child(_quick_area)
	_summary = Label.new()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_font_size_override("font_size", 17)
	_summary.add_theme_color_override("font_color", UiTheme.CYAN)
	_summary.clip_text = true
	_summary.custom_minimum_size = Vector2(1100, 0)
	box.add_child(_summary)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 14)
	box.add_child(bottom)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(130, 48)
	back.pressed.connect(_quick_back)
	bottom.add_child(back)
	var settings := Button.new()
	settings.text = "Settings"
	settings.custom_minimum_size = Vector2(150, 48)
	settings.pressed.connect(_open_settings)
	bottom.add_child(settings)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(40, 0)
	bottom.add_child(gap)
	_next_button = Button.new()
	_next_button.custom_minimum_size = Vector2(260, 52)
	_next_button.add_theme_font_size_override("font_size", 28)
	_next_button.pressed.connect(_quick_next)
	bottom.add_child(_next_button)
	_fix_event()
	_show_step(GameSettings.quick_step, false)
	_next_button.grab_focus()


func _quick_back() -> void:
	if GameSettings.quick_step > 0:
		_show_step(GameSettings.quick_step - 1)
	else:
		_show_title()


func _quick_next() -> void:
	if GameSettings.quick_step == 0:
		_show_step(1)
	else:
		_drive()


func _show_step(i: int, focus := true) -> void:
	GameSettings.quick_step = clampi(i, 0, 1)
	for k in _step_labels.size():
		_step_labels[k].add_theme_color_override("font_color", UiTheme.YELLOW if k == GameSettings.quick_step else UiTheme.DIM)
	_next_button.text = "NEXT  ›" if GameSettings.quick_step == 0 else "RACE!"
	for c in _quick_area.get_children():
		c.queue_free()
		_quick_area.remove_child(c)
	_track_buttons = {}
	_car_buttons = []
	_event_buttons = []
	_mode_buttons = {}
	_cycles = []
	_info = null
	_car_info = null
	_preview = null
	_race_options = null
	_lap_slot = null
	_outline = null
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_quick_area.add_child(row)
	if GameSettings.quick_step == 0:
		_build_quick_race_step(row)
	else:
		_build_quick_car_step(row)
	_refresh_summary()
	_scroll_to_selected()
	if focus:
		var first: Button = null
		if GameSettings.quick_step == 0 and _track_buttons.has(GameSettings.track_id):
			first = _track_buttons[GameSettings.track_id]
		elif GameSettings.quick_step == 1:
			var p := _current_pick()
			if p in _car_paths:
				first = _car_buttons[_car_paths.find(p)]
		if first == null:
			first = _first_button(row)
		if first:
			first.grab_focus()


## Step 1: track list, map and facts, and every race setting as a compact selector.
func _build_quick_race_step(row: HBoxContainer) -> void:
	var l := MenuWidgets.scroll_list(Vector2(330, 430))
	row.add_child(l[0])
	var col: VBoxContainer = l[1]
	var tribute_head := false
	for id: String in GameSettings.TRACKS:
		var path: String = GameSettings.TRACKS[id]["path"]
		if not tribute_head and path != "" and (load(path) as TrackDefinition).tribute:
			col.add_child(MenuWidgets.group_heading("Tribute tracks"))
			tribute_head = true
		var tag := "free roam" if path == "" else "%.1f km" % (TrackOutline.course_length(load(path)) / 1000.0)
		var b := MenuWidgets.row(GameSettings.TRACKS[id]["name"], tag, 310)
		b.pressed.connect(_select_track.bind(id))
		col.add_child(b)
		_track_buttons[id] = b
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 6)
	mid.custom_minimum_size = Vector2(300, 0)
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mid)
	_outline = TrackOutline.new()
	_outline.custom_minimum_size = Vector2(230, 230)
	_outline.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(_outline)
	_track_name = UiTheme.heading("", 22, UiTheme.YELLOW)
	mid.add_child(_track_name)
	_track_facts = MenuWidgets.wrap_label("", 300, 14, UiTheme.DIM)
	mid.add_child(_track_facts)
	# Long descriptions scroll inside a fixed box so they never run over the buttons below.
	var desc := ScrollContainer.new()
	desc.name = "TrackDescScroll"
	desc.custom_minimum_size = Vector2(300, 84)
	desc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(desc)
	_info = MenuWidgets.wrap_label("", 290, 14)
	desc.add_child(_info)
	var opts := VBoxContainer.new()
	opts.add_theme_constant_override("separation", 3)
	opts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(opts)
	opts.add_child(MenuWidgets.group_heading("Race settings"))
	_cycle(opts, "Driving mode", func() -> Array: return ["Realistic", "Arcade"],
		func() -> int: return GameSettings.mode,
		func(i: int) -> void: _select_mode(i as Vehicle.Mode))
	_cycle(opts, "Event", func() -> Array: return ["Time Trial", "Race"] if GameSettings.TRACKS[GameSettings.track_id]["path"] != "" else ["Time Trial"],
		func() -> int: return GameSettings.race_type,
		func(i: int) -> void: GameSettings.race_type = i as GameSettings.RaceType)
	var race_only := func() -> bool: return GameSettings.race_type == GameSettings.RaceType.RACE
	var opp: Array = []
	for c in GameSettings.OPPONENT_CHOICES:
		opp.append(str(c))
	_cycle(opts, "Opponents", func() -> Array: return opp,
		func() -> int: return maxi(GameSettings.OPPONENT_CHOICES.find(GameSettings.opponents), 0),
		func(i: int) -> void: GameSettings.opponents = GameSettings.OPPONENT_CHOICES[i], race_only)
	_cycle(opts, "Laps", func() -> Array:
			var out: Array = []
			for c in GameSettings.lap_choices(GameSettings.track_id):
				out.append(str(c))
			return out,
		func() -> int: return maxi(GameSettings.lap_choices(GameSettings.track_id).find(GameSettings.laps_for(GameSettings.track_id)), 0),
		func(i: int) -> void: GameSettings.laps = GameSettings.lap_choices(GameSettings.track_id)[i], race_only)
	_cycle(opts, "Difficulty", func() -> Array: return GameSettings.DIFFICULTY_NAMES,
		func() -> int: return GameSettings.difficulty,
		func(i: int) -> void: GameSettings.difficulty = i, race_only)
	_cycle(opts, "Series", func() -> Array: return ["Single race", "Championship (%d rounds)" % GameSettings.CHAMPIONSHIP_ROUNDS],
		func() -> int: return 1 if GameSettings.series else 0,
		func(i: int) -> void: GameSettings.series = i == 1, race_only)
	var times: Array = ["Track's own"]
	times.append_array(TimeOfDay.NAMES)
	_cycle(opts, "Time of day", func() -> Array: return times,
		func() -> int: return GameSettings.time_of_day + 1,
		func(i: int) -> void: GameSettings.time_of_day = i - 1)
	var weathers: Array = ["Track's own"]
	weathers.append_array(Weather.NAMES)
	_cycle(opts, "Weather", func() -> Array: return weathers,
		func() -> int: return GameSettings.weather + 1,
		func(i: int) -> void: GameSettings.weather = i - 1)
	_cycle(opts, "Hazards", func() -> Array: return ["Off", "On"],
		func() -> int: return 1 if GameSettings.hazards else 0,
		func(i: int) -> void: GameSettings.hazards = i == 1)
	_cycle(opts, "Direction", func() -> Array: return ["Normal", "Reverse"],
		func() -> int: return 1 if GameSettings.reverse else 0,
		func(i: int) -> void: GameSettings.reverse = i == 1)
	_select_track(GameSettings.track_id)


## Step 2: players, who is choosing, player 2's controls, the car list and the showroom.
func _build_quick_car_step(row: HBoxContainer) -> void:
	if GameSettings.players < 2:
		_choosing_p2 = false
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	row.add_child(left)
	_cycle(left, "Players", func() -> Array: return ["1", "2 (split screen)"],
		func() -> int: return GameSettings.players - 1,
		func(i: int) -> void:
			GameSettings.players = i + 1
			if i == 0:
				_choosing_p2 = false
			_show_step.call_deferred(1, false))
	if GameSettings.players == 2:
		_cycle(left, "Choosing for", func() -> Array: return ["Player 1", "Player 2"],
			func() -> int: return 1 if _choosing_p2 else 0,
			func(i: int) -> void:
				_choosing_p2 = i == 1
				_select_car(_current_pick()))
		_cycle(left, "Player 2 uses", func() -> Array: return GameSettings.P2_INPUT_NAMES,
			func() -> int: return GameSettings.p2_input,
			func(i: int) -> void:
				GameSettings.p2_input = i
				GameSettings.save_settings())
	var l := MenuWidgets.scroll_list(Vector2(430, 430 - 40 * left.get_child_count()))
	left.add_child(l[0])
	var col: VBoxContainer = l[1]
	_car_paths = _sorted_cars(_setup_cars())
	var last := ""
	for path: String in _car_paths:
		var spec: CarSpec = load(path)
		var group := "Wonky cars  ·  Arcade only" if spec.wonky else spec.maker
		if group != last:
			col.add_child(MenuWidgets.group_heading(group))
			last = group
		var b := MenuWidgets.row(spec.display_name, _car_tag(path), 410)
		b.pressed.connect(_select_car.bind(path))
		col.add_child(b)
		_car_buttons.append(b)
	var right := _showroom(false)
	row.add_child(right)
	var look := Button.new()
	look.text = "Paint & Decals"
	look.custom_minimum_size = Vector2(200, 38)
	look.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	look.pressed.connect(func() -> void:
		_garage_car = _current_pick()
		show_garage())
	right.add_child(look)
	_select_car(_current_pick())


## The car the player now choosing has picked (player 2 "" = same as player 1).
func _current_pick() -> String:
	if _choosing_p2:
		return GameSettings.car2_path if GameSettings.car2_path != "" else GameSettings.car_path
	return GameSettings.car_path


## Row tag on the car step: power, plus who drives it in split screen.
func _car_tag(path: String) -> String:
	var spec: CarSpec = load(path)
	var tag := "%d hp" % roundi(spec.peak_power_hp())
	if GameSettings.players == 2 and _is_quick() and GameSettings.quick_step == 1:
		var p2 := GameSettings.car2_path if GameSettings.car2_path != "" else GameSettings.car_path
		var who: Array[String] = []
		if path == GameSettings.car_path:
			who.append("P1")
		if path == p2:
			who.append("P2")
		if not who.is_empty():
			tag = "/".join(who) + "  " + tag
	return tag


## One setting as a single selector button "‹ value ›": A/Enter or right goes forward, left back.
func _cycle(parent: Control, title: String, labels: Callable, get_i: Callable, set_i: Callable, enabled: Callable = Callable()) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = title
	l.custom_minimum_size = Vector2(130, 0)
	l.add_theme_font_size_override("font_size", 16)
	row.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(290, 34)
	b.add_theme_font_size_override("font_size", 16)
	row.add_child(b)
	parent.add_child(row)
	var entry := {"button": b, "label": l, "labels": labels, "get": get_i, "enabled": enabled}
	_cycles.append(entry)
	var step := func(d: int) -> void:
		var n: int = (labels.call() as Array).size()
		if n <= 1 or b.disabled:
			return
		set_i.call(posmod(int(get_i.call()) + d, n))
		_refresh_cycles()
		_refresh_summary()
	b.pressed.connect(step.bind(1))
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_left"):
			step.call(-1)
			b.accept_event()
		elif ev.is_action_pressed("ui_right"):
			step.call(1)
			b.accept_event())
	_refresh_cycle(entry)
	return b


func _refresh_cycles() -> void:
	for e in _cycles:
		_refresh_cycle(e)


func _refresh_cycle(e: Dictionary) -> void:
	var b: Button = e["button"]
	if not is_instance_valid(b):
		return
	var labels: Array = (e["labels"] as Callable).call()
	var i := clampi(int((e["get"] as Callable).call()), 0, maxi(labels.size() - 1, 0))
	var on := true
	if (e["enabled"] as Callable).is_valid():
		on = (e["enabled"] as Callable).call()
	b.disabled = not on
	b.text = ("‹   %s   ›" % labels[i]) if labels.size() > 1 else str(labels[i])
	b.modulate.a = 1.0 if on else 0.45
	(e["label"] as Label).modulate.a = 1.0 if on else 0.45


# ---------------------------------------------------------------------------------------------
# Licence tests (D-068): C, B and A licences, three tests each, in both careers.

var _licence_id := ""
var _licence_buttons: Dictionary = {}
var _licence_detail: Label
var _licence_targets: VBoxContainer


func show_licences() -> void:
	_clear()
	GameSettings.menu_screen = "licences"
	_set_footer("Back")
	_licence_buttons = {}
	var career := _career()
	var box := _page()
	box.add_child(UiTheme.title("LICENCE TESTS", 40))
	var held: Array[String] = []
	for lic: String in Licences.ORDER:
		if Licences.has_licence(career, lic):
			held.append(Licences.LICENCE_NAMES[lic])
	box.add_child(UiTheme.heading("Licences held: %s" % (", ".join(held) if not held.is_empty() else "none yet"), 18, UiTheme.MONEY))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 36)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cols)
	var sl := MenuWidgets.scroll_list(Vector2(460, 420))
	cols.add_child(sl[0])
	var left: VBoxContainer = sl[1]
	left.add_theme_constant_override("separation", 6)
	for lic: String in Licences.ORDER:
		var bonus := Economy.format_money(Licences.LICENCE_BONUS[lic])
		left.add_child(MenuWidgets.group_heading("%s%s   ·   bonus %s" % [Licences.LICENCE_NAMES[lic], "  (held)" if Licences.has_licence(career, lic) else "", bonus]))
		var tests := Licences.tests_for(lic)
		for k in tests.size():
			var t: Dictionary = tests[k]
			var medal := career.medal(t["id"])
			var b := _toggle("%d. %s      %s" % [k + 1, t["title"], Missions.MEDAL_NAMES[medal] if medal > Missions.NONE else "—"])
			b.custom_minimum_size = Vector2(440, 40)
			if medal > Missions.NONE:
				b.add_theme_color_override("font_color", Missions.MEDAL_COLORS[medal])
			b.pressed.connect(_pick_licence.bind(t["id"]))
			left.add_child(b)
			_licence_buttons[t["id"]] = b
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(460, 0)
	cols.add_child(right)
	_licence_detail = Label.new()
	_licence_detail.custom_minimum_size = Vector2(460, 0)
	_licence_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_licence_detail)
	_licence_targets = VBoxContainer.new()
	_licence_targets.add_theme_constant_override("separation", 4)
	right.add_child(_licence_targets)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	box.add_child(buttons)
	var start := Button.new()
	start.text = "Start test"
	start.custom_minimum_size = Vector2(260, 52)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(func() -> void: start_licence(_licence_id))
	buttons.add_child(start)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 52)
	back.pressed.connect(_show_setup)
	buttons.add_child(back)
	_pick_licence(_licence_id if _licence_buttons.has(_licence_id) else Licences.LIST[0]["id"])
	start.grab_focus()


func _pick_licence(id: String) -> void:
	_licence_id = id
	for k in _licence_buttons:
		_licence_buttons[k].button_pressed = k == id
	var t := Licences.find(id)
	var career := _career()
	var spec: CarSpec = load(t["car"])
	var what := "Stop inside the box at the end" if int(t["kind"]) == Licences.Kind.BRAKE else "Reach the finish gate"
	var start_text := "rolling start at %d km/h" % roundi(float(t["speed"]) * 3.6) if float(t["speed"]) > 0.0 else "standing start"
	_licence_detail.text = "%s\n\n%s  ·  %s\nLeaving the road or hitting a wall fails the test.\nCar: %s (lent)\nTrack: %s" % [
		t["brief"], what, start_text, spec.display_name, GameSettings.TRACKS[t["track"]]["name"]]
	for c in _licence_targets.get_children():
		c.queue_free()
		_licence_targets.remove_child(c)
	var tg := Licences.targets(t, career.mode)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 28)
	_licence_targets.add_child(grid)
	for medal in [Missions.GOLD, Missions.SILVER, Missions.BRONZE]:
		var won: bool = career.medal(id) >= medal
		for text in ["WON" if won else "", Missions.MEDAL_NAMES[medal], LapTimer.format_time(tg[medal - 1]), "+" + Economy.format_money(Licences.REWARDS[medal])]:
			var l := Label.new()
			l.text = text
			l.custom_minimum_size = Vector2(44 if text == "WON" or text == "" else 0, 0)
			l.add_theme_color_override("font_color", Missions.MEDAL_COLORS[medal])
			l.add_theme_font_size_override("font_size", 20)
			grid.add_child(l)
	var best := Label.new()
	var b: float = career.mission_best.get(id, 0.0)
	best.text = "Your best: %s" % (LapTimer.format_time(b) if b > 0.0 else "—")
	best.add_theme_color_override("font_color", UiTheme.DIM)
	_licence_targets.add_child(best)


## Starts a licence test with its lent car; leaving it returns to the licence screen.
func start_licence(id: String) -> void:
	var t := Licences.find(id)
	if t.is_empty():
		return
	GameSettings.stash_event()
	GameSettings.licence_test = id
	GameSettings.track_id = t["track"]
	GameSettings.car_path = t["car"]
	GameSettings.mode = _career().mode as Vehicle.Mode
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.menu_screen = "licences"
	_drive()


## The look (paint, finish, decal) a car has in the current career or Quick Race (D-071).
func _look_for(path: String) -> Dictionary:
	var career := _career()
	if career:
		return career.car_mods(path) if career.owns(path) else {}
	return GameSettings.quick_looks.get(path, {})


# --- Garage (D-071): upgrades, paint, finishes and decals -------------------------------------

var _garage_car: String = ""
var _garage_tab: int = 0
var _garage_area: VBoxContainer
var _garage_money: Label
var _garage_status: Label
var _garage_parts_line: Label
var _garage_tab_buttons: Array[Button] = []
var _garage_names: Array = []


## The garage: in a career (or story) every owned car can be upgraded, painted and decorated for
## money; in Quick Race the car being chosen gets a free paint, finish and decal (no parts).
func show_garage() -> void:
	_clear()
	GameSettings.menu_screen = "garage"
	var career := _career()
	_set_footer("Back")
	_summary = null
	_tab_area = null
	_quick_area = null
	_car_buttons = []
	_car_paths = []
	var box := _page()
	box.custom_minimum_size = Vector2(1120, 0)
	box.add_child(UiTheme.title("GARAGE" if career else "PAINT & DECALS", 34))
	_garage_money = Label.new()
	_garage_money.add_theme_font_size_override("font_size", 18)
	_garage_money.add_theme_color_override("font_color", UiTheme.MONEY)
	_garage_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_garage_money)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	var cars: Array = career.cars.duplicate() if career else [_current_pick()]
	if not _garage_car in cars:
		_garage_car = career.active_car if career else cars[0]
	if cars.size() > 1:
		var l := MenuWidgets.scroll_list(Vector2(250, 440))
		row.add_child(l[0])
		var list: VBoxContainer = l[1]
		_car_buttons = []
		_car_paths = []
		for path: String in _sorted_cars(cars):
			var b := MenuWidgets.row((load(path) as CarSpec).display_name, "", 230)
			b.pressed.connect(_pick_garage_car.bind(path))
			list.add_child(b)
			_car_buttons.append(b)
			_car_paths.append(path)
	row.add_child(_showroom(false))
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(390, 440)
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	right.add_child(tabs)
	_garage_tab_buttons = []
	var names := ["PARTS", "JOKES", "PAINT", "DECALS", "EXTRAS"] if career else ["PAINT", "DECALS", "EXTRAS"]
	_garage_names = names
	for i in names.size():
		var tb := _toggle(names[i])
		tb.custom_minimum_size = Vector2(74 if career else 124, 36)
		tb.add_theme_font_size_override("font_size", 14)
		tb.pressed.connect(_show_garage_tab.bind(i))
		tabs.add_child(tb)
		_garage_tab_buttons.append(tb)
	_garage_area = VBoxContainer.new()
	_garage_area.add_theme_constant_override("separation", 6)
	right.add_child(_garage_area)
	_garage_parts_line = MenuWidgets.wrap_label("", 1080, 15, UiTheme.CYAN)
	_garage_parts_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_garage_parts_line)
	_garage_status = Label.new()
	_garage_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_garage_status.add_theme_color_override("font_color", UiTheme.YELLOW)
	box.add_child(_garage_status)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(140, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_back_from_garage)
	box.add_child(back)
	_garage_tab = mini(_garage_tab, names.size() - 1)
	_pick_garage_car(_garage_car)
	back.grab_focus()


func _back_from_garage() -> void:
	if GameSettings.career_mode == Story.MODE:
		show_story()
	else:
		_show_setup()


## The mods of the car in the garage (career save or Quick Race looks).
func _garage_mods() -> Dictionary:
	var career := _career()
	if career:
		return career.car_mods(_garage_car)
	return CarMods.normalized(GameSettings.quick_looks.get(_garage_car, {}))


func _pick_garage_car(path: String) -> void:
	_garage_car = path
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = _car_paths[i] == path
	_show_garage_tab(_garage_tab)


func _show_garage_tab(i: int) -> void:
	_garage_tab = i
	for k in _garage_tab_buttons.size():
		_garage_tab_buttons[k].button_pressed = k == i
	_refresh_garage()


## Rebuilds the open tab and the showroom after any change.
func _refresh_garage() -> void:
	if _garage_area == null or not is_instance_valid(_garage_area):
		return
	var career := _career()
	var mods := _garage_mods()
	var spec: CarSpec = load(_garage_car)
	var tuned := CarMods.apply(spec, mods)
	if _preview:
		_preview.show_car(_garage_car, mods)
	if _car_name:
		_car_name.text = spec.display_name
	if _car_stats:
		for c in _car_stats.get_children():
			c.queue_free()
		_car_stats.add_child(MenuWidgets.car_stats(tuned))
	if _car_info:
		_car_info.text = "PR %d%s" % [tuned.performance_rating(),
			"  (stock %d)" % spec.performance_rating() if tuned != spec else ""]
	_garage_money.text = ("Balance %s" % Economy.format_money(career.money)) if career else "Free in Quick Race  ·  upgrades are bought in the careers"
	var parts := CarMods.parts_text(mods)
	_garage_parts_line.text = ("Fitted: " + parts) if parts != "" else ("Stock parts" if career else "")
	for c in _garage_area.get_children():
		c.queue_free()
		_garage_area.remove_child(c)
	match _garage_names[_garage_tab]:
		"PARTS":
			_build_parts_tab(spec, mods)
		"JOKES":
			_build_jokes_tab(mods)
		"PAINT":
			_build_paint_tab(spec, mods)
		"DECALS":
			_build_decal_tab(mods)
		_:
			_build_extras_tab(mods)


func _build_parts_tab(spec: CarSpec, mods: Dictionary) -> void:
	var career := _career()
	for key: String in CarMods.PART_ORDER:
		var lv: int = mods[key]
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_garage_area.add_child(line)
		var l := Label.new()
		l.text = "%s\n%s" % [CarMods.PARTS[key]["name"], CarMods.level_name(key, lv)]
		l.custom_minimum_size = Vector2(170, 0)
		l.add_theme_font_size_override("font_size", 15)
		line.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(210, 44)
		if lv >= CarMods.max_level(key):
			b.text = "Fully upgraded"
			b.disabled = true
		else:
			var cost := CarMods.part_cost(spec, key, lv + 1)
			b.text = "%s  ·  %s" % [CarMods.level_name(key, lv + 1), Economy.format_money(cost)]
			b.disabled = cost > career.money
			b.pressed.connect(_buy_part.bind(key))
		line.add_child(b)
	_garage_area.add_child(MenuWidgets.wrap_label(
		"Engine: more power. Weight reduction: lighter. Tyres: more grip. Suspension: stiffer, lower, less roll. Brakes: shorter stops. Parts stay on the car; rivals are matched to its stock rating.",
		380, 13, UiTheme.DIM))


func _buy_part(key: String) -> void:
	var career := _career()
	if career and career.buy_part(_garage_car, key):
		SaveGame.save_game()
		_garage_status.text = "%s fitted: %s." % [CarMods.PARTS[key]["name"], CarMods.level_name(key, career.car_mods(_garage_car)[key])]
	_refresh_garage()


## Sets a look setting: paid in a career, free in Quick Race.
func _set_look(key: String, value: Variant, cost: int) -> void:
	var career := _career()
	if career:
		if career.car_mods(_garage_car)[key] == value:
			return
		if not career.set_look(_garage_car, key, value, cost):
			_garage_status.text = "You need %s for that." % Economy.format_money(cost)
			return
		SaveGame.save_game()
		_garage_status.text = "Done%s." % ("" if cost == 0 else " (%s)" % Economy.format_money(cost))
	else:
		var m := CarMods.normalized(GameSettings.quick_looks.get(_garage_car, {}))
		m[key] = value
		GameSettings.quick_looks[_garage_car] = m
	_refresh_garage()


func _swatch(c: Color, selected: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(40, 32)
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_border_width_all(4 if selected else 1)
	sb.border_color = UiTheme.YELLOW if selected else Color(0, 0, 0, 0.7)
	var fb: StyleBoxFlat = sb.duplicate()
	fb.set_border_width_all(4)
	fb.border_color = UiTheme.CYAN
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_stylebox_override("focus", fb)
	b.pressed.connect(cb)
	return b


func _build_paint_tab(spec: CarSpec, mods: Dictionary) -> void:
	var career := _career()
	var paint_cost := CarMods.PAINT_COST if career else 0
	_garage_area.add_child(UiTheme.heading("Body colour" + ("  ·  %s" % Economy.format_money(paint_cost) if career else ""), 17))
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_garage_area.add_child(grid)
	for c: Color in CarMods.PALETTE:
		var hex := c.to_html(false)
		grid.add_child(_swatch(c, mods["paint"] == hex, _set_look.bind("paint", hex, paint_cost)))
	var factory := Button.new()
	factory.text = "Factory colour"
	factory.toggle_mode = true
	factory.button_pressed = mods["paint"] == ""
	factory.custom_minimum_size = Vector2(180, 36)
	factory.pressed.connect(_set_look.bind("paint", "", paint_cost))
	_garage_area.add_child(factory)
	_garage_area.add_child(UiTheme.heading("Finish", 17))
	var fin := GridContainer.new()
	fin.columns = 3
	fin.add_theme_constant_override("h_separation", 6)
	fin.add_theme_constant_override("v_separation", 6)
	_garage_area.add_child(fin)
	for i in CarMods.FINISHES.size():
		if not CarMods.finish_available(i):
			continue
		var cost: int = CarMods.FINISH_COST[i] if career and i < CarMods.SHOP_FINISHES else 0
		var b := _toggle(CarMods.FINISHES[i] + ("\n%s" % Economy.format_money(cost) if cost > 0 else ""))
		_tint_loot(b, Loot.item_for_value("finish", i))
		b.button_pressed = mods["finish"] == i
		b.custom_minimum_size = Vector2(124, 44)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_set_look.bind("finish", i, cost))
		fin.add_child(b)
	_garage_area.add_child(MenuWidgets.wrap_label(
		"Metallic sparkles, pearl changes colour with the light, matte has no shine, chrome is a mirror.", 380, 13, UiTheme.DIM))


func _build_decal_tab(mods: Dictionary) -> void:
	var career := _career()
	var cost := CarMods.DECAL_COST if career else 0
	_garage_area.add_child(UiTheme.heading("Design" + ("  ·  %s" % Economy.format_money(cost) if career else ""), 17))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	_garage_area.add_child(grid)
	for i in CarMods.DECALS.size():
		if not CarMods.decal_available(i):
			continue
		var b := _toggle(CarMods.DECALS[i])
		_tint_loot(b, Loot.item_for_value("decal", i))
		b.button_pressed = mods["decal"] == i
		b.custom_minimum_size = Vector2(124, 30)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_set_look.bind("decal", i, cost if i < CarMods.SHOP_DECALS else 0))
		grid.add_child(b)
	_garage_area.add_child(UiTheme.heading("Decal colour", 17))
	var colours := GridContainer.new()
	colours.columns = 8
	colours.add_theme_constant_override("h_separation", 6)
	_garage_area.add_child(colours)
	for c: Color in CarMods.DECAL_COLORS:
		var hex := c.to_html(false)
		colours.add_child(_swatch(c, mods["decal_color"] == hex, _set_look.bind("decal_color", hex, 0)))
	var num := HBoxContainer.new()
	num.add_theme_constant_override("separation", 8)
	_garage_area.add_child(num)
	var nl := Label.new()
	nl.text = "Racing number  %d" % int(mods["number"])
	nl.custom_minimum_size = Vector2(190, 0)
	num.add_child(nl)
	for d: int in [-1, 1]:
		var b := Button.new()
		b.text = "−" if d < 0 else "+"
		b.custom_minimum_size = Vector2(52, 34)
		b.pressed.connect(func() -> void: _set_look("number", posmod(int(mods["number"]) + d, 100), 0))
		num.add_child(b)


## Crate items show their rarity colour.
func _tint_loot(b: Button, it: Dictionary) -> void:
	if it.is_empty():
		return
	var col: Color = Loot.RARITY_COLORS[it["rarity"]]
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col.lightened(0.3))


## Joke parts (D-072): worse car, more prize money in career and story races.
func _build_jokes_tab(mods: Dictionary) -> void:
	var career := _career()
	var mult := CarMods.prize_multiplier(mods)
	_garage_area.add_child(UiTheme.heading("Prize money  x%.2f" % mult, 17, UiTheme.MONEY))
	for id: String in CarMods.JOKE_ORDER:
		var j: Dictionary = CarMods.JOKES[id]
		var on := CarMods.has_joke(mods, id)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_garage_area.add_child(line)
		var l := Label.new()
		l.text = "%s  (+%d%%)\n%s" % [j["name"], int(round(float(j["bonus"]) * 100.0)), j["desc"]]
		l.custom_minimum_size = Vector2(230, 0)
		l.add_theme_font_size_override("font_size", 13)
		line.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(140, 40)
		b.text = "Remove" if on else "Fit  ·  %s" % Economy.format_money(j["price"])
		b.disabled = not on and int(j["price"]) > career.money
		b.pressed.connect(_toggle_joke.bind(id))
		line.add_child(b)
	_garage_area.add_child(MenuWidgets.wrap_label("Each joke part makes the car worse and adds to the prize of career and story races. Removing one is free.", 380, 13, UiTheme.DIM))


func _toggle_joke(id: String) -> void:
	var career := _career()
	if career and career.toggle_joke(_garage_car, id):
		SaveGame.save_game()
		var on := CarMods.has_joke(career.car_mods(_garage_car), id)
		_garage_status.text = "%s %s." % [CarMods.JOKES[id]["name"], "fitted. Good luck" if on else "removed"]
	_refresh_garage()


## Crate extras (D-072): roof topper, exhaust trail, underglow and wheel colour, from the inventory.
func _build_extras_tab(mods: Dictionary) -> void:
	var any := false
	for kind: String in CarMods.EXTRAS:
		var owned := Loot.items_of(kind).filter(func(it: Dictionary) -> bool: return Inventory.owns(it["id"]))
		if owned.is_empty():
			continue
		any = true
		_garage_area.add_child(UiTheme.heading(Loot.KIND_NAMES[kind], 16))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		_garage_area.add_child(grid)
		var none := _toggle("None")
		none.button_pressed = mods[kind] == ""
		none.custom_minimum_size = Vector2(124, 28)
		none.add_theme_font_size_override("font_size", 13)
		none.pressed.connect(_set_look.bind(kind, "", 0))
		grid.add_child(none)
		for it: Dictionary in owned:
			var b := _toggle(it["name"])
			_tint_loot(b, it)
			b.button_pressed = mods[kind] == it["id"]
			b.custom_minimum_size = Vector2(124, 28)
			b.add_theme_font_size_override("font_size", 13)
			b.pressed.connect(_set_look.bind(kind, it["id"], 0))
			grid.add_child(b)
	if not any:
		_garage_area.add_child(MenuWidgets.wrap_label("No extras yet. Win crates in story mode or on the podium in Quick Race, then open them from the title screen (Crates).", 380, 15, UiTheme.DIM))


# --- Crates (D-072) ----------------------------------------------------------------------------

var _crate_status: Label
var _crate_overlay: Control
var _reveal_tween: Tween


## Crate screen: the crates waiting to be opened and the collection so far.
func show_crates() -> void:
	_clear()
	GameSettings.menu_screen = "crates"
	_set_footer("Back")
	_summary = null
	_tab_area = null
	_quick_area = null
	_crate_overlay = null
	var box := _page()
	box.custom_minimum_size = Vector2(1080, 0)
	box.add_child(UiTheme.title("CRATES", 34))
	box.add_child(UiTheme.heading("Collection %d / %d   ·   %s opened" % [Inventory.items.size(), Loot.ITEMS.size(), Economy.count(Inventory.opened, "crate")], 17, UiTheme.DIM))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	box.add_child(row)
	var crates_col := VBoxContainer.new()
	crates_col.add_theme_constant_override("separation", 14)
	row.add_child(crates_col)
	var first_open: Button = null
	for kind: String in Loot.CRATE_ORDER:
		var c: Dictionary = Loot.CRATES[kind]
		var card := HBoxContainer.new()
		card.add_theme_constant_override("separation", 12)
		crates_col.add_child(card)
		card.add_child(_crate_box(c["color"], 120, "x%d" % Inventory.crate_count(kind)))
		var info := VBoxContainer.new()
		card.add_child(info)
		info.add_child(UiTheme.heading(c["name"], 20, c["color"]))
		var odds: Array = c["odds"]
		info.add_child(MenuWidgets.wrap_label("%s\nRare or better: %d%%" % [
			"From story events" if kind == "story" else "From Quick Race podiums (and sometimes further back)",
			int(odds[2]) + int(odds[3]) + int(odds[4])], 270, 13, UiTheme.DIM))
		var open := Button.new()
		open.text = "Open"
		open.custom_minimum_size = Vector2(160, 42)
		open.disabled = Inventory.crate_count(kind) <= 0
		open.pressed.connect(func() -> void: _open_crate(kind))
		info.add_child(open)
		if first_open == null and not open.disabled:
			first_open = open
	var l := MenuWidgets.scroll_list(Vector2(470, 400))
	row.add_child(l[0])
	var list: VBoxContainer = l[1]
	for kind: String in ["decal", "finish", "topper", "trail", "underglow", "wheels"]:
		list.add_child(MenuWidgets.group_heading(Loot.KIND_NAMES[kind]))
		for it: Dictionary in Loot.items_of(kind):
			var owned := Inventory.owns(it["id"])
			var lab := Label.new()
			lab.text = "%s   ·   %s" % [it["name"] if owned else "???", Loot.RARITY_NAMES[it["rarity"]]]
			lab.add_theme_font_size_override("font_size", 15)
			lab.add_theme_color_override("font_color", Loot.RARITY_COLORS[it["rarity"]] if owned else UiTheme.DIM.darkened(0.3))
			list.add_child(lab)
	_crate_status = Label.new()
	_crate_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crate_status.add_theme_color_override("font_color", UiTheme.YELLOW)
	box.add_child(_crate_status)
	box.add_child(MenuWidgets.wrap_label("Crate items are cosmetic and shared by every career, the story and Quick Race. Wear them in the Garage (Quick Race: Paint & Decals).", 900, 14, UiTheme.DIM))
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(140, 46)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_show_title)
	box.add_child(back)
	(first_open if first_open else back).grab_focus()


## A crate drawn as a box with a lid band and a label.
func _crate_box(col: Color, size: float, text: String) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(size, size * 0.8)
	p.pivot_offset = p.custom_minimum_size * 0.5
	var sb := StyleBoxFlat.new()
	sb.bg_color = col.darkened(0.35)
	sb.border_color = col
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(6)
	p.add_theme_stylebox_override("panel", sb)
	var band := ColorRect.new()
	band.color = col
	band.position = Vector2(0, size * 0.22)
	band.size = Vector2(size, size * 0.1)
	p.add_child(band)
	var lock := ColorRect.new()
	lock.color = Color(0.95, 0.85, 0.3)
	lock.size = Vector2(size * 0.16, size * 0.18)
	lock.position = Vector2(size * 0.42, size * 0.18)
	p.add_child(lock)
	var lab := Label.new()
	lab.text = text
	lab.add_theme_font_size_override("font_size", int(size * 0.2))
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.position = Vector2(0, size * 0.42)
	lab.size = Vector2(size, size * 0.3)
	p.add_child(lab)
	return p


## Opens a crate: rolls the item now (and saves), then plays the reveal. Returns the item.
func _open_crate(kind: String) -> Dictionary:
	var it := Inventory.open_crate(kind)
	if it.is_empty():
		if _crate_status:
			_crate_status.text = "You already own everything! Keep the crate for later updates." if Inventory.crate_count(kind) > 0 else "No crate to open."
		return it
	_show_reveal(kind, it)
	return it


func _show_reveal(kind: String, it: Dictionary) -> void:
	_crate_overlay = Control.new()
	_crate_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crate_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_crate_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.88)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crate_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crate_overlay.add_child(center)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	center.add_child(col)
	var crate_col: Color = Loot.CRATES[kind]["color"]
	var crate := _crate_box(crate_col, 220, "")
	crate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(crate)
	var msg := UiTheme.heading("Opening %s..." % Loot.CRATES[kind]["name"], 22)
	col.add_child(msg)
	var tw := create_tween()
	_reveal_tween = tw
	for i in 10:
		var a := 0.12 * (1.0 + i * 0.15) * (1.0 if i % 2 == 0 else -1.0)
		tw.tween_property(crate, "rotation", a, 0.07)
	tw.tween_property(crate, "scale", Vector2(1.25, 1.25), 0.12)
	tw.tween_callback(_reveal_item.bind(col, crate, msg, it))


func _reveal_item(col: Variant, crate: Variant, msg: Variant, it: Dictionary) -> void:
	if not is_instance_valid(col):
		return
	crate.queue_free()
	msg.queue_free()
	var rc: Color = Loot.RARITY_COLORS[it["rarity"]]
	var flash := ColorRect.new()
	flash.color = Color(rc.r, rc.g, rc.b, 0.5)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crate_overlay.add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.6)
	col.add_child(UiTheme.heading(Loot.RARITY_NAMES[it["rarity"]].to_upper(), 22, rc))
	col.add_child(UiTheme.title(it["name"], 40))
	col.add_child(UiTheme.heading(Loot.KIND_NAMES[it["kind"]], 18, UiTheme.DIM))
	var preview := CarPreview.new()
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(preview)
	var car := GameSettings.car_path if ResourceLoader.exists(GameSettings.car_path) else Economy.STARTER_CARS[0]
	var look := _look_for(car).duplicate()
	match it["kind"]:
		"decal":
			look["decal"] = it["value"]
		"finish":
			look["finish"] = it["value"]
		_:
			look[it["kind"]] = it["id"]
	preview.show_car(car, look)
	var ok := Button.new()
	ok.text = "Nice!"
	ok.custom_minimum_size = Vector2(180, 46)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(_close_reveal)
	col.add_child(ok)
	ok.grab_focus()


func _close_reveal() -> void:
	if _reveal_tween and _reveal_tween.is_valid():
		_reveal_tween.kill()
	if _crate_overlay and is_instance_valid(_crate_overlay):
		_crate_overlay.queue_free()
	_crate_overlay = null
	show_crates()
