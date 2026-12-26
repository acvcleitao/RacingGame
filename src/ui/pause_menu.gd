class_name PauseMenu
extends CanvasLayer
## Pause menu (Esc / Start): freezes the game and offers Resume, Restart, the game options
## (volumes, driving line, CRT filter) and a way back to the main menu.

var _panel: Control
var _first: Button
var _settings: SettingsPanel
## The race, if any: on the results screen the gamepad Start button means "race again", not pause.
var race: RaceManager


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.08, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.theme = UiTheme.get_theme()
	add_child(shade)
	_panel = shade
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -200
	box.offset_right = 200
	box.offset_top = -250
	box.offset_bottom = 250
	box.add_theme_constant_override("separation", 12)
	shade.add_child(box)
	box.add_child(UiTheme.title("PAUSED", 40))
	_first = _button(box, "Resume", resume)
	var restart := _button(box, "Restart", func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
	var opts := SettingsPanel.new()
	_settings = opts
	opts.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(opts)
	var quit := _button(box, "Back to shop" if GameSettings.test_drive else ("Back to missions" if GameSettings.mission_id != "" else ("Back to story" if GameSettings.story_event != "" else "Quit to menu")), func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	opts.controls_toggled.connect(func(controls_open: bool) -> void:
		for b in [_first, restart, quit]:
			b.visible = not controls_open)
	visible = false


func _button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 46)
	b.add_theme_font_size_override("font_size", 20)
	if action.is_valid():
		b.pressed.connect(action)
	box.add_child(b)
	return b




func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		if event is InputEventJoypadButton and race and race.state == RaceManager.State.FINISHED and not visible:
			return
		if visible:
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_settings.show_options()
	visible = true
	get_tree().paused = true
	_first.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false


func is_open() -> bool:
	return visible
