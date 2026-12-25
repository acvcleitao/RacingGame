extends Control
## Minimal prototype front-end: choose track and driving mode, then drive.

var _track_buttons: Dictionary = {}
var _mode_buttons: Dictionary = {}
var _info: Label
var _event_buttons: Array[Button] = []
var _race_options: VBoxContainer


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
	var sub := Label.new()
	sub.text = "prototype build — working title"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	box.add_child(_heading("TRACK"))
	var tracks := HBoxContainer.new()
	tracks.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(tracks)
	for id in GameSettings.TRACKS:
		var b := _toggle(GameSettings.TRACKS[id]["name"])
		b.pressed.connect(_select_track.bind(id))
		tracks.add_child(b)
		_track_buttons[id] = b

	box.add_child(_heading("DRIVING MODE"))
	var modes := HBoxContainer.new()
	modes.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(modes)
	for m in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var b := _toggle("Realistic" if m == Vehicle.Mode.REALISTIC else "Arcade")
		b.pressed.connect(_select_mode.bind(m))
		modes.add_child(b)
		_mode_buttons[m] = b

	box.add_child(_heading("EVENT"))
	box.add_child(_choice_row("", ["Time Trial", "Race"], GameSettings.race_type, func(i: int) -> void:
		GameSettings.race_type = i as GameSettings.RaceType
		_refresh_race_options(), _event_buttons))
	_race_options = VBoxContainer.new()
	_race_options.add_theme_constant_override("separation", 6)
	box.add_child(_race_options)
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

	_info = Label.new()
	_info.custom_minimum_size = Vector2(620, 52)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_info)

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
	var crt := Button.new()
	crt.toggle_mode = true
	crt.button_pressed = GameSettings.crt_enabled
	crt.custom_minimum_size = Vector2(160, 0)
	crt.text = _crt_label(crt.button_pressed)
	crt.toggled.connect(func(on: bool) -> void:
		CrtFilter.set_enabled(on)
		crt.text = _crt_label(on))
	bottom.add_child(crt)
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(100, 0)
	quit.pressed.connect(func() -> void: get_tree().quit())
	bottom.add_child(quit)

	_select_track(GameSettings.track_id)
	_select_mode(GameSettings.mode)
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


func _crt_label(on: bool) -> String:
	return "CRT filter: On" if on else "CRT filter: Off"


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
