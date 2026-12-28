class_name TributeScenery
extends RefCounted
## Scenery sets for the sixth batch of Tribute tracks (TrackDefinition.extras), built by TrackExtras
## after the shared scenery: an alpine village under a lone pyramid peak, a night port city with
## flyovers, a tunnel and a harbour, Italian orchard hills with stone bridges and a hill-top
## village, a forest mountain with a waterfall cliff, a hill-top old town with its cathedral square,
## a speed ring in open farmland and a mountain road through alpine pastures with a little railway.
## Everything is vertex-coloured low-poly geometry on the shared surface material (or the track's
## unlit fittings, beams and flares), so the GT / PS1 / HD looks convert it like the rest.

const CONCRETE := "res://assets/env/concrete.png"
const GRANITE := "res://assets/env/granite.png"
const SNOW_TEX := "res://assets/env/snow.png"
const GRASS := "res://assets/env/grass.png"
const ROOF := "res://assets/env/roof_tiles.png"
const PLASTER := Color(0.94, 0.92, 0.86)
const WOOD := Color(0.46, 0.29, 0.16)
const SNOW := Color(0.95, 0.96, 1.0)
const SODIUM := Color(1.0, 0.64, 0.3)


static func build(t: Track) -> void:
	match t.definition.extras:
		"alpine_village":
			_alpine_village(t)
		"dockside":
			_dockside(t)
		"orchard_hills":
			_orchard_hills(t)
		"cascade":
			_cascade(t)
		"hill_town":
			_hill_town(t)
		"speedring":
			_speedring(t)
		"alpine_farm":
			_alpine_farm(t)
		_:
			TributeScenery2.build(t)


# --- Helpers ---------------------------------------------------------------------------------------

static func _free(p: Vector3, r: float, placed: Array[Vector3]) -> bool:
	for q in placed:
		if Vector2(p.x - q.x, p.z - q.z).length() < r + q.y:
			return false
	return true


## A random spot beside the road, `lo`..`hi` metres beyond the barriers, clear of the track.
static func _roadside(t: Track, lo: float, hi: float) -> Vector3:
	var n := t.samples.size()
	var i := t._rng.randi() % n
	var side := 1.0 if t._rng.randf() < 0.5 else -1.0
	var p := t.samples[i] + t._flat_out(i, side) * (TrackExtras._outer(t) + t._rng.randf_range(lo, hi))
	p.y = t.ground_height(p.x, p.z)
	return p


## Sprite instances (trees, shrubs) of the shared scenery inside `gone` are removed.
static func _clear_sprites(t: Track, gone: Callable) -> void:
	for c in t.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh:
			var mm := (c as MultiMeshInstance3D).multimesh
			var at := (c as MultiMeshInstance3D).position
			for k in mm.instance_count:
				var xf := mm.get_instance_transform(k)
				if gone.call(xf.origin + at):
					mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), xf.origin + Vector3.DOWN * 5.0))


## Only `keep_share` of the shared scenery's trees (nodes whose name starts with one of the
## prefixes) are kept, the rest removed (open country). The choice follows the tree's position, so
## near trees and their far cards go together.
static func _thin_sprites(t: Track, prefixes: Array, keep_share: float) -> void:
	for c in t.get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null or not prefixes.any(func(pre: String) -> bool: return String(c.name).begins_with(pre)):
			continue
		var mm := mmi.multimesh
		for k in mm.instance_count:
			var xf := mm.get_instance_transform(k)
			var p := xf.origin + mmi.position
			if float(hash(Vector2i(roundi(p.x * 4.0), roundi(p.z * 4.0))) % 1000) / 1000.0 > keep_share:
				mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), xf.origin + Vector3.DOWN * 5.0))


## Triangles of the named merged meshes whose centre satisfies `gone` are removed (so a square or a
## harbour can be cleared out of buildings the shared scenery already put there).
static func _clear_meshes(t: Track, names: Array, gone: Callable) -> void:
	for nm: String in names:
		var mi := t.get_node_or_null(NodePath(nm)) as MeshInstance3D
		if mi == null or not (mi.mesh is ArrayMesh):
			continue
		var src := mi.mesh as ArrayMesh
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			if idx.is_empty():
				idx.resize(verts.size())
				for k in verts.size():
					idx[k] = k
			var keep := PackedInt32Array()
			for k in range(0, idx.size() - 2, 3):
				var c := (verts[idx[k]] + verts[idx[k + 1]] + verts[idx[k + 2]]) / 3.0
				if not gone.call(c):
					keep.append(idx[k])
					keep.append(idx[k + 1])
					keep.append(idx[k + 2])
			if keep.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr)
		mi.mesh = out


## Signs, labels and flares standing inside `gone` are removed too.
static func _clear_extras(t: Track, gone: Callable) -> void:
	for c in t.get_children():
		if c is Label3D and gone.call((c as Label3D).position):
			c.queue_free()
		elif c is MeshInstance3D and not ((c as MeshInstance3D).mesh is ArrayMesh) and not (c.name in ["Sea", "Beach"]) and gone.call((c as MeshInstance3D).position):
			c.queue_free()
		elif c is Node3D and not (c is MeshInstance3D) and not (c is MultiMeshInstance3D) and not (c is StaticBody3D) and c.get_child_count() > 0 and gone.call((c as Node3D).position):
			c.queue_free()
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var sizes := PackedFloat32Array()
	for k in t._flare_pts.size():
		if not gone.call(t._flare_pts[k]):
			pts.append(t._flare_pts[k])
			cols.append(t._flare_cols[k])
			sizes.append(t._flare_sizes[k])
	t._flare_pts = pts
	t._flare_cols = cols
	t._flare_sizes = sizes


## A pool of lamp light on the ground (an ellipse fan of the beam material).
static func _pool(t: Track, foot: Vector3, along: Vector3, across: Vector3, col: Color, alpha: float) -> void:
	var ring := []
	for q in 10:
		var a := TAU * q / 10.0
		ring.append(foot + along * cos(a) + across * sin(a))
	t._beam(foot + Vector3.UP * 0.05, ring, col, alpha, 0.0)


## A street lamp: post, sodium head, flare and a light pool on the ground.
static func _lamp(t: Track, fit: SurfaceTool, p: Vector3, h: float, col: Color) -> void:
	t._box_st(fit, p + Vector3.UP * h * 0.5, Vector3(0.1, h * 0.5, 0.1), Basis.IDENTITY, Color(0.14, 0.14, 0.15))
	t._box_st(fit, p + Vector3.UP * (h + 0.1), Vector3(0.35, 0.1, 0.25), Basis.IDENTITY, col)
	t._flare(p + Vector3.UP * (h - 0.1), col.lightened(0.15), 3.0)
	_pool(t, p + Vector3.UP * 0.1, Vector3(7.0, 0, 0), Vector3(0, 0, 7.0), col, 0.12)


## A distant ring of low hills (pale with distance) to give the long views a horizon.
static func _far_hills(t: Track, margin: float, count: int, h_lo: float, h_hi: float, col: Color, skip: Callable = Callable()) -> void:
	var st := TrackExtras._st()
	var b := t._bounds(margin)
	var c := b.get_center()
	var rx := b.size.x * 0.5
	var rz := b.size.y * 0.5
	for k in count:
		var a := TAU * k / count + t._rng.randf_range(-0.05, 0.05)
		var p := Vector3(c.x + cos(a) * rx, 0.0, c.y + sin(a) * rz)
		if skip.is_valid() and skip.call(p):
			continue
		var r := t._rng.randf_range(130.0, 260.0)
		var h := t._rng.randf_range(h_lo, h_hi)
		var tone := col * t._rng.randf_range(0.92, 1.06)
		tone.a = 1.0
		var shape := t._jagged(9, 0.2)
		t._prism(st, p, shape, r, -4.0, h * 0.55, 0.62, tone)
		t._prism(st, p, shape, r * 0.62, h * 0.5, h, 0.4, tone.lightened(0.04))
	TrackExtras._commit(t, "FarHills", st, Track.surface_material(GRASS, 30.0, true))


## A wooden rail fence along the road, `off` metres beyond the barriers, on stretches clear of
## stands, tunnels and buildings.
static func _fences(t: Track, st: SurfaceTool, off: float, share: float) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	for side: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		var run := 0
		for i in range(0, n, 3):
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + off + t._embank_reach(t.samples[i].y))
			p.y = t.ground_height(p.x, p.z)
			var ok := not t.in_tunnel(i, 6) and not t._in_stand(i, side) and not t._too_close(p, outer + off - 1.0) and not t._in_lake(p, 3.0)
			if run <= 0 and ok and t._rng.randf() < share * 0.08:
				run = t._rng.randi_range(20, 50)
			if run > 0 and ok and prev != Vector3.INF and prev.distance_to(p) < 14.0:
				TrackExtras._box(t, st, p + Vector3.UP * 0.6, Vector3(0.09, 0.75, 0.09), Basis.IDENTITY, WOOD * 0.8)
				for hgt: float in [0.55, 1.05]:
					TrackExtras._beam_box(t, st, prev + Vector3.UP * hgt, p + Vector3.UP * hgt, Vector2(0.05, 0.07), WOOD)
			run -= 1
			prev = p if ok else Vector3.INF


## Clumps of meadow flowers (small tinted shrub sprites).
static func _flowers(t: Track, count: int, cols: Array) -> void:
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	var b := t._bounds(200.0)
	var outer := TrackExtras._outer(t)
	for k in count * 4:
		if xf.size() >= count:
			break
		var p := Vector3(t._rng.randf_range(b.position.x, b.end.x), 0.0, t._rng.randf_range(b.position.y, b.end.y))
		if t._too_close(p, outer + 5.0) or t._in_lake(p, 4.0):
			continue
		p.y = t.ground_height(p.x, p.z) - 0.05
		var s := t._rng.randf_range(0.7, 1.3)
		xf.append(Transform3D(Basis.from_scale(Vector3(s * 1.6, s * 0.55, 1.0)), p))
		tints.append(cols[t._rng.randi() % cols.size()])
	t._sprites("MeadowFlowers", "res://assets/env/hydrangea.png", Vector2(1.0, 1.0), xf, tints)


# --- Chalets, barns, peaks -------------------------------------------------------------------------

## An alpine chalet: white plaster ground floor, dark timber upper floor, a wide low gable roof
## facing the front (-basis.z) with a balcony and red flower boxes.
static func _chalet(t: Track, walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis) -> void:
	var base_h := 3.0
	var h := maxf(half.y * 2.0, base_h + 2.6)
	t._box_st(walls, c + Vector3.UP * (base_h * 0.5 - 1.0), Vector3(half.x, base_h * 0.5 + 1.0, half.z), basis, PLASTER)
	var wood := WOOD * t._rng.randf_range(0.85, 1.1)
	wood.a = 1.0
	t._box_st(walls, c + Vector3.UP * (base_h + (h - base_h) * 0.5), Vector3(half.x, (h - base_h) * 0.5, half.z), basis, wood)
	var front := -basis.z
	# Windows with green shutters on the front, both floors.
	for fl in 2:
		var y := 1.5 if fl == 0 else base_h + 1.3
		for wx: float in [-0.5, 0.5]:
			var wc := c + basis.x * (wx * half.x) + front * (half.z + 0.03) + Vector3.UP * y
			t._box_st(walls, wc, Vector3(0.55, 0.65, 0.05), basis, Color(0.12, 0.1, 0.1))
			for s: float in [-1.0, 1.0]:
				t._box_st(walls, wc + basis.x * (s * 0.85), Vector3(0.28, 0.65, 0.06), basis, Color(0.18, 0.4, 0.22))
	# Balcony with flower boxes.
	var bal := c + front * (half.z + 0.75) + Vector3.UP * (base_h + 0.45)
	t._box_st(walls, bal, Vector3(half.x * 0.9, 0.12, 0.75), basis, wood.darkened(0.1))
	t._box_st(walls, bal + front * 0.7 + Vector3.UP * 0.5, Vector3(half.x * 0.9, 0.45, 0.05), basis, wood.darkened(0.15))
	t._box_st(walls, bal + front * 0.8 + Vector3.UP * 1.0, Vector3(half.x * 0.85, 0.16, 0.16), basis, Color(0.86, 0.12, 0.16))
	# Roof: ridge running front to back, wide eaves.
	var top := c + Vector3.UP * h
	var ridge := Vector3.UP * (half.x * 0.5)
	var ox := basis.x * (half.x + 1.4)
	var oz := basis.z * (half.z + 1.3)
	var drop := Vector3.DOWN * 0.7
	var rc := Color(0.5, 0.42, 0.36) * t._rng.randf_range(0.85, 1.05)
	rc.a = 1.0
	t._lit_quad(roofs, top - ox - oz + drop, top - oz + ridge, top + oz + ridge, top - ox + oz + drop, rc, -basis.x + Vector3.UP)
	t._lit_quad(roofs, top + ox - oz + drop, top - oz + ridge, top + oz + ridge, top + ox + oz + drop, rc, basis.x + Vector3.UP)
	var gx := basis.x * half.x
	var gz := basis.z * half.z
	for s: float in [-1.0, 1.0]:
		t._tri_st(walls, top - gx + gz * s, top + gx + gz * s, top + gz * s + ridge * 0.92, wood, basis.z * s)


