class_name TributeScenery2
extends RefCounted
## Scenery sets for the seventh batch of Tribute tracks (TrackDefinition.extras), built by TrackExtras
## after the shared scenery: a dark forest with a gorge under a steel arch bridge, an autumn ring with
## a hillside grandstand, a high-speed proving ground, a red-rock canyon speedway, a tropical island
## rally trail, a daytime eastern capital under its expressway, a harbour city at night, a cliff-top
## coast road through pastel villages and lemon terraces, and a grand old capital of boulevards and
## plazas. Same rules as TributeScenery: vertex-coloured low-poly geometry on the shared materials.

const CONCRETE := "res://assets/env/concrete.png"
const GRANITE := "res://assets/env/granite.png"
const ROCK := "res://assets/env/rock.png"
const GRASS := "res://assets/env/grass.png"
const SAND := "res://assets/env/sand.png"
const ROOF := "res://assets/env/roof_tiles.png"
const PAVING := "res://assets/env/stone_paving.png"
const FACADE := "res://assets/env/town_facade.png"
const PALM := "res://assets/env/palm.png"
const WOOD := Color(0.46, 0.29, 0.16)
const SODIUM := Color(1.0, 0.64, 0.3)
const WHITE_LAMP := Color(1.0, 0.95, 0.86)


static func build(t: Track) -> void:
	match t.definition.extras:
		"darkpine":
			_darkpine(t)
		"autumn_ring":
			_autumn_ring(t)
		"proving_ground":
			_proving_ground(t)
		"red_canyon":
			_red_canyon(t)
		"island_trail":
			_island_trail(t)
		"tokyo_day":
			_tokyo_day(t)
		"harbour_city":
			_harbour_city(t)
		"amalfi":
			_amalfi(t)
		"grand_capital":
			_grand_capital(t)
		_:
			TributeScenery3.build(t)


# --- Helpers ---------------------------------------------------------------------------------------

static func _rgb(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, 1.0)


static func _vary(t: Track, c: Color, amount: float) -> Color:
	return _rgb(c, t._rng.randf_range(1.0 - amount, 1.0 + amount))


## Lowest ground under a footprint (so buildings on slopes never float).
static func _ground_min(t: Track, p: Vector3, half: Vector3, basis: Basis) -> float:
	var y := INF
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var q := p + basis.x * (half.x * sx) + basis.z * (half.z * sz)
			y = minf(y, t.ground_height(q.x, q.z))
	return y


## Facing the nearest road (front = -basis.z).
static func _facing_road(t: Track, p: Vector3) -> Basis:
	var i := t.nearest_index(p)
	var to_road := t.samples[i] - p
	to_road.y = 0.0
	if to_road.length_squared() < 0.01:
		return Basis.IDENTITY
	return Basis.looking_at(to_road.normalized(), Vector3.UP)


## A spot is usable: clear of the road (and its embankments), stands, water and other pieces.
static func _clear(t: Track, p: Vector3, r: float, placed: Array[Vector3]) -> bool:
	var outer := TrackExtras._outer(t)
	if t._too_close(p, outer + 4.0 + r) or t._near_stand(p) or t._in_lake(p, r + 4.0):
		return false
	if t.definition.sea and t._in_sea(p, r + 4.0):
		return false
	return TributeScenery._free(p, r, placed)


## Shared-scenery tree instances whose name starts with one of `prefixes` are recoloured from
## `palette`, except a `keep_share` of them (picked by position, so near trees and far cards agree).
static func _recolour_trees(t: Track, prefixes: Array, palette: Array, keep_share: float) -> void:
	for c in t.get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null or not mmi.multimesh.use_colors:
			continue
		var nm := String(c.name)
		if not prefixes.any(func(pre: String) -> bool: return nm.begins_with(pre)):
			continue
		var card := nm.begins_with("TreeCards")
		var mm := mmi.multimesh
		for k in mm.instance_count:
			var p := mm.get_instance_transform(k).origin + mmi.position
			var h := hash(Vector2i(roundi(p.x * 4.0), roundi(p.z * 4.0)))
			if float(h % 1000) / 1000.0 < keep_share:
				continue
			var col: Color = palette[(h / 1000) % palette.size()]
			var v := 0.82 + float((h / 7) % 100) / 100.0 * 0.32
			mm.set_instance_color(k, _rgb(col, v * (1.4 if card else 1.0)))


## Palms (sprites) in groves round the track.
static func _palm_groves(t: Track, count: int, lo: float, hi: float, name: String) -> void:
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	var outer := TrackExtras._outer(t)
	for k in count * 4:
		if xf.size() >= count:
			break
		var p := TributeScenery._roadside(t, lo, hi)
		if t._too_close(p, outer + 4.0) or t._near_stand(p) or (t.definition.sea and t._in_sea(p, 3.0)) or t._in_lake(p, 3.0):
			continue
		for q in t._rng.randi_range(1, 4):
			var pp := p + Vector3(t._rng.randf_range(-9.0, 9.0), 0.0, t._rng.randf_range(-9.0, 9.0))
			if t._too_close(pp, outer + 4.0):
				continue
			pp.y = t.ground_height(pp.x, pp.z) - 0.2
			var h := t._rng.randf_range(8.0, 14.0)
			xf.append(Transform3D(Basis.from_scale(Vector3(h * 0.5 * (1.0 if t._rng.randf() < 0.5 else -1.0), h * 0.5, 1.0)), pp))
			var s := t._rng.randf_range(0.75, 1.0)
			tints.append(Color(s, s, s * 0.95))
	t._sprites(name, PALM, Vector2(1.0, 2.0), xf, tints)


## A hemisphere-ish dome from `rings` bands of quads; alternate segments take `col_b` (tiles).
static func _dome(t: Track, st: SurfaceTool, c: Vector3, r: float, h: float, sides: int, col_a: Color, col_b: Color, rings := 4) -> void:
	for k in rings:
		var p0 := PI * 0.5 * k / rings
		var p1 := PI * 0.5 * (k + 1) / rings
		for s in sides:
			var a0 := TAU * s / sides
			var a1 := TAU * (s + 1) / sides
			var v00 := c + Vector3(cos(a0) * cos(p0) * r, sin(p0) * h, sin(a0) * cos(p0) * r)
			var v01 := c + Vector3(cos(a1) * cos(p0) * r, sin(p0) * h, sin(a1) * cos(p0) * r)
			var v10 := c + Vector3(cos(a0) * cos(p1) * r, sin(p1) * h, sin(a0) * cos(p1) * r)
			var v11 := c + Vector3(cos(a1) * cos(p1) * r, sin(p1) * h, sin(a1) * cos(p1) * r)
			var col := col_b if (s + k) % 2 == 0 else col_a
			var out := Vector3(cos((a0 + a1) * 0.5), sin((p0 + p1) * 0.5) * 1.2, sin((a0 + a1) * 0.5))
			t._lit_quad(st, v00, v01, v11, v10, col, out)


## A mansard roof on a block: steep slate slopes from the cornice up to a flat top, inset `inset`.
static func _mansard(t: Track, st: SurfaceTool, top: Vector3, half: Vector3, basis: Basis, h: float, inset: float, col: Color) -> void:
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		lo.append(top + basis.x * (half.x * c.x) + basis.z * (half.z * c.y))
		hi.append(top + basis.x * ((half.x - inset) * c.x) + basis.z * ((half.z - inset) * c.y) + Vector3.UP * h)
	for k in 4:
		var j := (k + 1) % 4
		var out := ((lo[k] + lo[j]) * 0.5 - top)
		out.y = 0.0
		t._lit_quad(st, lo[k], lo[j], hi[j], hi[k], col, out.normalized() + Vector3.UP * 0.6)
	t._lit_quad(st, hi[0], hi[1], hi[2], hi[3], col.darkened(0.1), Vector3.UP)


## An arch of rock (or stone) over the road at sample i: two legs beyond the barriers and a
## curved span (segments of a half ellipse) whose underside clears the road by at least `clear_h`.
static func _span_arch(t: Track, st: SurfaceTool, i: int, leg_off: float, clear_h: float, thick: Vector2, col: Color, jag: float) -> void:
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var segs := 14
	var prev := Vector3.INF
	for k in segs + 1:
		var a := PI * float(k) / segs
		var p := s + across * (cos(a) * leg_off) + Vector3.UP * (sin(a) * (clear_h + thick.y * 0.5) + 0.0)
		p += Vector3(t._rng.randf_range(-jag, jag), t._rng.randf_range(-jag, jag) * 0.5, t._rng.randf_range(-jag, jag))
		if k == 0 or k == segs:
			p.y = s.y
		if prev != Vector3.INF:
			var c := _vary(t, col, 0.06)
			TrackExtras._beam_box(t, st, prev, p, thick * t._rng.randf_range(0.9, 1.15), c)
		prev = p
	for e: float in [-1.0, 1.0]:
		var foot: Vector3 = s + across * (leg_off * e)
		var g := t.ground_height(foot.x, foot.z)
		t._prism(st, foot, t._jagged(7, 0.25), thick.x * 0.9, g - 2.0, s.y + clear_h * 0.35, 0.7, _vary(t, col, 0.08))


## Rows of cars (or vans) parked or queuing: coloured boxes with a darker glasshouse.
static func _car_box(t: Track, st: SurfaceTool, p: Vector3, basis: Basis, big: bool) -> void:
	var cols := [Color(0.9, 0.9, 0.9), Color(0.15, 0.15, 0.17), Color(0.7, 0.1, 0.1), Color(0.2, 0.3, 0.6), Color(0.75, 0.75, 0.78), Color(0.9, 0.75, 0.2)]
	var c: Color = cols[t._rng.randi() % cols.size()]
	var half := Vector3(1.0, 0.55, 2.2) if not big else Vector3(1.25, 1.4, 4.5)
	t._box_st(st, p + Vector3.UP * (half.y + 0.25), half, basis, c)
	if not big:
		t._box_st(st, p + Vector3.UP * (half.y * 2.0 + 0.6) - basis.z * 0.2, Vector3(0.85, 0.35, 1.2), basis, Color(0.12, 0.14, 0.18))


# --- Darkpine Gorge (deep forest, tunnels, valley bridge) ----------------------------------------------

