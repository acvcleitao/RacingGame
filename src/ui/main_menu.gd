extends Control
## Prototype front-end: choose track, driving mode, car and event, then drive.

var _track_buttons: Dictionary = {}
var _mode_buttons: Dictionary = {}
var _info: Label
var _event_buttons: Array[Button] = []
var _race_options: VBoxContainer
var _car_buttons: Array[Button] = []
var _car_info: Label
var _preview: CarPreview


func _ready() -> void:
	InputSetup.setup()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.11, 0.13, 0.25)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)

	var title := Label.new()
	title.text = "RACING GAME"
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.15))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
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
		var b := _toggle(GameSettings.TRACKS[id]["name"])
		b.pressed.connect(_select_track.bind(id))
		tracks.add_child(b)
		_track_buttons[id] = b
	_info = Label.new()
	_info.custom_minimum_size = Vector2(620, 52)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_info)

	left.add_child(_heading("DRIVING MODE"))
	var modes := HBoxContainer.new()
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(modes)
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

	right.add_child(_heading("CAR"))
	for path in GameSettings.CARS:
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
		if def.intended_mode != TrackDefinition.IntendedMode.ANY:
			_select_mode(Vehicle.Mode.REALISTIC if def.intended_mode == TrackDefinition.IntendedMode.REALISTIC else Vehicle.Mode.ARCADE)


func _select_mode(m: Vehicle.Mode) -> void:
	GameSettings.mode = m
	for k in _mode_buttons:
		_mode_buttons[k].button_pressed = k == m


func _drive() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		get_tree().quit()


func _select_car(path: String) -> void:
	GameSettings.car_path = path
	for i in _car_buttons.size():
		_car_buttons[i].button_pressed = GameSettings.CARS[i] == path
	var spec: CarSpec = load(path)
	_car_info.text = "%s\n%s" % [spec.summary(), spec.description]
	_preview.show_car(path)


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