## A hay barn: tall dark timber walls on a stone plinth under a big shallow roof.
static func _barn(t: Track, walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis) -> void:
	t._box_st(walls, c + Vector3.UP * 0.2, Vector3(half.x, 1.2, half.z), basis, Color(0.6, 0.58, 0.54))
	t._box_st(walls, c + Vector3.UP * (1.4 + half.y), Vector3(half.x, half.y, half.z), basis, Color(0.36, 0.24, 0.15))
	t._box_st(walls, c - basis.z * (half.z + 0.03) + Vector3.UP * 2.6, Vector3(half.x * 0.35, 1.5, 0.05), basis, Color(0.18, 0.12, 0.08))
	var top := c + Vector3.UP * (1.4 + half.y * 2.0)
	var ridge := Vector3.UP * (half.x * 0.45)
	var ox := basis.x * (half.x + 1.2)
	var oz := basis.z * (half.z + 1.0)
	var rc := Color(0.42, 0.36, 0.32)
	t._lit_quad(roofs, top - ox - oz + Vector3.DOWN * 0.5, top - oz + ridge, top + oz + ridge, top - ox + oz + Vector3.DOWN * 0.5, rc, -basis.x + Vector3.UP)
	t._lit_quad(roofs, top + ox - oz + Vector3.DOWN * 0.5, top - oz + ridge, top + oz + ridge, top + ox + oz + Vector3.DOWN * 0.5, rc, basis.x + Vector3.UP)
	for s: float in [-1.0, 1.0]:
		t._tri_st(walls, top - basis.x * half.x + basis.z * half.z * s, top + basis.x * half.x + basis.z * half.z * s, top + basis.z * half.z * s + ridge * 0.9, Color(0.36, 0.24, 0.15), basis.z * s)


## Chalets (and barns) scattered over the slopes round the track, clear of the road and each other.
static func _scatter_chalets(t: Track, walls: SurfaceTool, roofs: SurfaceTool, count: int, lo: float, hi: float, barn_share: float, placed: Array[Vector3]) -> void:
	var outer := TrackExtras._outer(t)
	var made := 0
	for k in count * 30:
		if made >= count:
			break
		var p := _roadside(t, lo, hi)
		var barn := t._rng.randf() < barn_share
		var half := Vector3(t._rng.randf_range(4.5, 6.5), t._rng.randf_range(3.0, 3.8), t._rng.randf_range(4.5, 6.0))
		if barn:
			half = Vector3(t._rng.randf_range(5.0, 7.0), t._rng.randf_range(2.4, 3.2), t._rng.randf_range(7.0, 10.0))
		var r := maxf(half.x, half.z) + 2.0
		if t._too_close(p, outer + 4.0 + r) or t._near_stand(p) or t._in_lake(p, r + 4.0) or not _free(p, r + 3.0, placed):
			continue
		var i := t.nearest_index(p)
		var to_road := t.samples[i] - p
		to_road.y = 0.0
		var basis := Basis.looking_at(to_road.normalized(), Vector3.UP).rotated(Vector3.UP, t._rng.randf_range(-0.3, 0.3))
		p.y = minf(minf(t.ground_height(p.x + half.x, p.z + half.z), t.ground_height(p.x - half.x, p.z - half.z)), minf(t.ground_height(p.x + half.x, p.z - half.z), t.ground_height(p.x - half.x, p.z + half.z))) - 0.3
		if barn:
			_barn(t, walls, roofs, p, half, basis)
		else:
			_chalet(t, walls, roofs, p, half, basis)
		placed.append(Vector3(p.x, r, p.z))
		made += 1


## A lone rock pyramid: four ridges up to a slightly offset summit, broken into bands of rock with
## snow fields and a snow cap above a ragged snow line.
static func _pyramid_peak(t: Track, rock: SurfaceTool, snow: SurfaceTool, base: Vector3, radius: float, height: float, sides: int, snow_from: float) -> void:
	var apex := base + Vector3(radius * t._rng.randf_range(-0.12, 0.12), height, radius * t._rng.randf_range(-0.12, 0.12))
	var phase := t._rng.randf() * TAU
	var corners: Array[Vector3] = []
	for k in sides:
		var a := phase + TAU * k / sides + t._rng.randf_range(-0.18, 0.18)
		corners.append(base + Vector3(cos(a), 0.0, sin(a)) * radius * t._rng.randf_range(0.82, 1.15))
	var rows := 9
	var cols := 6
	for k in sides:
		var b0 := corners[k]
		var b1 := corners[(k + 1) % sides]
		var outward := ((b0 + b1) * 0.5 - base)
		outward.y = 0.0
		outward = outward.normalized()
		var grid: Array = []
		for r in rows + 1:
			var v := float(r) / rows
			var line: Array[Vector3] = []
			var nc := maxi(1, int(ceil(cols * (1.0 - v))))
			for q in nc + 1:
				var u := float(q) / nc
				var p := b0.lerp(b1, u).lerp(apex, v)
				var edge := minf(u, 1.0 - u)
				if r > 0 and r < rows and edge > 0.01:
					p += outward * t._rng.randf_range(-0.035, 0.05) * radius * (1.0 - v) * minf(edge * 4.0, 1.0)
					p.y += t._rng.randf_range(-0.02, 0.02) * height
				line.append(p)
			grid.append(line)
		for r in rows:
			var lo: Array[Vector3] = grid[r]
			var hi: Array[Vector3] = grid[r + 1]
			var nl := lo.size() - 1
			var nh := hi.size() - 1
			# Stitch two rows with different counts: walk both, emitting triangles.
			var a := 0
			var b := 0
			while a < nl or b < nh:
				var ua := float(a + 1) / nl if a < nl else 2.0
				var ub := float(b + 1) / nh if b < nh else 2.0
				var tri: Array[Vector3]
				if ua <= ub:
					tri = [lo[a], lo[a + 1], hi[b]]
					a += 1
				else:
					tri = [lo[a], hi[b + 1], hi[b]]
					b += 1
				var cy := (tri[0].y + tri[1].y + tri[2].y) / 3.0 - base.y
				var line_y := snow_from * height * (1.0 + 0.12 * sin(tri[0].x * 0.013 + tri[0].z * 0.021) + t._rng.randf_range(-0.05, 0.05))
				var steep := absf(((tri[1] - tri[0]).cross(tri[2] - tri[0])).normalized().y)
				var is_snow := cy > line_y or (cy > line_y * 0.7 and steep > 0.55 and t._rng.randf() < 0.6)
				var col := SNOW * t._rng.randf_range(0.9, 1.0) if is_snow else Color(0.42, 0.4, 0.4) * t._rng.randf_range(0.8, 1.1)
				col.a = 1.0
				t._tri_st(snow if is_snow else rock, tri[0], tri[1], tri[2], col, outward + Vector3.UP * 0.3)


static func _commit_peaks(t: Track, rock: SurfaceTool, snow: SurfaceTool) -> void:
	var rm := TrackExtras._commit(t, "PeakRock", rock, Track.surface_material(GRANITE, 40.0, true))
	var sm := TrackExtras._commit(t, "PeakSnow", snow, Track.surface_material(SNOW_TEX, 30.0, true))
	for m in [rm, sm]:
		m.extra_cull_margin = 2000.0


# --- Grauhorn Village (alpine village) ---------------------------------------------------------------

static func _alpine_village(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var b := t._bounds(0.0)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	var n := t.samples.size()
	# The village: chalets close along the first part of the lap (the start straight and the square).
	for i in range(int(n * 0.03), int(n * 0.2), 4):
		for side: float in [-1.0, 1.0]:
			if t._rng.randf() < 0.35:
				continue
			var half := Vector3(t._rng.randf_range(4.5, 6.0), t._rng.randf_range(3.0, 3.8), t._rng.randf_range(4.5, 5.5))
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 7.0 + half.z + t._rng.randf_range(0.0, 10.0))
			var r := maxf(half.x, half.z) + 1.5
			if t._too_close(p, outer + 3.0 + r * 0.8) or t._in_stand(i, side) or not _free(p, r, placed):
				continue
			p.y = t.ground_height(p.x, p.z) - 0.4
			_chalet(t, walls, roofs, p, half, Basis.looking_at(-t._flat_out(i, side), Vector3.UP))
			placed.append(Vector3(p.x, r, p.z))
	_village_church(t, walls, roofs, int(n * 0.12), placed)
	_scatter_chalets(t, walls, roofs, 34, 12.0, 160.0, 0.25, placed)
	var fence := TrackExtras._st()
	_fences(t, fence, 5.0, 0.8)
	TrackExtras._commit(t, "Chalets", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "ChaletRoofs", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.75, 0.68, 0.62)))
	TrackExtras._commit(t, "Fences", fence, Track.surface_material(CONCRETE, 3.0, true))
	_flowers(t, 700, [Color(1.0, 0.95, 0.4), Color(0.95, 0.95, 0.95), Color(0.75, 0.55, 0.95), Color(1.0, 0.6, 0.7)])
	# The Grauhorn: a lone pyramid beyond the end of the start straight, with lesser peaks beside it.
	var rock := TrackExtras._st()
	var snow := TrackExtras._st()
	var c := Vector3(b.end.x + 760.0, -10.0, b.get_center().y - b.size.y * 0.1)
	_pyramid_peak(t, rock, snow, c, 520.0, 1080.0, 4, 0.55)
	for s: float in [-1.0, 1.0]:
		var q := c + Vector3(120.0, 0.0, s * t._rng.randf_range(700.0, 820.0))
		_pyramid_peak(t, rock, snow, q, 420.0, t._rng.randf_range(480.0, 600.0), 5, 0.4)
	_commit_peaks(t, rock, snow)


## A white alpine church with a tall tower and a dark pointed spire beside the road at sample i.
static func _village_church(t: Track, walls: SurfaceTool, roofs: SurfaceTool, i0: int, placed: Array[Vector3]) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	for k in 40:
		var i := (i0 + k * 7) % n
		for side: float in [1.0, -1.0]:
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 22.0)
			if t._too_close(p, outer + 12.0) or t._in_stand(i, side) or not _free(p, 14.0, placed):
				continue
			var basis := Basis.looking_at(t._flat_out(i, side).cross(Vector3.UP), Vector3.UP)
			p.y = t.ground_height(p.x, p.z) - 0.5
			t._house(walls, roofs, p, Vector3(5.5, 4.5, 10.0), basis.rotated(Vector3.UP, PI * 0.5), PLASTER, true, Color(0.45, 0.4, 0.38))
			var tw := p + basis.z * 12.0
			t._box_st(walls, tw + Vector3.UP * 10.0, Vector3(2.6, 11.5, 2.6), basis, PLASTER)
			for face: Vector3 in [basis.x, -basis.x, basis.z, -basis.z]:
				t._box_st(walls, tw + Vector3.UP * 18.5 + face * 2.62, Vector3(0.7, 1.2, 0.7) * (Vector3.ONE - face.abs()) + face.abs() * 0.04, Basis.IDENTITY, Color(0.1, 0.09, 0.08))
				t._box_st(walls, tw + Vector3.UP * 15.0 + face * 2.62, Vector3(0.9, 0.9, 0.9) * (Vector3.ONE - face.abs()) + face.abs() * 0.04, Basis.IDENTITY, Color(0.95, 0.85, 0.35))
			TrackExtras._cone(t, roofs, tw + Vector3.UP * 21.5, 3.3, tw + Vector3.UP * 34.0, 4, Color(0.3, 0.26, 0.24), PI * 0.25)
			placed.append(Vector3(p.x, 16.0, p.z))
			return


