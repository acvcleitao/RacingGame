extends SceneTree
## Paints each car's 512×512 texture atlas (CarSpec.texture_path) in a PS1-era style: baked shading,
## panel lines, glass reflections, lights, plates and multi-spoke rims, reduced to 15-bit colour with
## ordered dithering. Uses CarModel's layout and the car's BodyShape so details match the geometry.
## Run: godot --headless --path . -s res://tools/generate_car_texture.gd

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
## Detail positions along the car (z), derived from the shape and wheelbase.
var wheel_z: float
var nose: float
var tail: float
var door_front: float
var door_rear: float


func _initialize() -> void:
	var done := {}
	for file in DirAccess.get_files_at(CARS_DIR):
		if not file.ends_with(".tres"):
			continue
		var spec := load(CARS_DIR + "/" + file) as CarSpec
		if spec == null or done.has(spec.texture_path):
			continue
		done[spec.texture_path] = true
		_paint_car(spec)
	quit()


func _paint_car(spec: CarSpec) -> void:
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
	_paint_side()
	_paint_strip()
	_paint_wheel_face()
	_paint_tread()
	_fill(CarModel.UNDER_RECT, _matte(Color(0.05, 0.05, 0.055)))
	_fill(CarModel.PAINT_RECT, _paint(0.78))
	_fill(CarModel.BLACK_RECT, _matte(Color(0.06, 0.06, 0.065)))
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
