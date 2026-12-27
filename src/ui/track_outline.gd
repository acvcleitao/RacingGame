class_name TrackOutline
extends Control
## Menu picture of a circuit (D-048): the course traced from the track's control points, north up,
## with the start line marked. Also gives the lap length.

const MARGIN := 18.0

var length_m := 0.0
var tribute := false
var _pts := PackedVector2Array()


func _init() -> void:
	custom_minimum_size = Vector2(300, 300)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Traces the course of `def`, or clears the picture for null (the test area).
func show_track(def: TrackDefinition) -> void:
	_pts = PackedVector2Array()
	length_m = 0.0
	tribute = def != null and def.tribute
	if def != null and def.points.size() >= 3:
		var p := def.points
		var n := p.size()
		var prev := Vector3.INF
		for i in n:
			for s in 10:
				var q := Track._catmull_rom(p[(i - 1 + n) % n], p[i], p[(i + 1) % n], p[(i + 2) % n], s / 10.0)
				if prev != Vector3.INF:
					length_m += q.distance_to(prev)
				prev = q
				_pts.append(Vector2(q.x, q.z))
		length_m += prev.distance_to(p[0])
		_pts.append(_pts[0])
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.13, 0.85))
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.EDGE, false, 2.0)
	if _pts.size() < 3:
		var font := get_theme_default_font()
		draw_string(font, Vector2(0, size.y * 0.5), "Open area", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, UiTheme.DIM)
		return
	var lo := Vector2(INF, INF)
	var hi := -lo
	for q in _pts:
		lo = lo.min(q)
		hi = hi.max(q)
	var span := (hi - lo).max(Vector2(1, 1))
	var k := minf((size.x - MARGIN * 2.0) / span.x, (size.y - MARGIN * 2.0) / span.y)
	var off := (size - span * k) * 0.5
	var screen := PackedVector2Array()
	for q in _pts:
		screen.append(off + (q - lo) * k)
	draw_polyline(screen, Color(0.0, 0.0, 0.0, 0.6), 9.0, true)
	draw_polyline(screen, UiTheme.TEXT, 4.0, true)
	var a := screen[0]
	var dir := (screen[1] - a).normalized()
	var across := Vector2(-dir.y, dir.x) * 9.0
	draw_line(a - across, a + across, UiTheme.YELLOW, 4.0)
	draw_circle(a + dir * 14.0, 4.0, UiTheme.YELLOW)
	if tribute:
		_draw_tribute_badge(size - Vector2(10, 10))


## The game's own Tribute badge, bottom right corner at `br`: a chequered-flag shield and a laurel
## sprig beside the word TRIBUTE on a dark plate.
func _draw_tribute_badge(br: Vector2) -> void:
	var font := get_theme_default_font()
	var fs := 15
	var tw := font.get_string_size("TRIBUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var plate := Rect2(br - Vector2(tw + 62.0, 30.0), Vector2(tw + 62.0, 30.0))
	draw_rect(plate, Color(0.0, 0.0, 0.0, 0.75))
	draw_rect(plate, UiTheme.YELLOW, false, 2.0)
	var o := plate.position + Vector2(8, 5)
	var shield := PackedVector2Array([o, o + Vector2(20, 0), o + Vector2(20, 12), o + Vector2(10, 20), o + Vector2(0, 12)])
	draw_colored_polygon(shield, UiTheme.YELLOW)
	for r in 3:
		for c in 4:
			if (r + c) % 2 == 0:
				draw_rect(Rect2(o + Vector2(2 + c * 4, 2 + r * 4), Vector2(4, 4)), Color(0.05, 0.05, 0.1))
	for k in 3:
		var leaf := o + Vector2(26, 16 - k * 5)
		draw_line(leaf, leaf + Vector2(5, -3), UiTheme.YELLOW, 2.0)
	draw_line(o + Vector2(26, 18), o + Vector2(26, 4), UiTheme.YELLOW, 1.5)
	draw_string(font, plate.position + Vector2(52, 21), "TRIBUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.YELLOW)


## Lap length of a track's course (m), from its control points.
static func course_length(def: TrackDefinition) -> float:
	var o := TrackOutline.new()
	o.show_track(def)
	var l := o.length_m
	o.free()
	return l