# --- Dockside Nocturne (night port city) --------------------------------------------------------------

static func _dockside(t: Track) -> void:
	var d := t.definition
	var shore := d.sea_shore_x
	var b := t._bounds(0.0)
	var outer := TrackExtras._outer(t)
	var harbour := func(p: Vector3) -> bool: return p.x > shore - 8.0
	_clear_meshes(t, ["City", "CityNeon", "CityBlink"], harbour)
	_clear_extras(t, harbour)
	var beach := t.get_node_or_null("Beach")
	if beach:
		beach.free()
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	var z0 := b.position.y - 300.0
	var z1 := b.end.y + 300.0
	var xq := shore - 36.0
	# The quay: a concrete apron to the water's edge with a dark wall face, bollards and a kerb.
	TrackExtras._box(t, st, Vector3((xq + shore) * 0.5, 0.15, (z0 + z1) * 0.5), Vector3((shore - xq) * 0.5, 0.3, (z1 - z0) * 0.5), Basis.IDENTITY, Color(0.42, 0.42, 0.44))
	t._lit_quad(st, Vector3(shore, 0.45, z0), Vector3(shore, 0.45, z1), Vector3(shore, -3.0, z1), Vector3(shore, -3.0, z0), Color(0.22, 0.22, 0.24), Vector3.RIGHT)
	TrackExtras._box(t, st, Vector3(shore - 0.6, 0.6, (z0 + z1) * 0.5), Vector3(0.5, 0.2, (z1 - z0) * 0.5), Basis.IDENTITY, Color(0.85, 0.7, 0.2))
	var z := z0
	while z < z1:
		TrackExtras._box(t, st, Vector3(shore - 2.0, 0.8, z), Vector3(0.3, 0.35, 0.3), Basis.IDENTITY, Color(0.15, 0.15, 0.16))
		z += 18.0
	# Container cranes along the quay, boxes stacked between them, flood masts.
	var zc := b.position.y + 60.0
	var crane := 0
	while zc < b.end.y - 40.0:
		if crane % 2 == 0:
			_crane(t, st, fit, Vector3(shore - 14.0, 0.45, zc))
		else:
			_containers(t, st, Vector3(shore - 16.0, 0.45, zc), 70.0)
		crane += 1
		zc += 95.0
	z = z0 + 30.0
	while z < z1:
		var m := Vector3(xq + 6.0, 0.45, z)
		if not t._too_close(m, outer + 3.0):
			t._box_st(fit, m + Vector3.UP * 9.0, Vector3(0.2, 9.0, 0.2), Basis.IDENTITY, Color(0.2, 0.2, 0.22))
			for q in 3:
				var hp := m + Vector3(0.6 + q * 0.0, 18.0, (q - 1) * 0.9)
				t._box_st(fit, hp, Vector3(0.25, 0.3, 0.35), Basis.IDENTITY, SODIUM)
				t._flare(hp + Vector3.RIGHT * 0.3, SODIUM, 3.6)
			_pool(t, m + Vector3(10.0, 0.0, 0.0), Vector3(14.0, 0, 0), Vector3(0, 0, 14.0), SODIUM, 0.14)
		z += 70.0
	# Ships moored along the quay.
	var zs := b.position.y - 120.0
	var ship := 0
	while zs < b.end.y + 60.0:
		var len := t._rng.randf_range(110.0, 170.0)
		_ship(t, st, fit, Vector3(shore + 16.0, 0.0, zs + len * 0.5), len, ship)
		zs += len + t._rng.randf_range(40.0, 90.0)
		ship += 1
	# Flyovers across the straights and a cut-and-cover tunnel on the longest one.
	var spans := _straights(t, 46, 0.003)
	var used: Array[int] = []
	if not spans.is_empty():
		var longest: Vector2i = spans[0]
		for s: Vector2i in spans:
			if s.y > longest.y and t.samples[s.x].x < shore - 90.0:
				longest = s
		var tl := mini(60, longest.y - 30)
		var ts := longest.x + (longest.y - tl) / 2
		_cut_tunnel(t, st, fit, ts, tl)
		used.append(ts + tl / 2)
	var flyovers := 0
	for s: Vector2i in spans:
		if flyovers >= 3:
			break
		var mid := s.x + s.y / 2
		var near := false
		for u in used:
			if absi(u - mid) < 140:
				near = true
		if near or t.samples[mid].x > shore - 90.0:
			continue
		_flyover(t, st, fit, mid, true)
		used.append(mid)
		flyovers += 1
	TrackExtras._commit(t, "Docks", st, Track.surface_material(CONCRETE, 6.0, true))
	night_streets(t)


## Straight stretches: (first sample, length) of runs at least `min_len` samples long whose
## curvature stays under `kmax`, away from the start line; longest first.
static func _straights(t: Track, min_len: int, kmax: float) -> Array[Vector2i]:
	var n := t.samples.size()
	var out: Array[Vector2i] = []
	var st := -1
	for i in range(int(n * 0.07), int(n * 0.96)):
		var ok := t.curvature[i] < kmax and not t.in_tunnel(i, 8)
		if ok and st < 0:
			st = i
		if (not ok or i == int(n * 0.96) - 1) and st >= 0:
			if i - st >= min_len:
				out.append(Vector2i(st, i - st))
			st = -1
	out.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return a.y > c.y)
	return out


static func _crane(t: Track, st: SurfaceTool, fit: SurfaceTool, base: Vector3) -> void:
	var red := Color(0.78, 0.22, 0.14)
	var white := Color(0.9, 0.9, 0.88)
	var legs: Array[Vector3] = []
	for sx: float in [-11.0, 11.0]:
		for sz: float in [-8.0, 8.0]:
			legs.append(base + Vector3(sx, 0.0, sz))
	for p in legs:
		TrackExtras._beam_box(t, st, p, p + Vector3.UP * 34.0, Vector2(0.7, 0.7), red)
	for sx: float in [-11.0, 11.0]:
		TrackExtras._beam_box(t, st, base + Vector3(sx, 34.0, -8.0), base + Vector3(sx, 34.0, 8.0), Vector2(0.8, 0.8), red)
		TrackExtras._beam_box(t, st, base + Vector3(sx, 6.0, -8.0), base + Vector3(sx, 6.0, 8.0), Vector2(0.5, 0.5), red)
	for sz: float in [-8.0, 8.0]:
		TrackExtras._beam_box(t, st, base + Vector3(-11.0, 34.0, sz), base + Vector3(11.0, 34.0, sz), Vector2(0.6, 0.6), white)
	# Boom out over the water and a short back reach, with the trolley house on top.
	TrackExtras._box(t, st, base + Vector3(18.0, 36.0, 0.0), Vector3(40.0, 1.0, 2.6), Basis.IDENTITY, white, true)
	TrackExtras._box(t, st, base + Vector3(-4.0, 39.5, 0.0), Vector3(5.0, 2.5, 4.0), Basis.IDENTITY, white, true)
	TrackExtras._beam_box(t, st, base + Vector3(-11.0, 37.0, 0.0), base + Vector3(0.0, 52.0, 0.0), Vector2(0.4, 0.4), red)
	TrackExtras._beam_box(t, st, base + Vector3(0.0, 52.0, 0.0), base + Vector3(56.0, 37.0, 0.0), Vector2(0.25, 0.25), white)
	t._box_st(fit, base + Vector3(-4.0, 39.5, -4.05), Vector3(3.0, 0.6, 0.05), Basis.IDENTITY, Color(1.0, 0.85, 0.55))
	for p: Vector3 in [base + Vector3(0.0, 52.6, 0.0), base + Vector3(57.0, 37.6, 0.0), base + Vector3(-22.0, 37.6, 0.0)]:
		t._box_st(fit, p, Vector3(0.3, 0.3, 0.3), Basis.IDENTITY, Color(1.0, 0.15, 0.1))
		t._flare(p, Color(1.0, 0.15, 0.1), 2.6)
	for sz: float in [-8.0, 8.0]:
		var lp := base + Vector3(-11.6, 30.0, sz)
		t._flare(lp, SODIUM, 2.6)
		_pool(t, base + Vector3(-6.0, 0.05, sz), Vector3(8.0, 0, 0), Vector3(0, 0, 8.0), SODIUM, 0.12)


static func _containers(t: Track, st: SurfaceTool, c: Vector3, length: float) -> void:
	var cols := [Color(0.7, 0.18, 0.12), Color(0.12, 0.3, 0.55), Color(0.2, 0.45, 0.28), Color(0.85, 0.6, 0.15), Color(0.6, 0.6, 0.62), Color(0.45, 0.25, 0.4)]
	for row in 3:
		var z := c.z - length * 0.5
		while z < c.z + length * 0.5 - 6.0:
			var stack := t._rng.randi_range(1, 3)
			for h in stack:
				var col: Color = cols[t._rng.randi() % cols.size()] * t._rng.randf_range(0.85, 1.05)
				col.a = 1.0
				TrackExtras._box(t, st, Vector3(c.x - 6.0 + row * 2.7, c.y + 1.3 + h * 2.6, z + 6.1), Vector3(1.22, 1.28, 6.0), Basis.IDENTITY, col)
			z += 12.6


## A moored freighter: dark hull with a red boot top, deck cargo, a white superstructure at the
## stern with lit windows and mast lights.
static func _ship(t: Track, st: SurfaceTool, fit: SurfaceTool, c: Vector3, len: float, k: int) -> void:
	var hull: Color = [Color(0.12, 0.16, 0.22), Color(0.2, 0.08, 0.08), Color(0.1, 0.2, 0.16)][k % 3]
	var beam := len * 0.075
	TrackExtras._box(t, st, c + Vector3(0.0, 1.0, 0.0), Vector3(beam, 1.2, len * 0.5), Basis.IDENTITY, Color(0.55, 0.14, 0.1))
	TrackExtras._box(t, st, c + Vector3(0.0, 5.2, 0.0), Vector3(beam, 3.0, len * 0.5), Basis.IDENTITY, hull)
	t._tri_st(st, c + Vector3(-beam, 8.2, len * 0.5), c + Vector3(beam, 8.2, len * 0.5), c + Vector3(0.0, 8.2, len * 0.5 + beam * 1.6), hull, Vector3.UP)
	t._lit_quad(st, c + Vector3(-beam, 8.2, len * 0.5), c + Vector3(0.0, 8.2, len * 0.5 + beam * 1.6), c + Vector3(0.0, -0.2, len * 0.5 + beam * 0.4), c + Vector3(-beam, -0.2, len * 0.5), hull, Vector3(-1, 0, 1))
	t._lit_quad(st, c + Vector3(beam, 8.2, len * 0.5), c + Vector3(0.0, 8.2, len * 0.5 + beam * 1.6), c + Vector3(0.0, -0.2, len * 0.5 + beam * 0.4), c + Vector3(beam, -0.2, len * 0.5), hull, Vector3(1, 0, 1))
	var stern := c + Vector3(0.0, 8.2, -len * 0.5 + 12.0)
	TrackExtras._box(t, st, stern + Vector3.UP * 6.0, Vector3(beam * 0.9, 6.0, 7.0), Basis.IDENTITY, Color(0.9, 0.9, 0.88))
	TrackExtras._box(t, st, stern + Vector3.UP * 14.0, Vector3(beam * 1.05, 1.6, 4.0), Basis.IDENTITY, Color(0.92, 0.92, 0.9))
	TrackExtras._box(t, st, stern + Vector3(0.0, 17.5, -3.0), Vector3(1.6, 3.0, 1.6), Basis.IDENTITY, Color(0.75, 0.2, 0.15))
	for fl in 4:
		for e: float in [-1.0, 1.0]:
			t._box_st(fit, stern + Vector3(e * (beam * 0.9 + 0.05), 2.0 + fl * 3.2, 0.0), Vector3(0.05, 0.5, 5.5), Basis.IDENTITY, Color(1.0, 0.86, 0.55) * (0.7 if (fl + k) % 3 == 0 else 1.0))
	t._box_st(fit, stern + Vector3(0.0, 14.0, 4.05), Vector3(beam * 0.9, 0.6, 0.05), Basis.IDENTITY, Color(0.75, 0.95, 1.0))
	var cols := [Color(0.7, 0.18, 0.12), Color(0.12, 0.3, 0.55), Color(0.2, 0.45, 0.28), Color(0.85, 0.6, 0.15), Color(0.6, 0.6, 0.62)]
	var z := stern.z + 12.0
	while z < c.z + len * 0.5 - 14.0:
		for row: float in [-1.0, 0.0, 1.0]:
			var stack := t._rng.randi_range(1, 3)
			for h in stack:
				var col: Color = cols[t._rng.randi() % cols.size()]
				TrackExtras._box(t, st, Vector3(c.x + row * 2.6, 8.2 + 1.3 + h * 2.6, z + 6.1), Vector3(1.22, 1.28, 6.0), Basis.IDENTITY, col)
		z += 12.6
	for p: Vector3 in [c + Vector3(0, 30.0, -len * 0.5 + 9.0), c + Vector3(0, 16.0, len * 0.5 - 6.0)]:
		TrackExtras._beam_box(t, st, Vector3(p.x, 8.0, p.z), p, Vector2(0.2, 0.2), Color(0.8, 0.8, 0.78))
		t._flare(p + Vector3.UP * 0.4, Color(1.0, 0.95, 0.85), 2.4)


