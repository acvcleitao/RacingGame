class_name Track
extends Node3D
## Builds a drivable track from a TrackDefinition: road, kerbs, run-off shoulders, barriers,
## embankments down to the ground, start/finish line and scenery. Also answers questions about
## positions on the track (progress, lateral offset, reset points, grid slots).

const SPACING := 3.0
const EMBANK_SLOPE := 1.6
const LIFT := 0.03
const WALL_THICKNESS := 0.6

var definition: TrackDefinition
var samples: PackedVector3Array = PackedVector3Array()
var tangents: PackedVector3Array = PackedVector3Array()
var rights: PackedVector3Array = PackedVector3Array()
var ups: PackedVector3Array = PackedVector3Array()
var bank_signed: PackedFloat32Array = PackedFloat32Array()
var curvature: PackedFloat32Array = PackedFloat32Array()
var distances: PackedFloat32Array = PackedFloat32Array()
var checkpoint_indices: PackedInt32Array = PackedInt32Array()
var length: float = 0.0
var spawn_transform: Transform3D

var _bank_mag: PackedFloat32Array = PackedFloat32Array()
var _inner_sign: PackedFloat32Array = PackedFloat32Array()
var _inner_limit: PackedFloat32Array = PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _racing_line: RacingLine


func _ready() -> void:
	assert(definition != null, "Track needs a definition")
	_rng.seed = hash(definition.display_name)
	_sample()
	_frames()
	_build_ground()
	_build_surfaces()
	_build_start_line()
	_build_scenery()
	for k in definition.checkpoints:
		checkpoint_indices.append(int(float(k) * samples.size() / definition.checkpoints))
	spawn_transform = grid_transform(0)


# --- Queries -------------------------------------------------------------------------------------

func sample_count() -> int:
	return samples.size()


## The AI racing line for this track (computed once, on first use).
func racing_line() -> RacingLine:
	if _racing_line == null:
		_racing_line = RacingLine.compute(self)
	return _racing_line


func half_width_total() -> float:
	return definition.road_width * 0.5 + definition.kerb_width + definition.shoulder_width


func nearest_index(pos: Vector3, hint: int = -1) -> int:
	var n := samples.size()
	var best := 0
	var best_d := INF
	if hint >= 0:
		for o in range(-60, 61):
			var i := (hint + o + n) % n
			var d := samples[i].distance_squared_to(pos)
			if d < best_d:
				best_d = d
				best = i
		if best_d < 40.0 * 40.0:
			return best
	for i in n:
		var d := samples[i].distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = i
	return best


func lateral_offset(pos: Vector3, idx: int) -> float:
	return (pos - samples[idx]).dot(rights[idx])


func frame_basis(idx: int) -> Basis:
	return Basis.looking_at(tangents[idx], ups[idx])


func grid_transform(slot: int) -> Transform3D:
	var n := samples.size()
	var idx := (n - 3 - slot * 3) % n
	var lat := -2.5 if slot % 2 == 0 else 2.5
	return Transform3D(frame_basis(idx), samples[idx] + rights[idx] * lat + ups[idx] * 0.7)


func reset_transform_near(pos: Vector3, _current: Basis) -> Transform3D:
	var idx := nearest_index(pos)
	return Transform3D(frame_basis(idx), samples[idx] + ups[idx] * 0.8)


# --- Centre line -------------------------------------------------------------------------------

func _sample() -> void:
	var pts := definition.points
	var n := pts.size()
	for i in n:
		var p0 := pts[(i - 1 + n) % n]
		var p1 := pts[i]
		var p2 := pts[(i + 1) % n]
		var p3 := pts[(i + 2) % n]
		var b1 := _bank_at(i)
		var b2 := _bank_at((i + 1) % n)
		var steps := maxi(2, int(p1.distance_to(p2) / SPACING))
		for s in steps:
			var t := float(s) / steps
			var pt := _catmull_rom(p0, p1, p2, p3, t)
			# The curve can overshoot in height next to hills, sinking flat road below the ground;
			# keep elevation between the two control points it joins.
			pt.y = clampf(pt.y, minf(p1.y, p2.y), maxf(p1.y, p2.y))
			samples.append(pt)
			_bank_mag.append(lerpf(b1, b2, t))
	distances.resize(samples.size())
	var acc := 0.0
	for i in samples.size():
		distances[i] = acc
		acc += samples[i].distance_to(samples[(i + 1) % samples.size()])
	length = acc


func _bank_at(i: int) -> float:
	if i < definition.banking_deg.size():
		return definition.banking_deg[i]
	return 0.0