static func _darkpine(t: Track) -> void:
	var d := t.definition
	var outer := TrackExtras._outer(t)
	var rocks := TrackExtras._st()
	# The gorge: rock walls rising from the river banks, boulders in the stream.
	var bridge_y := 0.0
	var bridge_c := Vector2.ZERO
	if not d.road_bridges.is_empty():
		bridge_c = Vector2(d.road_bridges[0].x, d.road_bridges[0].y)
		bridge_y = t.samples[t.nearest_index(Vector3(bridge_c.x, 0.0, bridge_c.y))].y
	for l: Vector3 in d.lakes:
		for q in 5:
			var a := t._rng.randf() * TAU
			var r := l.z + t._rng.randf_range(4.0, 26.0)
			var p := Vector3(l.x + cos(a) * r, 0.0, l.y + sin(a) * r)
			if t._in_lake(p, 2.0) or TributeScenery._flat_near(t, p, outer + 3.0):
				continue
			var g := t.ground_height(p.x, p.z)
			var top := maxf(g + t._rng.randf_range(4.0, 14.0), 6.0)
			if Vector2(p.x, p.z).distance_to(bridge_c) < 40.0:
				top = minf(top, bridge_y - 7.0)
			if top < 2.0:
				continue
			var col := _vary(t, Color(0.42, 0.42, 0.4), 0.1)
			t._prism(rocks, p, t._jagged(7, 0.3), t._rng.randf_range(6.0, 13.0), -2.0, top, 0.55, col)
		if t._rng.randf() < 0.5:
			var bp := Vector3(l.x + t._rng.randf_range(-l.z, l.z) * 0.6, 0.0, l.y + t._rng.randf_range(-l.z, l.z) * 0.6)
			t._prism(rocks, bp, t._jagged(6, 0.3), t._rng.randf_range(1.5, 3.2), -1.0, 1.2, 0.6, Color(0.36, 0.36, 0.34))
	TrackExtras._commit(t, "GorgeRocks", rocks, Track.surface_material(GRANITE, 10.0, true))
	# Rapids: foam patches on the river.
	var foam := TrackExtras._st()
	for l: Vector3 in d.lakes:
		for q in 3:
			var fp := Vector3(l.x + t._rng.randf_range(-0.6, 0.6) * l.z, 0.22, l.y + t._rng.randf_range(-0.6, 0.6) * l.z)
			var fr := t._rng.randf_range(2.0, 5.0)
			var shape: Array[Vector3] = []
			for k in 7:
				var a := TAU * k / 7.0
				shape.append(fp + Vector3(cos(a) * fr * t._rng.randf_range(0.6, 1.3), 0.0, sin(a) * fr * 0.6))
			for k in 7:
				t._tri_st(foam, fp, shape[k], shape[(k + 1) % 7], Color(0.9, 0.94, 0.95), Vector3.UP)
	TrackExtras._commit(t, "Rapids", foam, Track.surface_material(CONCRETE, 4.0, true))
	# Log cabins, a log pile at a forestry clearing and a fire lookout tower on the ridge.
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	for k in 300:
		if placed.size() >= 5:
			break
		var p := TributeScenery._roadside(t, 14.0, 90.0)
		if not _clear(t, p, 10.0, placed):
			continue
		var basis := _facing_road(t, p)
		var half := Vector3(t._rng.randf_range(4.0, 5.5), 2.4, t._rng.randf_range(3.5, 4.5))
		p.y = _ground_min(t, p, half, basis) - 0.2
		_log_cabin(t, walls, roofs, p, half, basis)
		placed.append(Vector3(p.x, 10.0, p.z))
	for k in 300:
		if placed.size() >= 8:
			break
		var p := TributeScenery._roadside(t, 8.0, 40.0)
		if not _clear(t, p, 9.0, placed):
			continue
		var basis := _facing_road(t, p)
		p.y = _ground_min(t, p, Vector3(6, 0, 3), basis)
		for row in 4:
			for q in 6 - row:
				var lp := p + basis.x * (-4.0 + row * 0.55 + q * 1.1) + Vector3.UP * (0.55 + row * 0.95)
				TrackExtras._beam_box(t, walls, lp - basis.z * 4.0, lp + basis.z * 4.0, Vector2(1.0, 1.0), _vary(t, Color(0.5, 0.34, 0.2), 0.12))
		placed.append(Vector3(p.x, 9.0, p.z))
	for k in 300:
		var p := TributeScenery._roadside(t, 40.0, 120.0)
		if not _clear(t, p, 8.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		var h := 22.0
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, walls, p + Vector3(sx * 3.2, -1.0, sz * 3.2), p + Vector3(sx * 1.6, h, sz * 1.6), Vector2(0.35, 0.35), WOOD * 0.8)
		for lvl: float in [5.0, 11.0, 17.0]:
			var w := 3.2 - 1.6 * lvl / h
			for e: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
				for sgn: float in [-1.0, 1.0]:
					var a := p + Vector3(e.x * sgn * w - e.y * w, lvl, e.y * sgn * w - e.x * w)
					var b := p + Vector3(e.x * sgn * w + e.y * w, lvl, e.y * sgn * w + e.x * w)
					TrackExtras._beam_box(t, walls, a, b, Vector2(0.2, 0.2), WOOD * 0.8)
		t._box_st(walls, p + Vector3.UP * (h + 1.6), Vector3(2.4, 1.6, 2.4), Basis.IDENTITY, Color(0.5, 0.36, 0.22))
		TrackExtras._cone(t, roofs, p + Vector3.UP * (h + 3.2), 3.4, p + Vector3.UP * (h + 5.6), 4, Color(0.3, 0.26, 0.22), PI * 0.25)
		break
	TrackExtras._commit(t, "Cabins", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "CabinRoofs", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.6, 0.6, 0.6)))
	TributeScenery._far_hills(t, 650.0, 16, 120.0, 240.0, Color(0.16, 0.26, 0.16))


static func _log_cabin(t: Track, walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis) -> void:
	var logs := Color(0.48, 0.32, 0.18)
	t._box_st(walls, c + Vector3.UP * 0.3, Vector3(half.x + 0.2, 0.6, half.z + 0.2), basis, Color(0.45, 0.44, 0.42))
	for k in 6:
		var y := 0.9 + k * 0.5
		t._box_st(walls, c + Vector3.UP * (y + 0.25), Vector3(half.x, 0.25, half.z), basis, logs * (0.9 if k % 2 == 0 else 1.0))
	var top := c + Vector3.UP * 3.9
	var ridge := Vector3.UP * (half.z * 0.75)
	var ox := basis.x * (half.x + 0.6)
	var oz := basis.z * (half.z + 0.8)
	var rc := Color(0.28, 0.3, 0.24)
	t._lit_quad(roofs, top - ox - oz, top + ox - oz, top + ox + ridge, top - ox + ridge, rc, -basis.z + Vector3.UP)
	t._lit_quad(roofs, top + ox + oz, top - ox + oz, top - ox + ridge, top + ox + ridge, rc, basis.z + Vector3.UP)
	for s: float in [-1.0, 1.0]:
		t._tri_st(walls, top + basis.x * (half.x * s) - basis.z * half.z, top + basis.x * (half.x * s) + basis.z * half.z, top + basis.x * (half.x * s) + ridge * 0.95, logs, basis.x * s)
	t._box_st(walls, c - basis.z * (half.z + 0.03) + Vector3.UP * 1.9, Vector3(0.6, 1.0, 0.05), basis, Color(0.22, 0.14, 0.08))
	for wx: float in [-0.55, 0.55]:
		t._box_st(walls, c + basis.x * (wx * half.x) - basis.z * (half.z + 0.03) + Vector3.UP * 2.2, Vector3(0.5, 0.45, 0.05), basis, Color(0.95, 0.8, 0.45))
	t._box_st(walls, c + basis.x * (half.x * 0.5) + Vector3.UP * 5.6, Vector3(0.45, 1.4, 0.45), basis, Color(0.4, 0.38, 0.36))


# --- Ambermoor Ring (autumn) ---------------------------------------------------------------------------

const AUTUMN := [Color(0.86, 0.42, 0.1), Color(0.74, 0.2, 0.1), Color(0.92, 0.7, 0.18), Color(0.6, 0.32, 0.14), Color(0.88, 0.55, 0.15), Color(0.66, 0.14, 0.12)]