## A road flyover across the track at sample i: a deck on four columns beyond the barriers, with
## parapets and (at night) lamps, light trails of the traffic on top and a lamp under the soffit.
static func _flyover(t: Track, st: SurfaceTool, fit: SurfaceTool, i: int, night: bool, deck_col := Color(0.6, 0.6, 0.6)) -> void:
	var outer := TrackExtras._outer(t)
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var basis := Basis(across, Vector3.UP, along)
	var w := outer + 26.0
	var top := s.y + 9.5
	TrackExtras._box(t, st, Vector3(s.x, top - 0.7, s.z), Vector3(w, 0.7, 6.5), basis, deck_col, true)
	for e: float in [-1.0, 1.0]:
		TrackExtras._box(t, st, Vector3(s.x, top + 0.55, s.z) + along * (6.3 * e), Vector3(w, 0.55, 0.2), basis, deck_col.lightened(0.1))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p: Vector3 = s + across * (sx * (outer + 3.0)) + along * (sz * 4.0)
			var g := t.ground_height(p.x, p.z) - 1.0
			TrackExtras._box(t, st, Vector3(p.x, (g + top - 1.4) * 0.5, p.z), Vector3(0.8, (top - 1.4 - g) * 0.5, 0.8), basis, deck_col.darkened(0.1))
		var cap: Vector3 = s + across * (sx * (outer + 3.0))
		TrackExtras._box(t, st, Vector3(cap.x, top - 1.7, cap.z), Vector3(1.2, 0.4, 5.5), basis, deck_col.darkened(0.05))
	# Ends sloping down to the ground as ramps (or into the city blocks).
	for sx: float in [-1.0, 1.0]:
		var e0: Vector3 = Vector3(s.x, top, s.z) + across * (sx * w)
		var e1: Vector3 = e0 + across * (sx * 50.0)
		e1.y = t.ground_height(e1.x, e1.z)
		for sz: float in [-1.0, 1.0]:
			pass
		t._lit_quad(st, e0 - along * 6.5, e0 + along * 6.5, e1 + along * 6.5, e1 - along * 6.5, deck_col * 0.9, Vector3.UP)
		t._lit_quad(st, e0 - along * 6.5, e1 - along * 6.5, e1 - along * 6.5 + Vector3.DOWN * 0.1, Vector3(e0.x, e1.y, e0.z) - along * 6.5, deck_col * 0.75, -along)
		t._lit_quad(st, e0 + along * 6.5, e1 + along * 6.5, e1 + along * 6.5 + Vector3.DOWN * 0.1, Vector3(e0.x, e1.y, e0.z) + along * 6.5, deck_col * 0.75, along)
	if night:
		for x in range(-int(w), int(w), 12):
			for e: float in [-1.0, 1.0]:
				var lp: Vector3 = Vector3(s.x, top, s.z) + across * float(x) + along * (6.0 * e) + Vector3.UP * 4.0
				t._box_st(fit, lp, Vector3(0.3, 0.08, 0.2), basis, SODIUM)
				t._flare(lp, SODIUM, 2.4)
		for lane: float in [-1.0, 1.0]:
			var col := Color(1.0, 0.18, 0.12) if lane > 0.0 else Color(1.0, 0.95, 0.85)
			t._box_st(fit, Vector3(s.x, top + 0.45, s.z) + along * (lane * 2.6), Vector3(w * 0.95, 0.06, 0.12), basis, col)
		t._box_st(fit, Vector3(s.x, top - 1.45, s.z), Vector3(0.4, 0.05, 2.0), basis, Color(1.0, 0.85, 0.6))
		_pool(t, s + Vector3.UP * 0.12, along * 9.0, across * 6.0, Color(1.0, 0.8, 0.55), 0.14)


## A cut-and-cover tunnel over `len` samples from `i0`: concrete walls just behind the barriers, a
## roof slab with portals at both ends and rows of lamps along the ceiling.
static func _cut_tunnel(t: Track, st: SurfaceTool, fit: SurfaceTool, i0: int, len: int) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	var wall := Color(0.5, 0.5, 0.52)
	var hgt := 7.5
	for k in len:
		var i := (i0 + k) % n
		var j := (i + 1) % n
		var si := t.samples[i]
		var sj := t.samples[j]
		var ri := t._flat_out(i, 1.0)
		var rj := t._flat_out(j, 1.0)
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = si + ri * (outer + 0.3) * side
			var b: Vector3 = sj + rj * (outer + 0.3) * side
			t._lit_quad(st, a + Vector3.DOWN * 0.5, b + Vector3.DOWN * 0.5, b + Vector3.UP * hgt, a + Vector3.UP * hgt, wall, -ri * side)
			var ao: Vector3 = si + ri * (outer + 1.6) * side
			var bo: Vector3 = sj + rj * (outer + 1.6) * side
			t._lit_quad(st, ao + Vector3.DOWN * 0.5, bo + Vector3.DOWN * 0.5, bo + Vector3.UP * (hgt + 1.2), ao + Vector3.UP * (hgt + 1.2), wall * 0.8, ri * side)
		t._lit_quad(st, si - ri * (outer + 1.6) + Vector3.UP * hgt, si + ri * (outer + 1.6) + Vector3.UP * hgt, sj + rj * (outer + 1.6) + Vector3.UP * hgt, sj - rj * (outer + 1.6) + Vector3.UP * hgt, wall * 0.55, Vector3.DOWN)
		t._lit_quad(st, si - ri * (outer + 1.6) + Vector3.UP * (hgt + 1.2), si + ri * (outer + 1.6) + Vector3.UP * (hgt + 1.2), sj + rj * (outer + 1.6) + Vector3.UP * (hgt + 1.2), sj - rj * (outer + 1.6) + Vector3.UP * (hgt + 1.2), Color(0.3, 0.42, 0.25), Vector3.UP)
		if k % 3 == 0:
			for side: float in [-1.0, 1.0]:
				var lp: Vector3 = si + ri * (outer - 1.2) * side + Vector3.UP * (hgt - 0.2)
				t._box_st(fit, lp, Vector3(0.25, 0.08, 1.2), TrackExtras._basis_along(t.tangents[i]), Color(1.0, 0.72, 0.4))
			_pool(t, si + t.ups[i] * 0.1, Vector3(t.tangents[i].x, 0, t.tangents[i].z) * 4.0, ri * (outer - 1.0), Color(1.0, 0.7, 0.4), 0.1)
	# Portals: a deep header beam with a name band across each end.
	for e: int in [0, len]:
		var i := (i0 + e) % n
		var s := t.samples[i]
		var basis := Basis(t._flat_out(i, 1.0), Vector3.UP, Vector3(t.tangents[i].x, 0, t.tangents[i].z).normalized())
		TrackExtras._box(t, st, s + Vector3.UP * (hgt + 0.6), Vector3(outer + 3.5, 1.6, 0.8), basis, Color(0.62, 0.62, 0.64), true)
		for side: float in [-1.0, 1.0]:
			TrackExtras._box(t, st, s + basis.x * ((outer + 2.6) * side) + Vector3.UP * (hgt * 0.5), Vector3(1.2, hgt * 0.5 + 1.0, 1.0), basis, Color(0.58, 0.58, 0.6))
		var face := -1.0 if e == 0 else 1.0
		t._box_st(fit, s + Vector3.UP * (hgt + 0.6) + basis.z * (0.85 * face), Vector3(4.0, 0.5, 0.04), basis, Color(0.3, 0.75, 1.0))


# --- Poggio Dorato (Italian orchard hills) ----------------------------------------------------------

static func _orchard_hills(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var b := t._bounds(240.0)
	var placed: Array[Vector3] = []
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	# Farmhouses with terracotta roofs and a dovecote tower.
	for k in 400:
		if placed.size() >= 8:
			break
		var p := _roadside(t, 25.0, 150.0)
		if t._too_close(p, outer + 22.0) or t._in_lake(p, 30.0) or t._near_stand(p) or not _free(p, 30.0, placed):
			continue
		var basis := Basis(Vector3.UP, t._rng.randf() * TAU)
		p.y = t.ground_height(p.x, p.z) - 0.5
		var tint := Color(0.93, 0.8, 0.6) * t._rng.randf_range(0.92, 1.04)
		tint.a = 1.0
		t._house(walls, roofs, p, Vector3(8.0, 3.4, 5.5), basis, tint, true)
		t._house(walls, roofs, p + basis.x * 9.5 + basis.z * 2.0, Vector3(3.0, 5.6, 3.0), basis, tint.darkened(0.04), true)
		placed.append(Vector3(p.x, 14.0, p.z))
	# Orchards: blocks of apricot trees in rows.
	var trees: Array[Transform3D] = []
	var tints := PackedColorArray()
	for k in 600:
		if trees.size() > 2600:
			break
		var c := Vector3(t._rng.randf_range(b.position.x, b.end.x), 0.0, t._rng.randf_range(b.position.y, b.end.y))
		var size := Vector2(t._rng.randf_range(40.0, 90.0), t._rng.randf_range(30.0, 70.0))
		var r := size.length() * 0.5
		if t._too_close(c, outer + 6.0 + r * 0.5) or not _free(c, r * 0.8, placed):
			continue
		placed.append(Vector3(c.x, r * 0.8, c.z))
		var ang := t._rng.randf() * TAU
		var ax := Vector3(cos(ang), 0.0, sin(ang))
		var az := Vector3(-ax.z, 0.0, ax.x)
		var hue := t._rng.randf()
		var x := -size.x * 0.5
		while x < size.x * 0.5:
			var zz := -size.y * 0.5
			while zz < size.y * 0.5:
				var p := c + ax * x + az * zz
				if not t._too_close(p, outer + 7.0) and not t._in_lake(p, 5.0):
					p.y = t.ground_height(p.x, p.z) - 0.2
					var h := t._rng.randf_range(3.6, 4.8)
					trees.append(Transform3D(Basis.from_scale(Vector3(h * 0.62, h * 0.5, 1.0)), p))
					var shade := t._rng.randf_range(0.8, 1.0)
					var tc := Color(0.95, 0.88, 0.55) if hue < 0.6 else Color(0.88, 0.95, 0.62)
					tints.append(tc * shade)
				zz += 6.5
			x += 7.0
	t._sprites("Orchards", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), trees, tints)
	# Cypress avenues along two straights.
	var cyp: Array[Transform3D] = []
	var ct := PackedColorArray()
	var spans := _straights(t, 40, 0.004)
	for s: Vector2i in spans.slice(0, 3):
		for k in range(0, s.y, 3):
			var i := s.x + k
			for side: float in [-1.0, 1.0]:
				var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 6.0)
				if t._in_stand(i, side) or t._too_close(p, outer + 4.0):
					continue
				p.y = t.ground_height(p.x, p.z) - 0.2
				var h := t._rng.randf_range(11.0, 15.0)
				cyp.append(Transform3D(Basis.from_scale(Vector3(h * 0.16, h * 0.5, 1.0)), p))
				var sh := t._rng.randf_range(0.42, 0.55)
				ct.append(Color(sh * 0.8, sh, sh * 0.75))
	t._sprites("Cypresses", "res://assets/env/tree_pine.png", Vector2(1.0, 2.0), cyp, ct)
	# The walled village on its hill-top, beyond the far side of the circuit.
	var bb := t._bounds(0.0)
	var hc := Vector3(bb.get_center().x - bb.size.x * 0.15, 0.0, bb.position.y - 430.0)
	_hill_village(t, walls, roofs, hc)
	TrackExtras._commit(t, "Farms", walls, Track.surface_material("res://assets/env/town_facade.png", 3.4, true))
	TrackExtras._commit(t, "FarmRoofs", roofs, Track.surface_material(ROOF, 2.0, true))
	_far_hills(t, 900.0, 26, 50.0, 120.0, Color(0.55, 0.62, 0.42))