static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _frames() -> void:
	var n := samples.size()
	var k := 4
	for i in n:
		var a := samples[(i - k + n) % n]
		var b := samples[i]
		var c := samples[(i + k) % n]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var bc := Vector2(c.x - b.x, c.z - b.z)
		var ac := Vector2(c.x - a.x, c.z - a.z)
		var cross := ab.x * bc.y - ab.y * bc.x
		var denom := ab.length() * bc.length() * ac.length()
		var kappa := 0.0 if denom < 0.001 else 2.0 * absf(cross) / denom
		curvature.append(kappa)
		# In this XZ frame a negative cross means a left turn (as seen from above).
		var left := cross < 0.0
		_inner_sign.append(-1.0 if left else 1.0)
		_inner_limit.append(INF if kappa < 0.0001 else 0.85 / kappa)
		var bank := _bank_mag[i] * clampf(kappa * 90.0, 0.0, 1.0)
		bank_signed.append(deg_to_rad(bank) * (1.0 if left else -1.0))
	# Banking tilts the road about its centre line; near ground level, raise the road so its low
	# edge (kerb included) stays above the ground plane instead of sinking under the grass.
	var edge := definition.road_width * 0.5 + definition.kerb_width
	for i in n:
		var need := edge * sin(absf(bank_signed[i])) + 0.02
		if samples[i].y < need:
			samples[i].y = need
	for i in n:
		var t := (samples[(i + 1) % n] - samples[(i - 1 + n) % n]).normalized()
		var r0 := t.cross(Vector3.UP).normalized()
		var r := r0.rotated(t, -bank_signed[i])
		var u := r.cross(t).normalized()
		tangents.append(t)
		rights.append(r)
		ups.append(u)


# --- Geometry ------------------------------------------------------------------------------------

func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.set_meta("surface", Surface.GRASS)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 2, 4000)
	shape.shape = box
	shape.position = Vector3(0, -1, 0)
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000, 4000)
	mi.mesh = plane
	mi.material_override = LowPoly.material(definition.ground_color)
	body.add_child(mi)
	add_child(body)


## Point on the banked cross-section. On the inside of tight corners, offsets are capped so run-off
## and barriers never fold back across the road.
func _point(i: int, offset: float, height: float = 0.0) -> Vector3:
	if signf(offset) == _inner_sign[i] and absf(offset) > _inner_limit[i]:
		var road_edge := definition.road_width * 0.5 + definition.kerb_width
		offset = signf(offset) * maxf(_inner_limit[i], road_edge)
	return samples[i] + rights[i] * offset + ups[i] * (LIFT + height)


func _build_surfaces() -> void:
	var d := definition
	var road_half := d.road_width * 0.5
	var kerb_out := road_half + d.kerb_width
	var sh_out := kerb_out + d.shoulder_width
	var n := samples.size()

	var road := _Builder.new()
	var kerbs := _Builder.new()
	var shoulders := _Builder.new()
	var walls := _Builder.new()
	var embank := _Builder.new()
	var line_white := Color(0.92, 0.92, 0.92)
	for i in n:
		var j := (i + 1) % n
		road.quad(_point(i, -road_half), _point(j, -road_half), _point(j, road_half), _point(i, road_half), d.road_color, ups[i])
		# Edge lines
		road.quad(_point(i, -road_half, 0.005), _point(j, -road_half, 0.005), _point(j, -road_half + 0.25, 0.005), _point(i, -road_half + 0.25, 0.005), line_white, ups[i])
		road.quad(_point(i, road_half - 0.25, 0.005), _point(j, road_half - 0.25, 0.005), _point(j, road_half, 0.005), _point(i, road_half, 0.005), line_white, ups[i])
		var kc := Color(0.85, 0.1, 0.1) if (i / 2) % 2 == 0 else Color(0.95, 0.95, 0.95)
		kerbs.quad(_point(i, -kerb_out, 0.01), _point(j, -kerb_out, 0.01), _point(j, -road_half, 0.01), _point(i, -road_half, 0.01), kc, ups[i])
		kerbs.quad(_point(i, road_half, 0.01), _point(j, road_half, 0.01), _point(j, kerb_out, 0.01), _point(i, kerb_out, 0.01), kc, ups[i])
		if d.shoulder_width > 0.0:
			var sc := d.shoulder_color
			shoulders.quad(_point(i, -sh_out), _point(j, -sh_out), _point(j, -kerb_out), _point(i, -kerb_out), sc, ups[i])
			shoulders.quad(_point(i, kerb_out), _point(j, kerb_out), _point(j, sh_out), _point(i, sh_out), sc, ups[i])
		var outer := sh_out
		if d.walls:
			for side in [-1.0, 1.0]:
				var inner_o: float = side * sh_out
				var outer_o: float = side * (sh_out + WALL_THICKNESS)
				var h := d.wall_height
				var wc := d.wall_color if (i / 4) % 2 == 0 else d.wall_color.darkened(0.25)
				walls.quad(_point(i, inner_o), _point(j, inner_o), _point(j, inner_o, h), _point(i, inner_o, h), wc, -rights[i] * side)
				walls.quad(_point(i, inner_o, h), _point(j, inner_o, h), _point(j, outer_o, h), _point(i, outer_o, h), wc, ups[i])
				walls.quad(_point(i, outer_o, h), _point(j, outer_o, h), _point(j, outer_o), _point(i, outer_o), wc, rights[i] * side)
			outer = sh_out + WALL_THICKNESS
		for side in [-1.0, 1.0]:
			var ei := _point(i, side * outer)
			var ej := _point(j, side * outer)
			if ei.y < 0.1 and ej.y < 0.1:
				continue
			var fi := _flat_out(i, side) * (ei.y * EMBANK_SLOPE)
			var fj := _flat_out(j, side) * (ej.y * EMBANK_SLOPE)
			var gi := Vector3(ei.x + fi.x, 0.0, ei.z + fi.z)
			var gj := Vector3(ej.x + fj.x, 0.0, ej.z + fj.z)
			embank.quad(ei, ej, gj, gi, d.ground_color.darkened(0.1), Vector3.UP)

	_finish(road, "Road", Surface.TARMAC, true)
	_finish(kerbs, "Kerbs", Surface.KERB, true)
	_finish(shoulders, "Shoulders", d.shoulder_surface, true)
	_finish(walls, "Walls", Surface.TARMAC, true)
	_finish(embank, "Embankments", Surface.GRASS, true)


