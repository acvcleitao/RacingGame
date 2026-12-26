class_name StoryMap
extends Control
## The story world map: a stylised ocean with blocky continents, the tour route as a dashed line and
## one marker per chapter (gold when finished, white when open, grey when locked). The selected
## chapter pulses.

var career: Career
var selected := 0

const OCEAN := Color(0.05, 0.12, 0.3)
const LAND := Color(0.16, 0.3, 0.2)
const COAST := Color(0.3, 0.5, 0.32)
## Blocky made-up continents in map units (0..1).
const LANDS := [
	[Vector2(0.04, 0.2), Vector2(0.2, 0.12), Vector2(0.3, 0.2), Vector2(0.34, 0.42), Vector2(0.26, 0.5), Vector2(0.36, 0.72), Vector2(0.24, 0.86), Vector2(0.16, 0.66), Vector2(0.06, 0.48)],
	[Vector2(0.4, 0.38), Vector2(0.54, 0.34), Vector2(0.58, 0.48), Vector2(0.54, 0.74), Vector2(0.44, 0.8), Vector2(0.38, 0.6)],
	[Vector2(0.5, 0.1), Vector2(0.72, 0.08), Vector2(0.9, 0.18), Vector2(0.94, 0.4), Vector2(0.86, 0.6), Vector2(0.74, 0.52), Vector2(0.62, 0.42), Vector2(0.52, 0.26)],
	[Vector2(0.78, 0.7), Vector2(0.9, 0.68), Vector2(0.94, 0.84), Vector2(0.82, 0.9)],
]

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, OCEAN)
	for gy in range(0, int(size.y), 24):
		draw_line(Vector2(0, gy), Vector2(size.x, gy), Color(1, 1, 1, 0.04))
	for gx in range(0, int(size.x), 24):
		draw_line(Vector2(gx, 0), Vector2(gx, size.y), Color(1, 1, 1, 0.04))
	for land in LANDS:
		var pts := PackedVector2Array()
		for p in land:
			pts.append(p * size)
		draw_colored_polygon(pts, LAND)
		pts.append(pts[0])
		draw_polyline(pts, COAST, 2.0)
	var chapters := Story.CHAPTERS
	for ci in chapters.size() - 1:
		var a: Vector2 = chapters[ci]["map"] * size
		var b: Vector2 = chapters[ci + 1]["map"] * size
		var open := career != null and Story.chapter_unlocked(career, ci + 1)
		var col := UiTheme.YELLOW if open else Color(0.6, 0.65, 0.8, 0.5)
		draw_dashed_line(a, b, col, 3.0, 10.0)
	var font := ThemeDB.fallback_font
	for ci in chapters.size():
		var p: Vector2 = chapters[ci]["map"] * size
		var done := career != null and Story.chapter_done(career, ci)
		var open := career != null and Story.chapter_unlocked(career, ci)
		var col := UiTheme.YELLOW if done else (Color.WHITE if open else Color(0.45, 0.48, 0.6))
		var radius := 10.0
		if ci == selected:
			radius = 12.0 + sin(_time * 5.0) * 2.0
			draw_circle(p, radius + 6.0, Color(col.r, col.g, col.b, 0.25))
		draw_circle(p, radius, Color(0.05, 0.05, 0.1))
		draw_circle(p, radius - 3.0, col)
		var label: String = "%d  %s" % [ci + 1, String(chapters[ci]["location"]).split(",")[0]]
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var lp := p + Vector2(-w * 0.5, -radius - 8.0)
		draw_string(font, lp + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0, 0, 0, 0.8))
		draw_string(font, lp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
