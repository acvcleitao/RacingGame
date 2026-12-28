class_name SettingsPanel
extends VBoxContainer
## Game options, shared by the main menu and the pause menu: volume sliders (master, effects,
## music), the driving-line, damage, ABS, traction-control and CRT-filter switches, and a Controls page to change the main key of
## each driving action. Every change applies at once and is saved.

signal controls_toggled(controls_open: bool)

var _options: Array[Control] = []
var _controls: VBoxContainer
var _key_buttons := {}
var _pad_buttons := {}
var _waiting := ""
## Action waiting for a new gamepad input (D-068), and when the wait began (ignores the press that opened it).
var _waiting_pad := ""
var _pad_wait_start := 0
var _note: Label
var _picture: VBoxContainer
var _preset_button: Button
var _bench: Button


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
	var brk := _switch()
	brk.text = _braking_text()
	brk.pressed.connect(func() -> void:
		GameSettings.braking_guide = not GameSettings.braking_guide
		GameSettings.save_settings()
		brk.text = _braking_text())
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
	var preset := _switch()
	preset.text = _preset_text()
	preset.pressed.connect(func() -> void:
		var p := GameSettings.next_picture_preset(GameSettings.picture_preset)
		var filter := get_node_or_null("/root/CrtFilter")
		if filter:
			filter.set_picture_preset(p)
		else:
			GameSettings.apply_picture_preset(p)
		preset.text = _preset_text())
	_preset_button = preset
	var pic := _switch()
	pic.text = "Picture options..."
	pic.pressed.connect(show_picture)
	var controls := _switch()
	controls.text = "Controls..."
	controls.pressed.connect(show_controls)
	for c in get_children():
		_options.append(c)
	_build_controls()
	_build_picture()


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
		key.custom_minimum_size = Vector2(130, 32)
		key.add_theme_font_size_override("font_size", 17)
		key.pressed.connect(func() -> void: _listen(action_name))
		row.add_child(key)
		_key_buttons[action_name] = key
		var padb := Button.new()
		padb.custom_minimum_size = Vector2(170, 32)
		padb.add_theme_font_size_override("font_size", 15)
		padb.pressed.connect(func() -> void: _listen_pad(action_name))
		row.add_child(padb)
		_pad_buttons[action_name] = padb
		_controls.add_child(row)
	var vib := Button.new()
	vib.custom_minimum_size = Vector2(385, 34)
	vib.add_theme_font_size_override("font_size", 17)
	vib.text = _vibration_text()
	vib.pressed.connect(func() -> void:
		GameSettings.vibration = not GameSettings.vibration
		GameSettings.save_settings()
		vib.text = _vibration_text())
	_controls.add_child(vib)
	var stick := Button.new()
	stick.custom_minimum_size = Vector2(385, 34)
	stick.add_theme_font_size_override("font_size", 17)
	stick.text = _stick_text()
	stick.pressed.connect(func() -> void:
		GameSettings.stick_response = (GameSettings.stick_response + 1) % 3
		GameSettings.save_settings()
		stick.text = _stick_text())
	_controls.add_child(stick)
	var pad := Label.new()
	pad.text = "Controller, fixed: L3 auto/manual · Back mode · Start pause · menus: A select, B back, LB/RB steps"
	pad.add_theme_font_size_override("font_size", 14)
	pad.modulate = Color(0.85, 0.9, 1.0)
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad.custom_minimum_size = Vector2(380, 0)
	_controls.add_child(pad)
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
		_waiting_pad = ""
		InputSetup.reset_bindings()
		InputSetup.reset_pad_bindings()
		_refresh_keys())
	bottom.add_child(reset)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(185, 38)
	back.pressed.connect(show_options)
	bottom.add_child(back)
	_controls.add_child(bottom)
	_refresh_keys()


