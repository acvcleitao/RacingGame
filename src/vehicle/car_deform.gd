class_name CarDeform
extends RefCounted
## Bends a car body mesh where it is hit (M11 rework, D-046). The low-poly body is first cut into
## small triangles so it can crumple, then every impact adds a dent: a tight crater at the hit point
## inside a broad bend of the panel around it, with the hood or roof buckling up next to it and a
## crinkle so it reads as folded metal. Dents depend only on the original vertex positions, so
## copies of a vertex on a hard edge move together and the body never tears open. New dents press in
## over a fraction of a second.

const MAX_EDGE := 0.3
const MAX_OFFSET := 0.42
const PRESS_TIME := 0.18
const MAX_DENTS := 48

var mesh_instance: MeshInstance3D
var dents: Array = []
var _mesh := ArrayMesh.new()
var _base: PackedVector3Array
var _normals: PackedVector3Array
var _uvs: PackedVector2Array
var _offset: PackedVector3Array
var _shown: PackedVector3Array
var _press := 0.0
var _since := 0.0


func setup(mi: MeshInstance3D) -> void:
	mesh_instance = mi
	var arrays := mi.mesh.surface_get_arrays(0)
	var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var src_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	_base = PackedVector3Array()
	_normals = PackedVector3Array()
	_uvs = PackedVector2Array()
	var count := idx.size() if idx.size() > 0 else src_v.size()
	for i in range(0, count, 3):
		var t := [i, i + 1, i + 2]
		if idx.size() > 0:
			t = [idx[i], idx[i + 1], idx[i + 2]]
		_split(src_v[t[0]], src_v[t[1]], src_v[t[2]], src_n[t[0]], src_n[t[1]], src_n[t[2]],
			src_uv[t[0]], src_uv[t[1]], src_uv[t[2]], 0)
	_offset.resize(_base.size())
	_offset.fill(Vector3.ZERO)
	_shown = _offset.duplicate()
	_commit(_base, _normals)
	mi.mesh = _mesh


func vertex_count() -> int:
	return _base.size()


## Cuts a triangle until no edge is longer than MAX_EDGE. The cut depends on each edge alone, so the
## two triangles sharing an edge always cut it at the same point.
func _split(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, depth: int) -> void:
	var lab := a.distance_to(b) > MAX_EDGE
	var lbc := b.distance_to(c) > MAX_EDGE
	var lca := c.distance_to(a) > MAX_EDGE
	if depth >= 6 or not (lab or lbc or lca):
		_base.append_array([a, b, c])
		_normals.append_array([na, nb, nc])
		_uvs.append_array([ua, ub, uc])
		return
	var d := depth + 1
	var mab := (a + b) * 0.5
	var mbc := (b + c) * 0.5
	var mca := (c + a) * 0.5
	var nab := (na + nb).normalized()
	var nbc := (nb + nc).normalized()
	var nca := (nc + na).normalized()
	var uab := (ua + ub) * 0.5
	var ubc := (ub + uc) * 0.5
	var uca := (uc + ua) * 0.5
	if lab and lbc and lca:
		_split(a, mab, mca, na, nab, nca, ua, uab, uca, d)
		_split(mab, b, mbc, nab, nb, nbc, uab, ub, ubc, d)
		_split(mca, mbc, c, nca, nbc, nc, uca, ubc, uc, d)
		_split(mab, mbc, mca, nab, nbc, nca, uab, ubc, uca, d)
	elif lab and lbc:
		_split(a, mab, c, na, nab, nc, ua, uab, uc, d)
		_split(mab, b, mbc, nab, nb, nbc, uab, ub, ubc, d)
		_split(mab, mbc, c, nab, nbc, nc, uab, ubc, uc, d)
	elif lbc and lca:
		_split(a, b, mbc, na, nb, nbc, ua, ub, ubc, d)
		_split(a, mbc, mca, na, nbc, nca, ua, ubc, uca, d)
		_split(mca, mbc, c, nca, nbc, nc, uca, ubc, uc, d)
	elif lca and lab:
		_split(a, mab, mca, na, nab, nca, ua, uab, uca, d)
		_split(mab, b, c, nab, nb, nc, uab, ub, uc, d)
		_split(mab, c, mca, nab, nc, nca, uab, uc, uca, d)
	elif lab:
		_split(a, mab, c, na, nab, nc, ua, uab, uc, d)
		_split(mab, b, c, nab, nb, nc, uab, ub, uc, d)
	elif lbc:
		_split(a, b, mbc, na, nb, nbc, ua, ub, ubc, d)
		_split(a, mbc, c, na, nbc, nc, ua, ubc, uc, d)
	else:
		_split(a, b, mca, na, nb, nca, ua, ub, uca, d)
		_split(mca, b, c, nca, nb, nc, uca, ub, uc, d)


