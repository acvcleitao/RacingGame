class_name GtTrees
extends RefCounted
## Iteration-2 vegetation (M16, D-057; docs/VISUAL_STYLE_GUIDE.md): trees built the way the period
## games built them. Near the camera: simple low-poly shapes (tiered pine, slim poplar, round
## broadleaf, bush) with faceted, per-vertex-lit faces and a small painted leaf texture. Further
## away: flat painted cut-outs. Each kind has its own green, and the trees are thinned into clumps
## and clearings instead of an even carpet.

## Trees are grouped in square cells; each cell switches from shapes to cut-outs at this distance.
const CELL := 90.0
const NEAR_END := 150.0
const LEAF_TEX := "res://assets/env/gt/gt2_leaves.png"
const FAR_TEX := {
	"pine": "res://assets/env/gt/gt2_far_pine.png",
	"poplar": "res://assets/env/gt/gt2_far_poplar.png",
	"broad": "res://assets/env/gt/gt2_far_broad.png",
	"bush": "res://assets/env/gt/gt2_far_broad.png",
}
## Base greens per kind (multiplied by each tree's own shade).
const GREENS := {
	"pine": Color(0.24, 0.38, 0.27),
	"poplar": Color(0.33, 0.47, 0.25),
	"broad": Color(0.4, 0.52, 0.25),
	"bush": Color(0.36, 0.46, 0.24),
}
## Cut-out width as a share of the height, per kind.
const FAR_WIDTH := {"pine": 0.62, "poplar": 0.36, "broad": 0.9, "bush": 1.3}

static var _meshes: Dictionary = {}


## `pines` and `broads` are the v0.1 sprite transforms (position + scale (h/2, h/2, 1)) and tints.
static func build(parent: Node3D, pines: Array[Transform3D], pine_tints: PackedColorArray, broads: Array[Transform3D], broad_tints: PackedColorArray, sun: Color, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var clumps := FastNoiseLite.new()
	clumps.seed = seed
	clumps.frequency = 0.011
	clumps.fractal_octaves = 2
	# kind -> cell key -> [transforms, colours]
	var cells := {}
	var all := []
	for k in pines.size():
		all.append([pines[k], pine_tints[k], true])
	for k in broads.size():
		all.append([broads[k], broad_tints[k], false])
	for e in all:
		var xf: Transform3D = e[0]
		var p := xf.origin
		var c := clumps.get_noise_2d(p.x, p.z)
		# Clearings where the clump noise is low, dense stands where it is high.
		if rng.randf() > smoothstep(-0.45, 0.15, c):
			continue
		var h := xf.basis.x.length() * 2.0 * rng.randf_range(0.75, 1.3)
		var kind := "pine"
		if e[2]:
			kind = "poplar" if rng.randf() < 0.15 else "pine"
		else:
			var r := rng.randf()
			kind = "bush" if r < 0.2 else ("poplar" if r < 0.32 else "broad")
		if kind == "bush":
			h *= 0.3
		var tint: Color = e[1]
		var shade := clampf(tint.v / 0.66, 0.7, 1.25)
		var green: Color = GREENS[kind]
		# Stands share a hue: the clump noise nudges whole groups warmer or cooler.
		var hue := clumps.get_noise_2d(p.x + 900.0, p.z) * 0.12
		var col := Color(green.r * (1.0 + hue) * shade, green.g * shade, green.b * (1.0 - hue) * shade)
		var key := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if not cells.has(kind):
			cells[kind] = {}
		if not cells[kind].has(key):
			cells[kind][key] = [[], PackedColorArray(), [], PackedColorArray()]
		var bucket: Array = cells[kind][key]
		var spread := rng.randf_range(0.85, 1.15)
		var near_xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * spread, h, h * spread)), p)
		bucket[0].append(near_xf)
		bucket[1].append(col)
		var fw: float = FAR_WIDTH[kind] * h * spread
		bucket[2].append(Transform3D(Basis.from_scale(Vector3(fw, h, 1.0)), p))
		bucket[3].append(col * 1.45)
	var near_mat := _near_material()
	for kind in cells:
		var far_mat := _far_material(FAR_TEX[kind], sun)
		for key in cells[kind]:
			var b: Array = cells[kind][key]
			var centre := Vector3((key.x + 0.5) * CELL, 0.0, (key.y + 0.5) * CELL)
			var nm := _multimesh(_mesh(kind), b[0], b[1])
			var ni := MultiMeshInstance3D.new()
			ni.name = "Trees_%s_%d_%d" % [kind, key.x, key.y]
			ni.multimesh = nm
			ni.material_override = near_mat
			ni.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# HD console (D-062): 3D trees at every distance; swapping to flat cards at NEAR_END
			# showed as pop-in at full resolution.
			var all_3d := PsxLook.hd()
			if not all_3d:
				ni.visibility_range_end = NEAR_END
				ni.visibility_range_end_margin = 10.0
			parent.add_child(ni)
			if all_3d:
				ni.position = centre
				for t in nm.instance_count:
					var x := nm.get_instance_transform(t)
					x.origin -= centre
					nm.set_instance_transform(t, x)
				continue
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE
			quad.center_offset = Vector3(0.0, 0.5, 0.0)
			var fm := _multimesh(quad, b[2], b[3])
			var fi := MultiMeshInstance3D.new()
			fi.name = "TreeCards_%s_%d_%d" % [kind, key.x, key.y]
			fi.multimesh = fm
			fi.material_override = far_mat
			fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fi.visibility_range_begin = NEAR_END
			fi.visibility_range_begin_margin = 10.0
			parent.add_child(fi)
			# Visibility ranges are measured from the node: put it at the middle of its cell.
			for node: Node3D in [ni, fi]:
				node.position = centre
			for t in nm.instance_count:
				var x := nm.get_instance_transform(t)
				x.origin -= centre
				nm.set_instance_transform(t, x)
			for t in fm.instance_count:
				var x := fm.get_instance_transform(t)
				x.origin -= centre
				fm.set_instance_transform(t, x)


