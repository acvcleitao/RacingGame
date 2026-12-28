extends SceneTree
## Paints each car's 512×512 texture atlas (CarSpec.texture_path) in a PS1-era style: baked shading,
## panel lines, glass reflections, lights, plates and multi-spoke rims, reduced to 15-bit colour with
## ordered dithering. Each car's style settings (lights, rims, livery) give it its own face.
## Uses CarModel's layout and the car's BodyShape so details match the geometry.
## Run: godot --headless --path . -s res://tools/generate_car_texture.gd [-- car_file_names...]

const CARS_DIR := "res://data/cars"
const PAINT := 1.0
const TRIM := 160.0 / 255.0
const GLASS := 96.0 / 255.0
const MATTE := 16.0 / 255.0
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var img: Image
var dist: PackedFloat32Array
var total: float
var lower_poly := PackedVector2Array()
var green_poly := PackedVector2Array()
var profile: PackedVector2Array
var shape: BodyShape
var cur: CarSpec
## Detail positions along the car (z), derived from the shape and wheelbase.
var wheel_z: float
var nose: float
var tail: float
var door_front: float
var door_rear: float


func _initialize() -> void:
	var done := {}
	var only := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at(CARS_DIR):
		if not file.ends_with(".tres") or (not only.is_empty() and not only.has(file.get_basename())):
			continue
		var spec := load(CARS_DIR + "/" + file) as CarSpec
		if spec == null or done.has(spec.texture_path):
			continue
		done[spec.texture_path] = true
		_paint_car(spec)
	quit()


func _paint_car(spec: CarSpec) -> void:
	cur = spec
	shape = spec.shape()
	profile = shape.profile
	wheel_z = spec.wheelbase * 0.5
	nose = shape.front_z()
	tail = shape.rear_z()
	door_front = profile[4].x + 0.08
	door_rear = profile[6].x - 0.2
	dist = shape.strip_distances()
	total = dist[dist.size() - 1]
	lower_poly = PackedVector2Array()
	green_poly = PackedVector2Array()
	for k in CarModel.LOWER_BODY:
		lower_poly.append(profile[k])
	for k in CarModel.GREENHOUSE:
		green_poly.append(profile[k])
	img = Image.create(512, 512, false, Image.FORMAT_RGBA8)
	img.fill(_paint(0.78))
	loft = shape.loft
	_sec_z = INF
	look = Looks.get_look(spec.resource_path.get_file().get_basename())
	if loft and not look.is_empty():
		_paint_loft3d()
	elif loft:
		_paint_loft()
	else:
		_paint_side()
		_paint_strip()
	_paint_wheel_face()
	_paint_tread()
	_fill(CarModel.UNDER_RECT, _matte(Color(0.05, 0.05, 0.055)))
	_fill(CarModel.PAINT_RECT, _paint(0.78))
	_fill(CarModel.BLACK_RECT, _matte(Color(0.06, 0.06, 0.065)))
	if bool(look.get("brushed", false)):
		_brush()
	_dither()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/cars"))
	var err := img.save_png(spec.texture_path)
	print("Saved %s (%s)" % [spec.texture_path, error_string(err)])


# --- Colour helpers ------------------------------------------------------------------------------

func _paint(g: float) -> Color:
	g = clampf(g, 0.0, 1.0)
	return Color(g, g, g, PAINT)


func _matte(c: Color) -> Color:
	return Color(c.r, c.g, c.b, MATTE)


func _trim(g: float) -> Color:
	g = clampf(g, 0.0, 1.0)
	return Color(g, g, g, TRIM)


func _glass(c: Color) -> Color:
	return Color(c.r, c.g, c.b, GLASS)


func _fill(r: Rect2, c: Color) -> void:
	img.fill_rect(Rect2i(r), c)


func _glass_color(q: float, top: float) -> Color:
	var base := Color(0.07, 0.10, 0.15).lerp(Color(0.16, 0.21, 0.28), top)
	var band := 1.0 - smoothstep(0.0, 0.09, absf(q - 0.62))
	var thin := 1.0 - smoothstep(0.0, 0.02, absf(q - 0.8))
	return base.lerp(Color(0.55, 0.64, 0.74), band * 0.85).lerp(Color(0.4, 0.48, 0.56), thin * 0.6)


# --- Side view -----------------------------------------------------------------------------------

func _paint_side() -> void:
	var r := CarModel.SIDE_RECT
	for py in int(r.size.y):
		for px in int(r.size.x):
			var z := lerpf(CarModel.SIDE_Z.x, CarModel.SIDE_Z.y, (px + 0.5) / r.size.x)
			var y := lerpf(CarModel.SIDE_Y.x, CarModel.SIDE_Y.y, (py + 0.5) / r.size.y)
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, _side(z, y))


func _top_edge(z: float) -> float:
	var pts := [profile[3], profile[4], profile[7], profile[8], profile[9]]
	if z <= pts[0].x:
		return pts[0].y
	for i in range(1, pts.size()):
		if z <= pts[i].x:
			return lerpf(pts[i - 1].y, pts[i].y, (z - pts[i - 1].x) / (pts[i].x - pts[i - 1].x))
	return pts[pts.size() - 1].y


func _side(z: float, y: float) -> Color:
	var pt := Vector2(z, y)
	for wz in [-wheel_z, wheel_z]:
		var d := pt.distance_to(Vector2(wz, 0.15))
		if d < CarModel.WHEEL_ARCH_RADIUS:
			return _matte(Color(0.02, 0.02, 0.025).lerp(Color(0.07, 0.07, 0.08), clampf((0.15 - y) * 2.0, 0.0, 1.0)))
		if d < CarModel.WHEEL_ARCH_RADIUS + 0.025:
			return _paint(0.4)
	if Geometry2D.is_point_in_polygon(pt, green_poly):
		return _greenhouse(z, y)
	if not Geometry2D.is_point_in_polygon(pt, lower_poly):
		return _paint(0.78)

	if y < 0.06:
		return _matte(Color(0.09, 0.09, 0.1))
	var top := _top_edge(z)
	var below := top - y
	var g := lerpf(0.5, 0.8, smoothstep(0.0, 0.3, y))
	if below < 0.045:
		g = 0.97
	elif below < 0.07:
		g = 0.88
	if absf(y - 0.3) < 0.006:
		g *= 0.65
	elif y > 0.306 and y < 0.32:
		g = minf(g + 0.12, 1.0)
	if (absf(z - door_front) < 0.0065 or absf(z - door_rear) < 0.0065) and y > 0.06 and below > 0.01:
		g = 0.28
	if (z < nose + 0.4 or z > tail - 0.35) and absf(y - 0.19) < 0.006:
		g = 0.32
	if absf(z - nose - 0.4) < 0.006 and y > 0.19 and below > 0.01:
		g = 0.32
	if absf(pt.distance_to(Vector2(wheel_z + 0.37, 0.44)) - 0.065) < 0.006:
		g = 0.32
	if z > door_rear - 0.22 and z < door_rear - 0.08 and y > 0.455 and y < 0.495:
		return _trim(lerpf(0.95, 0.55, (0.495 - y) / 0.04))
	if z > nose + 0.18 and z < nose + 0.3 and y > 0.3 and y < 0.345:
		return _matte(Color(1.0, 0.55, 0.1))
	if z > tail - 0.24 and z < tail - 0.12 and y > 0.3 and y < 0.345:
		return _matte(Color(0.8, 0.06, 0.05))
	return _livery_side(z, y, g)


## Livery colour with the body's baked shading (matte texels keep their own colour).
func _livery(g: float) -> Color:
	var c := cur.livery_color * clampf(g / 0.78, 0.0, 1.25)
	return _matte(Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0)))


func _livery_side(z: float, y: float, g: float) -> Color:
	match cur.livery:
		2:
			if absf(y - 0.24) < 0.035 or absf(y - 0.185) < 0.008:
				return _livery(g)
		3:
			if y < 0.215:
				return _livery(g)
			if absf(y - 0.222) < 0.006:
				return _matte(Color(0.06, 0.06, 0.07))
		4:
			var door := (door_front + door_rear) * 0.5
			var d := Vector2(z - door, y - 0.3).length()
			if d < 0.13:
				return _matte(Color(0.95, 0.95, 0.93)) if d < 0.105 else _matte(Color(0.05, 0.05, 0.06))
			if d < 0.14:
				return _livery(g)
		5:
			# Slash across the doors (clear of the front wheel arch), then a sill stripe to the tail.
			var c5 := (door_front + door_rear) * 0.5 + 0.42
			var u := z + y * 1.4
			if y > 0.1 and absf(u - c5) < 0.07 + (y - 0.1) * 0.2:
				return _livery(g)
			if y > 0.12 and y < 0.2 and z > c5 - 0.2:
				return _livery(g)
	return _paint(g)


