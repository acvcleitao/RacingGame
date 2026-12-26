class_name TuningPanel
extends CanvasLayer
## Live handling tuning (F2). Edits the car's data while driving; can save it back to the car file,
## revert to the saved values, or copy all values as text (to share feedback).

const MODE_PARAMS := [
	["Tyres", ""],
	["grip", "Tyre grip", 0.5, 2.0, 0.01],
	["rear_grip_mult", "Rear grip balance", 0.7, 1.5, 0.01],
	["peak_slip_angle_deg", "Peak slip angle (°)", 3.0, 15.0, 0.1],
	["slide_grip", "Grip when sliding", 0.4, 1.0, 0.01],
	["load_sensitivity", "Load sensitivity", 0.0, 0.4, 0.01],
	["cornering_load_sensitivity", "Cornering stiffness load sensitivity", 0.0, 1.0, 0.05],
	["kinetic_grip", "Grip when wheelspinning", 0.4, 1.0, 0.01],
	["abs_enabled", "ABS"],
	["tcs_enabled", "Traction control"],
	["Steering", ""],
	["max_steer_deg", "Max steering lock (°)", 10.0, 45.0, 0.5],
	["steer_rate_deg", "Steering speed (°/s)", 30.0, 600.0, 5.0],
	["high_speed_steer_factor", "Lock left at high speed", 0.1, 1.0, 0.01],
	["steer_grip_limit", "Steering grip limit (0 = off)", 0.0, 2.0, 0.05],
	["Power & aero", ""],
	["power_mult", "Engine power", 0.3, 3.0, 0.05],
	["final_drive_mult", "Gearing (lower = faster top speed)", 0.5, 1.5, 0.01],
	["drag_mult", "Air drag", 0.2, 2.0, 0.05],
	["offroad_penalty", "Off-road penalty (grass, gravel)", 0.0, 1.0, 0.05],
	["downforce", "Downforce", 0.0, 5.0, 0.1],
	["extra_gravity", "Extra gravity", 0.0, 15.0, 0.5],
	["Body & assists", ""],
	["spring_mult", "Suspension stiffness", 0.5, 2.5, 0.05],
	["roll_reduction", "Body roll reduction", 0.0, 1.0, 0.05],
	["stability_assist", "Stability assist", 0.0, 40.0, 0.5],
	["straight_assist", "Straight-line assist", 0.0, 10.0, 0.25],
	["crash_launch", "Crash launch (big impacts)", 0.0, 2.0, 0.05],
	["air_control", "Air control", 0.0, 10.0, 0.1],
	["landing_assist", "Landing assist (0 = off)", 0.0, 10.0, 0.5],
	["Drift", ""],
	["drift_enabled", "Drift system"],
	["drift_min_speed", "Min speed to drift (m/s)", 0.0, 30.0, 0.5],
	["drift_rear_grip", "Tyre grip while drifting", 0.05, 1.0, 0.01],
	["drift_yaw_assist", "Drift angle assist", 0.5, 6.0, 0.1],
	["drift_max_angle_deg", "Max drift angle (°)", 10.0, 80.0, 1.0],
	["drift_speed_retention", "Speed kept while drifting", 0.0, 2.0, 0.05],
	["drift_min_angle_deg", "Min drift angle (°)", 5.0, 60.0, 1.0],
	["drift_tight_radius", "Tight drift radius (m)", 6.0, 40.0, 0.5],
	["drift_wide_radius", "Wide drift radius (m)", 20.0, 150.0, 1.0],
	["drift_boost", "Drift boost (m/s)", 0.0, 10.0, 0.1],
]

const CAR_PARAMS := [
	["Car (both modes)", ""],
	["mass", "Mass (kg)", 600.0, 2500.0, 10.0],
	["weight_front", "Weight on front", 0.35, 0.65, 0.01],
	["cg_height", "Centre of mass height", 0.05, 0.6, 0.01],
	["brake_force", "Brake force (N)", 5000.0, 30000.0, 250.0],
	["brake_bias_front", "Brake bias front", 0.3, 0.9, 0.01],
	["handbrake_force", "Handbrake force (N)", 0.0, 20000.0, 250.0],
	["spring_front", "Spring front (N/m)", 10000.0, 80000.0, 500.0],
	["spring_rear", "Spring rear (N/m)", 10000.0, 80000.0, 500.0],
	["damper", "Damper", 500.0, 8000.0, 50.0],
	["anti_roll_front", "Anti-roll bar front", 0.0, 30000.0, 250.0],
	["anti_roll_rear", "Anti-roll bar rear", 0.0, 30000.0, 250.0],
	["drag", "Drag coefficient", 0.1, 1.0, 0.01],
]

var vehicle: Vehicle

var _panel: PanelContainer
var _list: VBoxContainer
var _title: Label
var _status: Label