static func _multimesh(mesh: Mesh, xforms: Array, cols: PackedColorArray) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
		mm.set_instance_color(k, cols[k])
	return mm


static func _near_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(LEAF_TEX)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale = Vector3(4.0, 3.0, 1.0)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _far_material(tex: String, sun: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/track/billboard.gdshader")
	m.set_shader_parameter("sprite", load(tex))
	m.set_shader_parameter("tint", sun.lerp(Color.WHITE, 0.5) * 0.62)
	return m


# --- shapes (unit height, base at the origin) -------------------------------------------------------

static func _mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var bark := Color(0.75, 0.55, 0.42)
	match kind:
		"pine":
			_prism(st, 0.0, 0.26, 0.035, 4, bark, rng)
			_cone(st, 0.14, 0.56, 0.34, 7, 0.0, rng)
			_cone(st, 0.38, 0.8, 0.25, 7, 0.4, rng)
			_cone(st, 0.6, 1.0, 0.15, 6, 0.9, rng)
		"poplar":
			_prism(st, 0.0, 0.16, 0.03, 4, bark, rng)
			_blob(st, Vector3(0, 0.58, 0), Vector3(0.16, 0.44, 0.16), 6, rng)
		"broad":
			_prism(st, 0.0, 0.5, 0.045, 4, bark, rng)
			_blob(st, Vector3(0, 0.66, 0), Vector3(0.36, 0.26, 0.36), 7, rng)
			_blob(st, Vector3(0.14, 0.52, 0.08), Vector3(0.24, 0.2, 0.24), 6, rng)
			_blob(st, Vector3(-0.12, 0.56, -0.1), Vector3(0.22, 0.2, 0.22), 6, rng)
		"bush":
			_blob(st, Vector3(0, 0.45, 0), Vector3(0.6, 0.45, 0.6), 7, rng)
	var mesh := st.commit()
	_meshes[kind] = mesh
	return mesh


## A faceted cone (flat faces, each a slightly different shade) with a dark underside.
static func _cone(st: SurfaceTool, y0: float, y1: float, r: float, sides: int, twist: float, rng: RandomNumberGenerator) -> void:
	var apex := Vector3(0, y1, 0)
	for s in sides:
		var a0 := TAU * (s + twist) / sides
		var a1 := TAU * (s + 1 + twist) / sides
		var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
		var f := rng.randf_range(0.86, 1.06)
		var n := (p1 - p0).cross(apex - p0).normalized()
		if n.dot(p0 + p1) < 0.0:
			n = -n
		var u0 := float(s) / sides * 2.0
		var u1 := float(s + 1) / sides * 2.0
		_tri(st, [p0, p1, apex], [Vector2(u0, 1), Vector2(u1, 1), Vector2((u0 + u1) * 0.5, 0)],
			[Color.WHITE * 0.66 * f, Color.WHITE * 0.66 * f, Color.WHITE * 0.94 * f], n)
		var c := Vector3(0, y0 + (y1 - y0) * 0.12, 0)
		_tri(st, [p1, p0, c], [Vector2(u1, 0.5), Vector2(u0, 0.5), Vector2((u0 + u1) * 0.5, 0.6)],
			[Color.WHITE * 0.42, Color.WHITE * 0.42, Color.WHITE * 0.34], Vector3.DOWN)


## A faceted, lumpy ball of foliage: three uneven rings between a top and a bottom point.
static func _blob(st: SurfaceTool, c: Vector3, r: Vector3, sides: int, rng: RandomNumberGenerator) -> void:
	var top := c + Vector3(rng.randf_range(-0.1, 0.1) * r.x, r.y, 0)
	var bot := c - Vector3(0, r.y * 0.8, 0)
	var rings := []
	var spec := [[0.62, 0.62, 0.0, 0.92], [0.12, 1.0, 0.5, 0.82], [-0.45, 0.78, 0.0, 0.62]]
	for ring in spec:
		var pts := []
		for k in sides:
			var ang: float = TAU * (k + float(ring[2])) / sides
			var j := rng.randf_range(0.8, 1.18)
			pts.append(c + Vector3(cos(ang) * r.x * float(ring[1]) * j, r.y * (float(ring[0]) + rng.randf_range(-0.08, 0.08)), sin(ang) * r.z * float(ring[1]) * j))
		rings.append(pts)
	for k in sides:
		var k1 := (k + 1) % sides
		var f := rng.randf_range(0.88, 1.06)
		var u0 := float(k) / sides * 2.0
		var u1 := float(k + 1) / sides * 2.0
		_face(st, [rings[0][k], rings[0][k1], top], [Vector2(u0, 0.2), Vector2(u1, 0.2), Vector2(u0, 0.0)], 0.96 * f, c)
		for rr in 2:
			var a: Array = rings[rr]
			var b: Array = rings[rr + 1]
			var sh: float = spec[rr + 1][3] * f
			_face(st, [b[k], b[k1], a[k1]], [Vector2(u0, 0.4 + rr * 0.3), Vector2(u1, 0.4 + rr * 0.3), Vector2(u1, 0.2 + rr * 0.3)], sh, c)
			_face(st, [b[k], a[k1], a[k]], [Vector2(u0, 0.4 + rr * 0.3), Vector2(u1, 0.2 + rr * 0.3), Vector2(u0, 0.2 + rr * 0.3)], sh + 0.04, c)
		_face(st, [rings[2][k1], rings[2][k], bot], [Vector2(u1, 0.9), Vector2(u0, 0.9), Vector2(u0, 1.0)], 0.45 * f, c)


static func _face(st: SurfaceTool, p: Array, uv: Array, shade: float, centre: Vector3) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if n.dot((p[0] + p[1] + p[2]) / 3.0 - centre) < 0.0:
		n = -n
	var col := Color.WHITE * shade
	_tri(st, p, uv, [col, col, col], n)


static func _prism(st: SurfaceTool, y0: float, y1: float, r: float, sides: int, col: Color, _rng: RandomNumberGenerator) -> void:
	for s in sides:
		var a0 := TAU * s / sides
		var a1 := TAU * (s + 1) / sides
		var p0 := Vector3(cos(a0) * r, y0, sin(a0) * r)
		var p1 := Vector3(cos(a1) * r, y0, sin(a1) * r)
		var q0 := p0 + Vector3(0, y1 - y0, 0)
		var q1 := p1 + Vector3(0, y1 - y0, 0)
		var n := Vector3(cos((a0 + a1) * 0.5), 0, sin((a0 + a1) * 0.5))
		_tri(st, [p0, p1, q1], [Vector2(0.9, 1), Vector2(1, 1), Vector2(1, 0.9)], [col, col, col], n)
		_tri(st, [p0, q1, q0], [Vector2(0.9, 1), Vector2(1, 0.9), Vector2(0.9, 0.9)], [col, col, col], n)


static func _tri(st: SurfaceTool, p: Array, uv: Array, cols: Array, n: Vector3) -> void:
	for k in 3:
		st.set_color(cols[k])
		st.set_uv(uv[k])
		st.set_normal(n)
		st.add_vertex(p[k])
