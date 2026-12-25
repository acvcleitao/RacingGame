class_name SettingsPanel
extends VBoxContainer
## Game options, shared by the main menu and the pause menu: volume sliders (master, effects,
## music) and the driving-line and CRT-filter switches. Every change applies at once and is saved.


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
	var crt := _switch()
	crt.text = _crt_text()
	crt.pressed.connect(func() -> void:
		var filter := get_node_or_null("/root/CrtFilter")
		if filter:
			filter.set_enabled(not GameSettings.crt_enabled)
		else:
			GameSettings.crt_enabled = not GameSettings.crt_enabled
		crt.text = _crt_text())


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


static func _crt_text() -> String:
	return "CRT filter: " + ("On" if GameSettings.crt_enabled else "Off")
