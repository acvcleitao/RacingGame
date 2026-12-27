class_name SettingsPanel
extends VBoxContainer
## Game options, shared by the main menu and the pause menu: volume sliders (master, effects,
## music), the driving-line, damage, ABS, traction-control and CRT-filter switches, and a Controls page to change the main key of
## each driving action. Every change applies at once and is saved.

signal controls_toggled(controls_open: bool)

var _options: Array[Control] = []
var _controls: VBoxContainer
var _key_buttons := {}
var _waiting := ""
var _note: Label


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_slider("Master volume", GameSettings.master_volume, func(v: float) -> void: GameSettings.master_volume = v)
	_slider("Effects volume", GameSettings.sfx_volume, func(v: float) -> void: GameSettings.sfx_volume = v)
	_slider("Music volume", GameSettings.music_volume, func(v: float) -> void: GameSettings.music_volume = v)
	var guide := _switch()
	guide.text = _guide_text()
	guide.pressed.connect(func() -> void:
		GameSettings.driving_line = not GameSettings.driving_line
		GameSettings.save_settings()
		guide.text = _guide_text())
	var dmg := _switch()
	dmg.text = _damage_text()
	dmg.pressed.connect(func() -> void:
		GameSettings.damage = not GameSettings.damage
		CarDamage.enabled = GameSettings.damage
		GameSettings.save_settings()
		dmg.text = _damage_text())
	var abs_b := _switch()
	abs_b.text = _assist_text("ABS", GameSettings.abs_assist)
	abs_b.pressed.connect(func() -> void:
		GameSettings.abs_assist = _next_assist(GameSettings.abs_assist)
		GameSettings.save_settings()
		abs_b.text = _assist_text("ABS", GameSettings.abs_assist))
	var tcs_b := _switch()
	tcs_b.text = _assist_text("Traction control", GameSettings.tcs_assist)
	tcs_b.pressed.connect(func() -> void:
		GameSettings.tcs_assist = _next_assist(GameSettings.tcs_assist)
		GameSettings.save_settings()
		tcs_b.text = _assist_text("Traction control", GameSettings.tcs_assist))
	var crt := _switch()
	crt.text = _crt_text()
	crt.pressed.connect(func() -> void:
		var filter := get_node_or_null("/root/CrtFilter")
		if filter:
			filter.set_enabled(not GameSettings.crt_enabled)
		else:
			GameSettings.crt_enabled = not GameSettings.crt_enabled
		crt.text = _crt_text())
	var ps1 := _switch()
	ps1.text = _ps1_text()
	ps1.pressed.connect(func() -> void:
		var filter := get_node_or_null("/root/CrtFilter")
		if filter:
			filter.cycle_ps1()
		else:
			GameSettings.ps1_look = not GameSettings.ps1_look
		ps1.text = _ps1_text())
	var controls := _switch()
	controls.text = "Controls..."
	controls.pressed.connect(show_controls)
	for c in get_children():
		_options.append(c)
	_build_controls()


func _build_controls() -> void:
	_controls = VBoxContainer.new()
	_controls.add_theme_constant_override("separation", 4)
	_controls.visible = false
	add_child(_controls)
	for pair in InputSetup.REBINDABLE:
		var action_name: String = pair[0]
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = pair[1]
		label.custom_minimum_size = Vector2(210, 0)
		label.add_theme_font_size_override("font_size", 17)
		row.add_child(label)
		var key := Button.new()
		key.custom_minimum_size = Vector2(170, 32)
		key.add_theme_font_size_override("font_size", 17)
		key.pressed.connect(func() -> void: _listen(action_name))
		row.add_child(key)
		_key_buttons[action_name] = key
		_controls.add_child(row)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 15)
	_note.modulate = Color(0.8, 0.8, 0.8)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(380, 0)
	_controls.add_child(_note)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	var reset := Button.new()
	reset.text = "Reset to defaults"
	reset.custom_minimum_size = Vector2(185, 38)
	reset.pressed.connect(func() -> void:
		_waiting = ""
		InputSetup.reset_bindings()
		_refresh_keys())
	bottom.add_child(reset)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(185, 38)
	back.pressed.connect(show_options)
	bottom.add_child(back)
	_controls.add_child(bottom)
	_refresh_keys()


func show_controls() -> void:
	for c in _options:
		c.visible = false
	_controls.visible = true
	controls_toggled.emit(true)
	_refresh_keys()


func show_options() -> void:
	_waiting = ""
	_controls.visible = false
	for c in _options:
		c.visible = true
	controls_toggled.emit(false)


func is_listening() -> bool:
	return _waiting != ""


func _listen(action_name: String) -> void:
	_waiting = action_name
	_refresh_keys()
	_key_buttons[action_name].text = "Press a key..."
	_note.text = "Press the new key, or Esc to cancel."


## Handles the key press while waiting for a new binding (before the pause menu sees Esc).
func capture_key(code: int) -> void:
	var action_name := _waiting
	_waiting = ""
	if code == KEY_ESCAPE:
		_refresh_keys()
		return
	if InputSetup.rebind(action_name, code):
		_refresh_keys()
	else:
		_refresh_keys()
		_note.text = "%s is kept for another control. Pick a different key." % InputSetup.key_name(code)


func _input(event: InputEvent) -> void:
	if _waiting == "" or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		capture_key(event.physical_keycode)


func _refresh_keys() -> void:
	for action_name in _key_buttons:
		_key_buttons[action_name].text = InputSetup.key_name(InputSetup.key_for(action_name))
	if _note:
		_note.text = "Click a control, then press its new key. Arrow keys and gamepad always work too."


func _slider(title: String, value: float, store: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size = Vector2(150, 0)
	label.add_theme_font_size_override("font_size", 18)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.value = value * 100.0
	slider.custom_minimum_size = Vector2(170, 28)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var pct := Label.new()
	pct.text = "%d%%" % int(slider.value)
	pct.custom_minimum_size = Vector2(52, 0)
	pct.add_theme_font_size_override("font_size", 18)
	row.add_child(pct)
	slider.value_changed.connect(func(v: float) -> void:
		store.call(v / 100.0)
		pct.text = "%d%%" % int(v)
		GameSettings.apply_audio()
		GameSettings.save_settings())
	add_child(row)


func _switch() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(380, 42)
	b.add_theme_font_size_override("font_size", 18)
	add_child(b)
	return b


static func _guide_text() -> String:
	return "Driving line (Realistic): " + ("On" if GameSettings.driving_line else "Off")


static func _damage_text() -> String:
	return "Car damage: " + ("On" if GameSettings.damage else "Off")


## Car default → On → Off → car default.
static func _next_assist(v: int) -> int:
	return 1 if v < 0 else (0 if v == 1 else -1)


static func _assist_text(name: String, v: int) -> String:
	return "%s: %s" % [name, "Car default" if v < 0 else ("On" if v == 1 else "Off")]


static func _crt_text() -> String:
	return "CRT filter: " + ("On" if GameSettings.crt_enabled else "Off")


func _ps1_text() -> String:
	if not GameSettings.ps1_look:
		return "PS1 picture: Off"
	return "PS1 picture: " + ("Sharp" if GameSettings.ps1_sharp else "Classic")
