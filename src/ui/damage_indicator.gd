class_name DamageIndicator
extends Control
## HUD car outline (M11, D-044): each side lights green → yellow → red with its damage, health in
## percent underneath. Hidden while damage is switched off.

var vehicle: Vehicle
var _shown := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
var _health := -1.0


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -RevGauge.SIZE.x - 110.0
	offset_right = offset_left + 70.0
	offset_top = -136.0
	offset_bottom = -16.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	visible = CarDamage.enabled and vehicle != null and vehicle.damage != null
	if not visible:
		return
	var d := vehicle.damage
	var changed := not is_equal_approx(d.health(), _health)
	for z in 4:
		changed = changed or not is_equal_approx(d.zones[z], _shown[z])
	if changed:
		_shown = d.zones.duplicate()
		_health = d.health()
		queue_redraw()


static func zone_color(v: float) -> Color:
	if v < 0.05:
		return Color(0.3, 0.85, 0.35, 0.85)
	if v < 0.5:
		return Color(0.3, 0.85, 0.35).lerp(Color(1.0, 0.85, 0.15), v / 0.5)
	return Color(1.0, 0.85, 0.15).lerp(Color(0.95, 0.15, 0.1), (v - 0.5) / 0.5)


func _draw() -> void:
	if vehicle == null or vehicle.damage == null:
		return
	var z := vehicle.damage.zones
	var body := Rect2(17, 6, 36, 78)
	draw_rect(body.grow(3), Color(0.03, 0.04, 0.1, 0.7))
	draw_rect(body, Color(0.15, 0.16, 0.2, 0.8))
	draw_rect(Rect2(23, 26, 24, 20), Color(0.35, 0.45, 0.55, 0.7))
	var t := 6.0
	draw_rect(Rect2(body.position.x, body.position.y, body.size.x, t), zone_color(z[CarDamage.Zone.FRONT]))
	draw_rect(Rect2(body.position.x, body.end.y - t, body.size.x, t), zone_color(z[CarDamage.Zone.REAR]))
	draw_rect(Rect2(body.position.x, body.position.y + t, t, body.size.y - t * 2), zone_color(z[CarDamage.Zone.LEFT]))
	draw_rect(Rect2(body.end.x - t, body.position.y + t, t, body.size.y - t * 2), zone_color(z[CarDamage.Zone.RIGHT]))
	var font := ThemeDB.fallback_font
	var txt := "%d%%" % roundi(vehicle.damage.health())
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var col := zone_color(1.0 - vehicle.damage.health() / 100.0)
	draw_string_outline(font, Vector2(35 - w * 0.5, 108), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color.BLACK)
	draw_string(font, Vector2(35 - w * 0.5, 108), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col)
