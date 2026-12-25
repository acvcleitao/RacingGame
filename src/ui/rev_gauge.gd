class_name RevGauge
extends Control
## Retro rev counter: a 240° dial with thousand-rpm marks, a red zone near the redline and a
## needle, with digital speed and the current gear inside.

const SIZE := Vector2(250, 250)
const START_ANGLE := deg_to_rad(150.0)
const SWEEP := deg_to_rad(240.0)

var vehicle: Vehicle
var _font: Font
var _rpm_shown: float = 0.0
var _shift_flash: float = 0.0


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -SIZE.x - 24.0
	offset_right = -24.0
	offset_top = -SIZE.y - 16.0
	offset_bottom = -16.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font


func _process(delta: float) -> void:
	if vehicle == null:
		return
	_rpm_shown = lerpf(_rpm_shown, vehicle.rpm, 1.0 - exp(-delta * 25.0))
	_shift_flash = fmod(_shift_flash + delta, 0.2)
	queue_redraw()


func _angle(rpm: float, max_rpm: float) -> float:
	return START_ANGLE + SWEEP * clampf(rpm / max_rpm, 0.0, 1.0)


func _draw() -> void:
	if vehicle == null:
		return
	var c := SIZE * 0.5
	var r := SIZE.x * 0.5 - 6.0
	var redline := vehicle.spec.redline_rpm
	var max_rpm := ceilf((redline + 500.0) / 1000.0) * 1000.0
	draw_circle(c, r + 4.0, Color(0, 0, 0, 0.55))
	draw_arc(c, r, START_ANGLE, START_ANGLE + SWEEP, 64, Color(0.85, 0.87, 0.9, 0.9), 3.0, true)
	draw_arc(c, r - 7.0, _angle(redline - 1000.0, max_rpm), _angle(max_rpm, max_rpm), 24,
		Color(1.0, 0.15, 0.1, 0.9), 12.0, true)
	var k := 0
	while k <= int(max_rpm / 500.0):
		var rpm := k * 500.0
		var a := _angle(rpm, max_rpm)
		var dir := Vector2(cos(a), sin(a))
		var major := k % 2 == 0
		var col := Color(1.0, 0.3, 0.25) if rpm >= redline - 1000.0 else Color.WHITE
		draw_line(c + dir * (r - (16.0 if major else 9.0)), c + dir * (r - 1.0), col, 3.0 if major else 2.0, true)
		if major:
			var txt := str(int(rpm / 1000.0))
			var p := c + dir * (r - 30.0) + Vector2(-6.0 * txt.length(), 8.0)
			draw_string_outline(_font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 4, Color.BLACK)
			draw_string(_font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
		k += 1
	draw_string(_font, c + Vector2(-88, 84), "x1000", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.8, 0.82, 0.86))
	var na := _angle(_rpm_shown, max_rpm)
	var nd := Vector2(cos(na), sin(na))
	draw_line(c + nd * 40.0, c + nd * (r - 12.0), Color(0, 0, 0, 0.7), 7.0, true)
	draw_line(c + nd * 40.0, c + nd * (r - 12.0), Color(1.0, 0.35, 0.1), 4.0, true)
	# Speed and gear.
	var spd := "%d" % int(round(vehicle.speed_kmh()))
	_big_text(c + Vector2(0, 10), spd, 46, Color.WHITE)
	draw_string(_font, c + Vector2(-16, 32), "km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.8, 0.82, 0.86))
	var gear := "R" if vehicle.gear == -1 else ("N" if vehicle.gear == 0 else str(vehicle.gear))
	var near_limit := vehicle.rpm > redline * 0.93 and vehicle.gear > 0
	var gear_col := Color(1.0, 0.85, 0.1)
	if near_limit and _shift_flash < 0.1:
		gear_col = Color(1.0, 0.25, 0.2)
	_big_text(c + Vector2(0, 82), gear, 40, gear_col)


func _big_text(center: Vector2, text: String, size: int, col: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := center + Vector2(-w * 0.5, 0)
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color.BLACK)
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