static func _autumn_ring(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	_recolour_trees(t, ["Trees_broad", "Trees_bush", "Trees_poplar", "TreeCards_broad", "TreeCards_bush", "TreeCards_poplar", "Broadleaves"], AUTUMN, 0.12)
	_recolour_trees(t, ["Trees_pine", "TreeCards_pine", "Pines"], [Color(0.85, 0.62, 0.2), Color(0.8, 0.5, 0.16)], 0.7)
	# Fallen leaves along the verges.
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	var n := t.samples.size()
	for i in range(0, n, 2):
		for side: float in [-1.0, 1.0]:
			if t._rng.randf() < 0.55:
				continue
			var p := t.samples[i] + t._flat_out(i, side) * (outer + t._rng.randf_range(2.0, 30.0) + t._embank_reach(t.samples[i].y))
			if t._too_close(p, outer + 1.5) or t.in_tunnel(i, 4):
				continue
			p.y = t.ground_height(p.x, p.z) - 0.05
			var s := t._rng.randf_range(1.2, 2.6)
			xf.append(Transform3D(Basis.from_scale(Vector3(s * 1.5, s * 0.4, 1.0)), p))
			tints.append(_rgb(AUTUMN[t._rng.randi() % AUTUMN.size()], 0.9))
	t._sprites("FallenLeaves", "res://assets/env/shrub.png", Vector2(1.0, 1.0), xf, tints)
	# The hillside grandstand above the start.
	var stand := TrackExtras._st()
	var crowd := TrackExtras._st()
	_hill_stand(t, stand, crowd)
	TrackExtras._commit(t, "HillStand", stand, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "HillStandCrowd", crowd, Track.surface_material("res://assets/env/crowd.png", 4.0, false))
	# Lodges with red roofs on the slopes.
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	for k in 400:
		if placed.size() >= 7:
			break
		var p := TributeScenery._roadside(t, 20.0, 150.0)
		var half := Vector3(t._rng.randf_range(5.0, 8.0), t._rng.randf_range(3.0, 4.5), t._rng.randf_range(4.0, 6.0))
		if not _clear(t, p, maxf(half.x, half.z) + 3.0, placed):
			continue
		var basis := _facing_road(t, p)
		p.y = _ground_min(t, p, half, basis) - 0.3
		t._house(walls, roofs, p, half, basis, _vary(t, Color(0.9, 0.86, 0.78), 0.05), true, Color(0.7, 0.24, 0.16))
		t._box_st(walls, p + basis.x * (half.x * 0.6) + Vector3.UP * (half.y * 2.0 + 2.0), Vector3(0.5, 1.5, 0.5), basis, Color(0.55, 0.4, 0.34))
		placed.append(Vector3(p.x, maxf(half.x, half.z) + 3.0, p.z))
	TrackExtras._commit(t, "Lodges", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "LodgeRoofs", roofs, Track.surface_material(ROOF, 2.0, true))
	TributeScenery._far_hills(t, 520.0, 14, 70.0, 150.0, Color(0.62, 0.38, 0.18))


## Concrete terraces stepping up the hillside beside the start straight (away from the pits), the
## crowd on the risers and the grass bank under them down to the slope.
static func _hill_stand(t: Track, st: SurfaceTool, crowd: SurfaceTool) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	var side := -t.definition.pit_side
	var rows := 12
	var prev: Array = []
	for k in range(0, 76, 2):
		var i := (n - 46 + k) % n
		if t._in_stand(i, side):
			prev = []
			continue
		var o := t._flat_out(i, side)
		var s := t.samples[i]
		var cur: Array = []
		for r in rows + 1:
			cur.append(s + o * (outer + 5.0 + r * 2.0) + Vector3.UP * (0.8 + r * 1.0))
		if not prev.is_empty():
			for r in rows:
				var a: Vector3 = prev[r]
				var b: Vector3 = cur[r]
				var a2: Vector3 = prev[r + 1]
				var b2: Vector3 = cur[r + 1]
				var ta := Vector3(a.x, a2.y, a.z)
				var tb := Vector3(b.x, b2.y, b.z)
				t._lit_quad(crowd, a, b, tb, ta, Color(1, 1, 1), -o)
				t._lit_quad(st, ta, tb, b2, a2, Color(0.66, 0.66, 0.66), Vector3.UP)
			# The bank of grass beneath, sloping down to the ground in front and behind.
			var fa: Vector3 = prev[0]
			var fb: Vector3 = cur[0]
			t._lit_quad(st, fa, fb, Vector3(fb.x, t.ground_height(fb.x, fb.z) - 0.5, fb.z), Vector3(fa.x, t.ground_height(fa.x, fa.z) - 0.5, fa.z), Color(0.5, 0.5, 0.48), -o)
			var ra: Vector3 = prev[rows]
			var rb: Vector3 = cur[rows]
			var back_a := ra + o * 12.0
			var back_b := rb + o * 12.0
			back_a.y = t.ground_height(back_a.x, back_a.z) - 0.5
			back_b.y = t.ground_height(back_b.x, back_b.z) - 0.5
			t._lit_quad(st, ra, rb, back_b, back_a, Color(0.46, 0.5, 0.24), Vector3.UP)
			if k % 16 == 0:
				var fl := ra + Vector3.UP * 0.2
				TrackExtras._beam_box(t, st, fl, fl + Vector3.UP * 7.0, Vector2(0.12, 0.12), Color(0.8, 0.8, 0.8))
				t._box_st(st, fl + Vector3.UP * 6.3 + o * 0.9, Vector3(0.05, 0.6, 0.9), Basis(o, Vector3.UP, o.cross(Vector3.UP)), [Color(0.8, 0.15, 0.1), Color(0.95, 0.8, 0.2), Color(0.15, 0.3, 0.7)][(k / 16) % 3])
		prev = cur


# --- Westmark Proving Ground (high-speed test track) ---------------------------------------------------

static func _proving_ground(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	TributeScenery._thin_sprites(t, ["Trees_", "Pines", "Broadleaves"], 0.12)
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	var b := t._bounds(0.0)
	var mid := Vector3(b.get_center().x, 0.0, b.get_center().y)
	# Control tower by the start, across from the pits.
	var ti := (n - 25) % n
	var side := -t.definition.pit_side
	var tp := t.samples[ti] + t._flat_out(ti, side) * (outer + 22.0)
	tp.y = t.ground_height(tp.x, tp.z)
	var tb := _facing_road(t, tp)
	t._box_st(st, tp + Vector3.UP * 3.0, Vector3(14.0, 4.0, 8.0), tb, Color(0.86, 0.86, 0.84))
	t._box_st(st, tp + Vector3.UP * 16.0, Vector3(2.6, 13.0, 2.6), tb, Color(0.8, 0.8, 0.8))
	t._box_st(st, tp + Vector3.UP * 30.5, Vector3(5.5, 0.4, 5.5), tb, Color(0.6, 0.6, 0.62))
	t._box_st(fit, tp + Vector3.UP * 32.6, Vector3(5.0, 1.7, 5.0), tb, Color(0.45, 0.7, 0.85))
	t._box_st(st, tp + Vector3.UP * 34.7, Vector3(5.8, 0.4, 5.8), tb, Color(0.9, 0.9, 0.9))
	TrackExtras._beam_box(t, st, tp + Vector3.UP * 35.0, tp + Vector3.UP * 44.0, Vector2(0.15, 0.15), Color(0.85, 0.2, 0.15))
	TrackExtras._label(t, "WESTMARK", tp + Vector3.UP * 5.2 - tb.z * 8.05, tb.get_euler().y + PI, 360, Color(0.1, 0.2, 0.5))
	# Speed-trap gantries over the straights.
	for s: Vector2i in TributeScenery._straights(t, 120, 0.0015):
		var k := 60
		while k < s.y - 30:
			_gantry(t, st, fit, (s.x + k) % n)
			k += 150
	# Skid pan and a handling loop in the infield.
	var pad := TrackExtras._st()
	if not t._too_close(mid, outer + 90.0):
		var r := minf(80.0, minf(b.size.x, b.size.y) * 0.5 - outer - 40.0)
		var c := mid + Vector3(-b.size.x * 0.18, 0.0, 0.0)
		if not t._too_close(c, outer + r + 10.0):
			_disc(t, pad, c, r, 0.08, Color(0.27, 0.27, 0.29), 40)
			for rr: float in [r * 0.45, r * 0.75]:
				_ring(t, pad, c, rr, 0.6, 0.11, Color(0.86, 0.86, 0.84), 48)
			for k in 10:
				var a := TAU * k / 10.0
				var sp := c + Vector3(cos(a), 0.0, sin(a)) * (r + 2.0)
				TrackExtras._beam_box(t, st, sp, sp + Vector3.UP * 1.2, Vector2(0.12, 0.12), Color(0.9, 0.5, 0.1))
		var hc := mid + Vector3(b.size.x * 0.17, 0.0, 0.0)
		var pts: Array[Vector3] = []
		for k in 64:
			var a := TAU * k / 64.0
			var rr := 95.0 + 28.0 * sin(a * 3.0) + 12.0 * cos(a * 5.0)
			pts.append(hc + Vector3(cos(a) * rr * 1.4, 0.0, sin(a) * rr * 0.75))
		var ok := true
		for p in pts:
			if t._too_close(p, outer + 20.0):
				ok = false
				break
		if ok:
			for k in 64:
				var a: Vector3 = pts[k]
				var bb: Vector3 = pts[(k + 1) % 64]
				var dir := (bb - a).normalized()
				var rt := Vector3(-dir.z, 0.0, dir.x)
				t._lit_quad(pad, a - rt * 4.0 + Vector3.UP * 0.08, bb - rt * 4.0 + Vector3.UP * 0.08, bb + rt * 4.0 + Vector3.UP * 0.08, a + rt * 4.0 + Vector3.UP * 0.08, Color(0.29, 0.29, 0.31), Vector3.UP)
				for e: float in [-1.0, 1.0]:
					var kc := Color(0.75, 0.15, 0.12) if k % 2 == 0 else Color(0.9, 0.9, 0.9)
					t._lit_quad(pad, a + rt * (4.0 * e) + Vector3.UP * 0.1, bb + rt * (4.0 * e) + Vector3.UP * 0.1, bb + rt * (5.0 * e) + Vector3.UP * 0.1, a + rt * (5.0 * e) + Vector3.UP * 0.1, kc, Vector3.UP)
	TrackExtras._commit(t, "TestPads", pad, Track.surface_material("res://assets/env/asphalt.png", 6.0, true))
	# Workshops with barrel roofs and a wind sock on the infield.
	var placed: Array[Vector3] = []
	for k in 4:
		var hp := mid + Vector3(t._rng.randf_range(-0.1, 0.1) * b.size.x, 0.0, (k - 1.5) * 42.0)
		if t._too_close(hp, outer + 40.0) or not TributeScenery._free(hp, 25.0, placed):
			continue
		hp.y = t.ground_height(hp.x, hp.z)
		var basis := Basis.IDENTITY
		var half := Vector3(16.0, 5.0, 12.0)
		t._box_st(st, hp + Vector3.UP * (half.y - 1.0), half, basis, Color(0.82, 0.82, 0.8))
		for q in 8:
			var a0 := PI * q / 8.0
			var a1 := PI * (q + 1) / 8.0
			var y0 := hp.y + half.y * 2.0 - 1.0
			var p0 := Vector3(hp.x + cos(a0) * half.x, y0 + sin(a0) * 6.0, hp.z)
			var p1 := Vector3(hp.x + cos(a1) * half.x, y0 + sin(a1) * 6.0, hp.z)
			t._lit_quad(st, p0 - Vector3(0, 0, half.z), p1 - Vector3(0, 0, half.z), p1 + Vector3(0, 0, half.z), p0 + Vector3(0, 0, half.z), Color(0.62, 0.64, 0.66), Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0))
			for e: float in [-1.0, 1.0]:
				t._tri_st(st, Vector3(hp.x, y0, hp.z + half.z * e), p0 + Vector3(0, 0, half.z * e), p1 + Vector3(0, 0, half.z * e), Color(0.8, 0.8, 0.78), Vector3(0, 0, e))
		t._box_st(st, hp - Vector3(0, 0, half.z + 0.05) + Vector3.UP * 3.0, Vector3(half.x * 0.6, 3.0, 0.05), basis, Color(0.3, 0.34, 0.4))
		placed.append(Vector3(hp.x, 25.0, hp.z))
	var wp := mid + Vector3(0.0, 0.0, -b.size.y * 0.25)
	if not t._too_close(wp, outer + 10.0):
		wp.y = t.ground_height(wp.x, wp.z)
		TrackExtras._beam_box(t, st, wp, wp + Vector3.UP * 9.0, Vector2(0.15, 0.15), Color(0.8, 0.8, 0.8))
		TrackExtras._cone(t, st, wp + Vector3(0.2, 8.6, 0), 0.6, wp + Vector3(4.5, 8.2, 0.6), 8, Color(1.0, 0.45, 0.1))
	TrackExtras._commit(t, "ProvingGround", st, Track.surface_material(CONCRETE, 4.0, true))
	TributeScenery._far_hills(t, 900.0, 18, 40.0, 110.0, Color(0.42, 0.52, 0.34))


static func _gantry(t: Track, st: SurfaceTool, fit: SurfaceTool, i: int) -> void:
	var outer := TrackExtras._outer(t)
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var basis := Basis(across, Vector3.UP, along)
	var w := outer + 2.0
	var steel := Color(0.78, 0.8, 0.82)
	for e: float in [-1.0, 1.0]:
		var f: Vector3 = s + across * (w * e)
		var g := t.ground_height(f.x, f.z) - 0.5
		TrackExtras._box(t, st, Vector3(f.x, (g + s.y + 9.0) * 0.5, f.z), Vector3(0.4, (s.y + 9.0 - g) * 0.5, 0.4), basis, steel)
	for hgt: float in [8.0, 9.6]:
		TrackExtras._beam_box(t, st, s - across * w + Vector3.UP * hgt, s + across * w + Vector3.UP * hgt, Vector2(0.3, 0.3), steel)
	t._box_st(st, s + Vector3.UP * 8.8 - along * 0.3, Vector3(5.0, 0.9, 0.12), basis, Color(0.1, 0.1, 0.12))
	t._box_st(fit, s + Vector3.UP * 8.8 - along * 0.43, Vector3(4.2, 0.5, 0.03), basis, Color(1.0, 0.62, 0.15))
	for e: float in [-1.0, 1.0]:
		var bp: Vector3 = s + across * (w * 0.55 * e) + Vector3.UP * 8.0 - along * 0.2
		t._box_st(st, bp, Vector3(0.3, 0.25, 0.3), basis, Color(0.2, 0.2, 0.22))


static func _disc(t: Track, st: SurfaceTool, c: Vector3, r: float, lift: float, col: Color, sides: int) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := c + Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var p1 := c + Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		p0.y = t.ground_height(p0.x, p0.z) + lift
		p1.y = t.ground_height(p1.x, p1.z) + lift
		t._tri_st(st, Vector3(c.x, t.ground_height(c.x, c.z) + lift, c.z), p1, p0, col, Vector3.UP)


static func _ring(t: Track, st: SurfaceTool, c: Vector3, r: float, w: float, lift: float, col: Color, sides: int) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var o0 := Vector3(cos(a0), 0.0, sin(a0))
		var o1 := Vector3(cos(a1), 0.0, sin(a1))
		var q := [c + o0 * (r - w), c + o1 * (r - w), c + o1 * (r + w), c + o0 * (r + w)]
		for v in 4:
			var p: Vector3 = q[v]
			q[v] = Vector3(p.x, t.ground_height(p.x, p.z) + lift, p.z)
		t._lit_quad(st, q[0], q[1], q[2], q[3], col, Vector3.UP)


# --- Crimson Gulch Speedway (red-rock canyon) --------------------------------------------------------

const REDS := [Color(0.72, 0.33, 0.2), Color(0.8, 0.45, 0.28), Color(0.6, 0.26, 0.17), Color(0.86, 0.6, 0.42), Color(0.68, 0.38, 0.24)]


static func _red_canyon(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var rock := TrackExtras._st()
	var placed: Array[Vector3] = []
	var b := t._bounds(0.0)
	# Mesas: wide flat-topped table rocks in banded strata, out on the plain.
	for k in 600:
		if placed.size() >= 16:
			break
		var p := TributeScenery._roadside(t, 120.0, 650.0)
		var r := t._rng.randf_range(50.0, 110.0)
		if t._too_close(p, outer + r + 30.0) or not TributeScenery._free(p, r + 20.0, placed):
			continue
		_mesa(t, rock, p, r, t._rng.randf_range(45.0, 110.0))
		placed.append(Vector3(p.x, r, p.z))
	# Buttes: tall narrow towers nearer the road.
	for k in 600:
		if placed.size() >= 30:
			break
		var p := TributeScenery._roadside(t, 50.0, 260.0)
		var r := t._rng.randf_range(14.0, 26.0)
		if t._too_close(p, outer + r + 18.0) or not TributeScenery._free(p, r + 10.0, placed):
			continue
		_mesa(t, rock, p, r, t._rng.randf_range(50.0, 90.0))
		placed.append(Vector3(p.x, r, p.z))
	# Hoodoos: clusters of thin spires with darker cap stones.
	for k in 900:
		if placed.size() >= 70:
			break
		var p := TributeScenery._roadside(t, 12.0, 120.0)
		if t._too_close(p, outer + 10.0) or not TributeScenery._free(p, 10.0, placed):
			continue
		for q in t._rng.randi_range(3, 7):
			var hp := p + Vector3(t._rng.randf_range(-8.0, 8.0), 0.0, t._rng.randf_range(-8.0, 8.0))
			if t._too_close(hp, outer + 6.0):
				continue
			var g := t.ground_height(hp.x, hp.z) - 1.0
			var h := t._rng.randf_range(6.0, 18.0)
			var rr := t._rng.randf_range(1.2, 2.6)
			var y := g
			var bands := t._rng.randi_range(2, 4)
			for bnd in bands:
				var y1 := y + h / bands
				t._prism(rock, hp, t._jagged(6, 0.2), rr * (1.1 if bnd % 2 == 0 else 0.8), y, y1, 0.85, _vary(t, REDS[(bnd + q) % REDS.size()], 0.06))
				y = y1
			t._prism(rock, hp, t._jagged(6, 0.2), rr * 1.5, y, y + 1.2, 0.9, Color(0.4, 0.24, 0.18))
		placed.append(Vector3(p.x, 10.0, p.z))
	# The natural arch over the road, on the longest straight away from the start.
	var spans := TributeScenery._straights(t, 50, 0.002)
	var n := t.samples.size()
	for s: Vector2i in spans:
		var mid := s.x + s.y / 2
		if mid < n * 0.15:
			continue
		_span_arch(t, rock, mid, outer + 9.0, 15.0, Vector2(9.0, 7.0), REDS[0], 1.4)
		break
	TrackExtras._commit(t, "RedRocks", rock, Track.surface_material(ROCK, 14.0, true))
	# Dry wash: a pale sandy channel winding across the plain, and a windpump by the pits.
	var wash := TrackExtras._st()
	var wp := Vector3(b.position.x - 200.0, 0.0, b.get_center().y)
	var dir := Vector3(1.0, 0.0, 0.2).normalized()
	var prev := Vector3.INF
	for k in 160:
		dir = dir.rotated(Vector3.UP, t._rng.randf_range(-0.18, 0.18))
		dir = (dir + Vector3(0.12, 0.0, 0.0)).normalized()
		var p := wp + dir * 15.0
		wp = p
		var rt := Vector3(-dir.z, 0.0, dir.x) * t._rng.randf_range(6.0, 11.0)
		if prev != Vector3.INF and not t._too_close(p, outer + 14.0) and not t._too_close(prev, outer + 14.0):
			var a0 := prev - rt
			var a1 := prev + rt
			var b0 := p - rt
			var b1 := p + rt
			t._lit_quad(wash, Vector3(a0.x, t.ground_height(a0.x, a0.z) + 0.06, a0.z), Vector3(b0.x, t.ground_height(b0.x, b0.z) + 0.06, b0.z), Vector3(b1.x, t.ground_height(b1.x, b1.z) + 0.06, b1.z), Vector3(a1.x, t.ground_height(a1.x, a1.z) + 0.06, a1.z), Color(0.92, 0.78, 0.62), Vector3.UP)
		prev = p
	TrackExtras._commit(t, "DryWash", wash, Track.surface_material(SAND, 6.0, true))
	var mill := TrackExtras._st()
	for k in 200:
		var p := TributeScenery._roadside(t, 25.0, 70.0)
		if not _clear(t, p, 6.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, mill, p + Vector3(sx * 2.0, -0.5, sz * 2.0), p + Vector3(sx * 0.3, 12.0, sz * 0.3), Vector2(0.15, 0.15), Color(0.5, 0.48, 0.46))
		for q in 12:
			var a := TAU * q / 12.0
			TrackExtras._beam_box(t, mill, p + Vector3(0.0, 12.5, 0.5), p + Vector3(cos(a) * 2.6, 12.5 + sin(a) * 2.6, 0.5), Vector2(0.1, 0.35), Color(0.7, 0.68, 0.64))
		TrackExtras._beam_box(t, mill, p + Vector3(0.0, 12.5, 0.0), p + Vector3(0.0, 12.5, -3.5), Vector2(0.1, 1.2), Color(0.6, 0.3, 0.2))
		t._prism(mill, p + Vector3(5.0, 0, 0), PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1]), 2.6, p.y - 0.5, p.y + 1.4, 1.0, Color(0.55, 0.5, 0.45))
		break
	TrackExtras._commit(t, "WindPump", mill, Track.surface_material(CONCRETE, 4.0, true))


