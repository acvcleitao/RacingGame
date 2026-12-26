extends Control
## Front-end: a title screen (Quick Race, Realistic Career, Arcade Career, Settings, Quit), the new
## career starter-car choice, the event setup screen (track, mode, event, car or garage) and the
## career car shop (browse by maker, buy, free test drive).

var _track_buttons: Dictionary = {}
var _mode_buttons: Dictionary = {}
var _info: Label
var _event_buttons: Array[Button] = []
var _race_options: VBoxContainer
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


func _ready() -> void:
	InputSetup.setup()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.13, 0.25)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_center)
	if GameSettings.test_drive:
		GameSettings.test_drive = false
		GameSettings.race_type = GameSettings._race_type_before_test as GameSettings.RaceType
		if _career():
			GameSettings.car_path = _career().active_car
	if GameSettings.menu_screen == "shop" and _career() and _career().started:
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


func _page() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_center.add_child(box)
	return box


func _show_title() -> void:
	_clear()
	GameSettings.menu_screen = "title"
	var box := _page()
	box.add_theme_constant_override("separation", 14)
	var title := Label.new()
	title.text = "RACING GAME"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var first := _title_button(box, "Quick Race", "Any car, any track. Just drive.", func() -> void:
		GameSettings.career_mode = -1
		_show_setup())
	for m in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var c := SaveGame.career(m)
		var label := "Realistic Career" if m == Vehicle.Mode.REALISTIC else "Arcade Career"
		var sub := "%s   ·   %s   ·   %s" % [Economy.format_money(c.money), Economy.count(c.cars.size(), "car"), Economy.count(c.wins, "win")] if c.started else "New career: pick a free starter car"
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
	b.custom_minimum_size = Vector2(440, 64 if sub != "" else 44)
	b.add_theme_font_size_override("font_size", 20)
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
	var box := _page()
	box.add_child(_heading("NEW %s CAREER" % ("REALISTIC" if mode == Vehicle.Mode.REALISTIC else "ARCADE")))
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
	var title := Label.new()
	title.text = "QUICK RACE" if career == null else ("REALISTIC CAREER" if career.mode == Vehicle.Mode.REALISTIC else "ARCADE CAREER")
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if career:
		var stats := Label.new()
		stats.text = "%s   ·   %s   ·   %s   ·   %s" % [Economy.format_money(career.money), Economy.count(career.races, "race"), Economy.count(career.wins, "win"), Economy.count(career.podiums, "podium")]
		stats.add_theme_font_size_override("font_size", 20)
		stats.add_theme_color_override("font_color", Color(0.55, 0.95, 0.55))
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(stats)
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
	var tracks := HBoxContainer.new()
	tracks.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(tracks)
	for id in GameSettings.TRACKS:
		if career and id == GameSettings.TEST_AREA:
			continue
		var b := _toggle(GameSettings.TRACKS[id]["name"])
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
	_race_options = VBoxContainer.new()
	_race_options.add_theme_constant_override("separation", 6)
	left.add_child(_race_options)
	var opp_labels: Array = []
	for c in GameSettings.OPPONENT_CHOICES:
		opp_labels.append(str(c))
	_race_options.add_child(_choice_row("Opponents", opp_labels, GameSettings.OPPONENT_CHOICES.find(GameSettings.opponents),
		func(i: int) -> void: GameSettings.opponents = GameSettings.OPPONENT_CHOICES[i]))
	var lap_labels: Array = []
	for c in GameSettings.LAP_CHOICES:
		lap_labels.append(str(c))
	_race_options.add_child(_choice_row("Laps", lap_labels, GameSettings.LAP_CHOICES.find(GameSettings.laps),
		func(i: int) -> void: GameSettings.laps = GameSettings.LAP_CHOICES[i]))
	_race_options.add_child(_choice_row("Difficulty", GameSettings.DIFFICULTY_NAMES, GameSettings.difficulty,
		func(i: int) -> void: GameSettings.difficulty = i))

	right.add_child(_heading("CAR" if career == null else "GARAGE"))
	_car_paths = GameSettings.CARS.duplicate() if career == null else career.cars.duplicate()
	for path in _car_paths:
		var spec: CarSpec = load(path)
		var b := _toggle(spec.display_name)
		b.custom_minimum_size = Vector2(320, 40)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_select_car.bind(path))
		right.add_child(b)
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
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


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


func _refresh_race_options() -> void:
	var has_laps: bool = GameSettings.TRACKS[GameSettings.track_id]["path"] != ""
	if not has_laps and GameSettings.race_type == GameSettings.RaceType.RACE:
		GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	for i in _event_buttons.size():
		_event_buttons[i].button_pressed = i == GameSettings.race_type
		_event_buttons[i].disabled = i == GameSettings.RaceType.RACE and not has_laps
	_race_options.visible = GameSettings.race_type == GameSettings.RaceType.RACE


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
	for k in _mode_buttons:
		_mode_buttons[k].button_pressed = k == m


func _drive() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		if GameSettings.menu_screen == "title":
			get_tree().quit()
		elif GameSettings.menu_screen == "shop":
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


## Career car shop (M8): makers along the top, their cars on the left, the showroom on the right.
## Any car can be test driven for free; buying needs a second press to confirm.
func show_shop() -> void:
	_clear()
	GameSettings.menu_screen = "shop"
	_maker_buttons = {}
	var career := _career()
	var box := _page()
	var title := Label.new()
	title.text = "CAR SHOP"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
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
	back.pressed.connect(_show_setup)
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
	GameSettings._race_type_before_test = GameSettings.race_type
	GameSettings.test_drive = true
	GameSettings.car_path = path
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.menu_screen = "shop"
	_drive()


## Settings overlay: volumes, driving line and CRT filter (the same panel as in the pause menu).
func _open_settings() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.85)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -200
	box.offset_right = 200
	box.offset_top = -170
	box.offset_bottom = 170
	box.add_theme_constant_override("separation", 14)
	shade.add_child(box)
	box.add_child(_heading("SETTINGS"))
	box.add_child(SettingsPanel.new())
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(380, 46)
	close.add_theme_font_size_override("font_size", 20)
	close.pressed.connect(shade.queue_free)
	box.add_child(close)
	close.grab_focus()