func _flat_out(i: int, side: float) -> Vector3:
	var r := rights[i]
	r.y = 0.0
	return r.normalized() * side


func _finish(b: _Builder, node_name: String, surface: String, collide: bool) -> void:
	if b.verts.is_empty():
		return
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.verts
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_meta("surface", surface)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	body.add_child(mi)
	if collide:
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(b.verts)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
	add_child(body)


func _build_start_line() -> void:
	var holder := Node3D.new()
	holder.name = "StartLine"
	holder.transform = Transform3D(frame_basis(0), samples[0] + ups[0] * LIFT)
	add_child(holder)
	var white := LowPoly.material(Color(0.95, 0.95, 0.95))
	var black := LowPoly.material(Color(0.05, 0.05, 0.05))
	var w := definition.road_width
	var cells := 12
	var cell := w / cells
	for row in 2:
		for c in cells:
			var mat := white if (c + row) % 2 == 0 else black
			LowPoly.box(holder, Vector3(cell, 0.02, cell), Vector3(-w * 0.5 + cell * (c + 0.5), 0.015, -row * cell), mat)
	var gantry := LowPoly.material(Color(0.9, 0.8, 0.1))
	var post_x := w * 0.5 + definition.kerb_width + 1.0
	for side in [-1.0, 1.0]:
		LowPoly.box(holder, Vector3(0.5, 7, 0.5), Vector3(side * post_x, 3.5, 0), gantry)
	LowPoly.box(holder, Vector3(post_x * 2.0 + 0.5, 1.2, 0.5), Vector3(0, 7, 0), gantry)


func _build_scenery() -> void:
	var clear := half_width_total() + 12.0
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for s in samples:
		lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.z))
		hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.z))
	lo -= Vector2(150, 150)
	hi += Vector2(150, 150)
	var trunk := LowPoly.material(Color(0.4, 0.25, 0.12))
	var leaf := LowPoly.material(definition.scenery_color)
	var leaf2 := LowPoly.material(definition.scenery_color.lightened(0.15))
	var placed := 0
	var attempts := 0
	while placed < 220 and attempts < 6000:
		attempts += 1
		var p := Vector3(_rng.randf_range(lo.x, hi.x), 0, _rng.randf_range(lo.y, hi.y))
		if _too_close(p, clear):
			continue
		var node := Node3D.new()
		node.position = p
		node.rotation.y = _rng.randf() * TAU
		var sc := _rng.randf_range(0.8, 1.6)
		if definition.scenery == "rocks":
			var h := _rng.randf_range(6.0, 30.0)
			LowPoly.box(node, Vector3(_rng.randf_range(4, 12), h, _rng.randf_range(4, 12)), Vector3(0, h * 0.5, 0), leaf if placed % 2 == 0 else leaf2)
		else:
			LowPoly.box(node, Vector3(0.5, 2.0, 0.5) * sc, Vector3(0, 1.0 * sc, 0), trunk)
			LowPoly.cone(node, 2.0 * sc, 4.5 * sc, 6, Vector3(0, 4.0 * sc, 0), leaf if placed % 2 == 0 else leaf2)
		add_child(node)
		placed += 1


func _too_close(p: Vector3, clear: float) -> bool:
	var c2 := clear * clear
	for i in range(0, samples.size(), 2):
		var s := samples[i]
		var outer := s.y * EMBANK_SLOPE
		var lim := clear + outer
		if Vector2(s.x - p.x, s.z - p.z).length_squared() < maxf(c2, lim * lim):
			return true
	return false


class _Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, normal: Vector3) -> void:
		for v in [a, b, c, a, c, d]:
			verts.append(v)
			normals.append(normal)
			colors.append(color)