## A table rock: a talus skirt, banded cliff layers and a flat cap.
static func _mesa(t: Track, st: SurfaceTool, p: Vector3, r: float, h: float) -> void:
	var g := t.ground_height(p.x, p.z) - 2.0
	var shape := t._jagged(10, 0.18)
	t._prism(st, p, shape, r * 1.25, g, g + h * 0.22, 0.78, _vary(t, Color(0.8, 0.5, 0.34), 0.05))
	var y := g + h * 0.2
	var bands := t._rng.randi_range(3, 5)
	var rr := r
	for k in bands:
		var y1 := y + (h * 0.8) / bands
		t._prism(st, p, shape, rr, y, y1, 0.96, _vary(t, REDS[(k * 2 + int(p.x)) % REDS.size()], 0.05))
		rr *= 0.95
		y = y1
	t._prism(st, p, shape, rr * 1.02, y, y + 2.0, 0.98, Color(0.5, 0.3, 0.2))


# --- Motu Ridge Trail (tropical island rally) ---------------------------------------------------------

static func _island_trail(t: Track) -> void:
	var d := t.definition
	var outer := TrackExtras._outer(t)
	var shore := d.sea_shore_x
	TributeScenery._thin_sprites(t, ["Trees_pine", "TreeCards_pine", "Pines"], 0.0)
	_recolour_trees(t, ["Trees_broad", "Trees_bush", "TreeCards_broad", "TreeCards_bush", "Broadleaves"], [Color(0.25, 0.6, 0.2), Color(0.32, 0.66, 0.24), Color(0.2, 0.52, 0.22)], 0.3)
	_palm_groves(t, 900, 4.0, 220.0, "IslandPalms")
	var b := t._bounds(0.0)
	# The volcanic ridge inland: steep green peaks with bare rock crowns.
	var hills := TrackExtras._st()
	var rocks := TrackExtras._st()
	for k in 7:
		var z := lerpf(b.position.y - 300.0, b.end.y + 300.0, (k + t._rng.randf_range(-0.3, 0.3)) / 6.0)
		var p := Vector3(b.position.x - t._rng.randf_range(380.0, 700.0), 0.0, z)
		var h := t._rng.randf_range(260.0, 480.0)
		var r := h * t._rng.randf_range(0.55, 0.75)
		var shape := t._jagged(9, 0.25)
		t._prism(hills, p, shape, r, -5.0, h * 0.55, 0.55, _vary(t, Color(0.2, 0.46, 0.2), 0.08))
		t._prism(hills, p, shape, r * 0.55, h * 0.5, h * 0.85, 0.5, _vary(t, Color(0.24, 0.5, 0.22), 0.08))
		t._prism(rocks, p, t._jagged(7, 0.35), r * 0.26, h * 0.8, h, 0.25, Color(0.3, 0.3, 0.28))
	var hm := TrackExtras._commit(t, "IslandPeaks", hills, Track.surface_material(GRASS, 30.0, true))
	var rm := TrackExtras._commit(t, "IslandCrags", rocks, Track.surface_material(ROCK, 30.0, true))
	hm.extra_cull_margin = 1500.0
	rm.extra_cull_margin = 1500.0
	# Stilt huts with thatched roofs along the beach and out over the lagoon, outrigger canoes.
	var huts := TrackExtras._st()
	var thatch := TrackExtras._st()
	var z := b.position.y - 120.0
	while z < b.end.y + 120.0:
		var over_water := t._rng.randf() < 0.5
		var x := shore + (t._rng.randf_range(18.0, 40.0) if over_water else t._rng.randf_range(-30.0, -10.0))
		var p := Vector3(x, 0.0, z)
		if not t._too_close(p, outer + 12.0):
			var basis := Basis(Vector3.UP, t._rng.randf_range(-0.2, 0.2))
			var floor_y := 2.0
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					TrackExtras._beam_box(t, huts, p + Vector3(sx * 3.2, -2.0, sz * 2.6), p + Vector3(sx * 3.2, floor_y, sz * 2.6), Vector2(0.25, 0.25), WOOD * 0.8)
			t._box_st(huts, p + Vector3.UP * (floor_y + 0.15), Vector3(4.0, 0.15, 3.4), basis, Color(0.6, 0.46, 0.3))
			t._box_st(huts, p + Vector3.UP * (floor_y + 1.5), Vector3(3.0, 1.3, 2.4), basis, Color(0.78, 0.66, 0.48))
			TrackExtras._cone(t, thatch, p + Vector3.UP * (floor_y + 2.6), 5.0, p + Vector3.UP * (floor_y + 6.8), 4, Color(0.78, 0.66, 0.4), PI * 0.25)
			if over_water:
				TrackExtras._beam_box(t, huts, p + Vector3(-4.0, floor_y, 0.0), p + Vector3(-26.0, floor_y - 0.5, 0.0), Vector2(1.2, 0.2), Color(0.6, 0.48, 0.32))
			else:
				var cp := p + Vector3(t._rng.randf_range(14.0, 22.0), 0.25, t._rng.randf_range(-6.0, 6.0))
				TrackExtras._beam_box(t, huts, cp - Vector3(0, 0, 4.0), cp + Vector3(0, 0, 4.0), Vector2(0.7, 0.5), [Color(0.75, 0.2, 0.12), Color(0.2, 0.45, 0.6), Color(0.9, 0.85, 0.7)][t._rng.randi() % 3])
				TrackExtras._beam_box(t, huts, cp + Vector3(2.4, 0, -2.5), cp + Vector3(2.4, 0, 2.5), Vector2(0.18, 0.2), WOOD)
				for e: float in [-1.5, 1.5]:
					TrackExtras._beam_box(t, huts, cp + Vector3(0, 0.2, e), cp + Vector3(2.4, 0.1, e), Vector2(0.08, 0.08), WOOD)
		z += t._rng.randf_range(45.0, 90.0)
	TrackExtras._commit(t, "StiltHuts", huts, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "Thatch", thatch, Track.surface_material(SAND, 2.0, true))
	# The reef: broken lines of surf far out, and a little islet with its own palms.
	var reef := TrackExtras._st()
	z = b.position.y - 900.0
	while z < b.end.y + 900.0:
		var len := t._rng.randf_range(30.0, 110.0)
		var x := shore + 320.0 + 40.0 * sin(z * 0.004)
		t._lit_quad(reef, Vector3(x - 3.0, 0.25, z), Vector3(x - 3.0, 0.25, z + len), Vector3(x + 3.0, 0.25, z + len), Vector3(x + 3.0, 0.25, z), Color(0.95, 0.97, 0.97), Vector3.UP)
		z += len + t._rng.randf_range(15.0, 70.0)
	var islet := Vector3(shore + 300.0, 0.0, b.get_center().y + 120.0)
	var ring: Array[Vector3] = []
	for k in 14:
		var a := TAU * k / 14.0
		ring.append(islet + Vector3(cos(a) * 70.0 * t._rng.randf_range(0.8, 1.2), 0.0, sin(a) * 40.0 * t._rng.randf_range(0.8, 1.2)))
	for k in 14:
		t._tri_st(reef, islet + Vector3.UP * 1.6, ring[(k + 1) % 14] + Vector3.UP * 0.2, ring[k] + Vector3.UP * 0.2, Color(0.95, 0.88, 0.7), Vector3.UP)
	TrackExtras._commit(t, "Reef", reef, Track.surface_material(SAND, 6.0, true))
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	for k in 16:
		var pp := islet + Vector3(t._rng.randf_range(-40.0, 40.0), 0.8, t._rng.randf_range(-20.0, 20.0))
		var h := t._rng.randf_range(9.0, 14.0)
		xf.append(Transform3D(Basis.from_scale(Vector3(h * 0.5, h * 0.5, 1.0)), pp))
		tints.append(Color(0.9, 0.9, 0.86))
	t._sprites("IsletPalms", PALM, Vector2(1.0, 2.0), xf, tints)
	# Rally dressing: chevron boards on the outside of the tight bends and a start banner.
	var boards := TrackExtras._st()
	var n := t.samples.size()
	var i := 0
	while i < n:
		if t.curvature[i] > 0.012 and not t.in_tunnel(i, 4):
			var rgt := t.rights[i]
			var nxt := t.samples[(i + 3) % n] - t.samples[i]
			var turn := signf(rgt.dot(t.tangents[(i + 12) % n] - t.tangents[i]))
			var side := -turn if turn != 0.0 else 1.0
			var p := t.samples[i] + t._flat_out(i, side) * (outer + 1.5)
			p.y = t.ground_height(p.x, p.z)
			var basis := TrackExtras._basis_along(nxt).rotated(Vector3.UP, PI * 0.5)
			for e: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, boards, p + basis.x * (1.6 * e), p + basis.x * (1.6 * e) + Vector3.UP * 1.6, Vector2(0.08, 0.08), Color(0.3, 0.3, 0.3))
			t._box_st(boards, p + Vector3.UP * 1.9, Vector3(2.0, 0.55, 0.06), basis, Color(0.95, 0.95, 0.92))
			for q in 3:
				t._box_st(boards, p + Vector3.UP * 1.9 + basis.x * ((q - 1) * 1.2), Vector3(0.28, 0.45, 0.07), basis, Color(0.1, 0.1, 0.1))
			i += 30
		else:
			i += 2
	TrackExtras._commit(t, "ChevronBoards", boards, Track.surface_material(CONCRETE, 4.0, true))


# --- Kasumi Avenue (daytime eastern capital) -----------------------------------------------------------