func _edge_distance(pt: Vector2, a: Vector2, b: Vector2) -> float:
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	return absf((pt - a).dot(n))


func _greenhouse(z: float, y: float) -> Color:
	var pt := Vector2(z, y)
	var p4: Vector2 = profile[4]
	var p5: Vector2 = profile[5]
	var p6: Vector2 = profile[6]
	var p7: Vector2 = profile[7]
	var d_a := _edge_distance(pt, p4, p5)
	var d_roof := _edge_distance(pt, p5, p6)
	var d_c := _edge_distance(pt, p6, p7)
	var d_belt := _edge_distance(pt, p7, p4)
	if d_belt < 0.022:
		return _matte(Color(0.05, 0.05, 0.06))
	if d_a < 0.045 or d_roof < 0.05 or d_c < 0.13:
		return _paint(0.72 if d_roof < 0.05 else 0.8)
	if d_a < 0.06 or d_roof < 0.065 or d_c < 0.145:
		return _matte(Color(0.04, 0.04, 0.05))
	if z > door_rear - 0.22 and z < door_rear - 0.15:
		return _matte(Color(0.05, 0.05, 0.06))
	var top := clampf((y - 0.6) / 0.38, 0.0, 1.0)
	return _glass(_glass_color(z * 0.35 + y * 0.9 - 0.1, top))


# --- Wrap-around strip (nose, hood, glass, roof, tail) -------------------------------------------

func _paint_strip() -> void:
	var r := CarModel.STRIP_RECT
	for px in int(r.size.x):
		var s := (px + 0.5) / r.size.x * total
		var k := 0
		while k < dist.size() - 2 and s > dist[k + 1]:
			k += 1
		var seg_len := dist[k + 1] - dist[k]
		var t := (s - dist[k]) / seg_len
		var hw := lerpf(shape.half_width_at(k), shape.half_width_at(k + 1), t)
		for py in int(r.size.y):
			var xn := (py + 0.5) / r.size.y * 2.0 - 1.0
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, _strip(k, t, xn, seg_len, hw))


func _plate(xn: float, t: float, x0: float, t0: float, t1: float, hw: float, seg_len: float) -> Color:
	var mx := (absf(xn) - x0) * hw
	var mt := minf(t - t0, t1 - t) * seg_len
	if mx > -0.012 or mt < 0.012:
		return _matte(Color(0.15, 0.15, 0.17))
	var u := (xn / x0 + 1.0) * 0.5
	var v := (t - t0) / (t1 - t0)
	if v > 0.28 and v < 0.72 and u > 0.1 and u < 0.9:
		var cell := fposmod((u - 0.1) / 0.8 * 6.0, 1.0)
		var idx := int((u - 0.1) / 0.8 * 6.0)
		if idx != 2 and cell > 0.18 and cell < 0.82:
			return _matte(Color(0.12, 0.12, 0.16))
	return _matte(Color(0.93, 0.93, 0.88))


func _strip(k: int, t: float, xn: float, seg_len: float, hw: float) -> Color:
	var c := _strip_base(k, t, xn, seg_len, hw)
	if c.a < 0.99:
		return c
	var ax := absf(xn)
	var on_top := k in [CarModel.Seg.BUMPER_F, CarModel.Seg.LIGHTS_F, CarModel.Seg.HOOD, CarModel.Seg.ROOF, CarModel.Seg.TRUNK, CarModel.Seg.LIP_R, CarModel.Seg.TAIL]
	match cur.livery:
		1:
			if on_top and ax > 0.1 and ax < 0.3:
				return _livery(c.r)
		4:
			if on_top and ax < 0.2:
				return _livery(c.r)
		3:
			if k in [CarModel.Seg.BUMPER_F, CarModel.Seg.TAIL]:
				return _livery(c.r)
	return c


func _strip_base(k: int, t: float, xn: float, seg_len: float, hw: float) -> Color:
	var ax := absf(xn)
	var m := t * seg_len
	var x := xn * hw
	match k:
		CarModel.Seg.APRON_F:
			if ax < 0.5:
				return _matte(Color(0.03, 0.03, 0.035) if fposmod(x * 30.0, 1.0) < 0.5 else Color(0.08, 0.08, 0.09))
			return _matte(Color(0.1, 0.1, 0.11))
		CarModel.Seg.BUMPER_F:
			if ax < 0.2 and t > 0.18 and t < 0.82:
				return _plate(xn, t, 0.2, 0.18, 0.82, hw, seg_len)
			if ax > 0.28 and ax < 0.7 and t > 0.15 and t < 0.78:
				var mesh := (int(floor(x * 33.0)) + int(floor(m * 33.0))) % 2 == 0
				return _matte(Color(0.03, 0.03, 0.035) if mesh else Color(0.11, 0.11, 0.12))
			if ax > 0.76 and ax < 0.9 and t > 0.3 and t < 0.66:
				return _matte(Color(0.95, 0.9, 0.6))
			return _paint(lerpf(0.55, 0.75, t))
		CarModel.Seg.LIGHTS_F:
			if ax > 0.93 and t > 0.15 and t < 0.85:
				return _matte(Color(1.0, 0.6, 0.12))
			if cur.headlight_style != 0 and ax > 0.46:
				return _headlight(ax, t, hw, seg_len)
			if ax > 0.5 and t > 0.1 and t < 0.9:
				for cx in [0.62, 0.8]:
					var d := Vector2((ax - cx) * hw, (t - 0.5) * seg_len).length()
					if d < 0.042:
						return _matte(Color(1.0, 1.0, 0.97) if d < 0.016 else Color(0.82, 0.88, 0.95))
					if d < 0.052:
						return _matte(Color(0.55, 0.58, 0.62))
				return _matte(Color(0.3, 0.34, 0.4))
			if ax < 0.36 and t > 0.18 and t < 0.82:
				if Vector2(x, (t - 0.5) * seg_len).length() < 0.03:
					return _trim(0.95)
				return _matte(Color(0.14, 0.14, 0.15) if fposmod(m * 35.0, 1.0) < 0.4 else Color(0.02, 0.02, 0.025))
			return _paint(0.82)
		CarModel.Seg.HOOD:
			if m > seg_len - 0.07:
				return _matte(Color(0.05, 0.05, 0.06) if fposmod(x * 25.0, 1.0) < 0.7 else Color(0.11, 0.11, 0.12))
			if m < 0.014 or (ax > 0.9 and ax < 0.915):
				return _paint(0.34)
			if ax > 0.18 and ax < 0.42 and m > 0.72 and m < 0.84:
				return _matte(Color(0.04, 0.04, 0.05) if fposmod(m * 60.0, 1.0) < 0.55 else Color(0.15, 0.15, 0.16))
			var band := 1.0 - smoothstep(0.0, 0.25, absf(t - 0.55 - xn * 0.1))
			return _paint(0.8 + 0.08 * (1.0 - ax * ax) + band * 0.1)
		CarModel.Seg.WINDSCREEN:
			if ax > 0.9:
				return _paint(0.72)
			if ax > 0.86 or t < 0.04 or t > 0.95:
				return _matte(Color(0.04, 0.04, 0.05))
			var p := Vector2(xn, t * 1.6)
			for w in [[Vector2(-0.78, 0.13), Vector2(0.02, 0.32)], [Vector2(0.08, 0.13), Vector2(0.84, 0.29)]]:
				if Geometry2D.get_closest_point_to_segment(p, w[0], w[1]).distance_to(p) < 0.018:
					return _matte(Color(0.03, 0.03, 0.03))
			if ax < 0.08 and t > 0.8 and t < 0.92:
				return _matte(Color(0.06, 0.06, 0.07))
			return _glass(_glass_color(t * 0.9 + xn * 0.22, t))
		CarModel.Seg.ROOF:
			if ax > 0.94:
				return _paint(0.55)
			return _paint(0.8 + 0.17 * (1.0 - ax * ax))
		CarModel.Seg.REAR_GLASS:
			if ax > 0.9:
				return _paint(0.75)
			if ax > 0.85 or t < 0.04 or t > 0.95:
				return _matte(Color(0.04, 0.04, 0.05))
			if t < 0.1 and ax < 0.18:
				return _matte(Color(0.85, 0.08, 0.06))
			if ax < 0.75 and t > 0.2 and t < 0.88 and fposmod(m * 16.0, 1.0) < 0.08:
				return _glass(Color(0.24, 0.17, 0.13))
			return _glass(_glass_color(1.0 - t * 0.8 + xn * 0.2, 1.0 - t))
		CarModel.Seg.TRUNK:
			if m < 0.02 or (ax > 0.83 and ax < 0.845):
				return _paint(0.34)
			if t > 0.8 and t < 0.92 and ax < 0.07:
				return _trim(0.9)
			return _paint(0.84 + 0.08 * (1.0 - ax * ax))
		CarModel.Seg.LIP_R:
			return _paint(0.7)
		CarModel.Seg.TAIL:
			if cur.taillight_style != 0 and t > 0.06 and t < 0.4 and ax < 0.97:
				return _taillight(ax, t, hw, seg_len)
			if t > 0.06 and t < 0.4 and ax < 0.97:
				if ax > 0.93:
					return _matte(Color(1.0, 0.55, 0.1))
				if ax > 0.5:
					if ax < 0.56:
						return _matte(Color(0.92, 0.92, 0.9))
					for cx in [0.64, 0.83]:
						var d := Vector2((ax - cx) * hw, (t - 0.23) * seg_len).length()
						if d < 0.045:
							return _matte(Color(1.0, 0.25, 0.18) if d < 0.025 else Color(0.85, 0.08, 0.06))
						if d < 0.055:
							return _matte(Color(0.3, 0.02, 0.02))
					return _matte(Color(0.7, 0.04, 0.04))
				return _matte(Color(0.2, 0.03, 0.03) if fposmod(m * 40.0, 1.0) < 0.6 else Color(0.1, 0.01, 0.01))
			if ax < 0.22 and t > 0.44 and t < 0.74:
				return _plate(xn, t, 0.22, 0.44, 0.74, hw, seg_len)
			if t > 0.78:
				for cx in [-0.62, 0.62]:
					var d := Vector2((xn - cx) * hw, (t - 0.9) * seg_len).length()
					if d < 0.03:
						return _matte(Color(0.02, 0.02, 0.02))
					if d < 0.045:
						return _matte(Color(0.75, 0.75, 0.78))
				return _matte(Color(0.1, 0.1, 0.11))
			return _paint(0.74)
		CarModel.Seg.APRON_R:
			return _matte(Color(0.03, 0.03, 0.035) if fposmod(x * 12.0, 1.0) < 0.75 else Color(0.12, 0.12, 0.13))
	return _paint(0.78)


