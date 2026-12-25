class_name PauseMenu
extends CanvasLayer
## Pause menu (Esc / Start): freezes the game and offers Resume, Restart, the video and driving
## options, and a way back to the main menu.

var _panel: Control
var _first: Button


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_panel = shade
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -170
	box.offset_right = 170
	box.offset_top = -190
	box.offset_bottom = 190
	box.add_theme_constant_override("separation", 12)
	shade.add_child(box)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.95, 0.8, 0.2))
	box.add_child(title)
	_first = _button(box, "Resume", resume)
	_button(box, "Restart", func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
	var guide := _button(box, _guide_text(), Callable())
	guide.pressed.connect(func() -> void:
		GameSettings.driving_line = not GameSettings.driving_line
		GameSettings.save_settings()
		guide.text = _guide_text())
	var crt := _button(box, _crt_text(), Callable())
	crt.pressed.connect(func() -> void:
		var filter := get_node_or_null("/root/CrtFilter")
		if filter:
			filter.set_enabled(not GameSettings.crt_enabled)
		else:
			GameSettings.crt_enabled = not GameSettings.crt_enabled
		crt.text = _crt_text())
	_button(box, "Quit to menu", func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	visible = false


func _button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 46)
	b.add_theme_font_size_override("font_size", 20)
	if action.is_valid():
		b.pressed.connect(action)
	box.add_child(b)
	return b


func _guide_text() -> String:
	return "Driving line (Realistic): " + ("On" if GameSettings.driving_line else "Off")


func _crt_text() -> String:
	return "CRT filter: " + ("On" if GameSettings.crt_enabled else "Off")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		if visible:
			resume()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	_first.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false


func is_open() -> bool:
	return visible
