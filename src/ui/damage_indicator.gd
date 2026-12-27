class_name DamageIndicator
extends Control
## HUD damage diagram (M11, D-044; reworked by D-046): a top-down chassis drawing (bodywork arcs and
## side panels, radiator, engine, drive shaft and gearbox, four wheels with their suspension arms),
## each component coloured green → yellow → orange → red by its damage. When a component gets
## worse, its new condition ("Engine Broken") shows above the diagram for a few seconds. Hidden
## while damage is switched off.

const W := 100.0
const H := 176.0
const MESSAGE_TIME := 4.0
const OUTLINE := Color(0.02, 0.02, 0.03, 0.95)

var vehicle: Vehicle
var _shown := PackedFloat32Array()
var _message := ""
var _message_time := 0.0
var _connected: CarDamage


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -RevGauge.SIZE.x - 124.0
	offset_right = offset_left + W
	offset_top = -H - 16.0
	offset_bottom = -16.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	visible = CarDamage.enabled and vehicle != null and vehicle.damage != null
	if not visible:
		return
	var d := vehicle.damage
	if _connected != d:
		_connected = d
		d.condition_changed.connect(_on_condition)
	var changed := _shown.size() != d.comp.size()
	if not changed:
		for i in d.comp.size():
			if not is_equal_approx(d.comp[i], _shown[i]):
				changed = true
				break
	if _message_time > 0.0:
		_message_time -= delta
		changed = true
	if changed:
		_shown = d.comp.duplicate()
		queue_redraw()


func _on_condition(part: int, level: int) -> void:
	if level <= 0:
		return
	_message = "%s %s" % [CarDamage.PART_NAMES[part], CarDamage.LEVEL_NAMES[level]]
	_message_time = MESSAGE_TIME


## Green as new, through yellow and orange, to red when broken.
static func zone_color(v: float) -> Color:
	var stops := [Color(0.18, 0.78, 0.22), Color(0.95, 0.85, 0.12), Color(1.0, 0.5, 0.08), Color(0.82, 0.1, 0.1)]
	var t := clampf(v, 0.0, 1.0) * 3.0
	var i := mini(int(t), 2)
	return (stops[i] as Color).lerp(stops[i + 1], t - i)


func _c(part: int) -> Color:
	return zone_color(_shown[part] if part < _shown.size() else 0.0)


func _box(r: Rect2, col: Color, radius: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = OUTLINE
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.draw(get_canvas_item(), r)


func _arc(center: Vector2, radius: float, from: float, to: float, col: Color, width: float) -> void:
	draw_arc(center, radius, from, to, 24, OUTLINE, width + 3.0, true)
	draw_arc(center, radius, from, to, 24, col, width, true)


func _bar(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	draw_line(a, b, OUTLINE, width + 3.0, true)
	draw_line(a, b, col, width, true)


func _draw() -> void:
	if vehicle == null or vehicle.damage == null:
		return
	var top := 22.0
	_box(Rect2(0, top - 4, W, H - top + 4), Color(0.03, 0.04, 0.1, 0.55), 8)
	var cx := W * 0.5
	# Bodywork: nose and tail arcs, side panels.
	_arc(Vector2(cx, top + 34), 38.0, deg_to_rad(198), deg_to_rad(342), _c(CarDamage.Part.BODY_FRONT), 6.0)
	_arc(Vector2(cx, H - 36), 38.0, deg_to_rad(18), deg_to_rad(162), _c(CarDamage.Part.BODY_REAR), 6.0)
	_box(Rect2(5, top + 62, 7, 52), _c(CarDamage.Part.BODY_LEFT), 2)
	_box(Rect2(W - 12, top + 62, 7, 52), _c(CarDamage.Part.BODY_RIGHT), 2)
	# Radiator grille.
	var rad := Rect2(cx - 15, top + 6, 30, 11)
	_box(rad, _c(CarDamage.Part.RADIATOR), 2)
	for k in 5:
		var x := rad.position.x + 5.0 + k * 5.0
		draw_line(Vector2(x, rad.position.y + 2.5), Vector2(x, rad.end.y - 2.5), OUTLINE, 1.5)
	# Drive shaft and gearbox (drawn under the engine).
	var gb := _c(CarDamage.Part.GEARBOX)
	_bar(Vector2(cx, top + 40), Vector2(cx, H - 40), gb, 5.0)
	_box(Rect2(cx - 11, H - 44, 22, 18), gb, 3)
	draw_rect(Rect2(cx - 5, H - 38, 10, 6), OUTLINE, false, 1.5)
	# Engine block with cylinder heads.
	var eng := _c(CarDamage.Part.ENGINE)
	_box(Rect2(cx - 13, top + 21, 26, 22), eng, 3)
	_box(Rect2(cx - 18, top + 25, 6, 12), eng, 2)
	_box(Rect2(cx + 12, top + 25, 6, 12), eng, 2)
	for k in 3:
		draw_line(Vector2(cx - 7 + k * 7, top + 24), Vector2(cx - 7 + k * 7, top + 31), OUTLINE, 1.5)
	# Wheels and suspension arms.
	var wheel_y := [top + 44.0, top + 44.0, H - 72.0, H - 72.0]
	for i in 4:
		var col := _c(CarDamage.Part.WHEEL_FL + i)
		var left := i % 2 == 0
		var wx := 14.0 if left else W - 30.0
		var wy: float = wheel_y[i]
		var arm_a := Vector2(wx + (16.0 if left else 0.0), wy + 14.0)
		var arm_b := Vector2(cx + (-4.0 if left else 4.0), wy + 14.0)
		_bar(arm_a, arm_b, col, 3.5)
		_box(Rect2(arm_a.x + (2.0 if left else -6.0), wy + 8.0, 4, 12), col, 1)
		_box(Rect2(wx, wy, 16, 28), col, 4)
	# Condition message above the diagram.
	if _message_time > 0.0 and _message != "":
		var font := ThemeDB.fallback_font
		var size := 15
		var tw := font.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var alpha := clampf(_message_time / 0.5, 0.0, 1.0)
		var r := Rect2(W - tw - 12.0, -6.0, tw + 12.0, 22.0)
		draw_rect(r, Color(0.05, 0.05, 0.07, 0.75 * alpha))
		draw_string_outline(font, Vector2(r.position.x + 6.0, 10.0), _message, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, alpha))
		draw_string(font, Vector2(r.position.x + 6.0, 10.0), _message, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, alpha))