## Headlight styles 1-3 on the outer part of the light panel.
func _headlight(ax: float, t: float, hw: float, seg_len: float) -> Color:
	match cur.headlight_style:
		1:
			if ax > 0.52 and ax < 0.9 and t > 0.18 and t < 0.82:
				var edge := minf(minf(ax - 0.52, 0.9 - ax) * hw, minf(t - 0.18, 0.82 - t) * seg_len)
				if edge < 0.012:
					return _matte(Color(0.5, 0.52, 0.56))
				var hot := ax < 0.7 and absf(t - 0.5) < 0.18
				return _matte(Color(1.0, 1.0, 0.96) if hot else Color(0.84, 0.89, 0.95))
		2:
			if (absf(ax - 0.5) < 0.012 or absf(ax - 0.9) < 0.012) and t > 0.2 and t < 0.8:
				return _matte(Color(0.05, 0.05, 0.06))
			if ax > 0.5 and ax < 0.9 and (absf(t - 0.2) < 0.03 or absf(t - 0.8) < 0.03):
				return _matte(Color(0.05, 0.05, 0.06))
			if ax > 0.52 and ax < 0.88 and t > 0.62 and t < 0.76:
				return _matte(Color(0.95, 0.75, 0.3))
		3:
			if ax > 0.5 and ax < 0.92 and t > 0.36 and t < 0.64:
				return _matte(Color(1.0, 1.0, 0.97) if t > 0.44 and t < 0.56 else Color(0.7, 0.78, 0.88))
			if ax > 0.48 and ax < 0.94 and t > 0.3 and t < 0.7:
				return _matte(Color(0.08, 0.08, 0.1))
	return _paint(0.82)


## Tail light styles 1-3.
func _taillight(ax: float, t: float, hw: float, seg_len: float) -> Color:
	var red := Color(0.85, 0.08, 0.06)
	var hot := Color(1.0, 0.3, 0.22)
	var dark := Color(0.25, 0.02, 0.02)
	match cur.taillight_style:
		1:
			if t > 0.12 and t < 0.34:
				if absf(t - 0.23) < 0.04 and fposmod(ax * 9.0, 1.0) < 0.85:
					return _matte(hot)
				if ax > 0.42 and ax < 0.5:
					return _matte(Color(0.92, 0.92, 0.9))
				return _matte(red if ax > 0.22 else dark)
		2:
			for cx in [0.38, 0.58, 0.78]:
				if absf(ax - cx) < 0.075 and t > 0.12 and t < 0.34:
					var edge := minf(absf(absf(ax - cx) - 0.075) * hw, minf(t - 0.12, 0.34 - t) * seg_len)
					if edge < 0.01:
						return _matte(Color(0.2, 0.02, 0.02))
					return _matte(Color(1.0, 0.55, 0.1) if cx > 0.7 and t > 0.26 else (hot if cx < 0.45 else red))
		3:
			if ax > 0.68 and ax < 0.95 and t > 0.08 and t < 0.38:
				if t < 0.18:
					return _matte(Color(1.0, 0.55, 0.1))
				return _matte(hot if absf(ax - 0.81) < 0.05 else red)
			if ax > 0.66 and ax < 0.97 and t > 0.06 and t < 0.4:
				return _matte(Color(0.1, 0.1, 0.11))
	return _paint(0.74)


# --- Wheels --------------------------------------------------------------------------------------

func _paint_wheel_face() -> void:
	var r := CarModel.WHEEL_FACE_RECT
	var c := r.size * 0.5
	for py in int(r.size.y):
		for px in int(r.size.x):
			var p := (Vector2(px + 0.5, py + 0.5) - c) / c.x
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, _wheel_face(p))


func _wheel_face(p: Vector2) -> Color:
	var rr := p.length()
	var a := atan2(p.y, p.x)
	if rr > 0.97:
		return _matte(Color(0.04, 0.04, 0.04))
	if rr > 0.72:
		if rr > 0.82 and rr < 0.88:
			var arc := fposmod(a / TAU + 0.125, 0.5)
			if arc > 0.08 and arc < 0.17 and fposmod(a * 40.0, 1.0) < 0.55:
				return _matte(Color(0.34, 0.34, 0.34))
		return _matte(Color(0.09, 0.09, 0.095).lerp(Color(0.14, 0.14, 0.15), (rr - 0.72) / 0.25))
	if rr > 0.66:
		return _trim(0.95)
	match cur.rim_style:
		5:
			# Wide, bright five-spoke (90s sports car): solid-looking face with small dark windows.
			if rr > 0.15:
				var local := fposmod(a * 5.0 / TAU, 1.0) - 0.5
				var half := 0.26 - 0.1 * rr
				if absf(local) < half:
					return _trim(0.9 + 0.08 * signf(local) * (absf(local) / half))
				if rr > 0.6:
					return _trim(0.7)
				return _matte(Color(0.16, 0.16, 0.18).lerp(Color(0.3, 0.3, 0.32), (rr - 0.15) / 0.45))
			if rr > 0.11:
				return _trim(0.7)
			return _trim(0.98 if rr < 0.05 else 0.88)
		1:
			if rr > 0.18:
				var u := p.x + p.y
				var v := p.x - p.y
				if fposmod(u * 7.0, 1.0) < 0.22 or fposmod(v * 7.0, 1.0) < 0.22:
					return _trim(0.88)
				return _matte(Color(0.12, 0.12, 0.13))
			return _trim(0.97 if rr < 0.07 else 0.8)
		2:
			if rr > 0.24 and rr < 0.6:
				var swirl := fposmod((a + rr * 2.2) * 8.0 / TAU, 1.0)
				if swirl < 0.28:
					return _matte(Color(0.08, 0.08, 0.09))
			return _trim(0.9 - rr * 0.25)
		3:
			if rr > 0.34:
				for i in 6:
					var la := TAU * i / 6.0
					if p.distance_to(Vector2(cos(la), sin(la)) * 0.5) < 0.06:
						return _matte(Color(0.05, 0.05, 0.05))
				return _matte(Color(0.22, 0.22, 0.24).lerp(Color(0.3, 0.3, 0.32), rr))
			return _trim(0.98 if rr < 0.12 else 0.86)
		4:
			if rr > 0.16:
				var local := fposmod(a * 10.0 / TAU, 1.0) - 0.5
				if absf(local) < 0.13:
					return _trim(0.86 + 0.1 * signf(local))
				return _matte(Color(0.15, 0.15, 0.17))
			return _trim(0.95 if rr < 0.06 else 0.82)
	if rr > 0.2:
		var local := fposmod(a * 5.0 / TAU, 1.0) - 0.5
		var half := 0.1 + 0.1 * (0.66 - rr)
		if absf(local) < half:
			return _trim(0.8 + 0.18 * signf(local) * (absf(local) / half))
		return _matte(Color(0.2, 0.2, 0.22) if rr > 0.45 else Color(0.1, 0.1, 0.11))
	for i in 5:
		var la := TAU * (i + 0.5) / 5.0
		if p.distance_to(Vector2(cos(la), sin(la)) * 0.12) < 0.03:
			return _trim(0.45)
	return _trim(0.97 if rr < 0.06 else 0.85)