static func _tokyo_day(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	var spans := TributeScenery._straights(t, 45, 0.003)
	# The elevated expressway alongside the longest straights.
	var used := 0
	for s: Vector2i in spans:
		if used >= 3:
			break
		if _expressway(t, st, fit, s):
			used += 1
	# Footbridges over the avenues where the road is at street level.
	var bridges := 0
	for s: Vector2i in spans:
		if bridges >= 3:
			break
		var i := (s.x + s.y / 3) % n
		if t.samples[i].y > 3.5:
			continue
		_footbridge(t, st, i)
		bridges += 1
	# Zebra crossings at the corners, traffic lights, roadside sign towers.
	var paint := TrackExtras._st()
	var i := int(n * 0.08)
	while i < int(n * 0.95):
		if t.curvature[i] > 0.015 and t.samples[i].y < 3.5 and not t.in_tunnel(i, 4):
			var k0 := (i - 12 + n) % n
			_zebra(t, paint, k0)
			_traffic_light(t, st, fit, k0)
			i += 40
		else:
			i += 2
	TrackExtras._commit(t, "RoadPaint", paint, Track.surface_material(CONCRETE, 4.0, true))
	var placed: Array[Vector3] = []
	for k in 400:
		if placed.size() >= 22:
			break
		var p := TributeScenery._roadside(t, 3.0, 14.0)
		if not _clear(t, p, 2.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		var basis := _facing_road(t, p).rotated(Vector3.UP, PI * 0.5)
		var h := t._rng.randf_range(10.0, 20.0)
		TrackExtras._beam_box(t, st, p, p + Vector3.UP * h, Vector2(0.3, 0.3), Color(0.5, 0.5, 0.52))
		var panels := int(h / 2.6)
		for q in panels:
			var col: Color = [Color(0.9, 0.15, 0.15), Color(0.95, 0.85, 0.2), Color(0.15, 0.35, 0.8), Color(0.95, 0.95, 0.95), Color(0.2, 0.7, 0.4), Color(0.95, 0.5, 0.1)][(q + k) % 6]
			t._box_st(st, p + Vector3.UP * (h - 1.3 - q * 2.6), Vector3(0.9, 1.1, 0.25), basis, col)
		placed.append(Vector3(p.x, 3.0, p.z))
	# Street trees (ginkgo) along the pavements.
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	for k in range(0, n, 5):
		for side: float in [-1.0, 1.0]:
			if t.samples[k].y > 3.5 or t._rng.randf() < 0.3:
				continue
			var p := t.samples[k] + t._flat_out(k, side) * (outer + 3.5)
			if t._too_close(p, outer + 2.5) or t._near_stand(p) or not TributeScenery._free(p, 1.0, placed):
				continue
			p.y = t.ground_height(p.x, p.z)
			var h := t._rng.randf_range(7.0, 10.0)
			xf.append(Transform3D(Basis.from_scale(Vector3(h * 0.35, h * 0.5, 1.0)), p))
			tints.append(Color(0.75, 0.85, 0.35) * t._rng.randf_range(0.85, 1.05))
	t._sprites("Ginkgos", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), xf, tints)
	TrackExtras._commit(t, "CityFurniture", st, Track.surface_material(CONCRETE, 4.0, true))


## An elevated expressway running beside straight `s`: a deck on T-piers, sound walls, lamps,
## green direction signs and traffic; pieces that would clash with the circuit are left out.
static func _expressway(t: Track, st: SurfaceTool, fit: SurfaceTool, s: Vector2i) -> bool:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	var mid := (s.x + s.y / 2) % n
	var along := Vector3(t.tangents[mid].x, 0.0, t.tangents[mid].z).normalized()
	var side := 1.0 if t._rng.randf() < 0.5 else -1.0
	var off := outer + 24.0
	var base := t.samples[mid] + t._flat_out(mid, side) * off
	var half_len := s.y * Track.SPACING * 0.5 + 160.0
	var top := 17.0
	var seg := 30.0
	var basis := Basis(along.cross(Vector3.UP).normalized(), Vector3.UP, along)
	var made := 0
	var u := -half_len
	while u < half_len:
		var a := base + along * u
		var c := a + along * seg * 0.5
		u += seg
		var bad := false
		for j in t._samples_near(c, outer + 40.0):
			var q := t.samples[j]
			var dq := Vector2(q.x - c.x, q.z - c.z).length()
			if dq < outer + 14.0 and q.y > top - 9.0:
				bad = true
			if dq < outer + 10.0 and absi(j - mid) > 60 and absi(j - mid) < n - 60 and q.y > 1.5:
				bad = true
		if bad or (t.definition.sea and t._in_sea(c, 20.0)):
			continue
		var g := t.ground_height(c.x, c.z)
		var y := g + top
		TrackExtras._box(t, st, Vector3(c.x, y - 0.8, c.z), Vector3(10.0, 0.8, seg * 0.5), basis, Color(0.66, 0.66, 0.66), true)
		for e: float in [-1.0, 1.0]:
			TrackExtras._box(t, st, Vector3(c.x, y + 1.6, c.z) + basis.x * (9.8 * e), Vector3(0.2, 1.6, seg * 0.5), basis, Color(0.78, 0.82, 0.84))
		if not TributeScenery._flat_near(t, a, outer + 4.0):
			TrackExtras._box(t, st, Vector3(a.x, (g + y - 1.6) * 0.5 - 0.5, a.z), Vector3(1.4, (y - 1.6 - g) * 0.5 + 0.5, 1.4), basis, Color(0.6, 0.6, 0.6))
			TrackExtras._box(t, st, Vector3(a.x, y - 2.2, a.z), Vector3(8.0, 0.6, 1.4), basis, Color(0.58, 0.58, 0.58))
		if made % 3 == 0:
			var lp := Vector3(c.x, y, c.z)
			TrackExtras._beam_box(t, st, lp, lp + Vector3.UP * 8.0, Vector2(0.12, 0.12), Color(0.5, 0.5, 0.5))
			t._box_st(st, lp + Vector3.UP * 8.0, Vector3(1.4, 0.12, 0.3), basis, Color(0.7, 0.7, 0.72))
		if made % 5 == 2:
			var sp := Vector3(c.x, y + 6.5, c.z)
			for e: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, st, sp + basis.x * (9.6 * e) + Vector3.DOWN * 6.5, sp + basis.x * (9.6 * e), Vector2(0.2, 0.2), Color(0.55, 0.55, 0.55))
			t._box_st(st, sp, Vector3(9.6, 1.4, 0.15), basis, Color(0.1, 0.45, 0.25))
			t._box_st(st, sp - along * 0.17, Vector3(6.0, 0.2, 0.02), basis, Color(0.92, 0.92, 0.92))
		for lane: float in [-6.0, -2.5, 2.5, 6.0]:
			if t._rng.randf() < 0.45:
				var cp := Vector3(c.x, y, c.z) + basis.x * lane + along * t._rng.randf_range(-12.0, 12.0)
				_car_box(t, st, cp, basis, t._rng.randf() < 0.2)
		made += 1
	return made > 4


static func _footbridge(t: Track, st: SurfaceTool, i: int) -> void:
	var outer := TrackExtras._outer(t)
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var basis := Basis(across, Vector3.UP, along)
	var w := outer + 5.0
	var y := s.y + 6.8
	var steel := Color(0.25, 0.5, 0.45)
	TrackExtras._box(t, st, Vector3(s.x, y - 0.35, s.z), Vector3(w, 0.35, 1.9), basis, steel, true)
	for e: float in [-1.0, 1.0]:
		TrackExtras._box(t, st, Vector3(s.x, y + 0.6, s.z) + along * (1.85 * e), Vector3(w, 0.6, 0.06), basis, Color(0.75, 0.8, 0.8))
		var foot: Vector3 = s + across * (w * e)
		var g := t.ground_height(foot.x, foot.z)
		for q: float in [-1.4, 1.4]:
			TrackExtras._box(t, st, Vector3(foot.x, (g + y) * 0.5, foot.z) + along * q, Vector3(0.25, (y - g) * 0.5, 0.25), basis, steel)
		# Stairs down along the pavement.
		var top_a: Vector3 = Vector3(foot.x, y, foot.z) + across * (1.5 * e)
		var bot: Vector3 = top_a + along * 16.0
		bot.y = t.ground_height(bot.x, bot.z) + 0.1
		t._lit_quad(st, top_a - across * 1.4, top_a + across * 1.4, bot + across * 1.4, bot - across * 1.4, Color(0.55, 0.58, 0.58), Vector3.UP)
		t._lit_quad(st, top_a - across * 1.5, bot - across * 1.5, Vector3(bot.x, bot.y + 1.0, bot.z) - across * 1.5, top_a - across * 1.5 + Vector3.UP * 1.0, steel, -across)


static func _zebra(t: Track, st: SurfaceTool, i: int) -> void:
	var half := t.definition.road_width * 0.5 - 0.8
	var n := t.samples.size()
	var j := (i + 1) % n
	var x := -half
	while x < half - 0.5:
		t._lit_quad(st, t._point(i, x, 0.04), t._point(i, x + 0.55, 0.04), t._point(j, x + 0.55, 0.04) + t.tangents[i] * 1.0, t._point(j, x, 0.04) + t.tangents[i] * 1.0, Color(0.92, 0.92, 0.9), Vector3.UP)
		x += 1.1


static func _traffic_light(t: Track, st: SurfaceTool, fit: SurfaceTool, i: int) -> void:
	var outer := TrackExtras._outer(t)
	for side: float in [-1.0, 1.0]:
		var p := t.samples[i] + t._flat_out(i, side) * (outer + 0.8)
		p.y = t.ground_height(p.x, p.z)
		var basis := TrackExtras._basis_along(-t.tangents[i])
		TrackExtras._beam_box(t, st, p, p + Vector3.UP * 5.2, Vector2(0.14, 0.14), Color(0.55, 0.55, 0.55))
		t._box_st(st, p + Vector3.UP * 5.0, Vector3(1.0, 0.3, 0.25), basis, Color(0.2, 0.2, 0.22))
		var cols := [Color(0.2, 0.9, 0.5), Color(0.35, 0.3, 0.1), Color(0.35, 0.1, 0.08)]
		for q in 3:
			t._box_st(fit, p + Vector3.UP * 5.0 + basis.x * ((q - 1) * 0.6) - basis.z * 0.27, Vector3(0.22, 0.22, 0.02), basis, cols[q])


# --- Jade Harbour (harbour city at night) ------------------------------------------------------------

