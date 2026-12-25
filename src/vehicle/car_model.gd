class_name CarModel
extends RefCounted
## Textured low-poly car in the spirit of PS1-era racing games: a side profile extruded across the
## car's width (narrower at the roof), UV-mapped onto a single 512×512 texture atlas. The atlas is
## painted by tools/generate_car_texture.gd using the same layout constants, so painted details line
## up with the geometry. Body paint and wheel rims are tinted per car by the car_paint shader.

const ATLAS_SIZE := 512.0
const SIDE_RECT := Rect2(0, 0, 512, 160)
const STRIP_RECT := Rect2(0, 160, 512, 160)
const WHEEL_FACE_RECT := Rect2(0, 320, 192, 192)
const TREAD_RECT := Rect2(192, 320, 64, 192)
const UNDER_RECT := Rect2(256, 320, 32, 32)
const PAINT_RECT := Rect2(288, 320, 32, 32)
const BLACK_RECT := Rect2(320, 320, 32, 32)

## World range covered by SIDE_RECT: z from front to back, y from top to bottom (car-local metres).
const SIDE_Z := Vector2(-2.2, 2.2)
const SIDE_Y := Vector2(1.12, -0.26)

## Side silhouette (z, y), front bottom → over the roof → rear bottom. Car faces -Z.
const PROFILE := [
	Vector2(-2.02, -0.04), Vector2(-2.10, 0.08), Vector2(-2.12, 0.30), Vector2(-2.02, 0.44),
	Vector2(-0.80, 0.58), Vector2(-0.12, 0.98), Vector2(0.62, 0.99), Vector2(1.38, 0.66),
	Vector2(2.02, 0.62), Vector2(2.10, 0.52), Vector2(2.08, 0.06), Vector2(2.00, -0.04)]
## Plan-view width factor per profile point (rounds off nose and tail).
const WIDTH_FACTOR := [0.90, 0.93, 0.95, 0.96, 1.0, 1.0, 1.0, 1.0, 0.97, 0.95, 0.93, 0.90]
const HALF_WIDTH := 0.85
const ROOF_HALF_WIDTH := 0.66
## Profile indices bounding the glasshouse (cowl, roof front, roof rear, rear deck).
const GREENHOUSE := [4, 5, 6, 7]
const LOWER_BODY := [0, 1, 2, 3, 4, 7, 8, 9, 10, 11]
const WHEEL_ARCH_RADIUS := 0.40

## Segment names along the strip that wraps nose → roof → tail (index i joins PROFILE[i] and [i+1]).
enum Seg { APRON_F, BUMPER_F, LIGHTS_F, HOOD, WINDSCREEN, ROOF, REAR_GLASS, TRUNK, LIP_R, TAIL, APRON_R }

static var _materials: Dictionary = {}


static func half_width(i: int) -> float:
	if i == 5 or i == 6:
		return ROOF_HALF_WIDTH
	return HALF_WIDTH * WIDTH_FACTOR[i]


## Cumulative arc length at each profile point along the wrapping strip (bottom excluded).
static func strip_distances() -> PackedFloat32Array:
	var d := PackedFloat32Array([0.0])
	for i in PROFILE.size() - 1:
		d.append(d[i] + (PROFILE[i + 1] - PROFILE[i]).length())
	return d


static func side_uv(z: float, y: float) -> Vector2:
	var u := (z - SIDE_Z.x) / (SIDE_Z.y - SIDE_Z.x)
	var v := (y - SIDE_Y.x) / (SIDE_Y.y - SIDE_Y.x)
	return (SIDE_RECT.position + Vector2(u, v) * SIDE_RECT.size) / ATLAS_SIZE


static func strip_uv(s: float, total: float, xn: float) -> Vector2:
	var p := STRIP_RECT.position + Vector2(s / total, xn * 0.5 + 0.5) * STRIP_RECT.size
	return p / ATLAS_SIZE


static func rect_center_uv(r: Rect2) -> Vector2:
	return (r.position + r.size * 0.5) / ATLAS_SIZE


static func material(texture_path: String) -> ShaderMaterial:
	if _materials.has(texture_path):
		return _materials[texture_path]
	var m := ShaderMaterial.new()
	m.shader = load("res://src/vehicle/car_paint.gdshader")
	m.set_shader_parameter("atlas", load(texture_path))
	_materials[texture_path] = m
	return m