## A hill with a walled village on top: houses huddled inside a ring wall with towers, a church
## tower and a keep, olive slopes below.
static func _hill_village(t: Track, walls: SurfaceTool, roofs: SurfaceTool, hc: Vector3) -> void:
	var hill := TrackExtras._st()
	var g := t.ground_height(hc.x, hc.z) - 3.0
	var top := g + 95.0
	var shape := t._jagged(10, 0.12)
	t._prism(hill, hc, shape, 300.0, g, g + 40.0, 0.62, Color(0.55, 0.6, 0.32))
	t._prism(hill, hc, shape, 190.0, g + 38.0, g + 75.0, 0.55, Color(0.5, 0.56, 0.3))
	t._prism(hill, hc, shape, 105.0, g + 73.0, top, 0.7, Color(0.58, 0.6, 0.34))
	TrackExtras._commit(t, "VillageHill", hill, Track.surface_material(GRASS, 12.0, true)).extra_cull_margin = 800.0
	var stone := Color(0.82, 0.74, 0.6)
	var wr := 62.0
	for k in 16:
		var a0 := TAU * k / 16.0
		var a1 := TAU * (k + 1) / 16.0
		var p0 := hc + Vector3(cos(a0), 0, sin(a0)) * wr + Vector3.UP * top
		var p1 := hc + Vector3(cos(a1), 0, sin(a1)) * wr + Vector3.UP * top
		t._lit_quad(walls, p0 + Vector3.DOWN * 6.0, p1 + Vector3.DOWN * 6.0, p1 + Vector3.UP * 7.0, p0 + Vector3.UP * 7.0, stone, (p0 + p1) * 0.5 - hc)
		if k % 4 == 0:
			t._box_st(walls, p0 + Vector3.UP * 4.0, Vector3(3.2, 7.0, 3.2), Basis(Vector3.UP, a0), stone.darkened(0.05))
	var tints := [Color(0.95, 0.85, 0.66), Color(0.92, 0.75, 0.55), Color(0.97, 0.9, 0.78), Color(0.88, 0.7, 0.55)]
	for k in 46:
		var a := t._rng.randf() * TAU
		var r := sqrt(t._rng.randf()) * (wr - 10.0)
		var p := hc + Vector3(cos(a), 0, sin(a)) * r + Vector3.UP * (top - 0.5)
		var half := Vector3(t._rng.randf_range(3.5, 6.0), t._rng.randf_range(3.0, 6.0), t._rng.randf_range(3.5, 5.5))
		var tc: Color = tints[t._rng.randi() % tints.size()]
		t._house(walls, roofs, p, half, Basis(Vector3.UP, t._rng.randf() * TAU), tc, true)
	t._bell_tower(walls, roofs, hc + Vector3(12.0, top - 0.5, -8.0), Vector3(3.0, 17.0, 3.0))
	t._box_st(walls, hc + Vector3(-20.0, top + 9.0, 15.0), Vector3(7.0, 12.0, 7.0), Basis.IDENTITY, stone)
	for k in 4:
		var cp := hc + Vector3(-20.0, top + 21.6, 15.0) + Vector3([-5.5, 5.5, -5.5, 5.5][k], 0.0, [-5.5, -5.5, 5.5, 5.5][k])
		t._box_st(walls, cp, Vector3(1.2, 0.8, 1.2), Basis.IDENTITY, stone)


## Stone arches under a stone road bridge: a row of round arches on piers down to the ground or
## the creek, on both faces, with the arch soffits between them.
static func stone_arches(t: Track, st: SurfaceTool, run: Vector2i, outer: float) -> void:
	var n := t.samples.size()
	var stone := Color(0.8, 0.72, 0.58)
	var span := 16.0
	var pier := 4.0
	var d0 := t.distances[run.x % n]
	var prev: Array = []
	for k in run.y + 1:
		var i := (run.x + k) % n
		var u := fposmod(t.distances[i] - d0, span)
		var deck := t.samples[i].y - 2.0
		var cur: Array = []
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * outer
			var g := t.ground_height(p.x, p.z) - 1.0
			var bottom := g
			if u > pier:
				var x := (u - pier) / (span - pier) * 2.0 - 1.0
				var crown := deck - 1.6
				var spring := maxf(g + 1.5, crown - (span - pier) * 0.5)
				bottom = spring + (crown - spring) * sqrt(maxf(1.0 - x * x, 0.0))
			cur.append([Vector3(p.x, bottom, p.z), Vector3(p.x, deck, p.z), u > pier])
		if not prev.is_empty():
			for s in 2:
				var a: Array = prev[s]
				var c: Array = cur[s]
				t._lit_quad(st, a[0], c[0], c[1], a[1], stone * (0.95 if s == 0 else 0.9), t._flat_out(i, -1.0 if s == 0 else 1.0))
			if bool(prev[0][2]) and bool(cur[0][2]):
				t._lit_quad(st, prev[0][0], cur[0][0], cur[1][0], prev[1][0], stone * 0.6, Vector3.DOWN)
		prev = cur


# --- Cascade Ridge (forest mountain with a waterfall) ----------------------------------------------

static func _cascade(t: Track) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	# The waterfall cliff: beside the gentlest stretch in the second half of the lap, on the open side.
	var best := -1
	var best_score := INF
	var best_side := 1.0
	for i in range(int(n * 0.4), int(n * 0.85), 4):
		if t.in_tunnel(i, 40):
			continue
		var score := 0.0
		for k in range(-15, 16, 3):
			score += t.curvature[(i + k) % n]
		for side: float in [-1.0, 1.0]:
			if t._in_stand(i, side):
				continue
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 70.0)
			if t._too_close(p, outer + 55.0):
				continue
			if score < best_score:
				best_score = score
				best = i
				best_side = side
	if best >= 0:
		_waterfall(t, best, best_side)
	# Granite outcrops along the road.
	var st := TrackExtras._st()
	for i in range(0, n, 11):
		if t.in_tunnel(i, 10) or t._rng.randf() < 0.55:
			continue
		var side := 1.0 if t._rng.randf() < 0.5 else -1.0
		var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + t._rng.randf_range(5.0, 18.0))
		if t._too_close(p, outer + 4.0) or t._in_stand(i, side):
			continue
		var r := t._rng.randf_range(2.0, 6.0)
		p.y = t.ground_height(p.x, p.z) - 0.8
		t._prism(st, p, t._jagged(6, 0.3), r, p.y, p.y + r * t._rng.randf_range(0.8, 2.0), 0.55, Color(0.52, 0.5, 0.48) * t._rng.randf_range(0.85, 1.05))
	TrackExtras._commit(t, "Outcrops", st, Track.surface_material(GRANITE, 12.0, true))
	var fit := TrackExtras._st()
	_main_stand_roof(t, fit)
	TrackExtras._commit(t, "StandRoofs", fit, Track.surface_material(CONCRETE, 4.0, true))


## A great granite cliff beside the road at sample i with a waterfall down its face into a pool,
## mist at its foot.
static func _waterfall(t: Track, i: int, side: float) -> void:
	var outer := TrackExtras._outer(t)
	var out := t._flat_out(i, side)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var s := t.samples[i]
	var g := t.ground_height(s.x + out.x * (outer + 30.0), s.z + out.z * (outer + 30.0))
	var cliff := TrackExtras._st()
	var foot := s + out * (outer + 26.0)
	foot.y = minf(g, s.y - 2.0)
	var height := 64.0
	# Cliff: a curved wall of tall rock prisms behind the fall, stepping down at both ends.
	for k in range(-5, 6):
		var off := float(k) * 13.0
		var hk := height * (1.0 - absf(k) * 0.08) * t._rng.randf_range(0.78, 1.08)
		var c := foot + out * (22.0 + absf(k) * 2.5) + along * off
		var y0 := t.ground_height(c.x, c.z) - 4.0
		var col := Color(0.5, 0.48, 0.46) * t._rng.randf_range(0.85, 1.05)
		col.a = 1.0
		t._prism(cliff, c, t._jagged(7, 0.3), 16.0, minf(y0, foot.y - 4.0), foot.y + hk * 0.55, 0.85, col)
		t._prism(cliff, c + out * 3.0, t._jagged(6, 0.3), 13.0, foot.y + hk * 0.5, foot.y + hk, 0.7, col.lightened(0.05))
		t._prism(cliff, c + out * 6.0, t._jagged(6, 0.2), 12.0, foot.y + hk - 2.0, foot.y + hk + 6.0, 0.5, Color(0.28, 0.4, 0.22))
	TrackExtras._commit(t, "Cliff", cliff, Track.surface_material(GRANITE, 14.0, true))
	# The fall: strands down the face, arcing out a little, wider at the foot.
	var fall := SurfaceTool.new()
	fall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip := foot + out * 7.5 + Vector3.UP * height * 0.97
	var steps := 12
	for strand in 2:
		var shift := along * (strand * 11.0 - 5.5)
		for q in steps:
			var t0 := float(q) / steps
			var t1 := float(q + 1) / steps
			var pts: Array[Vector3] = []
			var ws: Array[float] = []
			for tt: float in [t0, t1]:
				var p := lip.lerp(foot + out * 3.0, tt) + shift * (1.0 + tt * 0.3)
				p -= out * (tt * (1.0 - tt) * 5.0)
				pts.append(p)
				ws.append(lerpf(4.0, 7.5, sqrt(tt)))
			var quad := [pts[0] - along * ws[0], pts[0] + along * ws[0], pts[1] + along * ws[1], pts[1] - along * ws[1]]
			var uvs := [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]
			for v: int in [0, 1, 2, 0, 2, 3]:
				fall.set_normal(-out)
				fall.set_uv(uvs[v])
				fall.add_vertex(quad[v])
	var fm := MeshInstance3D.new()
	fm.name = "Waterfall"
	fm.mesh = fall.commit()
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://src/track/waterfall.gdshader")
	wmat.set_shader_parameter("seed", 3.0)
	fm.material_override = wmat
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(fm)
	# Pool and foam at the foot, a stream away along the cliff, mist.
	var pool_c := foot + out * 2.0
	var pool := MeshInstance3D.new()
	pool.name = "FallPool"
	var disc := CylinderMesh.new()
	disc.top_radius = 12.0
	disc.bottom_radius = 12.0
	disc.height = 0.2
	disc.radial_segments = 20
	pool.mesh = disc
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.16, 0.32, 0.34)
	pm.roughness = 0.15
	pm.metallic_specular = 0.8
	pool.material_override = pm
	pool.position = pool_c + Vector3.UP * 0.35
	t.add_child(pool)
	var foam := MeshInstance3D.new()
	foam.name = "FallFoam"
	var fd := CylinderMesh.new()
	fd.top_radius = 8.0
	fd.bottom_radius = 8.0
	fd.height = 0.05
	fd.radial_segments = 16
	foam.mesh = fd
	var fmat := ShaderMaterial.new()
	fmat.shader = load("res://src/track/waterfall.gdshader")
	fmat.set_shader_parameter("pool", true)
	foam.material_override = fmat
	foam.position = foot + out * 3.0 + Vector3.UP * 0.5
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(foam)
	var rim := TrackExtras._st()
	for k in 9:
		var a := TAU * k / 9.0
		var rp := pool_c + Vector3(cos(a), 0.0, sin(a)) * 12.5
		var ry := minf(t.ground_height(rp.x, rp.z), pool_c.y) - 0.6
		t._prism(rim, Vector3(rp.x, ry, rp.z), t._jagged(5, 0.3), t._rng.randf_range(1.6, 3.0), ry, pool_c.y + t._rng.randf_range(0.8, 1.8), 0.6, Color(0.46, 0.45, 0.43))
	TrackExtras._commit(t, "PoolRocks", rim, Track.surface_material(GRANITE, 8.0, true))
	var mist: Array[Transform3D] = []
	for k in 7:
		var mp := foot + out * t._rng.randf_range(0.0, 6.0) + along * t._rng.randf_range(-9.0, 9.0) + Vector3.UP * t._rng.randf_range(0.5, 7.0)
		var w := t._rng.randf_range(12.0, 22.0)
		mist.append(Transform3D(Basis.from_scale(Vector3(w, w * 0.4, 1.0)), mp))
	t._build_mist(mist)
	var centre := foot + out * 20.0
	_clear_sprites(t, func(p: Vector3) -> bool: return Vector2(p.x - centre.x, p.z - centre.z).length() < 34.0 or Vector2(p.x - pool_c.x, p.z - pool_c.z).length() < 15.0)