static func _harbour_city(t: Track) -> void:
	var d := t.definition
	var shore := d.sea_shore_x
	var outer := TrackExtras._outer(t)
	var b := t._bounds(0.0)
	var harbour := func(p: Vector3) -> bool: return p.x > shore - 6.0
	TributeScenery._clear_meshes(t, ["City", "CityNeon", "CityBlink"], harbour)
	TributeScenery._clear_extras(t, harbour)
	var beach := t.get_node_or_null("Beach")
	if beach:
		beach.free()
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	var z0 := b.position.y - 400.0
	var z1 := b.end.y + 400.0
	# The waterfront: promenade apron, sea wall, railings and lamps.
	var xw := shore - 30.0
	TrackExtras._box(t, st, Vector3((xw + shore) * 0.5, 0.12, (z0 + z1) * 0.5), Vector3((shore - xw) * 0.5, 0.25, (z1 - z0) * 0.5), Basis.IDENTITY, Color(0.4, 0.4, 0.42))
	t._lit_quad(st, Vector3(shore, 0.37, z0), Vector3(shore, 0.37, z1), Vector3(shore, -3.0, z1), Vector3(shore, -3.0, z0), Color(0.24, 0.24, 0.26), Vector3.RIGHT)
	TrackExtras._box(t, st, Vector3(shore - 0.4, 1.0, (z0 + z1) * 0.5), Vector3(0.05, 0.6, (z1 - z0) * 0.5), Basis.IDENTITY, Color(0.7, 0.7, 0.72))
	var z := z0
	while z < z1:
		var lp := Vector3(shore - 2.0, 0.37, z)
		if not t._too_close(lp, outer + 1.0):
			t._box_st(fit, lp + Vector3.UP * 2.5, Vector3(0.06, 2.5, 0.06), Basis.IDENTITY, Color(0.2, 0.2, 0.22))
			t._box_st(fit, lp + Vector3.UP * 5.1, Vector3(0.25, 0.25, 0.25), Basis.IDENTITY, WHITE_LAMP)
			t._flare(lp + Vector3.UP * 5.1, WHITE_LAMP, 2.2)
			TributeScenery._pool(t, lp + Vector3.UP * 0.05, Vector3(5, 0, 0), Vector3(0, 0, 5), WHITE_LAMP, 0.1)
		z += 22.0
	# The ferry pier and ferries.
	var pz := b.get_center().y
	var pier_len := 140.0
	TrackExtras._box(t, st, Vector3(shore + pier_len * 0.5, 0.6, pz), Vector3(pier_len * 0.5, 0.6, 9.0), Basis.IDENTITY, Color(0.5, 0.5, 0.52), true)
	TrackExtras._box(t, st, Vector3(shore + pier_len * 0.5, 4.2, pz), Vector3(pier_len * 0.5 - 4.0, 3.0, 7.0), Basis.IDENTITY, Color(0.86, 0.86, 0.8))
	TrackExtras._box(t, st, Vector3(shore + pier_len * 0.5, 7.6, pz), Vector3(pier_len * 0.5 - 2.0, 0.5, 8.5), Basis.IDENTITY, Color(0.2, 0.5, 0.36))
	for e: float in [-1.0, 1.0]:
		t._box_st(fit, Vector3(shore + pier_len * 0.5, 4.6, pz + 7.05 * e), Vector3(pier_len * 0.5 - 6.0, 1.0, 0.03), Basis.IDENTITY, Color(1.0, 0.88, 0.6))
	TrackExtras._label(t, "PIER 7", Vector3(shore + 2.0, 6.0, pz), PI * 0.5, 600, Color(1.0, 0.9, 0.6))
	for e: float in [-1.0, 1.0]:
		_ferry(t, st, fit, Vector3(shore + pier_len * 0.55, 0.0, pz + 22.0 * e))
	# Junks with red battened sails drifting in the harbour.
	var sails := TrackExtras._st()
	for k in 7:
		var jp := Vector3(shore + t._rng.randf_range(160.0, 700.0), 0.0, t._rng.randf_range(z0, z1))
		_junk(t, st, sails, fit, jp)
	TrackExtras._commit(t, "JunkSails", sails, Track.surface_material(CONCRETE, 3.0, true))
	TrackExtras._commit(t, "Waterfront", st, Track.surface_material(CONCRETE, 6.0, true))
	# Skyscrapers: a wall of towers behind the city and the skyline across the water.
	var towers := TrackExtras._st()
	for k in 46:
		var p := Vector3(b.position.x - t._rng.randf_range(120.0, 420.0), 0.0, t._rng.randf_range(b.position.y - 250.0, b.end.y + 250.0))
		_tower(t, towers, fit, p, t._rng.randf_range(70.0, 210.0))
	var far := TrackExtras._st()
	var fx := shore + 1150.0
	TrackExtras._box(t, far, Vector3(fx + 300.0, 0.5, (z0 + z1) * 0.5), Vector3(300.0, 1.0, (z1 - z0) * 0.5 + 400.0), Basis.IDENTITY, Color(0.12, 0.12, 0.14), true)
	for k in 70:
		var p := Vector3(fx + t._rng.randf_range(10.0, 260.0), 0.5, t._rng.randf_range(z0 - 300.0, z1 + 300.0))
		_tower(t, towers, fit, p, t._rng.randf_range(50.0, 240.0))
	var mat := Track.surface_material_std("res://assets/env/facade.png", 14.0, true).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tm := TrackExtras._commit(t, "Skyscrapers", towers, mat)
	tm.extra_cull_margin = 1500.0
	var fm := TrackExtras._commit(t, "FarShore", far, Track.surface_material(CONCRETE, 10.0, true))
	fm.extra_cull_margin = 1500.0
	# The peak behind the towers: a dark ridge with a lit tower on the summit.
	var ridge := TrackExtras._st()
	for k in 6:
		var p := Vector3(b.position.x - t._rng.randf_range(650.0, 950.0), 0.0, lerpf(b.position.y - 500.0, b.end.y + 500.0, k / 5.0))
		var h := t._rng.randf_range(260.0, 420.0)
		t._prism(ridge, p, t._jagged(9, 0.25), h * 1.1, -5.0, h, 0.35, _vary(t, Color(0.08, 0.13, 0.1), 0.1))
		if k == 2:
			t._flare(p + Vector3.UP * (h + 6.0), Color(1.0, 0.9, 0.7), 8.0)
			t._box_st(fit, p + Vector3.UP * (h + 3.0), Vector3(8.0, 3.0, 8.0), Basis.IDENTITY, Color(1.0, 0.88, 0.65))
	var rgm := TrackExtras._commit(t, "Peak", ridge, Track.surface_material(GRASS, 30.0, true))
	rgm.extra_cull_margin = 1500.0
	# Neon signs jutting out over the old-town streets.
	var n := t.samples.size()
	for i in range(0, n, 4):
		var side := 1.0 if (i / 4) % 2 == 0 else -1.0
		var p := t.samples[i] + t._flat_out(i, side) * (outer + 2.5)
		if p.x > shore - 60.0 or t._rng.randf() < 0.55 or t._too_close(p, outer + 1.5) or t._near_stand(p):
			continue
		p.y = t.ground_height(p.x, p.z)
		var basis := TrackExtras._basis_along(t.tangents[i])
		var col: Color = Track.NEON_COLORS[t._rng.randi() % Track.NEON_COLORS.size()]
		var h := t._rng.randf_range(6.0, 12.0)
		TrackExtras._beam_box(t, st, p, p + Vector3.UP * (h + 3.0), Vector2(0.15, 0.15), Color(0.2, 0.2, 0.22))
		t._box_st(fit, p + Vector3.UP * h - t._flat_out(i, side) * 1.2, Vector3(0.12, t._rng.randf_range(1.5, 3.0), 1.2), basis, col)
		t._flare(p + Vector3.UP * h - t._flat_out(i, side) * 1.2, col, 3.0)
	TributeScenery.night_streets(t)


static func _tower(t: Track, st: SurfaceTool, fit: SurfaceTool, p: Vector3, h: float) -> void:
	var half := Vector3(t._rng.randf_range(10.0, 20.0), h * 0.5, t._rng.randf_range(10.0, 20.0))
	var basis := Basis(Vector3.UP, t._rng.randi_range(0, 3) * PI * 0.5 + t._rng.randf_range(-0.1, 0.1))
	var top := t._city_building(st, p, half, basis, t._rng.randi_range(0, 2) if h > 120.0 else 0)
	var col: Color = Track.NEON_COLORS[t._rng.randi() % Track.NEON_COLORS.size()]
	if t._rng.randf() < 0.6:
		t._box_st(fit, p + Vector3.UP * (top - 2.0), Vector3(half.x * 0.7 + 0.2, 0.8, half.z * 0.7 + 0.2), basis, col)
	if t._rng.randf() < 0.5:
		t._box_st(fit, p + Vector3.UP * (top * 0.5), Vector3(0.2, top * 0.35, half.z * 0.3), basis, col.lightened(0.2))
	t._flare(p + Vector3.UP * (top + 2.0), Color(1.0, 0.15, 0.1), 4.0)


static func _ferry(t: Track, st: SurfaceTool, fit: SurfaceTool, c: Vector3) -> void:
	TrackExtras._box(t, st, c + Vector3.UP * 1.0, Vector3(5.0, 1.4, 18.0), Basis.IDENTITY, Color(0.12, 0.32, 0.22))
	TrackExtras._box(t, st, c + Vector3.UP * 3.6, Vector3(4.6, 1.2, 15.0), Basis.IDENTITY, Color(0.9, 0.9, 0.86))
	TrackExtras._box(t, st, c + Vector3.UP * 5.3, Vector3(4.0, 0.5, 13.0), Basis.IDENTITY, Color(0.86, 0.86, 0.82))
	for e: float in [-1.0, 1.0]:
		t._box_st(fit, c + Vector3(e * 4.65, 3.7, 0.0), Vector3(0.03, 0.5, 13.0), Basis.IDENTITY, Color(1.0, 0.9, 0.65))
	t._flare(c + Vector3(0, 7.0, 16.0), Color(0.3, 1.0, 0.4), 2.0)
	t._flare(c + Vector3(0, 7.0, -16.0), Color(1.0, 0.2, 0.1), 2.0)


static func _junk(t: Track, st: SurfaceTool, sails: SurfaceTool, fit: SurfaceTool, c: Vector3) -> void:
	var basis := Basis(Vector3.UP, t._rng.randf() * TAU)
	var hull := Color(0.3, 0.18, 0.1)
	TrackExtras._box(t, st, c + Vector3.UP * 0.8, Vector3(2.6, 1.2, 9.0), basis, hull)
	TrackExtras._box(t, st, c + Vector3.UP * 2.2 - basis.z * 6.5, Vector3(2.6, 0.8, 2.5), basis, hull.lightened(0.1))
	for m in 2:
		var mz := -2.0 + m * 6.0
		var foot := c + basis.z * mz + Vector3.UP * 2.0
		var hgt := 12.0 - m * 3.0
		TrackExtras._beam_box(t, st, foot, foot + Vector3.UP * hgt, Vector2(0.15, 0.15), hull.darkened(0.3))
		var w := 4.0 - m * 0.8
		var a := foot + Vector3.UP * 2.0 - basis.z * w
		var b := foot + Vector3.UP * hgt - basis.z * w * 0.6
		var cc := foot + Vector3.UP * hgt + basis.z * w * 0.6
		var dd := foot + Vector3.UP * 2.0 + basis.z * w
		t._lit_quad(sails, a, b, cc, dd, Color(0.78, 0.22, 0.14), basis.x)
		for r in 5:
			var f := 0.15 + r * 0.18
			TrackExtras._beam_box(t, st, a.lerp(b, f), dd.lerp(cc, f), Vector2(0.06, 0.06), Color(0.2, 0.1, 0.06))
	t._flare(c + Vector3.UP * 14.5 + basis.z * -2.0, WHITE_LAMP, 2.0)


# --- Costa Limonara (cliff-top coast road) -----------------------------------------------------------

const PASTELS := [Color(0.98, 0.86, 0.62), Color(0.96, 0.74, 0.66), Color(0.98, 0.96, 0.9), Color(0.92, 0.82, 0.92), Color(0.98, 0.92, 0.6), Color(0.8, 0.88, 0.94), Color(0.96, 0.8, 0.56)]


