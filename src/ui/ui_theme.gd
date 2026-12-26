class_name UiTheme
extends RefCounted
## The shared look of every menu (main menu, pause menu, settings): slanted racing-style buttons
## with a yellow "selected" state, dark translucent panels and a moving striped background.

const NAVY := Color(0.05, 0.06, 0.16)
const PANEL := Color(0.06, 0.08, 0.19, 0.9)
const EDGE := Color(0.22, 0.38, 0.78)
const CYAN := Color(0.35, 0.8, 1.0)
const YELLOW := Color(1.0, 0.84, 0.16)
const RED := Color(0.92, 0.2, 0.24)
const TEXT := Color(0.9, 0.92, 1.0)
const DIM := Color(0.62, 0.68, 0.85)
const MONEY := Color(0.55, 0.95, 0.55)

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


static func _box(bg: Color, border: Color, width := 2, skew := 0.22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.skew = Vector2(skew, 0)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	s.anti_aliasing = false
	return s


static func _build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	t.set_stylebox("normal", "Button", _box(Color(0.07, 0.09, 0.22, 0.92), EDGE))
	t.set_stylebox("hover", "Button", _box(Color(0.12, 0.17, 0.38, 0.95), CYAN))
	t.set_stylebox("pressed", "Button", _box(YELLOW, YELLOW.lightened(0.3)))
	t.set_stylebox("hover_pressed", "Button", _box(YELLOW.lightened(0.15), Color.WHITE))
	t.set_stylebox("disabled", "Button", _box(Color(0.05, 0.06, 0.14, 0.6), Color(0.2, 0.24, 0.4)))
	var focus := _box(Color(0, 0, 0, 0), YELLOW, 3)
	focus.draw_center = false
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", NAVY)
	t.set_color("font_hover_pressed_color", "Button", NAVY)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.48, 0.6))
	t.set_color("font_color", "Label", TEXT)
	var panel := _box(PANEL, EDGE, 0, 0.0)
	panel.border_width_top = 3
	panel.border_color = YELLOW
	panel.set_content_margin_all(22)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = 10
	t.set_stylebox("panel", "PanelContainer", panel)
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color(0.1, 0.13, 0.3)
	bar.content_margin_top = 3
	bar.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", bar)
	var fill := StyleBoxFlat.new()
	fill.bg_color = CYAN
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	var fill_hl := fill.duplicate()
	fill_hl.bg_color = YELLOW
	t.set_stylebox("grabber_area_highlight", "HSlider", fill_hl)
	var slider_focus := StyleBoxFlat.new()
	slider_focus.draw_center = false
	slider_focus.border_color = YELLOW
	slider_focus.set_border_width_all(2)
	slider_focus.set_expand_margin_all(4)
	t.set_stylebox("focus", "HSlider", slider_focus)
	return t


## A full-screen moving background: deep blue gradient, a perspective grid and slanted livery
## stripes. Put it first under a menu root.
static func background() -> ColorRect:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/ui/menu_background.gdshader")
	bg.material = mat
	return bg


static func heading(text: String, size := 20, color := CYAN) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Big screen title with a dark outline, as on the title and career screens.
static func title(text: String, size := 44) -> Label:
	var l := heading(text, size, YELLOW)
	l.add_theme_color_override("font_outline_color", Color(0.35, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", 8)
	return l