static func _noise(p: Vector3) -> float:
	return fposmod(sin(p.dot(Vector3(12.9898, 78.233, 37.719))) * 43758.5453, 1.0)


## A dent at `point` (car-local), pushed along `dir` (into the car), `depth` metres deep.
func dent(point: Vector3, dir: Vector3, depth: float, radius: float) -> void:
	if depth <= 0.002:
		return
	var d := {"p": point, "dir": dir.normalized(), "depth": depth, "r": radius}
	if dents.size() < MAX_DENTS:
		dents.append(d)
	for i in _base.size():
		var o := _offset[i] + _dent_offset(d, _base[i], _normals[i])
		if o.length() > MAX_OFFSET:
			o = o.normalized() * MAX_OFFSET
		_offset[i] = o
	_press = PRESS_TIME


## How far one dent moves a point of the body with this normal.
static func _dent_offset(d: Dictionary, p: Vector3, n: Vector3) -> Vector3:
	var c: Vector3 = d["p"]
	var dir: Vector3 = d["dir"]
	var depth: float = d["depth"]
	var r: float = d["r"]
	var dist := p.distance_to(c)
	var broad_r := r * 2.6
	if dist >= broad_r:
		return Vector3.ZERO
	var crinkle := 0.6 + 0.8 * _noise(p * 7.0)
	var tight := 0.0
	if dist < r:
		var k := 1.0 - dist * dist / (r * r)
		tight = k * k
	var b := 1.0 - dist / broad_r
	var broad := b * b * (3.0 - 2.0 * b)
	var off := dir * depth * (tight * crinkle + broad * 0.45)
	# Panels next to the crater buckle outwards (hood and roof fold up, sides bulge).
	var ring := clampf(1.0 - absf(dist - r * 1.3) / (r * 0.8), 0.0, 1.0)
	var bulge := n - dir * n.dot(dir)
	if bulge.length_squared() > 0.01:
		off += bulge.normalized() * depth * ring * 0.35 * crinkle
	off.y -= depth * broad * 0.18
	return off


## Where a point fixed to the body (a bumper, a mirror) has been moved by the dents so far.
func offset_at(p: Vector3) -> Vector3:
	var o := Vector3.ZERO
	for d: Dictionary in dents:
		o += _dent_offset(d, p, Vector3.ZERO)
	return o.limit_length(MAX_OFFSET)


## Total body deformation (sum of vertex offsets), for tests and debugging.
func deformation() -> float:
	var s := 0.0
	for o in _offset:
		s += o.length()
	return s


func reset() -> void:
	dents.clear()
	_offset.fill(Vector3.ZERO)
	_shown.fill(Vector3.ZERO)
	_commit(_base, _normals)


## Presses new dents in over PRESS_TIME. Returns true while the mesh is still changing.
func update(delta: float) -> bool:
	if _press <= 0.0:
		return false
	_press = maxf(_press - delta, 0.0)
	_since += delta
	# Rebuild at most ~25 times a second (keeps pile-ups smooth); always on the last step.
	if _press > 0.0 and _since < 0.04:
		return true
	_since = 0.0
	var t := 1.0 - _press / PRESS_TIME
	var verts := PackedVector3Array()
	verts.resize(_base.size())
	for i in _base.size():
		_shown[i] = _shown[i].lerp(_offset[i], t)
		verts[i] = _base[i] + _shown[i]
	# Each triangle's normals turn with the triangle; strongly moved metal shades flatter (creases).
	var norms := PackedVector3Array()
	norms.resize(_base.size())
	for i in range(0, _base.size(), 3):
		var f0 := (_base[i + 1] - _base[i]).cross(_base[i + 2] - _base[i])
		var f1 := (verts[i + 1] - verts[i]).cross(verts[i + 2] - verts[i])
		if f0.length_squared() < 1e-14 or f1.length_squared() < 1e-14:
			for k in 3:
				norms[i + k] = _normals[i + k]
			continue
		f0 = f0.normalized()
		f1 = f1.normalized()
		var rot := Quaternion(f0, f1) if f0.dot(f1) > -0.99 else Quaternion.IDENTITY
		var crease := clampf((_shown[i].length() + _shown[i + 1].length() + _shown[i + 2].length()) * 4.0, 0.0, 0.7)
		var face_n := -f1 if f1.dot(_normals[i]) < 0.0 else f1
		for k in 3:
			norms[i + k] = (rot * _normals[i + k]).lerp(face_n, crease).normalized()
	_commit(verts, norms)
	return _press > 0.0


func _commit(verts: PackedVector3Array, norms: PackedVector3Array) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