static func _amalfi(t: Track) -> void:
	var d := t.definition
	var shore := d.sea_shore_x
	var outer := TrackExtras._outer(t)
	var b := t._bounds(0.0)
	var n := t.samples.size()
	# Cliffs falling from the hillside into the sea.
	var cliffs := TrackExtras._st()
	var z := b.position.y - 500.0
	while z < b.end.y + 500.0:
		for q in 2:
			var x := shore - t._rng.randf_range(15.0, 70.0)
			var p := Vector3(x, 0.0, z + t._rng.randf_range(-6.0, 6.0))
			if TributeScenery._flat_near(t, p, outer + 6.0):
				continue
			var inland := t.ground_height(x - 25.0, p.z)
			var top := maxf(inland, t.ground_height(p.x, p.z)) + t._rng.randf_range(-3.0, 4.0)
			var near_i := t.nearest_index(p)
			if Vector2(t.samples[near_i].x - p.x, t.samples[near_i].z - p.z).length() < outer + 40.0:
				top = minf(top, t.samples[near_i].y - 3.0)
			if top < 6.0:
				continue
			t._prism(cliffs, p, t._jagged(7, 0.3), t._rng.randf_range(12.0, 22.0), -4.0, top, 0.75, _vary(t, Color(0.62, 0.58, 0.52), 0.08))
		z += 16.0
	TrackExtras._commit(t, "SeaCliffs", cliffs, Track.surface_material(GRANITE, 14.0, true))
	# Villages of pastel houses stacked on the slopes, a domed church in the first.
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var domes := TrackExtras._st()
	var placed: Array[Vector3] = []
	var centres: Array[Vector3] = []
	for frac: float in [0.12, 0.42, 0.72]:
		var i := int(n * frac)
		var best := Vector3.INF
		for side: float in [-1.0, 1.0]:
			var p := t.samples[i] + t._flat_out(i, side) * (outer + 55.0)
			if not t._in_sea(p, 10.0) and (best == Vector3.INF or p.x > best.x):
				best = p
		if best != Vector3.INF:
			centres.append(best)
	for v in centres.size():
		var c := centres[v]
		var made := 0
		for k in 260:
			if made >= 34:
				break
			var p := c + Vector3(t._rng.randf_range(-90.0, 90.0), 0.0, t._rng.randf_range(-90.0, 90.0))
			var half := Vector3(t._rng.randf_range(3.5, 6.0), t._rng.randf_range(3.0, 5.5), t._rng.randf_range(3.5, 5.5))
			var r := maxf(half.x, half.z) * 1.3
			if not _clear(t, p, r, placed):
				continue
			var basis := _facing_road(t, p).rotated(Vector3.UP, t._rng.randf_range(-0.15, 0.15))
			var g := _ground_min(t, p, half, basis)
			var g_top := t.ground_height(p.x, p.z)
			p.y = g
			var tint: Color = PASTELS[t._rng.randi() % PASTELS.size()]
			var h := half.y * 2.0 + (g_top - g)
			t._box_st(walls, p + Vector3.UP * (h * 0.5 - 1.0), Vector3(half.x, h * 0.5 + 1.0, half.z), basis, tint)
			t._box_st(walls, p + Vector3.UP * (h + 0.25), Vector3(half.x + 0.15, 0.25, half.z + 0.15), basis, tint.darkened(0.06))
			var front := -basis.z
			for fl in int(h / 3.2):
				for wx: float in [-0.45, 0.45]:
					t._box_st(walls, p + basis.x * (wx * half.x) + front * (half.z + 0.03) + Vector3.UP * (h - 1.8 - fl * 3.2), Vector3(0.45, 0.7, 0.05), basis, Color(0.22, 0.42, 0.3))
			if t._rng.randf() < 0.3:
				var vault := p + Vector3.UP * (h + 0.5)
				for q in 6:
					var a0 := PI * q / 6.0
					var a1 := PI * (q + 1) / 6.0
					var o0 := basis.x * (cos(a0) * half.x * 0.8) + Vector3.UP * (sin(a0) * 1.6)
					var o1 := basis.x * (cos(a1) * half.x * 0.8) + Vector3.UP * (sin(a1) * 1.6)
					t._lit_quad(roofs, vault + o0 - basis.z * half.z * 0.8, vault + o1 - basis.z * half.z * 0.8, vault + o1 + basis.z * half.z * 0.8, vault + o0 + basis.z * half.z * 0.8, Color(0.96, 0.95, 0.9), o0 + o1)
			elif t._rng.randf() < 0.4:
				var pergola := p + Vector3.UP * (h + 2.6)
				t._box_st(roofs, pergola, Vector3(half.x * 0.8, 0.1, half.z * 0.8), basis, Color(0.3, 0.5, 0.2))
			placed.append(Vector3(p.x, r, p.z))
			made += 1
		if v == 0:
			_church(t, walls, domes, c, placed)
	# The watchtower on the highest point of the cliffs.
	var hi := 0
	for i in n:
		if t.samples[i].y > t.samples[hi].y:
			hi = i
	for side: float in [-1.0, 1.0]:
		var wp := t.samples[hi] + t._flat_out(hi, side) * (outer + 16.0)
		if wp.x < t.samples[hi].x or t._in_sea(wp, 4.0):
			continue
		wp.y = minf(t.ground_height(wp.x, wp.z), t.samples[hi].y - 1.0)
		t._prism(walls, wp, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]), 5.5, wp.y - 6.0, wp.y + 14.0, 0.85, Color(0.76, 0.7, 0.6))
		for q in 10:
			var a := TAU * q / 10.0
			t._box_st(walls, wp + Vector3(cos(a) * 4.4, 14.6, sin(a) * 4.4), Vector3(0.6, 0.7, 0.6), Basis(Vector3.UP, -a), Color(0.72, 0.66, 0.56))
		break
	TrackExtras._commit(t, "Villages", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "VillageRoofs", roofs, Track.surface_material(CONCRETE, 3.0, true))
	TrackExtras._commit(t, "Majolica", domes, Track.surface_material(CONCRETE, 2.0, true))
	# Lemon terraces: pergolas of dark poles under green netting, rows of fruit, stone retaining walls.
	var lemons := TrackExtras._st()
	var made := 0
	for k in 500:
		if made >= 26:
			break
		var p := TributeScenery._roadside(t, 12.0, 160.0)
		var half := Vector3(t._rng.randf_range(10.0, 18.0), 0.0, t._rng.randf_range(5.0, 8.0))
		var r := half.x + 2.0
		if p.x > shore - 90.0 or not _clear(t, p, r, placed):
			continue
		var basis := _facing_road(t, p).rotated(Vector3.UP, PI * 0.5)
		var g := _ground_min(t, p, half, basis)
		var gmax := t.ground_height(p.x, p.z)
		p.y = g
		t._box_st(lemons, p + Vector3.UP * ((gmax - g) * 0.5 - 0.3), Vector3(half.x, (gmax - g) * 0.5 + 0.6, half.z), basis, Color(0.7, 0.66, 0.58))
		var top_y := gmax + 2.6
		var x := -half.x
		while x <= half.x:
			var zz := -half.z
			while zz <= half.z:
				var pp := p + basis.x * x + basis.z * zz
				TrackExtras._beam_box(t, lemons, Vector3(pp.x, gmax, pp.z), Vector3(pp.x, top_y, pp.z), Vector2(0.1, 0.1), Color(0.3, 0.22, 0.14))
				zz += 3.0
			x += 3.0
		var tp := p + Vector3.UP * (top_y - g)
		tp.y = top_y + 0.05
		t._box_st(lemons, tp, Vector3(half.x, 0.06, half.z), basis, Color(0.2, 0.36, 0.16))
		for q in int(half.x * half.z * 0.5):
			var lp := p + basis.x * t._rng.randf_range(-half.x, half.x) + basis.z * t._rng.randf_range(-half.z, half.z)
			lp.y = top_y - t._rng.randf_range(0.3, 1.0)
			t._box_st(lemons, lp, Vector3(0.22, 0.22, 0.22), basis, Color(0.98, 0.86, 0.15))
		for q in int(half.x / 2.5):
			var bp := p + basis.x * (-half.x + 1.5 + q * 5.0) + basis.z * t._rng.randf_range(-half.z * 0.5, half.z * 0.5)
			bp.y = gmax
			t._prism(lemons, bp, t._jagged(6, 0.2), 1.6, gmax, top_y - 0.2, 1.2, Color(0.26, 0.45, 0.18))
		placed.append(Vector3(p.x, r, p.z))
		made += 1
	TrackExtras._commit(t, "LemonTerraces", lemons, Track.surface_material(CONCRETE, 3.0, true))
	TributeScenery._flowers(t, 260, [Color(0.85, 0.2, 0.6), Color(0.75, 0.15, 0.5), Color(0.95, 0.4, 0.7)])
	# Boats on the blue water.
	var boats := TrackExtras._st()
	for k in 18:
		var bp := Vector3(shore + t._rng.randf_range(40.0, 600.0), 0.0, t._rng.randf_range(b.position.y - 300.0, b.end.y + 300.0))
		var basis := Basis(Vector3.UP, t._rng.randf() * TAU)
		var big := t._rng.randf() < 0.3
		var l := 12.0 if big else 5.0
		TrackExtras._box(t, boats, bp + Vector3.UP * 0.5, Vector3(l * 0.22, 0.6, l * 0.5), basis, Color(0.96, 0.96, 0.94))
		t._tri_st(boats, bp + basis.z * (l * 0.5) + Vector3.UP * 1.1 + basis.x * (l * 0.22), bp + basis.z * (l * 0.5) + Vector3.UP * 1.1 - basis.x * (l * 0.22), bp + basis.z * (l * 0.75) + Vector3.UP * 1.2, Color(0.96, 0.96, 0.94), Vector3.UP)
		TrackExtras._box(t, boats, bp + Vector3.UP * 0.3, Vector3(l * 0.225, 0.12, l * 0.5), basis, Color(0.15, 0.3, 0.65))
		if big:
			TrackExtras._box(t, boats, bp + Vector3.UP * 1.8 - basis.z * 1.0, Vector3(l * 0.16, 0.8, l * 0.22), basis, Color(0.92, 0.92, 0.9))
	TrackExtras._commit(t, "Boats", boats, Track.surface_material(CONCRETE, 3.0, true))


## A white church with a majolica-tiled dome (yellow and green) and a bell tower with a small dome.
static func _church(t: Track, walls: SurfaceTool, domes: SurfaceTool, near: Vector3, placed: Array[Vector3]) -> void:
	for k in 200:
		var p := near + Vector3(t._rng.randf_range(-70.0, 70.0), 0.0, t._rng.randf_range(-70.0, 70.0))
		if not _clear(t, p, 16.0, placed):
			continue
		var basis := _facing_road(t, p)
		var half := Vector3(7.0, 6.0, 13.0)
		p.y = _ground_min(t, p, half, basis)
		var g_top := t.ground_height(p.x, p.z)
		var h := 12.0 + (g_top - p.y)
		var white := Color(0.97, 0.96, 0.92)
		t._box_st(walls, p + Vector3.UP * (h * 0.5 - 1.0), Vector3(half.x, h * 0.5 + 1.0, half.z), basis, white)
		var front := -basis.z
		var fc := p + front * (half.z + 0.05) + Vector3.UP * h
		t._tri_st(walls, fc - basis.x * half.x, fc + basis.x * half.x, fc + Vector3.UP * 4.0, white, front)
		t._box_st(walls, p + front * (half.z + 0.06) + Vector3.UP * (g_top - p.y + 2.5), Vector3(1.4, 2.5, 0.05), basis, Color(0.35, 0.22, 0.14))
		var dc := p + basis.z * (half.z * 0.3) + Vector3.UP * h
		t._prism_st(walls, dc, 6.0, 4.0, 12, white)
		_dome(t, domes, dc + Vector3.UP * 4.0, 6.2, 6.5, 12, Color(0.98, 0.78, 0.1), Color(0.1, 0.55, 0.35), 4)
		t._prism_st(walls, dc + Vector3.UP * 10.4, 1.0, 1.6, 8, white)
		var tc := p + basis.x * (half.x + 3.0) + basis.z * (half.z - 3.0)
		t._box_st(walls, tc + Vector3.UP * ((h + 10.0) * 0.5 - 1.0), Vector3(2.8, (h + 10.0) * 0.5 + 1.0, 2.8), basis, white)
		for e: Vector3 in [basis.x, -basis.x, basis.z, -basis.z]:
			t._box_st(walls, tc + e * 2.82 + Vector3.UP * (h + 7.0), Vector3(0.7, 1.4, 0.7), basis, Color(0.2, 0.18, 0.16))
		_dome(t, domes, tc + Vector3.UP * (h + 10.0), 3.0, 3.2, 8, Color(0.98, 0.78, 0.1), Color(0.1, 0.55, 0.35), 3)
		placed.append(Vector3(p.x, 18.0, p.z))
		return


# --- Avenida Castellar (grand old capital) ----------------------------------------------------------

const STONE_TINTS := [Color(0.92, 0.86, 0.74), Color(0.88, 0.8, 0.66), Color(0.95, 0.92, 0.86), Color(0.86, 0.72, 0.56), Color(0.9, 0.82, 0.7)]


static func _grand_capital(t: Track, reserve: Array[Vector3] = []) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	TributeScenery._thin_sprites(t, ["Trees_", "Pines", "Broadleaves"], 0.06)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var gilt := TrackExtras._st()
	var paving := TrackExtras._st()
	var fit := t._fitting_st()
	var placed: Array[Vector3] = reserve.duplicate()
	# Plazas at three corners, each with a fountain, kept clear of buildings.
	var plazas: Array[Vector3] = []
	var pa := TributeScenery3._anchor(t, 3)
	if not pa.is_empty():
		var pc := t.samples[pa[0]] + t._flat_out(pa[0], pa[1]) * (outer + 38.0)
		pc.y = t.ground_height(pc.x, pc.z)
		plazas.append(pc)
		placed.append(Vector3(pc.x, 40.0, pc.z))
		_plaza(t, walls, gilt, paving, fit, pc)
	var i := int(n * 0.1)
	while i < int(n * 0.92) and plazas.size() < 3:
		if t.curvature[i] > 0.012:
			var found := false
			for side: float in [-1.0, 1.0]:
				var c := t.samples[i] + t._flat_out(i, side) * (outer + 38.0)
				if not TributeScenery._flat_near(t, c, outer + 34.0) and TributeScenery._free(c, 40.0, placed):
					c.y = t.ground_height(c.x, c.z)
					plazas.append(c)
					placed.append(Vector3(c.x, 40.0, c.z))
					_plaza(t, walls, gilt, paving, fit, c)
					found = true
					break
			if found:
				i += int(n * 0.2)
				continue
		i += 3
	# The triumphal gate over the avenue and a palace facing the longest straight.
	var spans := TributeScenery._straights(t, 40, 0.002)
	var gate_done := false
	if not TributeScenery3._anchor(t, 1).is_empty():
		var gi: int = TributeScenery3._anchor(t, 1)[0]
		_gate(t, walls, gilt, gi)
		gate_done = true
		placed.append(Vector3(t.samples[gi].x, outer + 20.0, t.samples[gi].z))
		if not TributeScenery3._anchor(t, 2).is_empty():
			_palace(t, walls, roofs, gilt, TributeScenery3._anchor(t, 2)[0], placed)
			spans.clear()
	for s: Vector2i in spans:
		var mid := (s.x + s.y / 2) % n
		if not gate_done and mid > n * 0.12:
			_gate(t, walls, gilt, mid)
			gate_done = true
			var gp := t.samples[mid]
			placed.append(Vector3(gp.x, outer + 20.0, gp.z))
			continue
		if gate_done:
			_palace(t, walls, roofs, gilt, (s.x + s.y / 3) % n, placed)
			break
	# The city: perimeter blocks of five- and six-storey stone buildings with mansard roofs, domed
	# corner towers on some, filling a grid round the circuit.
	var b := t._bounds(300.0)
	var grid := 70.0
	var street := 8.0
	var x0 := floorf(b.position.x / grid) * grid
	var z0 := floorf(b.position.y / grid) * grid
	for gz in int(b.size.y / grid) + 2:
		for gx in int(b.size.x / grid) + 2:
			var c := Vector3(x0 + (gx + 0.5) * grid, 0.0, z0 + (gz + 0.5) * grid)
			if not t._too_close(c, 300.0) or t._in_lake(c, grid * 0.5):
				continue
			var half := Vector3(grid * 0.5 - street, t._rng.randf_range(9.0, 12.0), grid * 0.5 - street)
			# Shrink the block until it is clear of the road.
			var ok := false
			for q in 4:
				if not TributeScenery._flat_near(t, c, outer + 6.0 + maxf(half.x, half.z) * 1.42) and TributeScenery._free(c, maxf(half.x, half.z), placed):
					ok = true
					break
				half.x *= 0.72
				half.z *= 0.72
			if not ok or half.x < 9.0:
				continue
			c.y = _ground_min(t, c, half, Basis.IDENTITY)
			_stone_block(t, walls, roofs, gilt, c, half, Basis.IDENTITY)
			placed.append(Vector3(c.x, maxf(half.x, half.z), c.z))
	TrackExtras._commit(t, "Plazas", paving, Track.surface_material(PAVING, 8.0, true))
	TrackExtras._commit(t, "GrandBlocks", walls, Track.surface_material(FACADE, 3.6, true))
	TrackExtras._commit(t, "SlateRoofs", roofs, Track.surface_material(CONCRETE, 2.0, true))
	TrackExtras._commit(t, "Gilt", gilt, Track.surface_material(CONCRETE, 2.0, true))
	# Boulevard plane trees and lamps along the avenues.
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	var lamps := TrackExtras._st()
	for k in range(0, n, 4):
		for side: float in [-1.0, 1.0]:
			var p := t.samples[k] + t._flat_out(k, side) * (outer + 4.0)
			if t._too_close(p, outer + 2.5) or t._near_stand(p):
				continue
			p.y = t.ground_height(p.x, p.z)
			if (k / 4) % 3 == 0:
				TrackExtras._beam_box(t, lamps, p, p + Vector3.UP * 5.0, Vector2(0.1, 0.1), Color(0.12, 0.14, 0.12))
				for e: float in [-1.0, 1.0]:
					t._box_st(lamps, p + Vector3.UP * 4.8 + t.tangents[k] * (0.6 * e), Vector3(0.22, 0.35, 0.22), Basis.IDENTITY, Color(0.95, 0.92, 0.78))
			else:
				var h := t._rng.randf_range(9.0, 13.0)
				xf.append(Transform3D(Basis.from_scale(Vector3(h * 0.45, h * 0.5, 1.0)), p))
				tints.append(Color(0.55, 0.72, 0.38) * t._rng.randf_range(0.85, 1.05))
	t._sprites("PlaneTrees", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), xf, tints)
	TrackExtras._commit(t, "BoulevardLamps", lamps, Track.surface_material(CONCRETE, 3.0, true))