## A cantilevered roof over the painted grandstands on the start straight.
static func _main_stand_roof(t: Track, st: SurfaceTool) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	for stand in t._stands:
		var i0: int = stand[0]
		var len: int = stand[1]
		var side: float = stand[2]
		if i0 > n * 0.15 and i0 < n * 0.9:
			continue
		var prev := Vector3.INF
		for k in range(0, len + 1, 2):
			var i := (i0 + k) % n
			var o := t._flat_out(i, side)
			var front: Vector3 = t.samples[i] + o * (outer + Track.STAND_GAP + 1.0) + Vector3.UP * (Track.STAND_FRONT_H + Track.STAND_RISE + 4.0)
			var back: Vector3 = t.samples[i] + o * (outer + Track.STAND_GAP + Track.STAND_DEPTH + 2.0) + Vector3.UP * (Track.STAND_FRONT_H + Track.STAND_RISE + 5.5)
			if prev != Vector3.INF:
				t._lit_quad(st, prev, front, back, prev + (back - front), Color(0.85, 0.86, 0.88), Vector3.UP)
			if k % 8 == 0:
				var bg := back
				bg.y = t.ground_height(back.x, back.z) - 0.5
				TrackExtras._beam_box(t, st, bg, back, Vector2(0.3, 0.3), Color(0.35, 0.36, 0.4))
				TrackExtras._beam_box(t, st, back, front, Vector2(0.2, 0.35), Color(0.35, 0.36, 0.4))
			prev = front


# --- Montevento (hill-top old town) ------------------------------------------------------------------

static func _hill_town(t: Track) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	# The cathedral square opens beside the highest stretch of the road.
	var top := 0
	for i in n:
		if t.samples[i].y > t.samples[top].y and not t.in_tunnel(i, 20):
			top = i
	var best := -1
	var best_side := 1.0
	for k in range(0, 160, 4):
		for dir: int in [1, -1]:
			var i := (top + k * dir + n) % n
			if t.curvature[i] > 0.012:
				continue
			for side: float in [1.0, -1.0]:
				var c: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 34.0)
				if not t._too_close(c, outer + 26.0):
					best = i
					best_side = side
					break
			if best >= 0:
				break
		if best >= 0:
			break
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var paving := TrackExtras._st()
	if best >= 0:
		_piazza(t, walls, roofs, paving, best, best_side)
	TrackExtras._commit(t, "Cathedral", walls, Track.surface_material("res://assets/env/old_facade.png", 3.4, true))
	TrackExtras._commit(t, "CathedralRoofs", roofs, Track.surface_material(ROOF, 2.0, true))
	TrackExtras._commit(t, "Piazza", paving, Track.surface_material("res://assets/env/stone_paving.png", 8.0, true))
	_far_hills(t, 700.0, 24, 60.0, 150.0, Color(0.5, 0.58, 0.42))


static func _piazza(t: Track, walls: SurfaceTool, roofs: SurfaceTool, paving: SurfaceTool, i: int, side: float) -> void:
	var outer := TrackExtras._outer(t)
	var o := t._flat_out(i, side)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var s := t.samples[i]
	var y := s.y - 0.25
	var centre := s + o * (outer + 30.0)
	var radius := 30.0
	# Clear the houses the town put there (keeping the street front by the barrier).
	var gone := func(p: Vector3) -> bool:
		var q := p - centre
		var a := q.dot(along)
		var r := q.dot(o)
		return absf(a) < radius + 6.0 and r > -radius + 2.0 and r < radius + 24.0
	_clear_meshes(t, ["Town", "Roofs"], gone)
	_clear_sprites(t, gone)
	# Paving from the barrier to the cathedral steps, with a retaining skirt down to the ground.
	var c0 := s + o * outer
	var corners := [c0 - along * radius, c0 + along * radius, c0 + along * radius + o * (radius * 2.0), c0 - along * radius + o * (radius * 2.0)]
	var cy: Array[Vector3] = []
	for c: Vector3 in corners:
		cy.append(Vector3(c.x, y, c.z))
	t._lit_quad(paving, cy[0], cy[1], cy[2], cy[3], Color(0.95, 0.9, 0.82), Vector3.UP)
	for k in 4:
		var a := cy[k]
		var b := cy[(k + 1) % 4]
		var ga := minf(t.ground_height(a.x, a.z), y) - 3.0
		var gb := minf(t.ground_height(b.x, b.z), y) - 3.0
		t._lit_quad(walls, a, b, Vector3(b.x, gb, b.z), Vector3(a.x, ga, a.z), Color(0.82, 0.74, 0.62), (a + b) * 0.5 - centre)
	# The cathedral: a long nave facing the square (striped marble front), a dome on a drum at the
	# crossing and a striped bell tower beside it.
	var basis := Basis(along, Vector3.UP, o)
	var front := c0 + o * (radius * 2.0 - 2.0)
	front.y = y
	var nave := front + o * 22.0
	var light := Color(0.95, 0.92, 0.86)
	var dark := Color(0.36, 0.42, 0.38)
	t._box_st(walls, nave + Vector3.UP * 7.0, Vector3(10.0, 10.0, 22.0), basis, light)
	for band in 6:
		t._box_st(walls, front + Vector3.UP * (1.0 + band * 3.0), Vector3(10.1, 0.5, 0.2), basis, dark)
	t._box_st(walls, front + Vector3.UP * 4.0 - o * 0.1, Vector3(2.2, 4.0, 0.15), basis, Color(0.2, 0.14, 0.1))
	var gable := front + Vector3.UP * 17.0
	t._tri_st(walls, gable - along * 10.0 - o * 0.1, gable + along * 10.0 - o * 0.1, gable + Vector3.UP * 7.0 - o * 0.1, light, -o)
	var rose := front + Vector3.UP * 13.0 - o * 0.25
	for q in 12:
		var a0 := TAU * q / 12.0
		var a1 := TAU * (q + 1) / 12.0
		t._tri_st(walls, rose, rose + (along * cos(a0) + Vector3.UP * sin(a0)) * 2.6, rose + (along * cos(a1) + Vector3.UP * sin(a1)) * 2.6, Color(0.15, 0.17, 0.3) if q % 2 == 0 else Color(0.3, 0.2, 0.15), -o)
	var ridge := nave + Vector3.UP * 17.0
	t._lit_quad(roofs, ridge - along * 10.5 - o * 22.0, ridge - o * 22.0 + Vector3.UP * 6.0, ridge + o * 22.0 + Vector3.UP * 6.0, ridge - along * 10.5 + o * 22.0, Color(1, 1, 1), -along + Vector3.UP)
	t._lit_quad(roofs, ridge + along * 10.5 - o * 22.0, ridge - o * 22.0 + Vector3.UP * 6.0, ridge + o * 22.0 + Vector3.UP * 6.0, ridge + along * 10.5 + o * 22.0, Color(1, 1, 1), along + Vector3.UP)
	# Transept arms.
	t._box_st(walls, nave + o * 12.0 + Vector3.UP * 6.0, Vector3(20.0, 9.0, 7.0), basis, light)
	# Drum and dome.
	var dc := nave + o * 12.0 + Vector3.UP * 24.0
	var sides := 8
	for q in sides:
		var a0 := TAU * q / sides
		var a1 := TAU * (q + 1) / sides
		var p0 := dc + Vector3(cos(a0), 0, sin(a0)) * 9.0
		var p1 := dc + Vector3(cos(a1), 0, sin(a1)) * 9.0
		t._lit_quad(walls, p0 + Vector3.DOWN * 9.0, p1 + Vector3.DOWN * 9.0, p1 + Vector3.UP * 3.0, p0 + Vector3.UP * 3.0, light, (p0 + p1) * 0.5 - dc)
		t._lit_quad(walls, p0 + Vector3.DOWN * 3.5 + (p0 - dc) * 0.01, p1 + Vector3.DOWN * 3.5 + (p1 - dc) * 0.01, p1 + Vector3.UP * 0.5 + (p1 - dc) * 0.01, p0 + Vector3.UP * 0.5 + (p0 - dc) * 0.01, Color(0.15, 0.13, 0.12), (p0 + p1) * 0.5 - dc)
		var rings := 5
		for r in rings:
			var b0 := PI * 0.5 * r / rings
			var b1 := PI * 0.5 * (r + 1) / rings
			var q00 := dc + Vector3.UP * (3.0 + sin(b0) * 12.0) + Vector3(cos(a0), 0, sin(a0)) * 9.4 * cos(b0)
			var q10 := dc + Vector3.UP * (3.0 + sin(b0) * 12.0) + Vector3(cos(a1), 0, sin(a1)) * 9.4 * cos(b0)
			var q01 := dc + Vector3.UP * (3.0 + sin(b1) * 12.0) + Vector3(cos(a0), 0, sin(a0)) * 9.4 * cos(b1)
			var q11 := dc + Vector3.UP * (3.0 + sin(b1) * 12.0) + Vector3(cos(a1), 0, sin(a1)) * 9.4 * cos(b1)
			t._lit_quad(roofs, q00, q10, q11, q01, Color(0.95, 0.62, 0.45), (q00 + q11) * 0.5 - dc)
		TrackExtras._beam_box(t, walls, dc + Vector3.UP * 3.0 + Vector3(cos(a0), 0, sin(a0)) * 9.5, dc + Vector3.UP * 14.6 + Vector3(cos(a0), 0, sin(a0)) * 2.4, Vector2(0.25, 0.25), light)
	t._box_st(walls, dc + Vector3.UP * 16.5, Vector3(1.8, 2.2, 1.8), Basis.IDENTITY, light)
	TrackExtras._cone(t, roofs, dc + Vector3.UP * 18.7, 2.2, dc + Vector3.UP * 22.0, 8, Color(0.6, 0.55, 0.5))
	# The striped bell tower beside the front.
	var tw := front + along * 17.0 + o * 4.0
	var th := 46.0
	for band in int(th / 3.0):
		t._box_st(walls, tw + Vector3.UP * (band * 3.0 + 1.5 - 2.0), Vector3(3.4, 1.5, 3.4), basis, light if band % 2 == 0 else dark)
	for face: Vector3 in [along, -along, o, -o]:
		t._box_st(walls, tw + Vector3.UP * (th - 6.0) + face * 3.42, Vector3(1.0, 2.2, 1.0) * (Vector3.ONE - (face as Vector3).abs()) + (face as Vector3).abs() * 0.05, Basis.IDENTITY, Color(0.08, 0.07, 0.07))
	TrackExtras._cone(t, roofs, tw + Vector3.UP * (th - 2.0), 4.0, tw + Vector3.UP * (th + 7.0), 4, Color(0.9, 0.6, 0.45), PI * 0.25)
	# A fountain in the middle of the square.
	var fc := c0 + o * (radius * 0.9)
	fc.y = y
	for q in 8:
		var a0 := TAU * q / 8.0
		var a1 := TAU * (q + 1) / 8.0
		var p0 := fc + Vector3(cos(a0), 0, sin(a0)) * 4.5
		var p1 := fc + Vector3(cos(a1), 0, sin(a1)) * 4.5
		t._lit_quad(walls, p0, p1, p1 + Vector3.UP * 0.8, p0 + Vector3.UP * 0.8, light, p0 - fc)
		t._tri_st(walls, fc + Vector3.UP * 0.6, p0 + Vector3.UP * 0.6, p1 + Vector3.UP * 0.6, Color(0.3, 0.48, 0.55), Vector3.UP)
	t._box_st(walls, fc + Vector3.UP * 1.6, Vector3(0.5, 1.6, 0.5), Basis.IDENTITY, light)
	TrackExtras._cone(t, walls, fc + Vector3.UP * 3.2, 1.6, fc + Vector3.UP * 2.7, 8, light)


