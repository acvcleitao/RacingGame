extends Control
## Minimal prototype front-end: choose track and driving mode, then drive.

var _track_buttons: Dictionary = {}
var _mode_buttons: Dictionary = {}
var _info: Label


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
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "RACING GAME"
	title.add_theme_font_size_override("font_size", 56)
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

	_info = Label.new()
	_info.custom_minimum_size = Vector2(620, 70)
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
	var quit := Button.new()
	quit.text = "Quit"
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(func() -> void: get_tree().quit())
	box.add_child(quit)

	_select_track(GameSettings.track_id)
	_select_mode(GameSettings.mode)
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


func _select_track(id: String) -> void:
	GameSettings.track_id = id
	for k in _track_buttons:
		_track_buttons[k].button_pressed = k == id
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
