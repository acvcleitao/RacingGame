class_name MenuWidgets
extends RefCounted
## Building blocks of the menu screens (D-048): scrolling lists with group headings, list rows with
## a tag on the right (price, "Owned", lap length) and stat bars for the car showroom.


## A scrolling column of `size`; returns [scroll, column].
static func scroll_list(size: Vector2) -> Array:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = size
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	return [scroll, col]


static func group_heading(text: String) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", UiTheme.CYAN)
	return l


## A selectable list row: name on the left, `tag` on the right.
static func row(text: String, tag: String = "", width: float = 330.0) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(width, 36)
	b.add_theme_font_size_override("font_size", 16)
	b.clip_text = true
	if tag != "":
		var t := Label.new()
		t.text = tag
		t.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		t.offset_left = -130
		t.offset_right = -16
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 14)
		t.add_theme_color_override("font_color", UiTheme.DIM)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.name = "Tag"
		b.add_child(t)
	return b


## One labelled bar (0..1) with its value written after it.
static func stat_bar(label: String, fraction: float, value: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(110, 0)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UiTheme.DIM)
	h.add_child(l)
	var back := ColorRect.new()
	back.color = Color(0.1, 0.13, 0.28)
	back.custom_minimum_size = Vector2(190, 12)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(back)
	var fill := ColorRect.new()
	fill.color = UiTheme.YELLOW
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(fraction, 0.03, 1.0)
	back.add_child(fill)
	var v := Label.new()
	v.text = value
	v.add_theme_font_size_override("font_size", 15)
	h.add_child(v)
	return h


## Power, weight and power-to-weight bars for a car.
static func car_stats(spec: CarSpec) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var hp := spec.peak_power_hp()
	box.add_child(stat_bar("Power", hp / 420.0, "%d hp" % roundi(hp)))
	box.add_child(stat_bar("Weight", spec.mass / 1800.0, "%d kg" % roundi(spec.mass)))
	box.add_child(stat_bar("Power/weight", hp / spec.mass / 0.3, "%d hp/t" % roundi(hp / spec.mass * 1000.0)))
	var layout: String = ["Front-wheel drive", "Rear-wheel drive", "Mid-engine, rear drive", "Four-wheel drive"][spec.drivetrain]
	var l := Label.new()
	l.text = "%s  ·  %d gears" % [layout, spec.gear_ratios.size()]
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UiTheme.DIM)
	box.add_child(l)
	return box


static func wrap_label(text: String, width: float, font_size := 16, color := Color(0.8, 0.85, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(width, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
