extends SceneTree
## Draws the trackside sponsor banner atlas (assets/env/banners.png) from BannerBrands: one strip per
## brand with its colours, an emblem, the name and the slogan. Needs a renderer (not --headless):
##   godot --path . -s res://tools/generate_banners.gd

const OUT := "res://assets/env/banners.png"


class Painter extends Control:
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for k in BannerBrands.BRANDS.size():
			var b: Array = BannerBrands.BRANDS[k]
			var r := BannerBrands.uv_rect(k)
			var o := Vector2(r.position.x * size.x, r.position.y * size.y)
			var w := float(BannerBrands.CELL.x)
			var h := float(BannerBrands.CELL.y)
			var bg: Color = b[2]
			var fg: Color = b[3]
			draw_rect(Rect2(o, Vector2(w, h)), bg)
			draw_rect(Rect2(o + Vector2(0, h - 5), Vector2(w, 5)), bg.darkened(0.35))
			draw_rect(Rect2(o, Vector2(w, 3)), bg.lightened(0.25))
			# emblem in a contrasting disc on the left
			var c := o + Vector2(34, h * 0.5)
			draw_circle(c, 25.0, fg)
			_emblem(String(b[4]), c, 19.0, bg)
			# name, bold by overdraw, then the slogan
			var name_size := 34
			var tw := font.get_string_size(String(b[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
			if tw > w - 80:
				name_size = int(name_size * (w - 80) / tw)
			for dx in [0.0, 1.0, 2.0]:
				draw_string(font, o + Vector2(70 + dx, 37), String(b[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, fg)
			draw_string(font, o + Vector2(71, 55), String(b[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, fg.lerp(bg, 0.15))
			# a slanted speed stripe on the right edge
			var x := o.x + w - 40
			draw_colored_polygon(PackedVector2Array([Vector2(x, o.y + h), Vector2(x + 14, o.y), Vector2(x + 22, o.y), Vector2(x + 8, o.y + h)]), fg.lerp(bg, 0.5))
			draw_colored_polygon(PackedVector2Array([Vector2(x + 14, o.y + h), Vector2(x + 28, o.y), Vector2(x + 36, o.y), Vector2(x + 22, o.y + h)]), fg.lerp(bg, 0.5))

	func _emblem(kind: String, c: Vector2, s: float, col: Color) -> void:
		match kind:
			"drop":
				draw_circle(c + Vector2(0, s * 0.25), s * 0.55, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.5, s * 0.1), c + Vector2(0, -s), c + Vector2(s * 0.5, s * 0.1)]), col)
			"ring":
				draw_arc(c, s * 0.7, 0.0, TAU, 32, col, s * 0.3)
			"star":
				_poly_star(c, s, s * 0.42, 5, col)
			"sun":
				draw_circle(c, s * 0.45, col)
				for a in 8:
					var d := Vector2.from_angle(a * TAU / 8.0)
					draw_line(c + d * s * 0.6, c + d * s, col, 3.0)
			"chevron":
				for k in 2:
					var y := -s * 0.4 + k * s * 0.55
					draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, y), c + Vector2(0, y + s * 0.4), c + Vector2(s * 0.8, y), c + Vector2(s * 0.8, y + s * 0.3), c + Vector2(0, y + s * 0.7), c + Vector2(-s * 0.8, y + s * 0.3)]), col)
			"bolt":
				draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.55, s * 0.1), c + Vector2(-s * 0.05, s * 0.1), c + Vector2(-s * 0.25, s), c + Vector2(s * 0.55, -s * 0.15), c + Vector2(s * 0.05, -s * 0.15)]), col)
			"diamond":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.75, 0), c + Vector2(0, s), c + Vector2(-s * 0.75, 0)]), col)
			"triangle":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.9), c + Vector2(s * 0.9, s * 0.7), c + Vector2(-s * 0.9, s * 0.7)]), col)
			"wave":
				for k in 3:
					var pts := PackedVector2Array()
					for t in 13:
						var x := -s + t * s / 6.0
						pts.append(c + Vector2(x, -s * 0.5 + k * s * 0.5 + sin(t * 0.9) * s * 0.18))
					draw_polyline(pts, col, 4.0)
			"crown":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.85, s * 0.6), c + Vector2(-s * 0.85, -s * 0.5), c + Vector2(-s * 0.4, 0), c + Vector2(0, -s * 0.8), c + Vector2(s * 0.4, 0), c + Vector2(s * 0.85, -s * 0.5), c + Vector2(s * 0.85, s * 0.6)]), col)
			"bars":
				for k in 3:
					var bh := s * (0.6 + k * 0.45)
					draw_rect(Rect2(c + Vector2(-s * 0.8 + k * s * 0.6, s * 0.75 - bh), Vector2(s * 0.42, bh)), col)
			"cup":
				draw_rect(Rect2(c + Vector2(-s * 0.6, -s * 0.3), Vector2(s * 0.95, s * 0.9)), col)
				draw_arc(c + Vector2(s * 0.45, s * 0.12), s * 0.28, -PI * 0.5, PI * 0.5, 12, col, 3.5)
				for k in 2:
					draw_line(c + Vector2(-s * 0.3 + k * s * 0.35, -s * 0.5), c + Vector2(-s * 0.15 + k * s * 0.35, -s * 0.95), col, 2.5)
			"heart":
				draw_circle(c + Vector2(-s * 0.36, -s * 0.2), s * 0.42, col)
				draw_circle(c + Vector2(s * 0.36, -s * 0.2), s * 0.42, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.76, -s * 0.05), c + Vector2(s * 0.76, -s * 0.05), c + Vector2(0, s * 0.85)]), col)
			"leaf":
				var pts := PackedVector2Array()
				for t in 17:
					var a := t * TAU / 16.0
					pts.append(c + Vector2(cos(a) * s * 0.45, sin(a) * s * 0.9).rotated(0.6))
				draw_colored_polygon(pts, col)
			"fish":
				var pts := PackedVector2Array()
				for t in 17:
					var a := t * TAU / 16.0
					pts.append(c + Vector2(cos(a) * s * 0.7 - s * 0.15, sin(a) * s * 0.38))
				draw_colored_polygon(pts, col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.45, 0), c + Vector2(s, -s * 0.45), c + Vector2(s, s * 0.45)]), col)
			_:
				draw_circle(c, s * 0.6, col)

	func _poly_star(c: Vector2, r_out: float, r_in: float, points: int, col: Color) -> void:
		var pts := PackedVector2Array()
		for k in points * 2:
			var a := -PI * 0.5 + k * PI / points
			pts.append(c + Vector2.from_angle(a) * (r_out if k % 2 == 0 else r_in))
		draw_colored_polygon(pts, col)


var _vp: SubViewport
var _frames := 0


func _initialize() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(BannerBrands.CELL.x * BannerBrands.COLUMNS, BannerBrands.CELL.y * BannerBrands.ROWS)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.transparent_bg = false
	var p := Painter.new()
	p.size = Vector2(_vp.size)
	_vp.add_child(p)
	root.add_child(_vp)


func _process(_d: float) -> bool:
	_frames += 1
	if _frames == 5:
		var img := _vp.get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path(OUT))
		print("saved ", OUT, " ", img.get_size())
		quit()
	return false