func _paint_tread() -> void:
	var r := CarModel.TREAD_RECT
	for py in int(r.size.y):
		for px in int(r.size.x):
			var u := (px + 0.5) / r.size.x
			var c := Color(0.1, 0.1, 0.105)
			if u < 0.06 or u > 0.94:
				c = Color(0.07, 0.07, 0.075)
			elif absf(u - 0.35) < 0.03 or absf(u - 0.65) < 0.03:
				c = Color(0.03, 0.03, 0.03)
			elif py % 12 < 2 and (u < 0.32 or u > 0.68):
				c = Color(0.05, 0.05, 0.05)
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, _matte(c))


# --- Brushed-metal paint: fine horizontal grain over the paint channel -----------------------------

func _brush() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7301
	var w := img.get_width()
	for y in img.get_height():
		var row := rng.randf_range(-0.05, 0.05)
		var seg := 0.0
		for x in w:
			if x % 24 == 0:
				seg = rng.randf_range(-0.03, 0.03)
			var c := img.get_pixel(x, y)
			if absf(c.a - PAINT) > 0.01:
				continue
			var k := 1.0 + row + seg
			img.set_pixel(x, y, Color(clampf(c.r * k, 0.0, 1.0), clampf(c.g * k, 0.0, 1.0), clampf(c.b * k, 0.0, 1.0), c.a))


## Distance used for the wheel-arch rings: round, or box-shaped for squared arches.
func _arch_d(pt: Vector2, wz: float) -> float:
	if loft.square_arches:
		return maxf(absf(pt.x - wz), pt.y - loft.arch_y)
	return pt.distance_to(Vector2(wz, loft.arch_y))


# --- PS1-style 15-bit colour with ordered dithering ------------------------------------------------

func _dither() -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var bias: float = (BAYER[(y % 4) * 4 + (x % 4)] / 16.0 - 0.47) * 0.9
			c.r = clampf(roundf(c.r * 31.0 + bias), 0.0, 31.0) / 31.0
			c.g = clampf(roundf(c.g * 31.0 + bias), 0.0, 31.0) / 31.0
			c.b = clampf(roundf(c.b * 31.0 + bias), 0.0, 31.0) / 31.0
			img.set_pixel(x, y, c)


# --- Lofted bodies (M16 car pass): side, top, front and rear drawings in CarLoft's layout ------------

var loft: CarLoft
var _sec_z := INF
var _sec := PackedVector2Array()


func _section(z: float) -> PackedVector2Array:
	if z != _sec_z:
		_sec_z = z
		_sec = loft.section(z, loft.wheel_z)
	return _sec


func _paint_view(r: Rect2, fn: Callable) -> void:
	for px in int(r.size.x):
		for py in int(r.size.y):
			var u := (px + 0.5) / r.size.x
			var v := (py + 0.5) / r.size.y
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, fn.call(u, v))


func _paint_loft() -> void:
	_paint_view(CarLoft.SIDE_RECT, func(u: float, v: float) -> Color:
		return _loft_side(lerpf(CarLoft.VIEW_Z.x, CarLoft.VIEW_Z.y, u), lerpf(CarLoft.VIEW_Y.x, CarLoft.VIEW_Y.y, v)))
	_paint_view(CarLoft.TOP_RECT, func(u: float, v: float) -> Color:
		return _loft_top(lerpf(CarLoft.VIEW_Z.x, CarLoft.VIEW_Z.y, u), lerpf(CarLoft.VIEW_X.x, CarLoft.VIEW_X.y, v)))
	_paint_view(CarLoft.FRONT_RECT, func(u: float, v: float) -> Color:
		return _loft_front(lerpf(CarLoft.VIEW_X.x, CarLoft.VIEW_X.y, u), lerpf(CarLoft.END_Y.x, CarLoft.END_Y.y, v)))
	_paint_view(CarLoft.REAR_RECT, func(u: float, v: float) -> Color:
		return _loft_rear(lerpf(CarLoft.VIEW_X.y, CarLoft.VIEW_X.x, u), lerpf(CarLoft.END_Y.x, CarLoft.END_Y.y, v)))


func _loft_door() -> Vector2:
	return Vector2(profile[4].x + 0.05, loft.door_end(shape) - 0.012)


## Side view at (z, y).
func _loft_side(z: float, y: float) -> Color:
	var sec := _section(z)
	var b := sec[0].y
	var sh := sec[3].y
	var be := sec[4].y
	var edge := sec[5].y
	var pt := Vector2(z, y)
	for wz in [-loft.wheel_z, loft.wheel_z]:
		var d := _arch_d(pt, wz)
		if d < loft.arch_radius:
			return _matte(Color(0.025, 0.025, 0.03))
		if d < loft.arch_radius + 0.02:
			return _paint(0.42)
		if d < loft.arch_radius + 0.035:
			return _paint(0.95)
	if y < b + 0.035:
		return _matte(Color(0.07, 0.07, 0.08))
	if y > edge + 0.01:
		return _paint(0.8)
	if loft.in_glass(z) and y > be:
		return _loft_glass(z, y, be, edge)
	var g := lerpf(0.48, 0.8, smoothstep(0.0, 0.42, y))
	if y > sh:
		g = 0.86
	if be - y < 0.03 and be - y > 0.0:
		g = 0.95
	if y > be:
		g = 0.9
	if absf(y - sh) < 0.006:
		g *= 0.72
	elif y > sh + 0.006 and y < sh + 0.02:
		g = minf(g + 0.1, 1.0)
	var door := _loft_door()
	var in_doors := z > door.x - 0.01 and z < door.y + 0.01
	if (absf(z - door.x) < 0.0065 or absf(z - door.y) < 0.0065) and y > b + 0.07 and y < be - 0.004:
		g = 0.26
	if in_doors and absf(y - (b + 0.07)) < 0.005:
		g = 0.3
	# Side skirt crease and darker sill.
	if absf(y - 0.13) < 0.005 and absf(z) < loft.wheel_z - loft.arch_radius - 0.02:
		g = 0.34
	# Bumper seams ahead of / behind the wheels.
	if (z < -loft.wheel_z - loft.arch_radius and absf(y - 0.33) < 0.005) or (z > loft.wheel_z + loft.arch_radius and absf(y - 0.37) < 0.005):
		g = 0.3
	if z > door.y - 0.27 and z < door.y - 0.14 and y > be - 0.075 and y < be - 0.05:
		return _trim(lerpf(0.95, 0.55, (be - 0.05 - y) / 0.025))
	if z > -0.95 and z < -0.87 and y > 0.47 and y < 0.5:
		return _matte(Color(1.0, 0.55, 0.12))
	if z < -2.08 and y > 0.2 and y < 0.27:
		return _matte(Color(1.0, 0.5, 0.1))
	if z > 2.07 and y > 0.42 and y < 0.47:
		return _matte(Color(0.75, 0.06, 0.05))
	if absf(pt.distance_to(Vector2(loft.wheel_z + 0.47, 0.6)) - 0.055) < 0.005:
		g = 0.32
	return _paint(g)


## Side glass: door window and quarter light with pillars and rubber.
func _loft_glass(z: float, y: float, be: float, edge: float) -> Color:
	var slope := (_section(z + 0.02)[5].y - _section(z - 0.02)[5].y) / 0.04
	_section(z)
	var perp := (edge - y) / sqrt(1.0 + slope * slope)
	if y - be < 0.018:
		return _matte(Color(0.05, 0.05, 0.06))
	if perp < 0.045:
		return _paint(0.84)
	if perp < 0.06:
		return _matte(Color(0.04, 0.04, 0.05))
	var door := _loft_door()
	var b_pillar := door.y - 0.1
	if z > b_pillar - 0.05 and z < b_pillar + 0.02:
		return _matte(Color(0.05, 0.05, 0.06))
	var q_end := loft.glass_z.y - 0.42 - (y - be) * 0.55
	if z > q_end + 0.015:
		return _paint(0.82)
	if z > q_end:
		return _matte(Color(0.04, 0.04, 0.05))
	var top := clampf((y - 0.66) / 0.36, 0.0, 1.0)
	return _glass(_glass_color(z * 0.35 + y * 0.9 - 0.1, top).darkened(0.4))


