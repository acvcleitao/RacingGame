class_name TrackOutline
extends Control
## Menu picture of a circuit (D-048): the course traced from the track's control points, north up,
## with the start line marked. Also gives the lap length.

const MARGIN := 18.0

var length_m := 0.0
var tribute := false
## The original the track is after (D-078), drawn by the badge.
var inspired_by := ""
var _pts := PackedVector2Array()


func _init() -> void:
	custom_minimum_size = Vector2(300, 300)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Traces the course of `def`, or clears the picture for null (the test area).
func show_track(def: TrackDefinition) -> void:
	_pts = PackedVector2Array()
	length_m = 0.0
	tribute = def != null and def.tribute
	inspired_by = def.inspired_by if def != null else ""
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
	elif inspired_by != "":
		_draw_origin(size - Vector2(10, 10), "REAL CIRCUIT")


## Tribute badge, bottom right corner at `br` (D-063, director decision): a slanted "GT" monogram
## (blue G, red T) beside the word TRIBUTE on a dark plate. Lettering drawn by the game with its
## own font; not the official logo artwork.
func _draw_tribute_badge(br: Vector2) -> void:
	var font := get_theme_default_font()
	var fs := 14
	var big := 26
	var gw := font.get_string_size("G", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var tw := font.get_string_size("T", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var word := font.get_string_size("TRIBUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w := gw + tw + word + 34.0
	var plate := Rect2(br - Vector2(w, 34.0), Vector2(w, 34.0))
	draw_rect(plate, Color(0.0, 0.0, 0.0, 0.8))
	draw_rect(plate, Color(0.92, 0.92, 0.95), false, 1.5)
	var base := plate.position + Vector2(12.0, 27.0)
	draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(-0.28, 1.0), base))
	draw_string(font, Vector2.ZERO, "G", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(0.16, 0.42, 0.95))
	draw_string(font, Vector2(gw - 1.0, 0.0), "T", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(0.92, 0.16, 0.16))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_line(plate.position + Vector2(gw + tw + 16.0, 7.0), plate.position + Vector2(gw + tw + 16.0, 27.0), Color(0.6, 0.6, 0.65), 1.0)
	draw_string(font, plate.position + Vector2(gw + tw + 24.0, 22.0), "TRIBUTE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 0.97))
	if inspired_by != "":
		_draw_origin_line(Vector2(br.x, plate.position.y - 4.0), "after " + inspired_by)


## Plate for a real circuit (D-078): a label and the circuit's real name, bottom right at `br`.
func _draw_origin(br: Vector2, label: String) -> void:
	var font := get_theme_default_font()
	var fs := 13
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 24.0
	var plate := Rect2(br - Vector2(w, 28.0), Vector2(w, 28.0))
	draw_rect(plate, Color(0.0, 0.0, 0.0, 0.8))
	draw_rect(plate, Color(0.92, 0.92, 0.95), false, 1.5)
	draw_string(font, plate.position + Vector2(12.0, 19.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.YELLOW)
	_draw_origin_line(Vector2(br.x, plate.position.y - 4.0), inspired_by)


## The original's name right-aligned above the badge, bottom right at `br`.
func _draw_origin_line(br: Vector2, text: String) -> void:
	var font := get_theme_default_font()
	var fs := 14
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box := Rect2(br - Vector2(w + 16.0, 22.0), Vector2(w + 16.0, 22.0))
	draw_rect(box, Color(0.0, 0.0, 0.0, 0.65))
	draw_string(font, box.position + Vector2(8.0, 16.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.95, 0.97))


## Lap length of a track's course (m), from its control points.
static func course_length(def: TrackDefinition) -> float:
	var o := TrackOutline.new()
	o.show_track(def)
	var l := o.length_m
	o.free()
	return l