## Picture options page (D-056): each option on its own; changing one makes the preset Custom.
func _build_picture() -> void:
	_picture = VBoxContainer.new()
	_picture.add_theme_constant_override("separation", 8)
	_picture.visible = false
	add_child(_picture)
	var rows: Array = [
		[func() -> String: return "3D resolution: " + _lines_name(GameSettings.render_lines),
			func() -> void:
				var i := GameSettings.RENDER_LINES.find(GameSettings.render_lines)
				GameSettings.render_lines = GameSettings.RENDER_LINES[(i + 1) % GameSettings.RENDER_LINES.size()]],
		[func() -> String: return "Colours: " + ("15-bit (PS1)" if GameSettings.color_15bit else "True colour"),
			func() -> void: GameSettings.color_15bit = not GameSettings.color_15bit],
		[func() -> String: return "Dithering: " + ("On" if GameSettings.dither else "Off"),
			func() -> void: GameSettings.dither = not GameSettings.dither],
		[func() -> String: return "TV softness: " + ("On" if GameSettings.tv_soft else "Off (sharp pixels)"),
			func() -> void: GameSettings.tv_soft = not GameSettings.tv_soft],
		[func() -> String: return "Vertex wobble: " + ("On" if GameSettings.wobble else "Off"),
			func() -> void: GameSettings.wobble = not GameSettings.wobble],
		[func() -> String: return "Texture swim: " + ("On" if GameSettings.swim else "Off"),
			func() -> void: GameSettings.swim = not GameSettings.swim],
		[func() -> String: return "Period lighting: " + ("On" if GameSettings.ps1_look else "Off (modern)"),
			func() -> void: GameSettings.ps1_look = not GameSettings.ps1_look],
	]
	for r in rows:
		var label_fn: Callable = r[0]
		var change: Callable = r[1]
		var b := Button.new()
		b.custom_minimum_size = Vector2(380, 40)
		b.add_theme_font_size_override("font_size", 18)
		b.text = label_fn.call()
		b.pressed.connect(func() -> void:
			change.call()
			var filter := get_node_or_null("/root/CrtFilter")
			if filter:
				filter.picture_changed()
			else:
				GameSettings.picture_preset = GameSettings.PicturePreset.CUSTOM
			b.text = label_fn.call())
		_picture.add_child(b)
	var note := Label.new()
	note.text = "Lighting changes apply from the next race. The HUD always stays sharp."
	note.add_theme_font_size_override("font_size", 15)
	note.modulate = Color(0.8, 0.8, 0.8)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(380, 0)
	_picture.add_child(note)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	var bench := Button.new()
	bench.text = "Visual benchmark"
	bench.custom_minimum_size = Vector2(185, 38)
	bench.pressed.connect(func() -> void:
		GameSettings.save_settings()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/visual_benchmark.tscn"))
	_bench = bench
	bottom.add_child(bench)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(185, 38)
	back.pressed.connect(show_options)
	bottom.add_child(back)
	_picture.add_child(bottom)


func show_picture() -> void:
	for c in _options:
		c.visible = false
	_picture.visible = true
	var scene := get_tree().current_scene
	_bench.visible = scene != null and scene.scene_file_path.ends_with("menu.tscn")
	controls_toggled.emit(true)


func show_controls() -> void:
	for c in _options:
		c.visible = false
	_controls.visible = true
	controls_toggled.emit(true)
	_refresh_keys()


func show_options() -> void:
	_waiting = ""
	_waiting_pad = ""
	_controls.visible = false
	if _picture:
		_picture.visible = false
	if _preset_button:
		_preset_button.text = _preset_text()
	for c in _options:
		c.visible = true
	controls_toggled.emit(false)


func is_listening() -> bool:
	return _waiting != "" or _waiting_pad != ""


func _listen_pad(action_name: String) -> void:
	_waiting = ""
	_waiting_pad = action_name
	_pad_wait_start = Time.get_ticks_msec()
	_refresh_keys()
	_pad_buttons[action_name].text = "Press a button..."
	_note.text = "Press the new controller button, trigger or stick direction, or Esc to cancel."


## Handles a gamepad input while waiting for a new pad binding (D-068).
func capture_pad(desc: Array) -> void:
	var action_name := _waiting_pad
	_waiting_pad = ""
	if InputSetup.rebind_pad(action_name, desc):
		_refresh_keys()
	else:
		_refresh_keys()
		_note.text = "%s is kept for another control. Pick a different one." % InputSetup.pad_name(desc)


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
	if _waiting_pad != "" and is_visible_in_tree():
		if event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_waiting_pad = ""
			_refresh_keys()
			return
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
			if Time.get_ticks_msec() - _pad_wait_start < 250:
				return
			var desc := InputSetup.pad_desc_from_event(event)
			if not desc.is_empty():
				capture_pad(desc)
		return
	if _waiting == "" or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		capture_key(event.physical_keycode)


func _refresh_keys() -> void:
	for action_name in _key_buttons:
		_key_buttons[action_name].text = InputSetup.key_name(InputSetup.key_for(action_name))
	for action_name in _pad_buttons:
		_pad_buttons[action_name].text = InputSetup.pad_name(InputSetup.pad_for(action_name))
	if _note:
		_note.text = "Pick a key (middle) or a controller input (right), then press the new one. Arrow keys always work too."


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


static func _braking_text() -> String:
	return "Braking guide: " + ("On" if GameSettings.braking_guide else "Off")


static func _damage_text() -> String:
	return "Car damage: " + ("On" if GameSettings.damage else "Off")


## Car default → On → Off → car default.
static func _next_assist(v: int) -> int:
	return 1 if v < 0 else (0 if v == 1 else -1)


static func _assist_text(name: String, v: int) -> String:
	return "%s: %s" % [name, "Car default" if v < 0 else ("On" if v == 1 else "Off")]


static func _vibration_text() -> String:
	return "Controller vibration: " + ("On" if GameSettings.vibration else "Off")


static func _stick_text() -> String:
	return "Stick steering: " + GameSettings.STICK_RESPONSE_NAMES[clampi(GameSettings.stick_response, 0, 2)]


static func _crt_text() -> String:
	return "CRT filter: " + ("On" if GameSettings.crt_enabled else "Off")


static func _preset_text() -> String:
	return "Picture: " + GameSettings.PICTURE_PRESET_NAMES[GameSettings.picture_preset]


static func _lines_name(lines: int) -> String:
	return "Native" if lines == 0 else "%dp" % lines