static func _stone_block(t: Track, walls: SurfaceTool, roofs: SurfaceTool, gilt: SurfaceTool, c: Vector3, half: Vector3, basis: Basis) -> void:
	var tint: Color = _vary(t, STONE_TINTS[t._rng.randi() % STONE_TINTS.size()], 0.04)
	var h := half.y * 2.0
	t._box_st(walls, c + Vector3.UP * 2.5, Vector3(half.x + 0.3, 3.5, half.z + 0.3), basis, tint.darkened(0.12))
	t._box_st(walls, c + Vector3.UP * (h * 0.5 + 3.0), Vector3(half.x, h * 0.5 - 3.0, half.z), basis, tint)
	t._box_st(walls, c + Vector3.UP * (h + 0.3), Vector3(half.x + 0.6, 0.35, half.z + 0.6), basis, tint.lightened(0.08))
	_mansard(t, roofs, c + Vector3.UP * (h + 0.65), half, basis, 4.5, 2.2, Color(0.45, 0.48, 0.54))
	if t._rng.randf() < 0.4:
		var sx := 1.0 if t._rng.randf() < 0.5 else -1.0
		var sz := 1.0 if t._rng.randf() < 0.5 else -1.0
		var tc := c + basis.x * ((half.x - 4.5) * sx) + basis.z * ((half.z - 4.5) * sz)
		t._prism_st(walls, tc + Vector3.UP * (h + 0.6), 5.0, 6.0, 10, tint)
		_dome(t, roofs, tc + Vector3.UP * (h + 6.6), 5.2, 6.0, 10, Color(0.4, 0.44, 0.5), Color(0.36, 0.4, 0.46), 4)
		t._prism_st(gilt, tc + Vector3.UP * (h + 12.6), 0.9, 2.0, 8, Color(0.95, 0.78, 0.3))
		TrackExtras._cone(t, gilt, tc + Vector3.UP * (h + 14.6), 0.9, tc + Vector3.UP * (h + 18.0), 8, Color(0.95, 0.78, 0.3))


static func _plaza(t: Track, walls: SurfaceTool, gilt: SurfaceTool, paving: SurfaceTool, fit: SurfaceTool, c: Vector3) -> void:
	var outer := TrackExtras._outer(t)
	var r := 34.0
	var ring: Array[Vector3] = []
	for k in 24:
		var a := TAU * k / 24.0
		var p := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if t._too_close(p, outer + 1.0):
			p = c + (p - c) * 0.6
		p.y = t.ground_height(p.x, p.z) + 0.08
		ring.append(p)
	for k in 24:
		t._tri_st(paving, c + Vector3.UP * 0.08, ring[(k + 1) % 24], ring[k], Color(0.86, 0.82, 0.74), Vector3.UP)
	var stone := Color(0.9, 0.88, 0.82)
	t._prism(walls, c, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]), 10.0, c.y - 0.5, c.y + 0.9, 1.0, stone)
	var water := TrackExtras._st()
	t._prism(water, c, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]), 9.2, c.y, c.y + 0.95, 1.0, Color(0.3, 0.55, 0.7))
	TrackExtras._commit(t, "FountainWater", water, Track.surface_material(CONCRETE, 2.0, true))
	t._prism(walls, c, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), 2.6, c.y, c.y + 3.0, 0.8, stone)
	t._prism(walls, c, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), 3.6, c.y + 3.0, c.y + 3.5, 1.0, stone)
	t._prism(walls, c, PackedFloat32Array([1, 1, 1, 1, 1, 1]), 1.0, c.y + 3.5, c.y + 7.5, 0.7, Color(0.38, 0.4, 0.36))
	TrackExtras._cone(t, gilt, c + Vector3.UP * 7.5, 1.2, c + Vector3.UP * 9.5, 6, Color(0.42, 0.45, 0.4))
	for k in 6:
		var a := TAU * k / 6.0
		var jp := c + Vector3(cos(a) * 5.5, 0.9, sin(a) * 5.5)
		TrackExtras._beam_box(t, gilt, jp, jp + Vector3(cos(a) * -1.5, 2.6, sin(a) * -1.5), Vector2(0.3, 0.3), Color(0.88, 0.94, 1.0))
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var lp := c + Vector3(cos(a) * (r - 4.0), 0.0, sin(a) * (r - 4.0))
		if t._too_close(lp, outer + 1.0):
			continue
		lp.y = t.ground_height(lp.x, lp.z)
		TrackExtras._beam_box(t, gilt, lp, lp + Vector3.UP * 4.5, Vector2(0.12, 0.12), Color(0.12, 0.14, 0.12))
		t._box_st(gilt, lp + Vector3.UP * 4.8, Vector3(0.3, 0.4, 0.3), Basis.IDENTITY, Color(0.95, 0.92, 0.78))


## A triumphal gate over the road: two massive piers beyond the barriers, an attic across the top
## with the road clear beneath, columns on the faces and a dark statue group on top.
static func _gate(t: Track, walls: SurfaceTool, gilt: SurfaceTool, i: int) -> void:
	var outer := TrackExtras._outer(t)
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var basis := Basis(across, Vector3.UP, along)
	var stone := Color(0.92, 0.88, 0.8)
	var clear := 15.0
	var pier := Vector3(6.0, 0.0, 5.0)
	var po := outer + 1.5 + pier.x
	for e: float in [-1.0, 1.0]:
		var pc: Vector3 = s + across * (po * e)
		var g := t.ground_height(pc.x, pc.z) - 0.5
		var top := s.y + clear + 6.0
		t._box_st(walls, Vector3(pc.x, (g + top) * 0.5, pc.z), Vector3(pier.x, (top - g) * 0.5, pier.z), basis, stone)
		for f: float in [-1.0, 1.0]:
			for cx: float in [-3.5, 3.5]:
				var cp: Vector3 = pc + across * cx + along * ((pier.z + 0.7) * f)
				t._prism(walls, cp, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), 0.8, g + 1.5, s.y + clear + 2.0, 1.0, stone.lightened(0.06))
	var attic_w := po + pier.x
	t._box_st(walls, s + Vector3.UP * (clear + 4.0), Vector3(attic_w, 4.0, pier.z + 0.5), basis, stone)
	t._box_st(walls, s + Vector3.UP * (clear + 8.6), Vector3(attic_w + 0.5, 0.6, pier.z + 1.0), basis, stone.lightened(0.05))
	for k in 8:
		var a := PI * k / 8.0
		var a2 := PI * (k + 1) / 8.0
		var r := outer + 1.5
		var p0 := s + across * (cos(a) * r) + Vector3.UP * (clear - 5.0 + sin(a) * 5.0)
		var p1 := s + across * (cos(a2) * r) + Vector3.UP * (clear - 5.0 + sin(a2) * 5.0)
		TrackExtras._beam_box(t, walls, p0, p1, Vector2(pier.z * 2.0, 1.2), stone.darkened(0.05))
	var top_c := s + Vector3.UP * (clear + 9.2)
	t._box_st(gilt, top_c + Vector3.UP * 1.2, Vector3(4.0, 1.2, 2.0), basis, Color(0.25, 0.3, 0.26))
	for k in 4:
		var hp := top_c + across * ((k - 1.5) * 1.8) + Vector3.UP * 2.4
		t._prism(gilt, hp, t._jagged(6, 0.25), 0.7, hp.y, hp.y + 2.6, 0.5, Color(0.25, 0.3, 0.26))
	t._prism(gilt, top_c + Vector3.UP * 2.4, t._jagged(6, 0.2), 0.6, top_c.y + 2.4, top_c.y + 6.5, 0.4, Color(0.22, 0.28, 0.24))


## A palace along a straight: a long colonnaded front, a central portico with a pediment and a dome.
static func _palace(t: Track, walls: SurfaceTool, roofs: SurfaceTool, gilt: SurfaceTool, i: int, placed: Array[Vector3]) -> void:
	var outer := TrackExtras._outer(t)
	for side: float in [-1.0, 1.0]:
		var o := t._flat_out(i, side)
		var half := Vector3(60.0, 11.0, 16.0)
		var c := t.samples[i] + o * (outer + 30.0 + half.z)
		var basis := Basis.looking_at(-o, Vector3.UP)
		var ok := true
		for k in 5:
			var q := c + basis.x * (-half.x + k * half.x * 0.5)
			if TributeScenery._flat_near(t, q, outer + half.z + 6.0):
				ok = false
		if not ok:
			continue
		c.y = _ground_min(t, c, half, basis)
		var stone := Color(0.95, 0.92, 0.86)
		t._box_st(walls, c + Vector3.UP * 2.0, Vector3(half.x + 0.4, 3.0, half.z + 0.4), basis, stone.darkened(0.1))
		t._box_st(walls, c + Vector3.UP * (half.y + 3.0), Vector3(half.x, half.y - 1.0, half.z), basis, stone)
		t._box_st(walls, c + Vector3.UP * (half.y * 2.0 + 2.4), Vector3(half.x + 0.6, 0.5, half.z + 0.6), basis, stone.lightened(0.04))
		var front := -basis.z
		var x := -half.x + 3.0
		while x <= half.x - 3.0:
			var cp := c + basis.x * x + front * (half.z + 0.9)
			t._prism(walls, cp, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), 0.7, c.y + 5.0, c.y + half.y * 2.0 + 2.0, 1.0, stone.lightened(0.05))
			x += 4.0
		var pc := c + front * (half.z + 4.0)
		t._box_st(walls, pc + Vector3.UP * (half.y * 2.0 + 2.6), Vector3(12.0, 0.6, 4.0), basis, stone)
		for cx: float in [-10.0, -6.0, -2.0, 2.0, 6.0, 10.0]:
			t._prism(walls, pc + basis.x * cx + front * 3.0, PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1]), 0.9, c.y + 1.0, c.y + half.y * 2.0 + 2.0, 1.0, stone.lightened(0.06))
		var pt := pc + front * 3.9 + Vector3.UP * (half.y * 2.0 + 3.2)
		t._tri_st(walls, pt - basis.x * 12.0, pt + basis.x * 12.0, pt + Vector3.UP * 5.0, stone, front)
		var dc := c + Vector3.UP * (half.y * 2.0 + 2.9)
		t._prism_st(walls, dc, 8.0, 5.0, 14, stone)
		_dome(t, roofs, dc + Vector3.UP * 5.0, 8.4, 8.0, 14, Color(0.42, 0.46, 0.52), Color(0.38, 0.42, 0.48), 5)
		t._prism_st(gilt, dc + Vector3.UP * 13.0, 1.2, 2.5, 8, Color(0.95, 0.78, 0.3))
		_mansard(t, roofs, c + Vector3.UP * (half.y * 2.0 + 2.9), half, basis, 3.0, 1.8, Color(0.45, 0.48, 0.54))
		placed.append(Vector3(c.x, half.x, c.z))
		return