## Top view at (z, x).
func _loft_top(z: float, x: float) -> Color:
	var sec := _section(z)
	var ax := absf(x)
	var th := sec[5].x
	var hw := sec[3].x
	if ax > hw + 0.01:
		return _paint(0.8)
	var hood := Vector2(profile[3].x, profile[4].x)
	var trunk := Vector2(profile[7].x, profile[8].x)
	var g := 0.8 + 0.07 * (1.0 - clampf(ax / maxf(th, 0.1), 0.0, 1.0))
	if ax > th:
		g = 0.88
	# Headlight tops.
	if z < hood.x - 0.03 and ax > 0.34 and ax < 0.76:
		return _matte(Color(0.62, 0.66, 0.7).lerp(Color(0.85, 0.88, 0.9), clampf((ax - 0.34) / 0.4, 0.0, 1.0)))
	# Windscreen.
	if z > loft.glass_z.x and z < -0.12 and ax < th - 0.05:
		if z < loft.glass_z.x + 0.07:
			var wiper := absf((z - loft.glass_z.x - 0.035) - (ax - 0.25) * 0.12)
			if wiper < 0.008 and ax < 0.55:
				return _matte(Color(0.02, 0.02, 0.02))
			return _matte(Color(0.06, 0.06, 0.07))
		if ax > th - 0.065 or z > -0.15:
			return _matte(Color(0.04, 0.04, 0.05))
		var wz := absf((z - loft.glass_z.x - 0.12) - (ax - 0.2) * 0.15)
		if wz < 0.007 and ax < 0.5:
			return _matte(Color(0.03, 0.03, 0.03))
		return _glass(_glass_color(0.3 + z * 0.5 + ax * 0.4, 0.6).darkened(0.4))
	# Rear screen.
	if z > profile[6].x + 0.04 and z < trunk.x - 0.03 and ax < th - 0.07:
		if ax > th - 0.085 or z < profile[6].x + 0.06 or z > trunk.x - 0.05:
			return _matte(Color(0.04, 0.04, 0.05))
		var c := _glass_color(0.2 + z * 0.4 + ax * 0.3, 0.4).darkened(0.4)
		if fmod(z - profile[6].x, 0.06) < 0.006:
			c = c.darkened(0.25)
		return _glass(c)
	# Shut lines: bonnet and boot lid.
	var line := 0.005
	if z > hood.x and z < hood.y and (absf(ax - (th - 0.012)) < line or absf(z - hood.x - 0.01) < line or absf(z - hood.y + 0.012) < line):
		g = 0.28
	if z > trunk.x and z < trunk.y and (absf(ax - (th - 0.012)) < line or absf(z - trunk.x - 0.012) < line or absf(z - trunk.y + 0.01) < line):
		g = 0.28
	# Roof drip rails.
	if z > -0.12 and z < profile[6].x + 0.04 and absf(ax - (th - 0.01)) < 0.006:
		g = 0.5
	return _paint(g)


## Front view at (x, y): slanted lamps, narrow grille with our emblem, big lower intake.
func _loft_front(x: float, y: float) -> Color:
	var ax := absf(x)
	if y < 0.065:
		return _matte(Color(0.05, 0.05, 0.055))
	# Headlights, narrowing outwards.
	var lo := 0.375 + (ax - 0.3) * 0.07
	var hi := 0.505 - (ax - 0.3) * 0.1
	if ax > 0.29 and ax < 0.77 and y > lo - 0.012 and y < hi + 0.012:
		if ax < 0.3 or ax > 0.76 or y < lo or y > hi:
			return _matte(Color(0.03, 0.03, 0.035))
		if ax > 0.64:
			return _matte(Color(1.0, 0.6, 0.15).lerp(Color(0.9, 0.42, 0.08), (y - lo) / maxf(hi - lo, 0.01)))
		for cx in [0.38, 0.53]:
			var d := Vector2(ax - cx, y - (lo + hi) * 0.5).length()
			if d < 0.05:
				return _matte(Color(0.95, 0.96, 0.98) if d < 0.022 else Color(0.55, 0.6, 0.66).lerp(Color(0.8, 0.84, 0.88), d / 0.05))
		return _matte(Color(0.5, 0.55, 0.6).lerp(Color(0.75, 0.8, 0.84), (y - lo) / maxf(hi - lo, 0.01)))
	# Grille with a small chrome diamond emblem.
	if ax < 0.27 and y > 0.375 and y < 0.47:
		var dm := absf(x) / 0.035 + absf(y - 0.422) / 0.028
		if dm < 1.0:
			return _trim(0.95 if dm < 0.6 else 0.65)
		if ax > 0.255 or y < 0.385 or y > 0.46:
			return _trim(0.7)
		return _matte(Color(0.02, 0.02, 0.025) if int(y * 160.0) % 2 == 0 else Color(0.08, 0.08, 0.09))
	# Bumper: plate, intake, fog lamps.
	if ax < 0.17 and y > 0.255 and y < 0.315:
		if ax > 0.16 or y < 0.262 or y > 0.308:
			return _matte(Color(0.1, 0.1, 0.1))
		if y > 0.272 and y < 0.298 and int((x + 0.17) * 60.0) % 3 != 0 and ax < 0.13:
			return _matte(Color(0.1, 0.12, 0.16))
		return _matte(Color(0.92, 0.92, 0.88))
	if ax < 0.47 and y > 0.09 and y < 0.235:
		if ax > 0.455 or y < 0.1 or y > 0.225:
			return _matte(Color(0.02, 0.02, 0.02))
		var grid := (int((x + 1.0) * 70.0) + int(y * 70.0)) % 2 == 0
		return _matte(Color(0.03, 0.03, 0.035) if grid else Color(0.09, 0.09, 0.1))
	if ax > 0.52 and ax < 0.67 and y > 0.12 and y < 0.2:
		if ax < 0.53 or ax > 0.66 or y < 0.13 or y > 0.19:
			return _matte(Color(0.03, 0.03, 0.035))
		return _matte(Color(0.9, 0.88, 0.72).lerp(Color(1.0, 1.0, 0.92), (y - 0.13) / 0.06))
	var g := lerpf(0.58, 0.78, smoothstep(0.06, 0.34, y))
	if absf(y - 0.345) < 0.005:
		g = 0.3
	if y > 0.52:
		g = 0.86
	return _paint(g)


## Rear view at (x, y) (x is the car's own, so the drawing is mirrored): four round lamps.
func _loft_rear(x: float, y: float) -> Color:
	var ax := absf(x)
	if y < 0.1:
		var ex := Vector2(x + 0.46, y - 0.085).length()
		if ex < 0.04:
			return _matte(Color(0.02, 0.02, 0.02)) if ex < 0.028 else _trim(0.9)
		return _matte(Color(0.05, 0.05, 0.055))
	if y > 0.435 and y < 0.615 and ax < 0.745:
		for cx in [0.37, 0.6]:
			var d := Vector2(ax - cx, y - 0.525).length()
			if d < 0.082:
				if d > 0.07:
					return _trim(0.85)
				if d < 0.03:
					return _matte(Color(0.95, 0.3, 0.25) if cx > 0.5 else Color(0.92, 0.9, 0.85))
				return _matte(Color(0.75, 0.06, 0.05).lerp(Color(0.5, 0.02, 0.02), (d - 0.03) / 0.04))
		if ax < 0.08 and absf(y - 0.525) < 0.016:
			return _trim(0.9)
		if y < 0.445 or y > 0.605:
			return _trim(0.55)
		return _matte(Color(0.05, 0.05, 0.06))
	if ax < 0.22 and y > 0.255 and y < 0.405:
		if ax < 0.17 and y > 0.275 and y < 0.385:
			if ax > 0.16 or y < 0.282 or y > 0.378:
				return _matte(Color(0.1, 0.1, 0.1))
			if y > 0.3 and y < 0.35 and int((x + 0.17) * 60.0) % 3 != 0 and ax < 0.13:
				return _matte(Color(0.1, 0.12, 0.16))
			return _matte(Color(0.92, 0.92, 0.88))
		return _matte(Color(0.07, 0.07, 0.08))
	var g := lerpf(0.55, 0.76, smoothstep(0.1, 0.42, y))
	if absf(y - 0.42) < 0.005 or absf(y - 0.105) < 0.004:
		g = 0.3
	if y > 0.62:
		g = 0.86
	if ax > 0.44 and ax < 0.54 and y > 0.34 and y < 0.38:
		return _matte(Color(0.85, 0.85, 0.82))
	return _paint(g)


# --- Lofted bodies with a per-car look (car pass after the Skyrider) ----------------------------------
## Every texel of the four views is mapped to the point of the lofted body it lands on, so each car's
## painted details (lamps, grilles, vents, plates; tools/car_looks.gd) are placed once in car space and
## line up in whichever view a face is textured from, wrapping round corners on their own.