func _ready() -> void:
	layer = 10
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -460
	_panel.offset_right = -10
	_panel.offset_top = 10
	_panel.offset_bottom = -10
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.1, 0.88)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var root := VBoxContainer.new()
	_panel.add_child(root)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	root.add_child(_title)
	var hint := Label.new()
	hint.text = "Changes apply instantly. Drive while tuning. F2 closes."
	hint.add_theme_font_size_override("font_size", 12)
	root.add_child(hint)
	var buttons := HBoxContainer.new()
	root.add_child(buttons)
	_button(buttons, "Save to car file", _on_save)
	_button(buttons, "Revert", _on_revert)
	_button(buttons, "Copy values", _on_copy)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	root.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	visible = false
	if vehicle:
		vehicle.mode_changed.connect(func(_m: Vehicle.Mode) -> void: _rebuild())


func toggle() -> void:
	visible = not visible
	if visible:
		_rebuild()


func _button(parent: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	parent.add_child(b)


func _rebuild() -> void:
	if vehicle == null or _list == null:
		return
	for c in _list.get_children():
		c.queue_free()
	_title.text = "TUNING — %s · %s mode" % [vehicle.spec.display_name, vehicle.handling.mode_name()]
	_add_rows(vehicle.tuning, MODE_PARAMS)
	_add_rows(vehicle.spec, CAR_PARAMS)


func _add_rows(target: Resource, params: Array) -> void:
	for p in params:
		if p[1] == "":
			var header := Label.new()
			header.text = p[0]
			header.add_theme_font_size_override("font_size", 16)
			header.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0))
			_list.add_child(header)
			continue
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = p[1]
		label.custom_minimum_size = Vector2(210, 0)
		label.add_theme_font_size_override("font_size", 13)
		row.add_child(label)
		var prop: String = p[0]
		if p.size() == 2:
			var cb := CheckBox.new()
			cb.button_pressed = target.get(prop)
			cb.focus_mode = Control.FOCUS_NONE
			cb.toggled.connect(func(on: bool) -> void: _apply_value(target, prop, on))
			row.add_child(cb)
		else:
			var slider := HSlider.new()
			slider.min_value = p[2]
			slider.max_value = p[3]
			slider.step = p[4]
			slider.value = target.get(prop)
			slider.focus_mode = Control.FOCUS_NONE
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.custom_minimum_size = Vector2(120, 0)
			var value := Label.new()
			value.custom_minimum_size = Vector2(64, 0)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.add_theme_font_size_override("font_size", 13)
			value.text = _fmt(slider.value)
			slider.value_changed.connect(func(x: float) -> void:
				value.text = _fmt(x)
				_apply_value(target, prop, x))
			row.add_child(slider)
			row.add_child(value)
		_list.add_child(row)


func _apply_value(target: Resource, prop: String, value: Variant) -> void:
	target.set(prop, value)
	vehicle.refresh_from_spec()
	_status.text = "Unsaved changes"


static func _fmt(x: float) -> String:
	if absf(x) >= 100.0:
		return str(int(round(x)))
	return "%.2f" % x


func _on_save() -> void:
	var path := vehicle.spec.resource_path
	var err := ResourceSaver.save(vehicle.spec, path)
	if err == OK:
		_status.text = "Saved to %s" % path
		return
	var fallback := "user://%s.tres" % vehicle.spec.display_name.to_snake_case()
	err = ResourceSaver.save(vehicle.spec, fallback)
	if err == OK:
		_status.text = "Project file read-only; saved to %s" % ProjectSettings.globalize_path(fallback)
	else:
		_status.text = "Save failed (error %d)" % err


func _on_revert() -> void:
	var path := vehicle.spec.resource_path
	var fresh: CarSpec = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if fresh == null:
		_status.text = "Could not reload %s" % path
		return
	_copy_props(fresh, vehicle.spec)
	_copy_props(fresh.realistic, vehicle.spec.realistic)
	_copy_props(fresh.arcade, vehicle.spec.arcade)
	vehicle.refresh_from_spec()
	_rebuild()
	_status.text = "Reverted to saved values"


static func _copy_props(from: Resource, to: Resource) -> void:
	for p in from.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			if from.get(p.name) is Resource:
				continue
			to.set(p.name, from.get(p.name))


func _on_copy() -> void:
	var lines: Array[String] = ["%s — tuning values" % vehicle.spec.display_name]
	for pair in [["Realistic", vehicle.spec.realistic], ["Arcade", vehicle.spec.arcade]]:
		lines.append("[%s]" % pair[0])
		lines.append(_values_text(pair[1], MODE_PARAMS))
	lines.append("[Car]")
	lines.append(_values_text(vehicle.spec, CAR_PARAMS))
	DisplayServer.clipboard_set("\n".join(lines))
	_status.text = "Copied all values to clipboard"


static func _values_text(target: Resource, params: Array) -> String:
	var parts: Array[String] = []
	for p in params:
		if p[1] == "":
			continue
		var v: Variant = target.get(p[0])
		parts.append("%s=%s" % [p[0], v if v is bool else _fmt(v)])
	return ", ".join(parts)
