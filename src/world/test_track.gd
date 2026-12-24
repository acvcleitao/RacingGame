class_name TestTrack
extends Node3D
## Procedurally built prototype driving area: a closed road loop, a skid pad, a cone slalom,
## jump ramps and scattered low-poly trees. Placeholder until the real track system (M4).

const ROAD_WIDTH := 12.0
const KERB_WIDTH := 1.2
const SAMPLE_SPACING := 4.0
const CONTROL_POINTS := [
	Vector2(0, 0), Vector2(0, -200), Vector2(30, -260), Vector2(110, -270), Vector2(160, -220),
	Vector2(150, -150), Vector2(110, -110), Vector2(130, -60), Vector2(200, -40), Vector2(230, 30),
	Vector2(190, 90), Vector2(60, 100), Vector2(0, 60)]
const SKID_PAD_CENTER := Vector3(-150, 0, -100)
const SKID_PAD_RADIUS := 55.0
const PLAYGROUND_X := -60.0

var centerline: PackedVector3Array = PackedVector3Array()
var spawn_transform: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -12))

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1997
	_build_ground()
	_build_centerline()
	_build_road()
	_build_start_line()
	_build_skid_pad()
	_build_slalom()
	_build_ramps()
	_build_trees()


## Upright transform on the nearest road point (or in place when far from the road).
func reset_transform_near(pos: Vector3, current: Basis) -> Transform3D:
	var best := 0
	var best_d := INF
	for i in centerline.size():
		var d := centerline[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = i
	if sqrt(best_d) > 30.0:
		var fwd := -current.z
		fwd.y = 0.0
		if fwd.length() < 0.1:
			fwd = Vector3.FORWARD
		return Transform3D(Basis.looking_at(fwd.normalized()), Vector3(pos.x, 0.8, pos.z))
	var p := centerline[best]
	var tangent := (centerline[(best + 1) % centerline.size()] - p).normalized()
	return Transform3D(Basis.looking_at(tangent), p + Vector3.UP * 0.8)


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3000, 2, 3000)
	shape.shape = box
	shape.position = Vector3(0, -1, 0)
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3000, 3000)
	mi.mesh = plane
	mi.material_override = LowPoly.material(Color(0.36, 0.55, 0.25))
	body.add_child(mi)
	add_child(body)


func _build_centerline() -> void:
	var n := CONTROL_POINTS.size()
	for i in n:
		var p0: Vector2 = CONTROL_POINTS[(i - 1 + n) % n]
		var p1: Vector2 = CONTROL_POINTS[i]
		var p2: Vector2 = CONTROL_POINTS[(i + 1) % n]
		var p3: Vector2 = CONTROL_POINTS[(i + 2) % n]
		var steps := maxi(2, int(p1.distance_to(p2) / SAMPLE_SPACING))
		for s in steps:
			var t := float(s) / steps
			var q := _catmull_rom(p0, p1, p2, p3, t)
			centerline.append(Vector3(q.x, 0.0, q.y))


static func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _build_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var asphalt := Color(0.25, 0.25, 0.28)
	var n := centerline.size()
	var half := ROAD_WIDTH * 0.5
	for i in n:
		var a := centerline[i]
		var b := centerline[(i + 1) % n]
		var ra := _right_at(i)
		var rb := _right_at((i + 1) % n)
		var y := Vector3.UP * 0.02
		_quad(st, a - ra * half + y, b - rb * half + y, b + rb * half + y, a + ra * half + y, asphalt)
		var kerb := Color(0.85, 0.1, 0.1) if (i / 2) % 2 == 0 else Color(0.95, 0.95, 0.95)
		var ky := Vector3.UP * 0.04
		var o := half + KERB_WIDTH
		_quad(st, a - ra * o + ky, b - rb * o + ky, b - rb * half + ky, a - ra * half + ky, kerb)
		_quad(st, a + ra * half + ky, b + rb * half + ky, b + rb * o + ky, a + ra * o + ky, kerb)
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)


func _right_at(i: int) -> Vector3:
	var n := centerline.size()
	var tangent := (centerline[(i + 1) % n] - centerline[(i - 1 + n) % n]).normalized()
	return tangent.cross(Vector3.UP).normalized()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_color(color)
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