# --- Highfield Speedring (fast ring in farmland) ------------------------------------------------------

static func _speedring(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	_thin_sprites(t, ["Trees_", "Pines", "Broadleaves"], 0.3)
	# Fields: a patchwork of crops over the ground, each field one colour, hedged by tree lines.
	var b := t._bounds(520.0)
	var centres: Array[Vector3] = []
	var cols: Array[Color] = []
	var palette := [Color(0.86, 0.76, 0.42), Color(0.5, 0.66, 0.3), Color(0.58, 0.46, 0.32), Color(0.95, 0.86, 0.25), Color(0.62, 0.72, 0.36), Color(0.78, 0.7, 0.5)]
	for k in 90:
		centres.append(Vector3(t._rng.randf_range(b.position.x, b.end.x), 0.0, t._rng.randf_range(b.position.y, b.end.y)))
		cols.append(palette[t._rng.randi() % palette.size()])
	var st := TrackExtras._st()
	var cell := 24.0
	var bales := TrackExtras._st()
	var nx := int(b.size.x / cell)
	var nz := int(b.size.y / cell)
	for gz in nz:
		for gx in nx:
			var p := Vector3(b.position.x + (gx + 0.5) * cell, 0.0, b.position.y + (gz + 0.5) * cell)
			if t._too_close(p, outer + 34.0) or t._near_stand(p):
				continue
			var best := 0
			var bd := INF
			var second := INF
			for k in centres.size():
				var dk := Vector2(p.x - centres[k].x, p.z - centres[k].z).length_squared()
				if dk < bd:
					second = bd
					bd = dk
					best = k
				elif dk < second:
					second = dk
			if sqrt(second) - sqrt(bd) < 3.0:
				continue
			var q := [p + Vector3(-cell * 0.5, 0, -cell * 0.5), p + Vector3(cell * 0.5, 0, -cell * 0.5), p + Vector3(cell * 0.5, 0, cell * 0.5), p + Vector3(-cell * 0.5, 0, cell * 0.5)]
			for v in 4:
				var c: Vector3 = q[v]
				q[v] = Vector3(c.x, t.ground_height(c.x, c.z) + 0.12, c.z)
			var col := cols[best] * (0.96 + 0.04 * sin(p.x * 0.05))
			col.a = 1.0
			t._lit_quad(st, q[0], q[1], q[2], q[3], col, Vector3.UP)
			if (best % 3 == 0) and cols[best].r > 0.8 and t._rng.randf() < 0.35:
				var bp := p + Vector3(t._rng.randf_range(-8, 8), 0, t._rng.randf_range(-8, 8))
				bp.y = t.ground_height(bp.x, bp.z)
				t._prism(bales, bp, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), 0.85, bp.y, bp.y + 1.3, 1.0, Color(0.85, 0.74, 0.45))
	TrackExtras._commit(t, "Fields", st, Track.surface_material(GRASS, 10.0, true))
	TrackExtras._commit(t, "HayBales", bales, Track.surface_material(GRASS, 2.0, true))
	# A big main grandstand opposite the pits and a road bridge over the back straight.
	var stand := TrackExtras._st()
	_big_grandstand(t, stand)
	var spans := _straights(t, 40, 0.0025)
	var bridge := TrackExtras._st()
	var fit := t._fitting_st()
	var n := t.samples.size()
	for s: Vector2i in spans:
		var mid := s.x + s.y / 2
		if mid > n * 0.25 and mid < n * 0.85:
			_flyover(t, bridge, fit, mid, false, Color(0.72, 0.72, 0.7))
			break
	TrackExtras._commit(t, "MainStand", stand, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "RoadBridgeOver", bridge, Track.surface_material(CONCRETE, 4.0, true))
	# Farm buildings: a barn and silos here and there.
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	for k in 200:
		if placed.size() >= 6:
			break
		var p := _roadside(t, 60.0, 260.0)
		if t._too_close(p, outer + 50.0) or not _free(p, 40.0, placed):
			continue
		var basis := Basis(Vector3.UP, t._rng.randf() * TAU)
		p.y = t.ground_height(p.x, p.z) - 0.3
		_barn(t, walls, roofs, p, Vector3(7.0, 3.5, 12.0), basis)
		for q in 2:
			var sp := p + basis.x * (12.0 + q * 6.5)
			t._prism(walls, sp, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1]), 2.8, sp.y, sp.y + 16.0, 1.0, Color(0.78, 0.8, 0.82))
			TrackExtras._cone(t, roofs, sp + Vector3.UP * 16.0, 2.9, sp + Vector3.UP * 18.5, 10, Color(0.6, 0.62, 0.64))
		placed.append(Vector3(p.x, 30.0, p.z))
	TrackExtras._commit(t, "Farmsteads", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "FarmsteadRoofs", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.7, 0.66, 0.62)))


## A tall stepped grandstand along the start straight on the side away from the pits, with a crowd
## on its terraces and a cantilevered roof.
static func _big_grandstand(t: Track, st: SurfaceTool) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	var side := -t.definition.pit_side
	var crowd := TrackExtras._st()
	var i0 := n - 60
	var len := 90
	var rows := 14
	var prev: Array = []
	for k in range(0, len + 1, 2):
		var i := (i0 + k) % n
		if t._in_stand(i, side):
			prev = []
			continue
		var o := t._flat_out(i, side)
		var s := t.samples[i]
		var cur: Array = []
		for r in rows + 1:
			var p: Vector3 = s + o * (outer + 4.0 + r * 1.6) + Vector3.UP * (1.2 + r * 1.0)
			cur.append(p)
		if not prev.is_empty():
			for r in rows:
				var a: Vector3 = prev[r]
				var b: Vector3 = cur[r]
				var a2: Vector3 = prev[r + 1]
				var b2: Vector3 = cur[r + 1]
				var riser_top_a := Vector3(a.x, a2.y, a.z)
				var riser_top_b := Vector3(b.x, b2.y, b.z)
				t._lit_quad(crowd, a, b, riser_top_b, riser_top_a, Color(1, 1, 1), -o)
				t._lit_quad(st, riser_top_a, riser_top_b, b2, a2, Color(0.55, 0.56, 0.6), Vector3.UP)
			var top_a: Vector3 = prev[rows]
			var top_b: Vector3 = cur[rows]
			var ga := t.ground_height(top_a.x, top_a.z) - 0.5
			var gb := t.ground_height(top_b.x, top_b.z) - 0.5
			t._lit_quad(st, top_a, top_b, Vector3(top_b.x, gb, top_b.z), Vector3(top_a.x, ga, top_a.z), Color(0.62, 0.63, 0.66), o)
			var fa: Vector3 = prev[0]
			var fb: Vector3 = cur[0]
			t._lit_quad(st, fa, fb, Vector3(fb.x, fb.y - 3.0, fb.z), Vector3(fa.x, fa.y - 3.0, fa.z), Color(0.2, 0.3, 0.6), -o)
			var roof_a := top_a + Vector3.UP * 6.0 + o * 1.0
			var roof_b := top_b + Vector3.UP * 6.0 + o * 1.0
			var lip_a := roof_a - o * (rows * 1.6 + 2.0) + Vector3.UP * 1.5
			var lip_b := roof_b - o * (rows * 1.6 + 2.0) + Vector3.UP * 1.5
			t._lit_quad(st, roof_a, roof_b, lip_b, lip_a, Color(0.88, 0.88, 0.9), Vector3.UP)
			if k % 12 == 0:
				TrackExtras._beam_box(t, st, top_a, roof_a, Vector2(0.3, 0.3), Color(0.3, 0.32, 0.38))
				TrackExtras._beam_box(t, st, roof_a, lip_a, Vector2(0.2, 0.4), Color(0.3, 0.32, 0.38))
		prev = cur
	TrackExtras._commit(t, "MainStandCrowd", crowd, Track.surface_material("res://assets/env/crowd.png", 4.0, false))


# --- Alpweide (alpine farmland road) ----------------------------------------------------------------

static func _alpine_farm(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	_thin_sprites(t, ["Trees_broad", "Broadleaves"], 0.25)
	_thin_sprites(t, ["Trees_pine", "Pines"], 0.6)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	_scatter_chalets(t, walls, roofs, 30, 12.0, 200.0, 0.4, placed)
	TrackExtras._commit(t, "Chalets", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "ChaletRoofs", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.75, 0.68, 0.62)))
	var fence := TrackExtras._st()
	_fences(t, fence, 6.0, 1.0)
	TrackExtras._commit(t, "Fences", fence, Track.surface_material(CONCRETE, 3.0, true))
	# Cows grazing in small herds.
	var cows := TrackExtras._st()
	for k in 60:
		var p := _roadside(t, 15.0, 140.0)
		if t._too_close(p, outer + 10.0) or not _free(p, 6.0, placed):
			continue
		for q in t._rng.randi_range(2, 5):
			var cp := p + Vector3(t._rng.randf_range(-12, 12), 0, t._rng.randf_range(-12, 12))
			if t._too_close(cp, outer + 8.0):
				continue
			cp.y = t.ground_height(cp.x, cp.z)
			t._cow(cows, cp, Basis(Vector3.UP, t._rng.randf() * TAU))
	TrackExtras._commit(t, "Cows", cows, Track.surface_material(CONCRETE, 4.0, true))
	_flowers(t, 500, [Color(1.0, 0.95, 0.4), Color(0.95, 0.95, 0.95), Color(0.7, 0.55, 0.95)])
	_mountain_railway(t, placed)
	# The great snow peaks behind: a painted range all round and massive peaks rising above it.
	t._plan_backdrop(300.0)
	t._build_backdrop_ring("res://assets/env/mountain_wall.png", 150.0, 330.0)
	var b := t._bounds(0.0)
	var rock := TrackExtras._st()
	var snow := TrackExtras._st()
	var c := b.get_center()
	var reach := maxf(b.size.x, b.size.y) * 0.5
	for k in 5:
		var a := -PI * 0.5 + (k - 2) * 0.42 + t._rng.randf_range(-0.08, 0.08)
		var p := Vector3(c.x + cos(a) * (reach + 650.0), -10.0, c.y + sin(a) * (reach + 650.0))
		_pyramid_peak(t, rock, snow, p, t._rng.randf_range(420.0, 560.0), t._rng.randf_range(620.0, 900.0), t._rng.randi_range(5, 7), 0.38)
	_commit_peaks(t, rock, snow)