static func build_body(parent: Node3D, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0.0, 0.45, 0.0)
	var dist := strip_distances()
	var total := dist[dist.size() - 1]

	for i in PROFILE.size() - 1:
		var a: Vector2 = PROFILE[i]
		var b: Vector2 = PROFILE[i + 1]
		var ha := half_width(i)
		var hb := half_width(i + 1)
		var la := Vector3(-ha, a.y, a.x)
		var ra := Vector3(ha, a.y, a.x)
		var lb := Vector3(-hb, b.y, b.x)
		var rb := Vector3(hb, b.y, b.x)
		_quad(st, [la, ra, rb, lb], [strip_uv(dist[i], total, -1.0), strip_uv(dist[i], total, 1.0),
			strip_uv(dist[i + 1], total, 1.0), strip_uv(dist[i + 1], total, -1.0)], center)

	var first: Vector2 = PROFILE[0]
	var last: Vector2 = PROFILE[PROFILE.size() - 1]
	var under := rect_center_uv(UNDER_RECT)
	var h0 := half_width(0)
	var h1 := half_width(PROFILE.size() - 1)
	_quad(st, [Vector3(-h1, last.y, last.x), Vector3(h1, last.y, last.x), Vector3(h0, first.y, first.x),
		Vector3(-h0, first.y, first.x)], [under, under, under, under], center)

	for side in [-1.0, 1.0]:
		for poly_idx in [LOWER_BODY, GREENHOUSE]:
			var poly := PackedVector2Array()
			for k in poly_idx:
				poly.append(PROFILE[k])
			var tris := Geometry2D.triangulate_polygon(poly)
			for t in range(0, tris.size(), 3):
				var verts: Array = []
				var uvs: Array = []
				for j in 3:
					var k: int = poly_idx[tris[t + j]]
					var p: Vector2 = PROFILE[k]
					verts.append(Vector3(side * half_width(k), p.y, p.x))
					uvs.append(side_uv(p.x, p.y))
				_tri(st, verts[0], verts[1], verts[2], uvs[0], uvs[1], uvs[2], Vector3(side, 0.0, 0.0))

	var paint := rect_center_uv(PAINT_RECT)
	var black := rect_center_uv(BLACK_RECT)
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 0.89, 0.67, -0.6), Vector3(0.1, 0.08, 0.13), paint)
		_box(st, Vector3(side * 0.83, 0.63, -0.6), Vector3(0.08, 0.03, 0.05), black)
		_box(st, Vector3(side * 0.52, 0.73, 1.9), Vector3(0.05, 0.16, 0.12), black)
	_box(st, Vector3(0.0, 0.82, 1.92), Vector3(1.56, 0.04, 0.26), paint)
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * 0.79, 0.79, 1.92), Vector3(0.03, 0.12, 0.3), paint)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Wheel with its axle along X; outer face at +X (rotate 180° about Y for left-side wheels).
static func build_wheel(parent: Node3D, radius: float, width: float, mat: Material, segments: int = 12) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var face_c := WHEEL_FACE_RECT.position + WHEEL_FACE_RECT.size * 0.5
	var face_r := WHEEL_FACE_RECT.size.x * 0.5
	var black := rect_center_uv(BLACK_RECT)
	for s in segments:
		var a0 := TAU * s / segments
		var a1 := TAU * (s + 1) / segments
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var p0 := Vector3(0.0, d0.y * radius, d0.x * radius)
		var p1 := Vector3(0.0, d1.y * radius, d1.x * radius)
		var o := Vector3(hw, 0.0, 0.0)
		var uv_c := face_c / ATLAS_SIZE
		var uv0 := (face_c + Vector2(d0.x, -d0.y) * face_r) / ATLAS_SIZE
		var uv1 := (face_c + Vector2(d1.x, -d1.y) * face_r) / ATLAS_SIZE
		_tri(st, o, o + p0, o + p1, uv_c, uv0, uv1, Vector3.RIGHT)
		_tri(st, -o, -o + p0, -o + p1, black, black, black, Vector3.LEFT)
		var v0 := (TREAD_RECT.position.y + TREAD_RECT.size.y * float(s) / segments) / ATLAS_SIZE
		var v1 := (TREAD_RECT.position.y + TREAD_RECT.size.y * float(s + 1) / segments) / ATLAS_SIZE
		var u_in := TREAD_RECT.position.x / ATLAS_SIZE
		var u_out := (TREAD_RECT.position.x + TREAD_RECT.size.x) / ATLAS_SIZE
		var n0 := Vector3(0.0, d0.y, d0.x)
		var n1 := Vector3(0.0, d1.y, d1.x)
		var corners := [-o + p0, o + p0, o + p1, -o + p1]
		var uvs := [Vector2(u_in, v0), Vector2(u_out, v0), Vector2(u_out, v1), Vector2(u_in, v1)]
		var normals := [n0, n0, n1, n1]
		var order := [0, 2, 1, 0, 3, 2] if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(n0) > 0.0 else [0, 1, 2, 0, 2, 3]
		for k in order:
			st.set_normal(normals[k])
			st.set_uv(uvs[k])
			st.add_vertex(corners[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _quad(st: SurfaceTool, v: Array, uv: Array, center: Vector3) -> void:
	var outward: Vector3 = (v[0] + v[1] + v[2] + v[3]) * 0.25 - center
	_tri(st, v[0], v[1], v[2], uv[0], uv[1], uv[2], outward)
	_tri(st, v[0], v[2], v[3], uv[0], uv[2], uv[3], outward)


## Adds a flat-shaded triangle facing `outward` (Godot treats clockwise as front-facing).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2,
		outward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot(outward) > 0.0:
		var tmp := b
		b = c
		c = tmp
		var tu := ub
		ub = uc
		uc = tu
		n = -n
	n = -n.normalized()
	for p in [[a, ua], [b, ub], [c, uc]]:
		st.set_normal(n)
		st.set_uv(p[1])
		st.add_vertex(p[0])


static func _box(st: SurfaceTool, c: Vector3, size: Vector3, uv: Vector2) -> void:
	var h := size * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)]]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var w: Vector3 = f[2]
		var base := c + n * h
		var du := u * h
		var dw := w * h
		_quad(st, [base - du - dw, base + du - dw, base + du + dw, base - du + dw], [uv, uv, uv, uv], c)