func _build_start_line() -> void:
	var white := LowPoly.material(Color(0.95, 0.95, 0.95))
	var black := LowPoly.material(Color(0.05, 0.05, 0.05))
	var cells := 12
	var cell := ROAD_WIDTH / cells
	for row in 2:
		for c in cells:
			var mat := white if (c + row) % 2 == 0 else black
			var x := -ROAD_WIDTH * 0.5 + cell * (c + 0.5)
			LowPoly.box(self, Vector3(cell, 0.02, cell), Vector3(x, 0.03, -4.0 - row * cell), mat)
	var gantry := LowPoly.material(Color(0.9, 0.8, 0.1))
	for side in [-1.0, 1.0]:
		LowPoly.box(self, Vector3(0.5, 6, 0.5), Vector3(side * (ROAD_WIDTH * 0.5 + 2.0), 3, -4.0), gantry)
	LowPoly.box(self, Vector3(ROAD_WIDTH + 4.5, 1.0, 0.5), Vector3(0, 6, -4.0), gantry)


func _build_skid_pad() -> void:
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = SKID_PAD_RADIUS
	disc.bottom_radius = SKID_PAD_RADIUS
	disc.height = 0.04
	disc.radial_segments = 24
	disc.rings = 1
	mi.mesh = disc
	mi.position = SKID_PAD_CENTER + Vector3.UP * 0.0
	mi.material_override = LowPoly.material(Color(0.3, 0.3, 0.33))
	add_child(mi)
	var cone_mat := LowPoly.material(Color(1.0, 0.45, 0.0))
	for i in 12:
		var ang := TAU * i / 12.0
		var p := SKID_PAD_CENTER + Vector3(cos(ang), 0, sin(ang)) * 12.0
		_add_cone(p, cone_mat)


func _build_slalom() -> void:
	var cone_mat := LowPoly.material(Color(1.0, 0.45, 0.0))
	for i in 10:
		var z := -20.0 - i * 16.0
		var x := PLAYGROUND_X + (3.0 if i % 2 == 0 else -3.0)
		_add_cone(Vector3(x, 0, z), cone_mat)


func _add_cone(pos: Vector3, mat: Material) -> void:
	var body := RigidBody3D.new()
	body.mass = 4.0
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.25
	cyl.height = 0.7
	shape.shape = cyl
	shape.position = Vector3(0, 0.35, 0)
	body.add_child(shape)
	LowPoly.cone(body, 0.3, 0.7, 6, Vector3(0, 0.35, 0), mat)
	body.position = pos
	add_child(body)


func _build_ramps() -> void:
	var ramp_mat := LowPoly.material(Color(0.95, 0.75, 0.1))
	_add_ramp(Vector3(PLAYGROUND_X, 0, -230), 10.0, 8.0, 14.0, ramp_mat)
	_add_ramp(Vector3(PLAYGROUND_X, 0, -300), 18.0, 8.0, 10.0, ramp_mat)


func _add_ramp(base: Vector3, length: float, width: float, angle_deg: float, mat: Material) -> void:
	var body := StaticBody3D.new()
	var thickness := 1.0
	var angle := deg_to_rad(angle_deg)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, thickness, length)
	shape.shape = box
	body.add_child(shape)
	LowPoly.box(body, box.size, Vector3.ZERO, mat)
	body.rotation = Vector3(angle, 0, 0)
	var rise := sin(angle) * length * 0.5
	body.position = base + Vector3(0, rise - cos(angle) * thickness * 0.5, 0)
	add_child(body)


func _build_trees() -> void:
	var trunk := LowPoly.material(Color(0.4, 0.25, 0.12))
	var leaves := [LowPoly.material(Color(0.13, 0.4, 0.18)), LowPoly.material(Color(0.2, 0.5, 0.2))]
	var placed := 0
	var attempts := 0
	while placed < 160 and attempts < 4000:
		attempts += 1
		var p := Vector3(_rng.randf_range(-450, 450), 0, _rng.randf_range(-550, 350))
		if not _is_clear(p):
			continue
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.4
		cyl.height = 3.0
		shape.shape = cyl
		shape.position = Vector3(0, 1.5, 0)
		body.add_child(shape)
		var scale := _rng.randf_range(0.8, 1.5)
		LowPoly.box(body, Vector3(0.5, 2.0, 0.5) * scale, Vector3(0, 1.0 * scale, 0), trunk)
		LowPoly.cone(body, 2.0 * scale, 4.5 * scale, 6, Vector3(0, 4.0 * scale, 0), leaves[placed % 2])
		body.position = p
		body.rotation.y = _rng.randf() * TAU
		add_child(body)
		placed += 1


func _is_clear(p: Vector3) -> bool:
	if p.distance_to(SKID_PAD_CENTER) < SKID_PAD_RADIUS + 10.0:
		return false
	if absf(p.x - PLAYGROUND_X) < 25.0 and p.z < 20.0 and p.z > -340.0:
		return false
	for c in centerline:
		if c.distance_squared_to(p) < 18.0 * 18.0:
			return false
	return true