const Looks := preload("res://tools/car_looks.gd")
const FSTEP := 0.01
const NONE := Color(0, 0, 0, -1)
const PLANES := {"xy": 0, "zx": 1, "zy": 2}

var look := {}
var _dets: Array = [[], [], [], []]
var _fsec: Array = []
var _lnose := 0.0
var _ltail := 0.0
var _roof := Vector2.ZERO
var _hood := Vector2.ZERO
var _trunk := Vector2.ZERO
var _dlines: Array = []
var _pillars: Array = []
var _cpil: Array = []


func _paint_loft3d() -> void:
	_lnose = loft.stations[0]
	_ltail = loft.stations[loft.stations.size() - 1]
	_hood = Vector2(profile[3].x, profile[4].x)
	_trunk = Vector2(profile[7].x, profile[8].x)
	_roof = Vector2(profile[5].x, profile[6].x)
	var door := _loft_door()
	_dlines = [door.x, door.y]
	if look.has("door2"):
		_dlines.append(float(look["door2"]))
	_pillars = look.get("pillars", [[door.y - 0.115, 0.0, 0.035]])
	_cpil = look.get("cpillar", [loft.glass_z.y - 0.42, -0.55])
	_prep_details()
	_ssec.clear()
	for z in loft.stations:
		_ssec.append(loft.section(z, loft.wheel_z))
	_fsec.clear()
	var n := int(ceil((_ltail - _lnose) / FSTEP)) + 1
	for i in n:
		_fsec.append(_msec(minf(_lnose + i * FSTEP, _ltail)))
	var r := CarLoft.SIDE_RECT
	for px in int(r.size.x):
		var z := lerpf(CarLoft.VIEW_Z.x, CarLoft.VIEW_Z.y, (px + 0.5) / r.size.x)
		var on := z >= _lnose and z <= _ltail
		var sec := _msec(z) if on else PackedVector2Array()
		for py in int(r.size.y):
			var y := lerpf(CarLoft.VIEW_Y.x, CarLoft.VIEW_Y.y, (py + 0.5) / r.size.y)
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, _side3d(z, y, sec) if on else _paint(0.8))
	r = CarLoft.TOP_RECT
	for px in int(r.size.x):
		var z := lerpf(CarLoft.VIEW_Z.x, CarLoft.VIEW_Z.y, (px + 0.5) / r.size.x)
		var on := z >= _lnose and z <= _ltail
		var sec := _msec(z) if on else PackedVector2Array()
		for py in int(r.size.y):
			var x := lerpf(CarLoft.VIEW_X.x, CarLoft.VIEW_X.y, (py + 0.5) / r.size.y)
			var c := _paint(0.8)
			if on:
				var y := _y_range(sec, absf(x)).y
				if y > -INF:
					c = _top3d(Vector3(x, y, z), sec)
			img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, c)
	for front in [true, false]:
		r = CarLoft.FRONT_RECT if front else CarLoft.REAR_RECT
		var rows := int(r.size.y)
		for px in int(r.size.x):
			var u := (px + 0.5) / r.size.x
			var x := lerpf(CarLoft.VIEW_X.x, CarLoft.VIEW_X.y, u) if front else lerpf(CarLoft.VIEW_X.y, CarLoft.VIEW_X.x, u)
			var zs := _march(absf(x), rows, front)
			for py in rows:
				var y := lerpf(CarLoft.END_Y.x, CarLoft.END_Y.y, (py + 0.5) / rows)
				var c := _paint(0.8)
				if zs[py] < INF:
					var p := Vector3(x, y, zs[py])
					c = _end3d(p, front, _fsec[_fidx(p.z)])
				img.set_pixel(int(r.position.x) + px, int(r.position.y) + py, c)


## Look details, sorted per view, with their plane, bounding box and third-axis range resolved.
func _prep_details() -> void:
	_dets = [[], [], [], []]
	for src: Dictionary in look.get("details", []):
		var d := src.duplicate()
		d["pl"] = PLANES[String(src.get("pl", "xy"))]
		var bb := Rect2()
		if src.has("r"):
			var q: Array = src["r"]
			d["sh"] = 0
			bb = Rect2(q[0], q[2], q[1] - q[0], q[3] - q[2])
		elif src.has("e"):
			var q: Array = src["e"]
			d["sh"] = 1
			bb = Rect2(q[0] - q[2], q[1] - q[3], q[2] * 2.0, q[3] * 2.0)
		else:
			var q: Array = src["p"]
			var poly := PackedVector2Array()
			for k in range(0, q.size(), 2):
				poly.append(Vector2(q[k], q[k + 1]))
			d["sh"] = 2
			d["poly"] = poly
			bb = Rect2(poly[0], Vector2.ZERO)
			for pt in poly:
				bb = bb.expand(pt)
		d["bb"] = bb
		var rg := Vector2(-9.0, 9.0)
		if src.has("k"):
			rg = Vector2(src["k"][0], src["k"][1])
		elif d["pl"] == 0:
			rg = Vector2(_ltail - 0.4, 9.0) if String(src.get("end", "f")) == "r" else Vector2(-9.0, _lnose + 0.4)
		d["rg"] = rg
		d["signed"] = bool(src.get("signed", false))
		d["rim"] = float(src.get("rim", 0.0))
		d["rimc"] = _named(String(src.get("rf", "black")), 0.0, 0.0)
		var on := String(src.get("on", "stfr"))
		for view in 4:
			if on.contains("stfr"[view]):
				_dets[view].append(d)


var _ssec: Array = []


## The body's half section at z as the mesh has it: straight between the loft's stations.
func _msec(z: float) -> PackedVector2Array:
	var st := loft.stations
	for k in range(1, st.size()):
		if z <= st[k] or k == st.size() - 1:
			var t := clampf((z - st[k - 1]) / maxf(st[k] - st[k - 1], 1e-4), 0.0, 1.0)
			var a: PackedVector2Array = _ssec[k - 1]
			var b: PackedVector2Array = _ssec[k]
			var out := PackedVector2Array()
			for i in a.size():
				out.append(a[i].lerp(b[i], t))
			return out
	return _ssec[0]


func _fidx(z: float) -> int:
	return clampi(int(roundf((z - _lnose) / FSTEP)), 0, _fsec.size() - 1)


## Lowest and highest crossing of a half section with the vertical line at |x| = ax.
func _y_range(sec: PackedVector2Array, ax: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for k in 6:
		var a := sec[k]
		var b := sec[k + 1]
		if (a.x - ax) * (b.x - ax) <= 0.0 and absf(b.x - a.x) > 1e-6:
			var y := lerpf(a.y, b.y, (ax - a.x) / (b.x - a.x))
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return Vector2(lo, hi)


## Outermost x of a half section at height y (-1 when the section does not reach it).
func _x_at(sec: PackedVector2Array, y: float) -> float:
	var best := -1.0
	for k in 6:
		var a := sec[k]
		var b := sec[k + 1]
		if (a.y - y) * (b.y - y) <= 0.0 and absf(b.y - a.y) > 1e-6:
			best = maxf(best, lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)))
	return best


## For an end view column at |x| = ax: the z where each row first meets the body (INF: misses it).
func _march(ax: float, rows: int, front: bool) -> PackedFloat32Array:
	var zs := PackedFloat32Array()
	zs.resize(rows)
	zs.fill(INF)
	var left := rows
	var n := _fsec.size()
	var span := CarLoft.END_Y.x - CarLoft.END_Y.y
	for s in n:
		var i := s if front else n - 1 - s
		var z := minf(_lnose + i * FSTEP, _ltail)
		if (front and z > 0.6) or (not front and z < -0.6):
			break
		var yr := _y_range(_fsec[i], ax)
		if yr.x > yr.y:
			continue
		var p0 := maxi(0, int(ceil((CarLoft.END_Y.x - yr.y) / span * rows - 0.5)))
		var p1 := mini(rows - 1, int(floor((CarLoft.END_Y.x - yr.x) / span * rows - 0.5)))
		for py in range(p0, p1 + 1):
			if zs[py] == INF:
				zs[py] = z
				left -= 1
		if left <= 0:
			break
	return zs