## A little rack railway running beside part of the road: a ballast bed and rails on the ground
## offset from the road, a halt with a platform and a two-car red train.
static func _mountain_railway(t: Track, placed: Array[Vector3]) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	var bed := TrackExtras._st()
	var rails := TrackExtras._st()
	var side := 1.0
	var best: Array[Vector3] = []
	for attempt in 6:
		var start := int(n * (0.1 + attempt * 0.14))
		side = -side
		var pts: Array[Vector3] = []
		for k in range(0, int(n * 0.3), 3):
			var i := (start + k) % n
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 26.0)
			if t._too_close(p, outer + 18.0) or t._in_stand(i, side) or t.in_tunnel(i, 6):
				break
			if not pts.is_empty() and pts[pts.size() - 1].distance_to(Vector3(p.x, pts[pts.size() - 1].y, p.z)) > 14.0:
				break
			p.y = t.ground_height(p.x, p.z)
			pts.append(p)
		if pts.size() > best.size():
			best = pts
	if best.size() < 20:
		return
	TrackExtras._rail_line(t, bed, rails, best)
	var train := TrackExtras._st()
	var at := best.size() / 2
	for car in 2:
		var k := at + car * 6
		if k + 3 >= best.size():
			break
		var a := best[k]
		var b := best[k + 3]
		var dir := b - a
		var basis := TrackExtras._basis_along(dir)
		var c := (a + b) * 0.5
		TrackExtras._box(t, train, c + Vector3.UP * 2.2, Vector3(1.4, 1.5, 7.5), basis, Color(0.78, 0.12, 0.1))
		TrackExtras._box(t, train, c + Vector3.UP * 2.6, Vector3(1.42, 0.5, 7.0), basis, Color(0.95, 0.92, 0.8))
		TrackExtras._box(t, train, c + Vector3.UP * 3.85, Vector3(1.3, 0.15, 7.6), basis, Color(0.25, 0.25, 0.27))
		TrackExtras._box(t, train, c + Vector3.UP * 0.6, Vector3(1.1, 0.4, 6.5), basis, Color(0.12, 0.12, 0.13))
		if car == 0:
			TrackExtras._beam_box(t, train, c + Vector3.UP * 3.9, c + Vector3.UP * 5.0 + basis.z * 1.0, Vector2(0.05, 0.05), Color(0.2, 0.2, 0.2))
	# The halt: a platform and a little station hut at the start of the line.
	var h0 := best[4]
	var h1 := best[min(14, best.size() - 1)]
	var hb := TrackExtras._basis_along(h1 - h0)
	var hc := (h0 + h1) * 0.5
	TrackExtras._box(t, train, hc + hb.x * 3.2 + Vector3.UP * 0.4, Vector3(1.6, 0.6, (h1 - h0).length() * 0.5), hb, Color(0.65, 0.63, 0.6))
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	_chalet(t, walls, roofs, hc + hb.x * 9.0 + Vector3.DOWN * 0.3, Vector3(4.0, 3.0, 3.2), hb.rotated(Vector3.UP, PI * 0.5))
	TrackExtras._commit(t, "Railway", bed, Track.surface_material("res://assets/env/gravel.png", 3.0, true))
	TrackExtras._commit(t, "Rails", rails, Track.surface_material(CONCRETE, 3.0, true))
	TrackExtras._commit(t, "Train", train, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "Halt", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "HaltRoof", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.75, 0.68, 0.62)))
	TrackExtras._label(t, "ALPWEIDE", hc + hb.x * 9.0 + Vector3.UP * 3.4 - hb.z * 0.0 + hb.x * -3.3, hb.get_euler().y + PI * 0.5, 96, Color(0.1, 0.1, 0.1))


## True when p is within `clear` metres (flat distance, no embankment allowance) of the road.
static func _flat_near(t: Track, p: Vector3, clear: float) -> bool:
	for i in t._samples_near(p, clear):
		if Vector2(t.samples[i].x - p.x, t.samples[i].z - p.z).length() < clear:
			return true
	return false


## True when p is next to a stretch of road at ground level (streets may run under raised road).
static func _under_low_road(t: Track, p: Vector3, clear: float) -> bool:
	for i in t._samples_near(p, clear + 20.0):
		var d := Vector2(t.samples[i].x - p.x, t.samples[i].z - p.z).length()
		if d < clear + (0.0 if t.samples[i].y > 6.0 else t._embank_reach(t.samples[i].y)) and t.samples[i].y <= 6.0:
			return true
	return false


# --- Night streets under the road (Metro Skyway, Dockside Nocturne) ---------------------------------

## A lit city on the ground round a night track: a grid of streets with sodium lamp pools, the
## head- and tail-light trails of the traffic, and blocks of low buildings with lit windows, so the
## view down from an elevated road (or out over the barriers) never falls into a black void.
static func night_streets(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var b := t._bounds(260.0)
	var grid := 60.0
	var half_w := 6.0
	var streets := TrackExtras._st()
	var fit := t._fitting_st()
	var bld := TrackExtras._st()
	var near := 260.0
	var x0 := floorf(b.position.x / grid) * grid
	var z0 := floorf(b.position.y / grid) * grid
	var nx := int(b.size.x / grid) + 2
	var nz := int(b.size.y / grid) + 2
	var asphalt := Color(0.16, 0.16, 0.18)
	var step := 24.0
	# Streets along x and along z, cut into short pieces kept only near the track and off the sea.
	for axis in 2:
		for line in (nz if axis == 0 else nx):
			var fixed := (z0 if axis == 0 else x0) + line * grid
			var run_len := (nx if axis == 0 else nz) * grid
			var start := x0 if axis == 0 else z0
			var u := 0.0
			while u < run_len:
				var a := Vector3(start + u, 0.0, fixed) if axis == 0 else Vector3(fixed, 0.0, start + u)
				var dir := Vector3.RIGHT if axis == 0 else Vector3.BACK
				var side := Vector3.BACK if axis == 0 else Vector3.RIGHT
				var mid := a + dir * step * 0.5
				u += step
				if t._in_sea(mid, 10.0) or not t._too_close(mid, near) or _under_low_road(t, mid, outer + 2.0):
					continue
				var bb := a + dir * step
				var ya := t.ground_height(a.x, a.z) + 0.07
				var yb := t.ground_height(bb.x, bb.z) + 0.07
				var pa := Vector3(a.x, ya, a.z)
				var pb := Vector3(bb.x, yb, bb.z)
				t._lit_quad(streets, pa - side * half_w, pb - side * half_w, pb + side * half_w, pa + side * half_w, asphalt, Vector3.UP)
				# Pavements as pale edges.
				for e: float in [-1.0, 1.0]:
					t._lit_quad(streets, pa + side * (half_w * e), pb + side * (half_w * e), pb + side * ((half_w + 2.0) * e) + Vector3.UP * 0.12, pa + side * ((half_w + 2.0) * e) + Vector3.UP * 0.12, Color(0.3, 0.3, 0.31), Vector3.UP)
				# Lamps on alternate sides with their pools.
				var e2 := 1.0 if int(u / step) % 2 == 0 else -1.0
				var lp := mid + side * ((half_w + 1.2) * e2)
				lp.y = t.ground_height(lp.x, lp.z)
				t._box_st(fit, lp + Vector3.UP * 3.5, Vector3(0.08, 3.5, 0.08), Basis.IDENTITY, Color(0.12, 0.12, 0.13))
				t._box_st(fit, lp + Vector3.UP * 7.05 - side * (0.8 * e2), Vector3(0.3, 0.08, 0.3), Basis.IDENTITY, SODIUM)
				t._flare(lp + Vector3.UP * 6.9 - side * (0.8 * e2), SODIUM, 2.6)
				_pool(t, lp - side * (2.5 * e2) + Vector3.UP * 0.1, dir * 10.0, side * 7.0, SODIUM, 0.2)
				# Traffic: light trails, white one way, red the other.
				if t._rng.randf() < 0.6:
					for lane: float in [-1.0, 1.0]:
						var l0 := t._rng.randf_range(0.0, step * 0.5)
						var l1 := minf(step, l0 + t._rng.randf_range(6.0, 16.0))
						var col := Color(1.0, 0.95, 0.8) if lane > 0.0 else Color(1.0, 0.16, 0.1)
						var c0 := pa.lerp(pb, l0 / step) + side * (2.6 * lane) + Vector3.UP * 0.1
						var c1 := pa.lerp(pb, l1 / step) + side * (2.6 * lane) + Vector3.UP * 0.1
						t._lit_quad(fit, c0 - side * 0.18, c1 - side * 0.18, c1 + side * 0.18, c0 + side * 0.18, col, Vector3.UP)
	# Blocks of low buildings between the streets, clear of the road and its supports.
	for gz in nz:
		for gx in nx:
			var c := Vector3(x0 + (gx + 0.5) * grid, 0.0, z0 + (gz + 0.5) * grid)
			if t._in_sea(c, 40.0) or not t._too_close(c, near):
				continue
			for q in 4:
				var off := Vector3(t._rng.randf_range(-1.0, 1.0), 0.0, t._rng.randf_range(-1.0, 1.0)) * (grid * 0.5 - half_w - 12.0)
				var p := c + off
				var half := Vector3(t._rng.randf_range(6.0, 11.0), t._rng.randf_range(3.5, 9.0), t._rng.randf_range(6.0, 11.0))
				var r := maxf(half.x, half.z) * 1.42
				if _flat_near(t, p, outer + 6.0 + r):
					continue
				var road_y := t.samples[t.nearest_index(p)].y
				var d := Vector2(p.x - t.samples[t.nearest_index(p)].x, p.z - t.samples[t.nearest_index(p)].z).length()
				if d < 60.0 and road_y > 4.0:
					half.y = minf(half.y, maxf((road_y - 3.0) * 0.5, 2.0))
				p.y = t.ground_height(p.x, p.z)
				var top := t._city_building(bld, p, half, Basis(Vector3.UP, t._rng.randi_range(0, 3) * PI * 0.5), 0 if t._rng.randf() < 0.7 else 4)
				if t._rng.randf() < 0.25:
					var sc: Color = Track.NEON_COLORS[t._rng.randi() % Track.NEON_COLORS.size()]
					t._box_st(fit, p + Vector3.UP * (top + 1.2), Vector3(half.x * 0.5, 0.8, 0.12), Basis(Vector3.UP, t._rng.randf() * TAU), sc)
				break
	TrackExtras._commit(t, "NightStreets", streets, Track.surface_material(CONCRETE, 6.0, true))
	var mat := Track.surface_material_std("res://assets/env/facade.png", 16.0, true).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	TrackExtras._commit(t, "LowBlocks", bld, mat)


# --- Natural beach (Cape Estuary) -----------------------------------------------------------------------

## Replaces the straight sand strip along the sea with a beach that follows the shore: its width
## swells and narrows in coves, it curls into the river mouth and its inland edge fades into the
## grass instead of ending in a hard line.
static func natural_beach(t: Track) -> void:
	var d := t.definition
	var old := t.get_node_or_null("Beach")
	if old:
		old.free()
	var shore := d.sea_shore_x
	var outer := TrackExtras._outer(t)
	var b := t._bounds(900.0)
	var st := TrackExtras._st()
	var sand := Color(0.95, 0.88, 0.7)
	var damp := Color(0.82, 0.74, 0.56)
	var grass := d.ground_color.lightened(0.05)
	var wave := FastNoiseLite.new()
	wave.seed = 1234
	wave.frequency = 0.006
	var step := 6.0
	var prev: Array = []
	var z := b.position.y
	while z <= b.end.y:
		var w := 30.0 + 18.0 * wave.get_noise_1d(z) + 6.0 * wave.get_noise_1d(z * 3.1 + 500.0)
		var mouth := INF
		for l in d.lakes:
			mouth = minf(mouth, Vector2(shore - l.x, z - l.y).length() - l.z)
		w *= smoothstep(0.0, 70.0, mouth)
		# Keep clear of the road: pull the inland edge back towards the sea where it comes close.
		var inland := shore - w
		while inland < shore - 4.0 and t._too_close(Vector3(inland - 8.0, 0.0, z), outer + 3.0):
			inland += 3.0
		var xs := [shore + 6.0, shore - 3.0, inland + (shore - inland) * 0.35, inland, inland - 10.0]
		var cs := [damp, damp.lerp(sand, 0.6), sand, sand.lerp(grass, 0.55), grass]
		var row: Array = []
		for k in xs.size():
			var x: float = xs[k]
			var y := t.ground_height(x, z) + (0.14 if k < 4 else 0.1)
			row.append([Vector3(x, maxf(y, 0.08), z), cs[k]])
		if not prev.is_empty():
			for k in xs.size() - 1:
				var a0: Array = prev[k]
				var a1: Array = prev[k + 1]
				var b0: Array = row[k]
				var b1: Array = row[k + 1]
				for v in [[a0, a1, b1], [a0, b1, b0]]:
					for p: Array in v:
						st.set_normal(Vector3.UP)
						st.set_color(p[1])
						st.set_uv(Vector2.ZERO)
						st.add_vertex(p[0])
		prev = row
		z += step
	TrackExtras._commit(t, "Beach", st, Track.surface_material("res://assets/env/sand.png", 6.0, true))