func _details(p: Vector3, view: int) -> Color:
	for d: Dictionary in _dets[view]:
		var xx: float = p.x if d["signed"] else absf(p.x)
		var a: float
		var b: float
		var c: float
		match d["pl"]:
			0:
				a = xx
				b = p.y
				c = p.z
			1:
				a = p.z
				b = xx
				c = p.y
			_:
				a = p.z
				b = p.y
				c = xx
		var rg: Vector2 = d["rg"]
		if c < rg.x or c > rg.y:
			continue
		var bb: Rect2 = d["bb"]
		if a < bb.position.x or a > bb.end.x or b < bb.position.y or b > bb.end.y:
			continue
		var e := 0.0
		match d["sh"]:
			0:
				e = minf(minf(a - bb.position.x, bb.end.x - a), minf(b - bb.position.y, bb.end.y - b))
			1:
				var hs := bb.size * 0.5
				var q := Vector2((a - bb.position.x - hs.x) / hs.x, (b - bb.position.y - hs.y) / hs.y)
				var l := q.length()
				if l > 1.0:
					continue
				e = (1.0 - l) * minf(hs.x, hs.y)
			_:
				var pt := Vector2(a, b)
				var poly: PackedVector2Array = d["poly"]
				if not Geometry2D.is_point_in_polygon(pt, poly):
					continue
				e = INF
				for k in poly.size():
					e = minf(e, Geometry2D.get_closest_point_to_segment(pt, poly[k], poly[(k + 1) % poly.size()]).distance_to(pt))
		if e < d["rim"]:
			return d["rimc"]
		var u := (a - bb.position.x) / maxf(bb.size.x, 1e-4)
		var v := (b - bb.position.y) / maxf(bb.size.y, 1e-4)
		return _fill3d(d, u, v, a, b)
	return NONE


## Plain named colours for detail fills and rims.
func _named(f: String, u: float, v: float) -> Color:
	match f:
		"black":
			return _matte(Color(0.03, 0.03, 0.035))
		"dark":
			return _matte(Color(0.1, 0.1, 0.11))
		"grey":
			return _matte(Color(0.3, 0.31, 0.33))
		"chrome":
			return _matte(Color(0.55, 0.57, 0.6).lerp(Color(0.92, 0.93, 0.95), v))
		"amber":
			return _matte(Color(0.9, 0.42, 0.08).lerp(Color(1.0, 0.62, 0.16), v))
		"white":
			return _matte(Color(0.88, 0.88, 0.85).lerp(Color(0.97, 0.97, 0.95), v))
		"redd":
			return _matte(Color(0.3, 0.03, 0.03).lerp(Color(0.45, 0.05, 0.05), v))
		"fog":
			return _matte(Color(0.9, 0.88, 0.72).lerp(Color(1.0, 1.0, 0.92), v))
		"glass":
			return _glass(_glass_color(0.3 + u * 0.3 + v * 0.4, v).darkened(0.35))
		"paint":
			return _paint(0.82)
	return _matte(Color(1, 0, 1))


func _fill3d(d: Dictionary, u: float, v: float, a: float, b: float) -> Color:
	var f := String(d.get("f", "black"))
	var bb: Rect2 = d["bb"]
	var n := int(d.get("n", 0))
	match f:
		"paint":
			return _paint(float(d.get("g", 0.82)))
		"livery":
			return _livery(float(d.get("g", 0.8)))
		"head", "proj", "red":
			var base: Color
			if f == "head":
				base = Color(0.5, 0.55, 0.6).lerp(Color(0.8, 0.84, 0.89), v)
			elif f == "proj":
				base = Color(0.12, 0.13, 0.15).lerp(Color(0.3, 0.33, 0.37), v)
			else:
				base = Color(0.55, 0.03, 0.03).lerp(Color(0.85, 0.08, 0.06), v)
			if n > 0:
				var w := bb.size.x
				var h := bb.size.y
				var pr: float = d.get("pod", minf(w / n, h) * 0.42)
				for i in n:
					var c := Vector2(bb.position.x + (i + 0.5) / n * w, bb.position.y + h * 0.5)
					var dd := Vector2(a, b).distance_to(c)
					if dd < pr:
						if f == "red":
							return _matte(Color(1.0, 0.3, 0.22) if dd < pr * 0.45 else Color(0.8, 0.07, 0.05).lerp(Color(0.5, 0.02, 0.02), dd / pr))
						if dd < pr * 0.42:
							return _matte(Color(0.97, 0.97, 1.0))
						return _matte(Color(0.55, 0.6, 0.66).lerp(Color(0.85, 0.88, 0.92), dd / pr))
					if dd < pr + 0.008:
						return _trim(0.6) if f != "red" else _matte(Color(0.3, 0.02, 0.02))
			var bars := int(d.get("bars", 0))
			if bars > 0 and fposmod(v * bars, 1.0) < 0.22:
				return _matte(base.darkened(0.6))
			var vb := int(d.get("vbars", 0))
			if vb > 0 and fposmod(u * vb, 1.0) < 0.12:
				return _matte(base.darkened(0.6))
			return _matte(base)
		"slats", "vslats":
			var pitch := float(d.get("pitch", 0.016))
			var t := (b if f == "slats" else a) / pitch
			return _matte(Color(0.02, 0.02, 0.025) if fposmod(t, 1.0) < 0.55 else Color(0.13, 0.13, 0.14))
		"grid":
			var pitch := float(d.get("pitch", 0.03))
			if fposmod(a / pitch, 1.0) < 0.2 or fposmod(b / pitch, 1.0) < 0.2:
				return _matte(Color(0.62, 0.64, 0.67).lerp(Color(0.9, 0.91, 0.93), v))
			return _matte(Color(0.03, 0.03, 0.035))
		"mesh":
			var pitch := float(d.get("pitch", 0.014))
			var chk := (int(floor(a / pitch)) + int(floor(b / pitch))) % 2 == 0
			return _matte(Color(0.03, 0.03, 0.035) if chk else Color(0.1, 0.1, 0.11))
		"vent":
			var pitch := float(d.get("pitch", 0.022))
			return _matte(Color(0.2, 0.2, 0.22) if fposmod(b / pitch, 1.0) < 0.3 else Color(0.03, 0.03, 0.035))
		"plate":
			if v > 0.28 and v < 0.72 and u > 0.1 and u < 0.9:
				var cell := fposmod((u - 0.1) / 0.8 * 6.0, 1.0)
				var idx := int((u - 0.1) / 0.8 * 6.0)
				if idx != 2 and cell > 0.18 and cell < 0.82:
					return _matte(Color(0.12, 0.12, 0.16))
			return _matte(Color(0.93, 0.93, 0.88))
		"fabric":
			return _fabric(a)
	return _named(f, u, v)


func _fabric(a: float) -> Color:
	if fposmod(a, 0.24) < 0.007:
		return _matte(Color(0.05, 0.05, 0.055))
	return _matte(Color(0.13, 0.13, 0.14))


func _side3d(z: float, y: float, sec: PackedVector2Array) -> Color:
	var pt := Vector2(z, y)
	for wz in [-loft.wheel_z, loft.wheel_z]:
		var d := _arch_d(pt, wz)
		if d < loft.arch_radius:
			return _matte(Color(0.025, 0.025, 0.03))
		if d < loft.arch_radius + 0.02:
			return _paint(0.42)
		if d < loft.arch_radius + 0.035:
			return _paint(0.95)
	var x := _x_at(sec, y)
	if x < 0.0:
		return _paint(0.8)
	var dc := _details(Vector3(x, y, z), 0)
	if dc.a >= 0.0:
		return dc
	var b := sec[0].y
	var sh := sec[3].y
	var be := sec[4].y
	var ed := sec[5].y
	if y < b + 0.035:
		return _matte(Color(0.07, 0.07, 0.08))
	if loft.in_glass(z) and y > be:
		return _glass3d(z, y, be, ed)
	var g := lerpf(0.48, 0.8, smoothstep(0.0, 0.42, y))
	if y > sh:
		g = 0.86
	if be - y < 0.03 and be - y > 0.0:
		g = 0.95
	if y > be:
		g = 0.9
	if absf(y - sh) < 0.006:
		g *= 0.72
	elif y > sh + 0.006 and y < sh + 0.02:
		g = minf(g + 0.1, 1.0)
	for lz: float in _dlines:
		if absf(z - lz) < 0.0065 and y > b + 0.07 and y < be - 0.004:
			g = 0.26
	if z > _dlines[0] - 0.01 and z < _dlines[_dlines.size() - 1] + 0.01 and absf(y - (b + 0.07)) < 0.005:
		g = 0.3
	if absf(y - float(look.get("sill_y", 0.13))) < 0.005 and absf(z) < loft.wheel_z - loft.arch_radius - 0.02:
		g = 0.34
	if (z < -loft.wheel_z - loft.arch_radius and absf(y - float(look.get("seam_f", 0.33))) < 0.005) or (z > loft.wheel_z + loft.arch_radius and absf(y - float(look.get("seam_r", 0.37))) < 0.005):
		g = 0.3
	for k in range(1, _dlines.size()):
		var de: float = _dlines[k]
		if z > de - 0.27 and z < de - 0.14 and y > be - 0.075 and y < be - 0.05:
			return _trim(lerpf(0.95, 0.55, (be - 0.05 - y) / 0.025))
	var fuel: Array = look.get("fuel", [loft.wheel_z + 0.47, 0.6])
	if not fuel.is_empty() and absf(pt.distance_to(Vector2(fuel[0], fuel[1])) - 0.055) < 0.005:
		g = 0.32
	match cur.livery:
		2:
			var sy := float(look.get("stripe_y", 0.4))
			if absf(y - sy) < 0.035 or absf(y - sy + 0.055) < 0.008:
				return _livery(g)
		3:
			var ty := float(look.get("tone_y", b + 0.2))
			if y < ty:
				return _livery(g)
			if absf(y - ty - 0.007) < 0.005:
				return _matte(Color(0.06, 0.06, 0.07))
		4:
			var dd := Vector2(z - (_dlines[0] + _dlines[1]) * 0.5, y - (b + be) * 0.5).length()
			if dd < 0.13:
				return _matte(Color(0.95, 0.95, 0.93)) if dd < 0.105 else _matte(Color(0.05, 0.05, 0.06))
			if dd < 0.14:
				return _livery(g)
		5:
			# Slash across the doors (clear of the front wheel arch), then a sill stripe to the tail.
			var c5: float = (_dlines[0] + _dlines[1]) * 0.5 + 0.42
			var uu := z + y * 1.4
			if y > b + 0.12 and y < be - 0.02 and absf(uu - c5) < 0.07 + (y - 0.1) * 0.2:
				return _livery(g)
			if y > b + 0.14 and y < b + 0.22 and z > c5 - 0.2:
				return _livery(g)
	return _paint(g)


## Side glass: door window and quarter light with pillars and rubber (pillar layout from the look).
func _glass3d(z: float, y: float, be: float, ed: float) -> Color:
	var i := _fidx(z)
	var s0: PackedVector2Array = _fsec[maxi(i - 2, 0)]
	var s1: PackedVector2Array = _fsec[mini(i + 2, _fsec.size() - 1)]
	var slope := (s1[5].y - s0[5].y) / 0.04
	var perp := (ed - y) / sqrt(1.0 + slope * slope)
	var fab := String(look.get("roof", "")) == "fabric"
	var frame := _fabric(z) if fab else _paint(0.84)
	var dark := _matte(Color(0.04, 0.04, 0.05))
	if y - be < 0.018:
		return _matte(Color(0.05, 0.05, 0.06))
	if perp < 0.045:
		return frame
	if perp < 0.06:
		return dark
	for pl: Array in _pillars:
		if absf(z - (pl[0] + (y - be) * pl[1])) < pl[2]:
			return dark
	var q_end: float = _cpil[0] + (y - be) * _cpil[1]
	if z > q_end + 0.015:
		return _fabric(z) if fab else _paint(0.82)
	if z > q_end:
		return dark
	var top := clampf((y - 0.66) / 0.36, 0.0, 1.0)
	return _glass(_glass_color(z * 0.35 + y * 0.9 - 0.1, top).darkened(0.4))


## Windscreen and rear screen (seen from above or from the ends). The end views find the body in
## 1 cm steps along the car, too coarse for an upright screen, so there the wipers and frame are placed
## by height instead (`along` maps it back to a position along the screen).
func _screens(p: Vector3, sec: PackedVector2Array, along: bool = false) -> Color:
	var z := p.z
	var ax := absf(p.x)
	var th: float = sec[5].x
	var dark := _matte(Color(0.04, 0.04, 0.05))
	var ws := Vector2(loft.glass_z.x, _roof.x - 0.02)
	if along and z > ws.x and z < ws.y:
		var y0 := CarLoft.value(loft.top, ws.x)
		var y1 := CarLoft.value(loft.top, ws.y)
		z = lerpf(ws.x, ws.y, clampf((p.y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0))
	var rs0 := Vector2(_roof.y + 0.02, loft.glass_z.y)
	if along and z > rs0.x and z < rs0.y:
		var y2 := CarLoft.value(loft.top, rs0.x)
		var y3 := CarLoft.value(loft.top, rs0.y)
		z = lerpf(rs0.x, rs0.y, clampf((y2 - p.y) / maxf(y2 - y3, 0.01), 0.0, 1.0))
	if z > ws.x and z < ws.y and ax < th - 0.05:
		if z < ws.x + 0.07:
			var wiper := absf((z - ws.x - 0.035) - (ax - 0.25) * 0.12)
			if wiper < 0.008 and ax < 0.55:
				return _matte(Color(0.02, 0.02, 0.02))
			return _matte(Color(0.06, 0.06, 0.07))
		if ax > th - 0.065 or z > ws.y - 0.03:
			return dark
		var wz := absf((z - ws.x - 0.12) - (ax - 0.2) * 0.15)
		if wz < 0.007 and ax < 0.5 and not along:
			return _matte(Color(0.03, 0.03, 0.03))
		return _glass(_glass_color(0.3 + z * 0.5 + ax * 0.4, 0.6).darkened(0.4))
	var rs := Vector2(_roof.y + 0.02, loft.glass_z.y)
	if z > rs.x and z < rs.y and ax < th - 0.07 and p.y > sec[4].y:
		var fab := String(look.get("roof", "")) == "fabric"
		if ax > th - 0.085 or z < rs.x + 0.02 or z > rs.y - 0.03:
			return _fabric(z) if fab else dark
		if fab and (ax > th * 0.62 or z < rs.x + 0.12 or z > rs.y - 0.1):
			return _fabric(z)
		var c := _glass_color(0.2 + z * 0.4 + ax * 0.3, 0.4).darkened(0.4)
		if not fab and fmod(z - rs.x, 0.06) < 0.006:
			c = c.darkened(0.25)
		return _glass(c)
	return NONE


func _top3d(p: Vector3, sec: PackedVector2Array) -> Color:
	var dc := _details(p, 1)
	if dc.a >= 0.0:
		return dc
	var z := p.z
	var ax := absf(p.x)
	var th := sec[5].x
	var g := 0.8 + 0.07 * (1.0 - clampf(ax / maxf(th, 0.1), 0.0, 1.0))
	if ax > th:
		g = 0.88
		if loft.in_glass(z) and p.y > sec[4].y + 0.005:
			return _glass3d(z, p.y, sec[4].y, sec[5].y)
	var gl := _screens(p, sec)
	if gl.a >= 0.0:
		return gl
	var roof := String(look.get("roof", ""))
	if roof != "" and z > _roof.x - 0.02 and z < _roof.y + 0.02 and ax < th - 0.01:
		match roof:
			"fabric":
				return _fabric(z)
			"black":
				return _matte(Color(0.05, 0.05, 0.06).lerp(Color(0.16, 0.17, 0.19), 1.0 - ax / th))
			"targa":
				if z > _roof.x + 0.04 and z < _roof.y - 0.1 and ax > 0.06 and ax < th - 0.07:
					return _glass(_glass_color(0.3 + z * 0.4 + ax * 0.3, 0.5).darkened(0.5))
	var line := 0.005
	if z > _hood.x and z < _hood.y and (absf(ax - (th - 0.012)) < line or absf(z - _hood.x - 0.01) < line or absf(z - _hood.y + 0.012) < line):
		g = 0.28
	if z > _trunk.x and z < _trunk.y and (absf(ax - (th - 0.012)) < line or absf(z - _trunk.x - 0.012) < line or absf(z - _trunk.y + 0.01) < line):
		g = 0.28
	if z > _roof.x - 0.02 and z < _roof.y + 0.04 and absf(ax - (th - 0.01)) < 0.006:
		g = 0.5
	match cur.livery:
		1:
			if ax > 0.1 and ax < 0.3:
				return _livery(g)
		4:
			if ax < 0.2:
				return _livery(g)
	return _paint(g)


func _end3d(p: Vector3, front: bool, sec: PackedVector2Array) -> Color:
	var dc := _details(p, 2 if front else 3)
	if dc.a >= 0.0:
		return dc
	var y := p.y
	var ax := absf(p.x)
	if y < (0.065 if front else 0.1):
		return _matte(Color(0.05, 0.05, 0.055))
	var gl := _screens(p, sec, true)
	if gl.a >= 0.0:
		return gl
	if loft.in_glass(p.z) and y > sec[4].y + 0.01:
		return _glass(_glass_color(0.4 + y * 0.5, 0.5).darkened(0.5))
	var g := lerpf(0.58 if front else 0.55, 0.78 if front else 0.76, smoothstep(0.06, 0.34, y))
	var seam := float(look.get("fseam" if front else "rseam", 0.345 if front else 0.42))
	if absf(y - seam) < 0.005:
		g = 0.3
	if y > CarLoft.value(loft.top, p.z) - 0.06:
		g = 0.86
	match cur.livery:
		1:
			if ax > 0.1 and ax < 0.3 and y > seam:
				return _livery(g)
		3:
			if y < float(look.get("tone_y", 0.2)):
				return _livery(g)
	return _paint(g)
