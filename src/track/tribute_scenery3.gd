class_name TributeScenery3
extends RefCounted
## Scenery sets for the eighth batch of Tribute tracks (TrackDefinition.extras), built by TrackExtras
## after the shared scenery: a smoky forest rally road, an alpine rally pass, a boulevard circuit
## round a grand theatre, a river city at night, a canyon-rim trail, a winter mountain road, Tuscan
## gravel roads, a daytime elevated expressway, a night ring road, an old Adriatic harbour, temple
## hills in autumn, a seaside speedway, an Italian lake, wine villages and a granite scrub coast.
## Same rules as TributeScenery: vertex-coloured low-poly geometry on the shared materials.

const CONCRETE := "res://assets/env/concrete.png"
const GRANITE := "res://assets/env/granite.png"
const ROCK := "res://assets/env/rock.png"
const GRASS := "res://assets/env/grass.png"
const SAND := "res://assets/env/sand.png"
const SNOW_TEX := "res://assets/env/snow.png"
const ROOF := "res://assets/env/roof_tiles.png"
const PAVING := "res://assets/env/stone_paving.png"
const FACADE := "res://assets/env/town_facade.png"
const SHRUB := "res://assets/env/shrub.png"
const PALM := "res://assets/env/palm.png"
const TREE_BROAD := "res://assets/env/tree_broad.png"
const TREE_PINE := "res://assets/env/tree_pine.png"
const WOOD := Color(0.46, 0.29, 0.16)
const SODIUM := Color(1.0, 0.64, 0.3)
const WHITE_LAMP := Color(1.0, 0.95, 0.86)
const LIMESTONE := [Color(0.93, 0.89, 0.8), Color(0.88, 0.83, 0.72), Color(0.95, 0.93, 0.87), Color(0.86, 0.78, 0.66)]
const ALSACE := [Color(0.98, 0.86, 0.5), Color(0.95, 0.72, 0.7), Color(0.72, 0.84, 0.9), Color(0.78, 0.88, 0.7), Color(0.96, 0.8, 0.56), Color(0.97, 0.95, 0.9)]
const MAPLE := [Color(0.82, 0.14, 0.08), Color(0.9, 0.3, 0.08), Color(0.7, 0.1, 0.12), Color(0.95, 0.55, 0.1), Color(0.86, 0.22, 0.14)]


static func build(t: Track) -> void:
	match t.definition.extras:
		"smoky_forest":
			_smoky_forest(t)
		"alpine_rally":
			_alpine_rally(t)
		"opera_city":
			_opera_city(t)
		"river_city":
			_river_city(t)
		"canyon_rim":
			_canyon_rim(t)
		"snow_mountain":
			_snow_mountain(t)
		"tuscan_gravel":
			_tuscan_gravel(t)
		"day_expressway":
			_day_expressway(t)
		"night_highway":
			_night_highway(t)
		"old_harbour":
			_old_harbour(t)
		"temple_hills":
			_temple_hills(t)
		"bay_oval":
			_bay_oval(t)
		"italian_lake":
			_italian_lake(t)
		"wine_villages":
			_wine_villages(t)
		"scrub_coast":
			_scrub_coast(t)
		"rome_night":
			_rome_night(t)
		"ny_plaza":
			_ny_plaza(t)
		"lake_gp":
			_lake_gp(t)


# --- Helpers ---------------------------------------------------------------------------------------

static func _round(sides: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in sides:
		out.append(1.0)
	return out


## Up to `count` clear roadside spots `lo`..`hi` metres beyond the barriers, each reserved with radius r.
static func _spots(t: Track, count: int, lo: float, hi: float, r: float, placed: Array[Vector3]) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in count * 60:
		if out.size() >= count:
			break
		var p := TributeScenery._roadside(t, lo, hi)
		if not TributeScenery2._clear(t, p, r, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		out.append(p)
		placed.append(Vector3(p.x, r, p.z))
	return out


static func _free_node(t: Track, node_name: String) -> void:
	var nd := t.get_node_or_null(NodePath(node_name))
	if nd:
		nd.free()


## Chevron boards on the outside of the tight bends (rally roads).
static func _chevrons(t: Track, kmin: float) -> void:
	var boards := TrackExtras._st()
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	var i := 0
	while i < n:
		if t.curvature[i] > kmin and not t.in_tunnel(i, 4):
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


## Rock cliffs falling from the land into the sea along the shore.
static func _sea_cliffs(t: Track, col: Color, step: float) -> void:
	var shore := t.definition.sea_shore_x
	var outer := TrackExtras._outer(t)
	var b := t._bounds(0.0)
	var cliffs := TrackExtras._st()
	var z := b.position.y - 500.0
	while z < b.end.y + 500.0:
		for q in 2:
			var x := shore - t._rng.randf_range(12.0, 60.0)
			var p := Vector3(x, 0.0, z + t._rng.randf_range(-6.0, 6.0))
			if TributeScenery._flat_near(t, p, outer + 8.0):
				continue
			var top := maxf(t.ground_height(x - 25.0, p.z), t.ground_height(p.x, p.z)) + t._rng.randf_range(-3.0, 3.0)
			var near_i := t.nearest_index(p)
			if Vector2(t.samples[near_i].x - p.x, t.samples[near_i].z - p.z).length() < outer + 40.0:
				top = minf(top, t.samples[near_i].y - 3.0)
			if top < 5.0:
				continue
			t._prism(cliffs, p, t._jagged(7, 0.3), t._rng.randf_range(11.0, 20.0), -4.0, top, 0.72, TributeScenery2._vary(t, col, 0.08))
		z += step
	TrackExtras._commit(t, "SeaCliffs", cliffs, Track.surface_material(GRANITE, 14.0, true))


## White motor boats and sailing boats on the water beyond the shore.
static func _boats(t: Track, count: int, x0: float, x1: float, z_margin: float) -> void:
	var b := t._bounds(0.0)
	var boats := TrackExtras._st()
	var sails := TrackExtras._st()
	for k in count:
		var bp := Vector3(t._rng.randf_range(x0, x1), 0.0, t._rng.randf_range(b.position.y - z_margin, b.end.y + z_margin))
		var basis := Basis(Vector3.UP, t._rng.randf() * TAU)
		if t._rng.randf() < 0.55:
			_sailboat(t, boats, sails, bp, basis, t._rng.randf_range(7.0, 12.0))
		else:
			var l := t._rng.randf_range(6.0, 14.0)
			TrackExtras._box(t, boats, bp + Vector3.UP * 0.5, Vector3(l * 0.22, 0.6, l * 0.5), basis, Color(0.96, 0.96, 0.94))
			t._tri_st(boats, bp + basis.z * (l * 0.5) + Vector3.UP * 1.1 + basis.x * (l * 0.22), bp + basis.z * (l * 0.5) + Vector3.UP * 1.1 - basis.x * (l * 0.22), bp + basis.z * (l * 0.75) + Vector3.UP * 1.2, Color(0.96, 0.96, 0.94), Vector3.UP)
			TrackExtras._box(t, boats, bp + Vector3.UP * 0.3, Vector3(l * 0.225, 0.12, l * 0.5), basis, Color(0.15, 0.3, 0.65))
			TrackExtras._box(t, boats, bp + Vector3.UP * 1.6 - basis.z * (l * 0.08), Vector3(l * 0.16, 0.6, l * 0.2), basis, Color(0.92, 0.92, 0.9))
	TrackExtras._commit(t, "Boats", boats, Track.surface_material(CONCRETE, 3.0, true))
	TrackExtras._commit(t, "Sails", sails, Track.surface_material(CONCRETE, 3.0, true))


static func _sailboat(t: Track, st: SurfaceTool, sails: SurfaceTool, c: Vector3, basis: Basis, l: float) -> void:
	TrackExtras._box(t, st, c + Vector3.UP * 0.4, Vector3(l * 0.16, 0.5, l * 0.5), basis, Color(0.95, 0.95, 0.93))
	TrackExtras._box(t, st, c + Vector3.UP * 1.1 - basis.z * (l * 0.1), Vector3(l * 0.1, 0.3, l * 0.18), basis, Color(0.85, 0.85, 0.82))
	var foot := c + Vector3.UP * 0.9
	var h := l * 1.3
	TrackExtras._beam_box(t, st, foot, foot + Vector3.UP * h, Vector2(0.07, 0.07), Color(0.75, 0.75, 0.75))
	t._tri_st(sails, foot + Vector3.UP * 1.2, foot + Vector3.UP * h, foot + Vector3.UP * 1.2 - basis.z * (l * 0.45), Color(0.98, 0.98, 0.96), basis.x)
	t._tri_st(sails, foot + Vector3.UP * 1.0, foot + Vector3.UP * (h * 0.85), foot + Vector3.UP * 1.0 + basis.z * (l * 0.48), Color(0.96, 0.96, 0.94), basis.x)


## Concrete sound walls on stretches beside the road (skipping tunnels, stands and `skip` runs).
static func _sound_walls(t: Track, st: SurfaceTool, share: float, col: Color, skip: Array[Vector2i]) -> void:
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	for side: float in [-1.0, 1.0]:
		var run := 0
		var prev := Vector3.INF
		for i in range(0, n, 3):
			var skipped := false
			for r: Vector2i in skip:
				if (i - r.x + n) % n < r.y:
					skipped = true
			var ok := not skipped and not t.in_tunnel(i, 6) and not t._in_stand(i, side) and i > n * 0.06
			if run <= 0 and ok and t._rng.randf() < share * 0.06:
				run = t._rng.randi_range(25, 70)
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 0.6)
			if run > 0 and ok and prev != Vector3.INF:
				var o := t._flat_out(i, side)
				t._lit_quad(st, prev + Vector3.DOWN * 0.4, p + Vector3.DOWN * 0.4, p + Vector3.UP * 4.5, prev + Vector3.UP * 4.5, col, -o)
				t._lit_quad(st, prev + Vector3.UP * 4.5, p + Vector3.UP * 4.5, p + Vector3.UP * 4.5 + o * 0.3, prev + Vector3.UP * 4.5 + o * 0.3, col.darkened(0.2), Vector3.UP)
				if i % 12 == 0:
					t._box_st(st, p + Vector3.UP * 2.0 + o * 0.25, Vector3(0.18, 2.6, 0.18), Basis.IDENTITY, col.darkened(0.3))
			run -= 1
			prev = p if (ok and run > 0) else Vector3.INF


## A green direction-sign gantry over the road at sample i (lit at night).
static func _sign_gantry(t: Track, st: SurfaceTool, fit: SurfaceTool, i: int, lit: bool) -> void:
	var outer := TrackExtras._outer(t)
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var basis := Basis(across, Vector3.UP, along)
	var w := outer + 1.5
	var steel := Color(0.62, 0.64, 0.66)
	for e: float in [-1.0, 1.0]:
		var f: Vector3 = s + across * (w * e)
		var g := minf(t.ground_height(f.x, f.z), s.y) - 0.5
		TrackExtras._box(t, st, Vector3(f.x, (g + s.y + 8.0) * 0.5, f.z), Vector3(0.35, (s.y + 8.0 - g) * 0.5, 0.35), basis, steel)
	for hgt: float in [7.4, 8.6]:
		TrackExtras._beam_box(t, st, s - across * w + Vector3.UP * hgt, s + across * w + Vector3.UP * hgt, Vector2(0.22, 0.22), steel)
	for e: float in [-0.5, 0.5]:
		var sc: Vector3 = s + across * (w * e) + Vector3.UP * 8.0 - along * 0.35
		t._box_st(st, sc, Vector3(w * 0.42, 1.3, 0.1), basis, Color(0.08, 0.42, 0.22))
		t._box_st(st, sc - along * 0.11 + Vector3.UP * 0.4, Vector3(w * 0.3, 0.16, 0.02), basis, Color(0.95, 0.95, 0.95))
		t._box_st(st, sc - along * 0.11 - Vector3.UP * 0.25, Vector3(w * 0.2, 0.12, 0.02), basis, Color(0.95, 0.95, 0.95))
		t._box_st(st, sc - along * 0.11 + basis.x * (w * 0.33) - Vector3.UP * 0.25, Vector3(0.25, 0.4, 0.02), basis, Color(0.95, 0.95, 0.95))
		if lit:
			t._box_st(fit, sc - along * 0.5 + Vector3.UP * 1.45, Vector3(w * 0.4, 0.06, 0.12), basis, WHITE_LAMP)


## A square stone bell tower with arched belfry openings and a low pyramid roof.
static func _campanile(t: Track, walls: SurfaceTool, roofs: SurfaceTool, p: Vector3, h: float, col: Color) -> void:
	var w := 2.6 + h * 0.03
	t._box_st(walls, p + Vector3.UP * (h * 0.5 - 1.0), Vector3(w, h * 0.5 + 1.0, w), Basis.IDENTITY, col)
	t._box_st(walls, p + Vector3.UP * (h + 0.3), Vector3(w + 0.3, 0.3, w + 0.3), Basis.IDENTITY, col.darkened(0.08))
	t._box_st(walls, p + Vector3.UP * (h * 0.62), Vector3(w + 0.15, 0.2, w + 0.15), Basis.IDENTITY, col.darkened(0.06))
	for face: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var side := Vector3(absf(face.z), 0.0, absf(face.x))
		for q: float in [-0.45, 0.45]:
			t._box_st(walls, p + Vector3.UP * (h - 2.6) + face * (w + 0.02) + side * (q * w), side * (w * 0.2) + Vector3.UP * 1.5 + face.abs() * 0.05, Basis.IDENTITY, Color(0.1, 0.09, 0.08))
	TrackExtras._cone(t, roofs, p + Vector3.UP * (h + 0.6), (w + 0.5) * 1.414, p + Vector3.UP * (h + 0.6 + w * 0.9), 4, Color(0.78, 0.4, 0.26), PI * 0.25)


## A half-timbered house: stone ground floor, jettied plaster upper floors with dark beams, a steep
## tiled roof gabled to the street and geranium boxes under the windows.
static func _half_timber(t: Track, walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, tint: Color) -> void:
	var beam := Color(0.26, 0.17, 0.11)
	var h := maxf(half.y * 2.0, 6.5)
	t._box_st(walls, c + Vector3.UP * 1.0, Vector3(half.x, 2.0, half.z), basis, Color(0.78, 0.7, 0.6))
	var ux := half.x + 0.35
	var uz := half.z + 0.35
	t._box_st(walls, c + Vector3.UP * ((3.0 + h) * 0.5), Vector3(ux, (h - 3.0) * 0.5, uz), basis, tint)
	for f: float in [-1.0, 1.0]:
		var face := basis.z * (uz + 0.04) * f
		for y: float in [3.05, (3.0 + h) * 0.5, h - 0.1]:
			TrackExtras._beam_box(t, walls, c + face - basis.x * ux + Vector3.UP * y, c + face + basis.x * ux + Vector3.UP * y, Vector2(0.12, 0.12), beam)
		var nb := int(ux * 2.0 / 1.7)
		for k in nb + 1:
			var x := -ux + k * (ux * 2.0 / nb)
			TrackExtras._beam_box(t, walls, c + face + basis.x * x + Vector3.UP * 3.0, c + face + basis.x * x + Vector3.UP * h, Vector2(0.1, 0.1), beam)
			if k < nb and k % 2 == 0:
				var x2 := -ux + (k + 1) * (ux * 2.0 / nb)
				TrackExtras._beam_box(t, walls, c + face + basis.x * x + Vector3.UP * 3.0, c + face + basis.x * x2 + Vector3.UP * ((3.0 + h) * 0.5), Vector2(0.08, 0.08), beam)
		if f < 0.0:
			for k in nb:
				if k % 2 == 1:
					var wx := -ux + (k + 0.5) * (ux * 2.0 / nb)
					var wy := (3.0 + h) * 0.5 + (h - 3.0) * 0.25
					t._box_st(walls, c + face + basis.x * wx + Vector3.UP * wy, Vector3(0.4, 0.5, 0.05), basis, Color(0.15, 0.14, 0.13))
					t._box_st(walls, c + face - basis.z * 0.2 + basis.x * wx + Vector3.UP * (wy - 0.7), Vector3(0.55, 0.18, 0.22), basis, Color(0.86, 0.1, 0.12))
	for s: float in [-1.0, 1.0]:
		for z: float in [-uz, uz]:
			TrackExtras._beam_box(t, walls, c + basis.x * (ux * s) + basis.z * z + Vector3.UP * 3.0, c + basis.x * (ux * s) + basis.z * z + Vector3.UP * h, Vector2(0.12, 0.12), beam)
	t._box_st(walls, c - basis.z * (half.z + 0.03) + Vector3.UP * 1.2, Vector3(0.6, 1.1, 0.05), basis, Color(0.3, 0.2, 0.12))
	var top := c + Vector3.UP * h
	var ridge := Vector3.UP * (ux * 1.25)
	var ox := basis.x * (ux + 0.7)
	var oz := basis.z * (uz + 0.6)
	var drop := Vector3.DOWN * 0.55
	var rc := TributeScenery2._vary(t, Color(0.72, 0.36, 0.24), 0.08)
	t._lit_quad(roofs, top - ox - oz + drop, top - oz + ridge, top + oz + ridge, top - ox + oz + drop, rc, -basis.x + Vector3.UP)
	t._lit_quad(roofs, top + ox - oz + drop, top - oz + ridge, top + oz + ridge, top + ox + oz + drop, rc, basis.x + Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var gz := basis.z * (uz * s)
		t._tri_st(walls, top - basis.x * ux + gz, top + basis.x * ux + gz, top + gz + ridge * 0.96, tint, basis.z * s)
		TrackExtras._beam_box(t, walls, top + gz * 1.01 + Vector3.UP * (ux * 0.5), top + gz * 1.01 + ridge * 0.9, Vector2(0.09, 0.09), beam)


## Rows of vines on posts over a rectangle (ang = row direction), following the ground.
static func _vineyard(t: Track, st: SurfaceTool, c: Vector3, size: Vector2, ang: float) -> void:
	var outer := TrackExtras._outer(t)
	var ax := Vector3(cos(ang), 0.0, sin(ang))
	var az := Vector3(-ax.z, 0.0, ax.x)
	var z := -size.y * 0.5
	while z < size.y * 0.5:
		var x := -size.x * 0.5
		var prev := Vector3.INF
		var tone := TributeScenery2._vary(t, Color(0.3, 0.46, 0.16), 0.1)
		while x <= size.x * 0.5:
			var p := c + ax * x + az * z
			var ok := not t._too_close(p, outer + 5.0) and not t._in_lake(p, 3.0) and not (t.definition.sea and t._in_sea(p, 5.0)) and not t._near_stand(p)
			p.y = t.ground_height(p.x, p.z) + 0.6
			if ok and prev != Vector3.INF:
				TrackExtras._beam_box(t, st, prev, p, Vector2(0.35, 0.6), tone)
			prev = p if ok else Vector3.INF
			x += 6.0
		z += 2.8


## Vineyard blocks round the track, kept clear of the road and earlier pieces.
static func _vineyards(t: Track, count: int, lo: float, hi: float, placed: Array[Vector3]) -> void:
	var vines := TrackExtras._st()
	for p in _spots(t, count, lo, hi, 30.0, placed):
		_vineyard(t, vines, p, Vector2(t._rng.randf_range(34.0, 60.0), t._rng.randf_range(24.0, 44.0)), t._rng.randf() * PI)
	TrackExtras._commit(t, "Vineyards", vines, Track.surface_material(GRASS, 3.0, true))


## Sprites scattered round the track (shrubs, junipers): `count` of them, `lo`..`hi` beyond the barriers.
static func _scatter_sprites(t: Track, node_name: String, tex: String, count: int, lo: float, hi: float, size: Vector2, cols: Array, aspect := Vector2(1.0, 1.0)) -> void:
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	var outer := TrackExtras._outer(t)
	for k in count * 3:
		if xf.size() >= count:
			break
		var p := TributeScenery._roadside(t, lo, hi)
		if t._too_close(p, outer + 3.0) or t._near_stand(p) or t._in_lake(p, 3.0) or (t.definition.sea and t._in_sea(p, 6.0)):
			continue
		p.y = t.ground_height(p.x, p.z) - 0.15
		var s := t._rng.randf_range(size.x, size.y)
		var sc := s / aspect.y
		xf.append(Transform3D(Basis.from_scale(Vector3(sc * (1.0 if t._rng.randf() < 0.5 else -1.0), sc, 1.0)), p))
		var col: Color = cols[t._rng.randi() % cols.size()]
		tints.append(TributeScenery2._vary(t, col, 0.08))
	t._sprites(node_name, tex, aspect, xf, tints)


static func _snowy_peaks(t: Track, count: int, dist_lo: float, dist_hi: float, h_lo: float, h_hi: float, snow_from: float) -> void:
	var rock := TrackExtras._st()
	var snow := TrackExtras._st()
	var b := t._bounds(0.0)
	var c := b.get_center()
	for k in count:
		var a := TAU * k / count + t._rng.randf_range(-0.2, 0.2)
		var r := t._rng.randf_range(dist_lo, dist_hi)
		var p := Vector3(c.x + cos(a) * (b.size.x * 0.5 + r), -10.0, c.y + sin(a) * (b.size.y * 0.5 + r))
		var h := t._rng.randf_range(h_lo, h_hi)
		TributeScenery._pyramid_peak(t, rock, snow, p, h * t._rng.randf_range(0.5, 0.65), h, t._rng.randi_range(4, 6), snow_from)
	TributeScenery._commit_peaks(t, rock, snow)


# --- Blackbark Hollow (smoky forest rally road) ----------------------------------------------------

static func _smoky_forest(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	for p in _spots(t, 6, 14.0, 90.0, 10.0, placed):
		var basis := TributeScenery2._facing_road(t, p)
		var half := Vector3(t._rng.randf_range(4.0, 5.5), 2.4, t._rng.randf_range(3.5, 4.5))
		p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.2
		TributeScenery2._log_cabin(t, walls, roofs, p, half, basis)
	# Log piles at the forestry clearings.
	for p in _spots(t, 4, 6.0, 40.0, 9.0, placed):
		var basis := TributeScenery2._facing_road(t, p)
		p.y = TributeScenery2._ground_min(t, p, Vector3(6, 0, 3), basis)
		for row in 4:
			for q in 6 - row:
				var lp := p + basis.x * (-4.0 + row * 0.55 + q * 1.1) + Vector3.UP * (0.55 + row * 0.95)
				TrackExtras._beam_box(t, walls, lp - basis.z * 4.0, lp + basis.z * 4.0, Vector2(0.5, 0.5), TributeScenery2._vary(t, Color(0.5, 0.34, 0.2), 0.12))
	# The sawmill: an open shed on posts, a log deck and a sawdust heap.
	for p in _spots(t, 1, 18.0, 70.0, 24.0, placed):
		var basis := TributeScenery2._facing_road(t, p)
		var half := Vector3(14.0, 4.5, 7.0)
		p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.2
		t._box_st(walls, p + Vector3.UP * 0.3, Vector3(half.x, 0.6, half.z), basis, Color(0.45, 0.42, 0.38))
		for sx: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for sz: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, walls, p + basis.x * (sx * half.x) + basis.z * (sz * half.z), p + basis.x * (sx * half.x) + basis.z * (sz * half.z) + Vector3.UP * (half.y * 2.0 + (0.8 if sz < 0.0 else 0.0)), Vector2(0.2, 0.2), WOOD * 0.8)
		var top := p + Vector3.UP * (half.y * 2.0)
		t._lit_quad(roofs, top - basis.x * (half.x + 1.0) - basis.z * (half.z + 1.0) + Vector3.UP * 0.8, top + basis.x * (half.x + 1.0) - basis.z * (half.z + 1.0) + Vector3.UP * 0.8, top + basis.x * (half.x + 1.0) + basis.z * (half.z + 1.0), top - basis.x * (half.x + 1.0) + basis.z * (half.z + 1.0), Color(0.42, 0.38, 0.34), Vector3.UP)
		t._box_st(walls, p + basis.z * (half.z * 0.5) + Vector3.UP * 1.6, Vector3(half.x * 0.8, 0.5, 0.6), basis, Color(0.35, 0.33, 0.3))
		for q in 5:
			var lp := p - basis.z * (half.z + 3.5 + q * 1.1) + Vector3.UP * 0.6
			TrackExtras._beam_box(t, walls, lp - basis.x * 7.0, lp + basis.x * 7.0, Vector2(0.55, 0.55), TributeScenery2._vary(t, Color(0.52, 0.36, 0.22), 0.1))
		TrackExtras._cone(t, walls, p + basis.x * (half.x + 6.0), 4.5, p + basis.x * (half.x + 6.0) + Vector3.UP * 3.2, 8, Color(0.85, 0.7, 0.45))
		t._box_st(walls, p + basis.x * (half.x * 0.7) + Vector3.UP * (half.y * 2.0 + 2.5), Vector3(0.5, 2.5, 0.5), basis, Color(0.35, 0.33, 0.32))
	# The fire lookout tower on a rise.
	for p in _spots(t, 1, 40.0, 120.0, 8.0, placed):
		var h := 24.0
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, walls, p + Vector3(sx * 3.4, -1.0, sz * 3.4), p + Vector3(sx * 1.6, h, sz * 1.6), Vector2(0.35, 0.35), WOOD * 0.75)
		for lvl: float in [6.0, 12.0, 18.0]:
			var w := 3.4 - 1.8 * lvl / h
			for e: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
				for sgn: float in [-1.0, 1.0]:
					var a := p + Vector3(e.x * sgn * w - e.y * w, lvl, e.y * sgn * w - e.x * w)
					var bb := p + Vector3(e.x * sgn * w + e.y * w, lvl, e.y * sgn * w + e.x * w)
					TrackExtras._beam_box(t, walls, a, bb, Vector2(0.18, 0.18), WOOD * 0.75)
		t._box_st(walls, p + Vector3.UP * (h + 1.6), Vector3(2.6, 1.6, 2.6), Basis.IDENTITY, Color(0.5, 0.36, 0.22))
		for e: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
			t._box_st(walls, p + Vector3.UP * (h + 2.0) + e * 2.62, Vector3(2.0, 0.6, 2.0) * (Vector3.ONE - e.abs()) + e.abs() * 0.04, Basis.IDENTITY, Color(0.75, 0.85, 0.9))
		TrackExtras._cone(t, roofs, p + Vector3.UP * (h + 3.2), 3.8, p + Vector3.UP * (h + 5.8), 4, Color(0.3, 0.26, 0.22), PI * 0.25)
	# Felled trunks along the verges.
	for i in range(0, n, 5):
		if t._rng.randf() > 0.12 or t.in_tunnel(i, 4):
			continue
		var side := 1.0 if t._rng.randf() < 0.5 else -1.0
		var p := t.samples[i] + t._flat_out(i, side) * (outer + t._rng.randf_range(3.0, 10.0))
		if t._too_close(p, outer + 2.0) or not TributeScenery._free(p, 4.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z) + 0.4
		var dir := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized().rotated(Vector3.UP, t._rng.randf_range(-0.5, 0.5))
		var l := t._rng.randf_range(4.0, 9.0)
		TrackExtras._beam_box(t, walls, p - dir * l * 0.5, p + dir * l * 0.5, Vector2(0.45, 0.45), Color(0.34, 0.24, 0.16))
	TrackExtras._commit(t, "Cabins", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "CabinRoofs", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.6, 0.6, 0.6)))
	_chevrons(t, 0.012)
	TributeScenery._far_hills(t, 600.0, 18, 150.0, 280.0, Color(0.3, 0.38, 0.46))


# --- Gletscherpass (alpine rally road) -------------------------------------------------------------

static func _alpine_rally(t: Track) -> void:
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	TributeScenery._scatter_chalets(t, walls, roofs, 16, 15.0, 170.0, 0.35, placed)
	# The mountain hut on the highest bend: stone walls, shutters, a slate roof.
	var n := t.samples.size()
	var hi := 0
	for i in n:
		if t.samples[i].y > t.samples[hi].y:
			hi = i
	for side: float in [1.0, -1.0]:
		var p := t.samples[hi] + t._flat_out(hi, side) * (TrackExtras._outer(t) + 18.0)
		if not TributeScenery2._clear(t, p, 10.0, placed):
			continue
		var basis := TributeScenery2._facing_road(t, p)
		var half := Vector3(7.0, 3.2, 5.0)
		p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.3
		t._house(walls, roofs, p, half, basis, Color(0.62, 0.6, 0.56), true, Color(0.5, 0.5, 0.52))
		for wx: float in [-0.5, 0.0, 0.5]:
			var wc := p + basis.x * (wx * half.x) - basis.z * (half.z + 0.03) + Vector3.UP * 3.0
			t._box_st(walls, wc, Vector3(0.5, 0.6, 0.05), basis, Color(0.12, 0.1, 0.1))
			for s: float in [-1.0, 1.0]:
				t._box_st(walls, wc + basis.x * (s * 0.75), Vector3(0.24, 0.6, 0.06), basis, Color(0.75, 0.15, 0.12))
		TrackExtras._beam_box(t, walls, p + basis.x * (half.x + 3.0), p + basis.x * (half.x + 3.0) + Vector3.UP * 9.0, Vector2(0.08, 0.08), Color(0.8, 0.8, 0.8))
		t._box_st(walls, p + basis.x * (half.x + 3.9) + Vector3.UP * 8.2, Vector3(0.9, 0.6, 0.04), basis.rotated(Vector3.UP, PI * 0.5), Color(0.2, 0.4, 0.75))
		placed.append(Vector3(p.x, 10.0, p.z))
		break
	# Hay bales in the meadows.
	var bales := TrackExtras._st()
	for p in _spots(t, 14, 6.0, 80.0, 6.0, placed):
		for q in t._rng.randi_range(2, 5):
			var bp := p + Vector3(t._rng.randf_range(-4.0, 4.0), 0.0, t._rng.randf_range(-4.0, 4.0))
			bp.y = t.ground_height(bp.x, bp.z)
			var col := Color(0.95, 0.95, 0.92) if t._rng.randf() < 0.4 else TributeScenery2._vary(t, Color(0.86, 0.74, 0.42), 0.06)
			t._prism(bales, bp, _round(10), 0.75, bp.y - 0.2, bp.y + 1.2, 1.0, col)
	TrackExtras._commit(t, "HayBales", bales, Track.surface_material(CONCRETE, 2.0, true))
	var fence := TrackExtras._st()
	TributeScenery._fences(t, fence, 5.0, 0.6)
	TrackExtras._commit(t, "Chalets", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "ChaletRoofs", roofs, Track.surface_material(ROOF, 2.0, true, Color(0.75, 0.68, 0.62)))
	TrackExtras._commit(t, "Fences", fence, Track.surface_material(CONCRETE, 3.0, true))
	TributeScenery._flowers(t, 500, [Color(1.0, 0.95, 0.4), Color(0.95, 0.95, 0.95), Color(0.75, 0.55, 0.95), Color(1.0, 0.6, 0.7)])
	_snowy_peaks(t, 7, 600.0, 1000.0, 700.0, 1150.0, 0.48)
	_chevrons(t, 0.012)


# --- Boulevard Lumiere (grand theatre in a city of boulevards) ---------------------------------------

static func _opera_city(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	var spans := TributeScenery._straights(t, 40, 0.002)
	# The capital's gate and palace take the first straights (see TributeScenery2._grand_capital);
	# the theatre faces another one.
	var used: Array[int] = []
	var gate_done := false
	for k in spans.size():
		var mid := (spans[k].x + spans[k].y / 2) % n
		if not gate_done and mid > n * 0.12:
			gate_done = true
			used.append(k)
			continue
		if gate_done:
			used.append(k)
			break
	var order: Array[int] = []
	for k in spans.size():
		if not (k in used):
			order.append(k)
	order.append_array(used)
	if not _anchor(t, 0).is_empty():
		var ai: int = _anchor(t, 0)[0]
		spans.insert(0, Vector2i(ai, 1))
		order.insert(0, 0)
		for k in range(1, order.size()):
			order[k] += 1
	var reserve: Array[Vector3] = []
	var walls := TrackExtras._st()
	var copper := TrackExtras._st()
	var gilt := TrackExtras._st()
	var paving := TrackExtras._st()
	var done := false
	for k in order:
		if done:
			break
		var s := spans[k]
		for frac: float in [0.5, 0.3, 0.7]:
			if done:
				break
			var i := (s.x + int(s.y * frac)) % n
			for side: float in [1.0, -1.0]:
				var o := t._flat_out(i, side)
				var half := Vector3(30.0, 0.0, 36.0)
				var c := t.samples[i] + o * (outer + 34.0 + half.z)
				var basis := Basis.looking_at(-o, Vector3.UP)
				var ok := true
				for qx: float in [-1.0, 0.0, 1.0]:
					for qz: float in [-1.0, 0.0, 1.0]:
						if TributeScenery._flat_near(t, c + basis.x * (half.x * qx) + basis.z * (half.z * qz), outer + 10.0):
							ok = false
				if not ok or t._near_stand(c):
					continue
				c.y = TributeScenery2._ground_min(t, c, half, basis)
				_theatre(t, walls, copper, gilt, paving, c, half, basis)
				reserve.append(Vector3(c.x, 62.0, c.z))
				reserve.append(Vector3(c.x - basis.z.x * (half.z + 16.0), 22.0, c.z - basis.z.z * (half.z + 16.0)))
				done = true
				break
	TrackExtras._commit(t, "Theatre", walls, Track.surface_material(CONCRETE, 3.0, true))
	TrackExtras._commit(t, "TheatreCopper", copper, Track.surface_material(CONCRETE, 2.0, true))
	TrackExtras._commit(t, "TheatreGilt", gilt, Track.surface_material(CONCRETE, 2.0, true))
	TrackExtras._commit(t, "TheatreSquare", paving, Track.surface_material(PAVING, 6.0, true))
	TributeScenery2._grand_capital(t, reserve)


## The grand theatre: an arcaded ground floor, a loggia of paired columns, an attic with gilt
## groups, end pavilions, the auditorium drum under a low green copper dome and the tall stage
## house behind with a copper gable and a gilt figure. Front = -basis.z.
static func _theatre(t: Track, walls: SurfaceTool, copper: SurfaceTool, gilt: SurfaceTool, paving: SurfaceTool, c: Vector3, half: Vector3, basis: Basis) -> void:
	var front := -basis.z
	var stone := Color(0.93, 0.89, 0.8)
	var dark := Color(0.16, 0.14, 0.13)
	var gold := Color(0.95, 0.76, 0.3)
	var green := Color(0.42, 0.68, 0.56)
	var y0 := c.y
	var g_top := t.ground_height(c.x, c.z)
	var lift := g_top - y0
	# The square in front, with steps up to the arcade.
	var sq := c + front * (half.z + 16.0)
	t._box_st(paving, Vector3(sq.x, g_top - 0.4, sq.z), Vector3(half.x + 8.0, 0.5, 16.0), basis, Color(0.84, 0.8, 0.72))
	for st_k in 3:
		t._box_st(walls, c + front * (half.z * 0.1 + half.z * 0.9 + 3.0 - st_k * 1.0) + Vector3.UP * (lift + 0.2 + st_k * 0.4), Vector3(half.x * 0.7, 0.2 + st_k * 0.4, 1.0), basis, stone.darkened(0.05))
	# The front block: arcade storey, loggia storey, attic.
	var fc := c + front * (half.z * 0.55)
	var fh := Vector3(half.x, 0.0, half.z * 0.45)
	t._box_st(walls, fc + Vector3.UP * (lift + 4.0) , Vector3(fh.x, 5.0, fh.z), basis, stone.darkened(0.04))
	t._box_st(walls, fc + Vector3.UP * (lift + 14.5), Vector3(fh.x - 0.6, 5.5, fh.z - 0.6), basis, stone)
	t._box_st(walls, fc + Vector3.UP * (lift + 9.3), Vector3(fh.x + 0.3, 0.4, fh.z + 0.3), basis, stone.lightened(0.05))
	t._box_st(walls, fc + Vector3.UP * (lift + 22.0), Vector3(fh.x + 0.2, 2.0, fh.z + 0.2), basis, stone.lightened(0.03))
	t._box_st(walls, fc + Vector3.UP * (lift + 24.3), Vector3(fh.x + 0.5, 0.3, fh.z + 0.5), basis, stone.lightened(0.06))
	t._box_st(gilt, fc + front * (fh.z + 0.25) + Vector3.UP * (lift + 22.0), Vector3(fh.x * 0.7, 0.35, 0.05), basis, gold)
	var face := fc + front * (fh.z + 0.05)
	var bays := 7
	for b in bays:
		var x := -fh.x * 0.72 + b * (fh.x * 1.44 / (bays - 1))
		t._box_st(walls, face + basis.x * x + Vector3.UP * (lift + 3.4), Vector3(1.4, 2.4, 0.05), basis, dark)
		TrackExtras._cone(t, walls, face + basis.x * x + Vector3.UP * (lift + 5.8) + front * 0.02, 1.4, face + basis.x * x + Vector3.UP * (lift + 6.8) + front * 0.02, 6, dark)
		t._box_st(walls, face - front * 0.55 + basis.x * x + Vector3.UP * (lift + 15.0), Vector3(1.2, 2.6, 0.05), basis, Color(0.28, 0.26, 0.24))
		t._box_st(gilt, face - front * 0.5 + basis.x * x + Vector3.UP * (lift + 18.2), Vector3(0.7, 0.5, 0.05), basis, gold)
		for e: float in [-1.0, 1.0]:
			var cp := face + basis.x * (x + e * 1.9) + front * 0.6
			t._prism(walls, cp, _round(8), 0.45, y0 + lift + 9.7, y0 + lift + 19.8, 1.0, stone.lightened(0.07))
	# End pavilions, raised, with small pediments and gilt groups.
	for e: float in [-1.0, 1.0]:
		var pc := fc + basis.x * (fh.x - 5.0) * e
		t._box_st(walls, pc + Vector3.UP * (lift + 13.5) + front * 0.4, Vector3(5.0, 13.5, fh.z + 0.4), basis, stone)
		var pt := pc + front * (fh.z + 0.85) + Vector3.UP * (lift + 27.0)
		t._tri_st(walls, pt - basis.x * 5.2, pt + basis.x * 5.2, pt + Vector3.UP * 3.0, stone.lightened(0.04), front)
		var gp := pc + front * (fh.z - 1.0) + Vector3.UP * (lift + 27.0)
		t._prism(gilt, gp, t._jagged(6, 0.3), 1.6, gp.y, gp.y + 2.2, 0.8, gold)
		t._prism(gilt, gp, t._jagged(6, 0.25), 0.8, gp.y + 2.2, gp.y + 6.0, 0.4, gold)
	# The auditorium drum and its low copper dome with a gilt crown.
	var dc := c + basis.z * (half.z * 0.05)
	var dr := 20.0
	t._prism(walls, dc, _round(16), dr, y0 - 1.0, y0 + lift + 25.0, 1.0, stone.darkened(0.03))
	t._box_st(walls, dc + Vector3.UP * (lift + 25.2), Vector3(dr * 0.75, 0.5, dr * 0.75), basis, stone)
	TributeScenery2._dome(t, copper, dc + Vector3.UP * (lift + 25.0), dr + 0.8, 9.0, 16, green, green.darkened(0.12), 4)
	t._prism(copper, dc, _round(8), 2.0, y0 + lift + 33.5, y0 + lift + 37.0, 0.8, green.darkened(0.2))
	TrackExtras._cone(t, gilt, dc + Vector3.UP * (lift + 37.0), 1.8, dc + Vector3.UP * (lift + 40.0), 8, gold)
	# The stage house: a tall block with a copper gable roof and a gilt figure at the apex.
	var sc := c + basis.z * (half.z * 0.62)
	var sh := Vector3(half.x * 0.78, 0.0, half.z * 0.36)
	var top := lift + 34.0
	t._box_st(walls, sc + Vector3.UP * (top * 0.5 - 0.5), Vector3(sh.x, top * 0.5 + 0.5, sh.z), basis, stone.darkened(0.06))
	var tc := sc + Vector3.UP * top
	var ridge := Vector3.UP * 9.0
	t._lit_quad(copper, tc - basis.x * (sh.x + 0.6) - basis.z * (sh.z + 0.4), tc - basis.x * (sh.x + 0.6) + basis.z * (sh.z + 0.4), tc + basis.z * (sh.z + 0.4) + ridge, tc - basis.z * (sh.z + 0.4) + ridge, green, -basis.x + Vector3.UP)
	t._lit_quad(copper, tc + basis.x * (sh.x + 0.6) - basis.z * (sh.z + 0.4), tc + basis.x * (sh.x + 0.6) + basis.z * (sh.z + 0.4), tc + basis.z * (sh.z + 0.4) + ridge, tc - basis.z * (sh.z + 0.4) + ridge, green, basis.x + Vector3.UP)
	for s: float in [-1.0, 1.0]:
		var gz := basis.z * (sh.z * s)
		t._tri_st(walls, tc - basis.x * sh.x + gz, tc + basis.x * sh.x + gz, tc + gz + ridge * 0.95, stone.darkened(0.04), basis.z * s)
	var fig := tc - basis.z * sh.z + ridge
	t._prism(gilt, fig, t._jagged(6, 0.2), 1.0, fig.y, fig.y + 1.6, 0.9, gold)
	t._prism(gilt, fig, t._jagged(6, 0.3), 0.7, fig.y + 1.6, fig.y + 5.2, 0.35, gold)
	TrackExtras._beam_box(t, gilt, fig + Vector3.UP * 3.8 - basis.x * 2.4, fig + Vector3.UP * 5.6 + basis.x * 2.4, Vector2(0.15, 0.15), gold)
	# The flanks: pilasters, tall windows and a gilt band on the stage house and the drum.
	for s: float in [-1.0, 1.0]:
		var sf := sc + basis.x * ((sh.x + 0.05) * s)
		var nb := int(sh.z * 2.0 / 4.0)
		for q in nb + 1:
			var z := -sh.z + q * (sh.z * 2.0 / nb)
			t._box_st(walls, sf + basis.z * z + Vector3.UP * (top * 0.5), Vector3(0.4, top * 0.5, 0.6), basis, stone.lightened(0.05))
			if q < nb:
				var zw := z + sh.z / nb
				for fl in 3:
					t._box_st(walls, sf + basis.x * (0.02 * s) + basis.z * zw + Vector3.UP * (lift + 5.0 + fl * 9.0), Vector3(0.05, 2.4, 1.0), basis, dark)
		t._box_st(gilt, sf + basis.x * (0.1 * s) + Vector3.UP * (top - 2.0), Vector3(0.05, 0.4, sh.z * 0.9), basis, gold)
		var ff := fc + basis.x * ((fh.x + 0.05) * s)
		for q in 3:
			var z := -fh.z * 0.6 + q * fh.z * 0.6
			t._box_st(walls, ff + basis.z * z + Vector3.UP * (lift + 3.4), Vector3(0.05, 2.4, 1.3), basis, dark)
			t._box_st(walls, ff + basis.z * z + Vector3.UP * (lift + 15.0), Vector3(0.05, 2.6, 1.1), basis, Color(0.28, 0.26, 0.24))
	for q in 16:
		var a := TAU * (q + 0.5) / 16.0
		var wp := dc + Vector3(cos(a), 0.0, sin(a)) * (dr + 0.05) + Vector3.UP * (lift + 15.0)
		t._box_st(walls, wp, Vector3(1.0, 3.0, 1.0) * Vector3(absf(sin(a)), 1.0, absf(cos(a))) + Vector3(0.06, 0.0, 0.06), Basis.IDENTITY, dark)
	# Bronze candelabra lamps across the front.
	for e: float in [-1.0, -0.5, 0.5, 1.0]:
		var lp := c + front * (half.z + 7.0) + basis.x * (fh.x * 0.8 * e)
		lp.y = g_top
		TrackExtras._beam_box(t, gilt, lp, lp + Vector3.UP * 5.5, Vector2(0.15, 0.15), Color(0.2, 0.24, 0.18))
		for q: float in [-0.7, 0.0, 0.7]:
			t._box_st(gilt, lp + Vector3.UP * (5.6 + (0.4 if q == 0.0 else 0.0)) + basis.x * q, Vector3(0.28, 0.32, 0.28), basis, Color(0.98, 0.95, 0.82))
	TrackExtras._label(t, "THEATRE LUMIERE", face + front * 0.4 + Vector3.UP * (lift + 22.0), basis.get_euler().y + PI, 300, Color(0.35, 0.25, 0.1))


# --- Riverlight Central (river city at night) --------------------------------------------------------

static func _river_city(t: Track) -> void:
	var d := t.definition
	var outer := TrackExtras._outer(t)
	var gone := func(p: Vector3) -> bool: return t._in_lake(p, 5.0) and not TributeScenery._flat_near(t, p, outer + 12.0)
	TributeScenery._clear_meshes(t, ["City", "CityNeon", "CityBlink"], gone)
	TributeScenery._clear_sprites(t, gone)
	TributeScenery.night_streets(t)
	TributeScenery._clear_meshes(t, ["NightStreets", "LowBlocks"], gone)
	TributeScenery._clear_extras(t, gone)
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	if d.lakes.size() >= 2:
		var a0 := Vector2(d.lakes[0].x, d.lakes[0].y)
		var a1 := Vector2(d.lakes[d.lakes.size() - 1].x, d.lakes[d.lakes.size() - 1].y)
		var dir2 := (a1 - a0).normalized()
		var dir := Vector3(dir2.x, 0.0, dir2.y)
		var across := Vector3(-dir.z, 0.0, dir.x)
		var wr := d.lakes[0].z
		# Embankment lamps along both banks.
		for k in range(0, d.lakes.size(), 2):
			var l: Vector3 = d.lakes[k]
			for e: float in [-1.0, 1.0]:
				var lp := Vector3(l.x, 0.0, l.y) + across * ((wr + 3.0) * e)
				if t._too_close(lp, outer + 3.0) or t._in_lake(lp, 0.5):
					continue
				lp.y = t.ground_height(lp.x, lp.z)
				t._box_st(fit, lp + Vector3.UP * 2.6, Vector3(0.07, 2.6, 0.07), Basis.IDENTITY, Color(0.2, 0.2, 0.22))
				t._box_st(fit, lp + Vector3.UP * 5.3, Vector3(0.25, 0.25, 0.25), Basis.IDENTITY, WHITE_LAMP)
				t._flare(lp + Vector3.UP * 5.3, WHITE_LAMP, 2.2)
		# Reflections of the city lights trembling on the water, and the stone quays.
		for k in d.lakes.size():
			var l: Vector3 = d.lakes[k]
			for q in 5:
				var rp := Vector3(l.x, 0.21, l.y) + across * t._rng.randf_range(-wr * 0.85, wr * 0.85) + dir * t._rng.randf_range(-10.0, 10.0)
				if TributeScenery._flat_near(t, rp, outer + 6.0):
					continue
				var col: Color = [WHITE_LAMP, SODIUM, Track.NEON_COLORS[t._rng.randi() % Track.NEON_COLORS.size()]][q % 3]
				var len := t._rng.randf_range(3.0, 9.0)
				var w := t._rng.randf_range(0.15, 0.4)
				t._lit_quad(fit, rp - across * len - dir * w, rp + across * len - dir * w, rp + across * len + dir * w, rp - across * len + dir * w, TributeScenery2._rgb(col, 0.55), Vector3.UP)
			for e: float in [-1.0, 1.0]:
				var qp := Vector3(l.x, 0.0, l.y) + across * ((wr + 0.6) * e)
				if TributeScenery._flat_near(t, qp, outer + 4.0):
					continue
				t._box_st(st, qp + Vector3.UP * 0.2, Vector3(0.6, 0.9, 13.0), Basis(across, Vector3.UP, dir), Color(0.5, 0.48, 0.45))
		# Lit bridges across the river away from the circuit's own crossings.
		var made := 0
		for k in range(2, d.lakes.size() - 2, 3):
			if made >= 4:
				break
			var l: Vector3 = d.lakes[k]
			var c := Vector3(l.x, 0.0, l.y)
			if TributeScenery._flat_near(t, c, wr + outer + 70.0):
				continue
			var clash := false
			for q in range(-1, 2):
				for e: float in [-1.0, 1.0]:
					var pp := c + across * ((wr + 25.0) * e * 0.5 * q) + across * (wr + 24.0) * e
					if TributeScenery._flat_near(t, pp, outer + 8.0):
						clash = true
			if clash:
				continue
			_river_bridge(t, st, fit, c, across, dir, wr, made)
			made += 1
		# Tour boats on the river.
		for k in range(1, d.lakes.size() - 1, 4):
			var l: Vector3 = d.lakes[k]
			var bp := Vector3(l.x, 0.18, l.y) + across * t._rng.randf_range(-wr * 0.4, wr * 0.4)
			if TributeScenery._flat_near(t, bp, outer + 20.0):
				continue
			var basis := Basis.looking_at(dir, Vector3.UP)
			TrackExtras._box(t, st, bp + Vector3.UP * 0.5, Vector3(2.6, 0.7, 9.0), basis, Color(0.85, 0.85, 0.88))
			t._box_st(st, bp + Vector3.UP * 1.9, Vector3(2.2, 0.8, 6.5), basis, Color(0.3, 0.32, 0.36))
			for e: float in [-1.0, 1.0]:
				t._box_st(fit, bp + Vector3.UP * 1.9 + basis.x * (2.22 * e), Vector3(0.03, 0.45, 6.0), basis, Color(1.0, 0.85, 0.55))
			t._box_st(fit, bp + Vector3.UP * 0.25, Vector3(2.65, 0.08, 9.05), basis, Track.NEON_COLORS[k % Track.NEON_COLORS.size()])
			t._flare(bp + Vector3.UP * 3.2, WHITE_LAMP, 2.0)
	TrackExtras._commit(t, "RiverBridges", st, Track.surface_material(CONCRETE, 5.0, true))
	# Towers behind the streets and a hill with a lit tower over the city.
	var towers := TrackExtras._st()
	var placed: Array[Vector3] = []
	for k in 900:
		if placed.size() >= 34:
			break
		var p := TributeScenery._roadside(t, 110.0, 420.0)
		if t._in_lake(p, 30.0) or t._too_close(p, outer + 60.0) or not TributeScenery._free(p, 24.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		TributeScenery2._tower(t, towers, fit, p, t._rng.randf_range(60.0, 190.0))
		placed.append(Vector3(p.x, 24.0, p.z))
	var mat := Track.surface_material_std("res://assets/env/facade.png", 14.0, true).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	TrackExtras._commit(t, "Skyscrapers", towers, mat).extra_cull_margin = 1200.0
	var b := t._bounds(0.0)
	var hill := TrackExtras._st()
	var hc := Vector3(b.get_center().x, 0.0, b.position.y - 520.0)
	if d.lakes.size() > 0 and absf(d.lakes[0].y - hc.z) < 300.0:
		hc.z = b.end.y + 520.0
	t._prism(hill, hc, t._jagged(10, 0.15), 380.0, -4.0, 70.0, 0.6, Color(0.07, 0.12, 0.09))
	t._prism(hill, hc, t._jagged(9, 0.2), 220.0, 68.0, 130.0, 0.45, Color(0.08, 0.13, 0.1))
	var tw := TrackExtras._st()
	t._prism(tw, hc, _round(10), 3.2, 125.0, 215.0, 0.75, Color(0.7, 0.7, 0.72))
	t._prism(tw, hc, _round(14), 9.5, 205.0, 215.0, 1.0, Color(0.5, 0.52, 0.56))
	t._box_st(fit, hc + Vector3.UP * 210.0, Vector3(9.0, 1.4, 9.0), Basis.IDENTITY, Color(0.65, 0.85, 1.0))
	t._prism(tw, hc, _round(8), 1.0, 215.0, 250.0, 0.4, Color(0.75, 0.75, 0.78))
	t._flare(hc + Vector3.UP * 251.0, Color(1.0, 0.15, 0.1), 6.0)
	t._flare(hc + Vector3.UP * 212.0, Color(0.7, 0.85, 1.0), 10.0)
	var hm := TrackExtras._commit(t, "CityHill", hill, Track.surface_material(GRASS, 30.0, true))
	hm.extra_cull_margin = 1500.0
	TrackExtras._commit(t, "HillTower", tw, Track.surface_material(CONCRETE, 6.0, true)).extra_cull_margin = 1500.0


## A footbridge-and-road bridge over the river at c: a deck on piers, a lit arch along each side and
## colour-changing light strips on the parapets.
static func _river_bridge(t: Track, st: SurfaceTool, fit: SurfaceTool, c: Vector3, across: Vector3, dir: Vector3, wr: float, k: int) -> void:
	var basis := Basis(dir, Vector3.UP, across)
	var half_len := wr + 22.0
	var y := 7.0
	TrackExtras._box(t, st, c + Vector3.UP * (y - 0.6), Vector3(7.0, 0.6, half_len), basis, Color(0.55, 0.55, 0.58), true)
	for e: float in [-1.0, 1.0]:
		TrackExtras._box(t, st, c + Vector3.UP * (y + 0.5) + dir * (6.8 * e), Vector3(0.2, 0.5, half_len), basis, Color(0.7, 0.7, 0.72))
	for q: float in [-0.5, 0.0, 0.5]:
		var pc := c + across * (wr * q * 1.2)
		TrackExtras._box(t, st, pc + Vector3.UP * (y * 0.5 - 1.0), Vector3(4.0, y * 0.5, 1.4), basis, Color(0.48, 0.48, 0.5))
	var col: Color = Track.NEON_COLORS[(k * 2 + 1) % Track.NEON_COLORS.size()]
	for e: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		for s in 13:
			var u := -1.0 + s / 6.0
			var p := c + dir * (6.9 * e) + across * (u * wr * 0.95) + Vector3.UP * (y + 9.0 * (1.0 - u * u))
			if prev != Vector3.INF:
				TrackExtras._beam_box(t, st, prev, p, Vector2(0.4, 0.4), Color(0.8, 0.8, 0.82))
				TrackExtras._beam_box(t, fit, prev + Vector3.UP * 0.45, p + Vector3.UP * 0.45, Vector2(0.12, 0.12), col)
				if s % 2 == 0:
					TrackExtras._beam_box(t, st, p, Vector3(p.x, c.y + y, p.z), Vector2(0.06, 0.06), Color(0.75, 0.75, 0.78))
			prev = p
		t._box_st(fit, c + Vector3.UP * (y - 1.25) + dir * (7.02 * e), Vector3(0.04, 0.12, half_len), basis, col.lightened(0.2))
		for s in 5:
			t._flare(c + dir * (6.9 * e) + across * ((s - 2) * wr * 0.4) + Vector3.UP * (y + 1.6), col, 3.0)


# --- Vermilion Rim (canyon-rim trail) ---------------------------------------------------------------

static func _canyon_rim(t: Track) -> void:
	var d := t.definition
	var outer := TrackExtras._outer(t)
	var shore := d.sea_shore_x
	_free_node(t, "Sea")
	_free_node(t, "Beach")
	var b := t._bounds(0.0)
	var z0 := b.position.y - 1800.0
	var z1 := b.end.y + 1800.0
	var reds: Array = TributeScenery2.REDS
	# The canyon floor far below, a winding river along it.
	var floor_st := TrackExtras._st()
	var step := 150.0
	var z := z0
	while z < z1:
		for xk in 9:
			var xa := shore - 40.0 + xk * step
			t._lit_quad(floor_st, Vector3(xa, 0.12, z), Vector3(xa + step, 0.12, z), Vector3(xa + step, 0.12, z + step), Vector3(xa, 0.12, z + step), TributeScenery2._vary(t, Color(0.66, 0.42, 0.3), 0.05), Vector3.UP)
		z += step
	var fm := TrackExtras._commit(t, "CanyonFloor", floor_st, Track.surface_material(SAND, 18.0, true))
	fm.extra_cull_margin = 2500.0
	var river := TrackExtras._st()
	var prev := Vector3.INF
	z = z0
	while z < z1:
		var x := shore + 330.0 + 90.0 * sin(z * 0.0031) + 40.0 * sin(z * 0.0083)
		var p := Vector3(x, 0.3, z)
		if prev != Vector3.INF:
			var w := 16.0
			t._lit_quad(river, prev - Vector3(w, 0, 0), p - Vector3(w, 0, 0), p + Vector3(w, 0, 0), prev + Vector3(w, 0, 0), Color(0.3, 0.5, 0.46), Vector3.UP)
			t._lit_quad(river, prev - Vector3(w + 8.0, -0.01, 0), p - Vector3(w + 8.0, -0.01, 0), p - Vector3(w, -0.01, 0), prev - Vector3(w, -0.01, 0), Color(0.6, 0.62, 0.44), Vector3.UP)
		prev = p
		z += 30.0
	TrackExtras._commit(t, "CanyonRiver", river, Track.surface_material(CONCRETE, 6.0, true)).extra_cull_margin = 2500.0
	# Banded cliffs down the rim slope, talus below.
	var rock := TrackExtras._st()
	z = b.position.y - 900.0
	while z < b.end.y + 900.0:
		for q in 3:
			var x := shore - t._rng.randf_range(30.0, 88.0)
			var p := Vector3(x, 0.0, z + t._rng.randf_range(-8.0, 8.0))
			if TributeScenery._flat_near(t, p, outer + 14.0):
				continue
			var top := t.ground_height(p.x, p.z) + t._rng.randf_range(-2.0, 1.5)
			if top < 6.0:
				continue
			var bands := t._rng.randi_range(3, 5)
			var y := -2.0
			var r := t._rng.randf_range(16.0, 26.0)
			for bnd in bands:
				var y1 := y + (top + 2.0) / bands
				var col: Color = reds[(bnd + q + int(z / 37.0)) % reds.size()]
				t._prism(rock, p, t._jagged(7, 0.25), r, y, y1, 0.9, TributeScenery2._vary(t, col, 0.05))
				r *= 0.88
				y = y1
		var tp := Vector3(shore + t._rng.randf_range(-20.0, 30.0), 0.0, z)
		t._prism(rock, tp, t._jagged(7, 0.35), t._rng.randf_range(14.0, 26.0), -1.0, t._rng.randf_range(6.0, 22.0), 0.55, TributeScenery2._vary(t, Color(0.66, 0.38, 0.26), 0.08))
		z += 22.0
	# Buttes and mesas on the floor, the far canyon wall beyond the river.
	var placed: Array[Vector3] = []
	for k in 200:
		if placed.size() >= 16:
			break
		var p := Vector3(shore + t._rng.randf_range(120.0, 820.0), 0.0, t._rng.randf_range(b.position.y - 900.0, b.end.y + 900.0))
		var r := t._rng.randf_range(30.0, 90.0)
		var rx := shore + 330.0 + 90.0 * sin(p.z * 0.0031) + 40.0 * sin(p.z * 0.0083)
		if absf(p.x - rx) < r + 30.0 or not TributeScenery._free(p, r + 30.0, placed):
			continue
		TributeScenery2._mesa(t, rock, p, r, t._rng.randf_range(50.0, 120.0))
		placed.append(Vector3(p.x, r, p.z))
	z = z0
	while z < z1:
		var p := Vector3(shore + t._rng.randf_range(950.0, 1100.0), 0.0, z)
		var h := t._rng.randf_range(85.0, 135.0)
		var r := t._rng.randf_range(70.0, 110.0)
		var y := -2.0
		for bnd in 5:
			var y1 := y + (h + 2.0) / 5.0
			var col: Color = reds[(bnd * 2 + int(z / 53.0)) % reds.size()]
			t._prism(rock, p, t._jagged(8, 0.2), r, y, y1, 0.95, TributeScenery2._vary(t, col, 0.05))
			r *= 0.97
			y = y1
		z += t._rng.randf_range(60.0, 100.0)
	var rm := TrackExtras._commit(t, "CanyonRock", rock, Track.surface_material(ROCK, 14.0, true))
	rm.extra_cull_margin = 2500.0
	# Junipers, sage and boulders on the plateau; a viewpoint wall at the rim.
	_scatter_sprites(t, "Junipers", TREE_BROAD, 420, 4.0, 240.0, Vector2(3.0, 5.5), [Color(0.35, 0.42, 0.24), Color(0.3, 0.38, 0.22), Color(0.42, 0.46, 0.28)], Vector2(1.0, 1.4))
	_scatter_sprites(t, "Sage", SHRUB, 900, 2.0, 260.0, Vector2(0.8, 1.6), [Color(0.62, 0.66, 0.5), Color(0.55, 0.6, 0.44), Color(0.7, 0.68, 0.5)])
	var stones := TrackExtras._st()
	for p in _spots(t, 40, 6.0, 150.0, 4.0, placed):
		for q in t._rng.randi_range(1, 3):
			var bp := p + Vector3(t._rng.randf_range(-3.0, 3.0), 0.0, t._rng.randf_range(-3.0, 3.0))
			var g := t.ground_height(bp.x, bp.z)
			t._prism(stones, bp, t._jagged(6, 0.3), t._rng.randf_range(0.8, 2.4), g - 0.6, g + t._rng.randf_range(0.8, 2.6), 0.6, TributeScenery2._vary(t, Color(0.62, 0.36, 0.24), 0.08))
	var n := t.samples.size()
	var vi := 0
	for i in n:
		if t.samples[i].x > t.samples[vi].x:
			vi = i
	var o := t._flat_out(vi, 1.0)
	if o.x < 0.0:
		o = -o
	var along := Vector3(t.tangents[vi].x, 0.0, t.tangents[vi].z).normalized()
	var vp := t.samples[vi] + o * (outer + 7.0)
	vp.y = t.samples[vi].y - 0.3
	t._box_st(stones, vp, Vector3(5.0, 0.3, 14.0), Basis(o, Vector3.UP, along), Color(0.72, 0.6, 0.48))
	TrackExtras._box(t, stones, vp + o * 5.0 + Vector3.UP * 0.6, Vector3(0.4, 0.6, 14.0), Basis(o, Vector3.UP, along), Color(0.66, 0.42, 0.3))
	for q: float in [-6.0, 0.0, 6.0]:
		var sp := vp + along * q + o * 3.5
		TrackExtras._beam_box(t, stones, sp, sp + Vector3.UP * 1.2, Vector2(0.08, 0.08), Color(0.3, 0.3, 0.3))
		t._box_st(stones, sp + Vector3.UP * 1.35, Vector3(0.2, 0.15, 0.45), Basis(o, Vector3.UP, along), Color(0.25, 0.35, 0.3))
	TrackExtras._commit(t, "RimStones", stones, Track.surface_material(GRANITE, 6.0, true))
	_chevrons(t, 0.012)


# --- Mont Givre (winter mountain road) -------------------------------------------------------------

static func _snow_mountain(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	TributeScenery2._recolour_trees(t, ["Trees_pine", "TreeCards_pine", "Pines"], [Color(0.62, 0.72, 0.72), Color(0.78, 0.84, 0.86), Color(0.5, 0.62, 0.6)], 0.15)
	TributeScenery._thin_sprites(t, ["Trees_broad", "Trees_bush", "Trees_poplar", "TreeCards_broad", "TreeCards_bush", "TreeCards_poplar", "Broadleaves"], 0.0)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	# The ski village: chalets close along the start and a big hotel.
	for i in range(int(n * 0.02), int(n * 0.14), 4):
		for side: float in [-1.0, 1.0]:
			if t._rng.randf() < 0.4:
				continue
			var half := Vector3(t._rng.randf_range(4.5, 6.0), t._rng.randf_range(3.0, 3.8), t._rng.randf_range(4.5, 5.5))
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 8.0 + half.z + t._rng.randf_range(0.0, 12.0))
			var r := maxf(half.x, half.z) + 1.5
			if t._too_close(p, outer + 3.0 + r * 0.8) or t._in_stand(i, side) or t._near_stand(p) or not TributeScenery._free(p, r, placed):
				continue
			p.y = t.ground_height(p.x, p.z) - 0.4
			TributeScenery._chalet(t, walls, roofs, p, half, Basis.looking_at(-t._flat_out(i, side), Vector3.UP))
			placed.append(Vector3(p.x, r, p.z))
	for p in _spots(t, 1, 30.0, 90.0, 26.0, placed):
		var basis := TributeScenery2._facing_road(t, p)
		var half := Vector3(20.0, 7.0, 8.0)
		p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.3
		t._house(walls, roofs, p, half, basis, Color(0.9, 0.86, 0.78), true, Color(1, 1, 1))
		for fl in 3:
			for q in 8:
				var wc := p + basis.x * (-half.x + 2.5 + q * 5.0) - basis.z * (half.z + 0.03) + Vector3.UP * (2.2 + fl * 3.8)
				t._box_st(walls, wc, Vector3(0.8, 0.9, 0.05), basis, Color(0.2, 0.18, 0.16))
				if fl > 0:
					t._box_st(walls, wc - basis.z * 0.5 + Vector3.DOWN * 1.1, Vector3(1.6, 0.1, 0.5), basis, WOOD)
	TributeScenery._scatter_chalets(t, walls, roofs, 18, 14.0, 160.0, 0.15, placed)
	TrackExtras._commit(t, "Chalets", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "SnowRoofs", roofs, Track.surface_material(SNOW_TEX, 4.0, false))
	# The chairlift up the slope from the village.
	var lift := TrackExtras._st()
	var si := int(n * 0.08)
	for side: float in [1.0, -1.0]:
		var o := t._flat_out(si, side)
		var base := t.samples[si] + o * (outer + 30.0)
		if not TributeScenery2._clear(t, base, 8.0, placed):
			continue
		var pylons: Array[Vector3] = []
		for k in 12:
			var p := base + o * (k * 55.0)
			if k > 0 and (t._too_close(p, outer + 8.0) or t._near_stand(p)):
				break
			p.y = t.ground_height(p.x, p.z)
			pylons.append(p)
		if pylons.size() < 4:
			continue
		var basis := Basis.looking_at(o, Vector3.UP)
		for k in pylons.size():
			var p := pylons[k]
			var h := 11.0 if k > 0 and k < pylons.size() - 1 else 6.0
			if k == 0 or k == pylons.size() - 1:
				t._box_st(lift, p + Vector3.UP * 2.5, Vector3(5.0, 3.5, 6.0), basis, Color(0.55, 0.5, 0.45))
				t._lit_quad(lift, p + Vector3.UP * 6.0 - basis.x * 5.6 - basis.z * 6.6, p + Vector3.UP * 6.0 + basis.x * 5.6 - basis.z * 6.6, p + Vector3.UP * 7.5 + basis.x * 5.6 + basis.z * 6.6, p + Vector3.UP * 7.5 - basis.x * 5.6 + basis.z * 6.6, Color(0.9, 0.92, 0.96), Vector3.UP)
			else:
				TrackExtras._beam_box(t, lift, p + Vector3.DOWN * 0.5, p + Vector3.UP * h, Vector2(0.35, 0.35), Color(0.55, 0.56, 0.6))
				TrackExtras._beam_box(t, lift, p + Vector3.UP * h - basis.x * 2.6, p + Vector3.UP * h + basis.x * 2.6, Vector2(0.18, 0.18), Color(0.55, 0.56, 0.6))
			pylons[k] = p + Vector3.UP * h
		for k in pylons.size() - 1:
			for e: float in [-1.0, 1.0]:
				var a := pylons[k] + basis.x * (2.4 * e)
				var c := pylons[k + 1] + basis.x * (2.4 * e)
				TrackExtras._beam_box(t, lift, a, c, Vector2(0.04, 0.04), Color(0.2, 0.2, 0.22))
				for q in 3:
					var cp := a.lerp(c, (q + 0.5 + (0.5 if e > 0.0 else 0.0)) / 3.5)
					TrackExtras._beam_box(t, lift, cp, cp + Vector3.DOWN * 2.2, Vector2(0.03, 0.03), Color(0.25, 0.25, 0.27))
					t._box_st(lift, cp + Vector3.DOWN * 2.5, Vector3(0.9, 0.12, 0.4), basis, Color(0.2, 0.3, 0.55))
					t._box_st(lift, cp + Vector3.DOWN * 2.0 + basis.z * 0.38, Vector3(0.9, 0.45, 0.06), basis, Color(0.2, 0.3, 0.55))
		break
	TrackExtras._commit(t, "Chairlift", lift, Track.surface_material(CONCRETE, 4.0, true))
	# Plough banks of snow along the verges.
	var banks := TrackExtras._st()
	for i in range(0, n, 4):
		if t.in_tunnel(i, 4) or t._rng.randf() < 0.35:
			continue
		for side: float in [-1.0, 1.0]:
			var p := t.samples[i] + t._flat_out(i, side) * (outer + t._rng.randf_range(1.2, 2.6))
			if t._in_stand(i, side) or t._too_close(p, outer + 0.8):
				continue
			var g := t.ground_height(p.x, p.z)
			t._prism(banks, p, t._jagged(6, 0.3), t._rng.randf_range(1.4, 2.6), g - 0.5, g + t._rng.randf_range(0.5, 1.3), 0.45, Color(0.95, 0.96, 1.0))
	TrackExtras._commit(t, "SnowBanks", banks, Track.surface_material(SNOW_TEX, 6.0, true))
	# The white massif and its neighbours.
	var rock := TrackExtras._st()
	var snow := TrackExtras._st()
	var b := t._bounds(0.0)
	var c := Vector3(b.get_center().x + b.size.x * 0.1, -10.0, b.position.y - 1100.0)
	TributeScenery._pyramid_peak(t, rock, snow, c, 950.0, 1350.0, 7, 0.14)
	for k in 6:
		var a := TAU * k / 6.0 + 0.4
		var p := Vector3(b.get_center().x + cos(a) * (b.size.x * 0.5 + t._rng.randf_range(650.0, 950.0)), -10.0, b.get_center().y + sin(a) * (b.size.y * 0.5 + t._rng.randf_range(650.0, 950.0)))
		if p.distance_to(c) < 1100.0:
			continue
		TributeScenery._pyramid_peak(t, rock, snow, p, t._rng.randf_range(380.0, 520.0), t._rng.randf_range(650.0, 950.0), t._rng.randi_range(4, 6), 0.24)
	TributeScenery._commit_peaks(t, rock, snow)


# --- Colle dei Cipressi (Tuscan gravel roads) -------------------------------------------------------

static func _tuscan_gravel(t: Track) -> void:
	TributeScenery._orchard_hills(t)
	var placed: Array[Vector3] = []
	_vineyards(t, 12, 14.0, 200.0, placed)
	# Wheat fields, golden, with round bales.
	var wheat := TrackExtras._st()
	var bales := TrackExtras._st()
	for p in _spots(t, 10, 15.0, 220.0, 40.0, placed):
		var ang := t._rng.randf() * TAU
		var ax := Vector3(cos(ang), 0.0, sin(ang))
		var az := Vector3(-ax.z, 0.0, ax.x)
		var sx := t._rng.randf_range(30.0, 50.0)
		var sz := t._rng.randf_range(22.0, 38.0)
		var col := TributeScenery2._vary(t, Color(0.88, 0.74, 0.4), 0.06)
		var outer := TrackExtras._outer(t)
		for gx in 6:
			for gz in 6:
				var q: Array[Vector3] = []
				var ok := true
				for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var v := p + ax * (-sx + (gx + e.x) * sx / 3.0) + az * (-sz + (gz + e.y) * sz / 3.0)
					if t._too_close(v, outer + 4.0):
						ok = false
					v.y = t.ground_height(v.x, v.z) + 0.06
					q.append(v)
				if ok:
					t._lit_quad(wheat, q[0], q[1], q[2], q[3], col, Vector3.UP)
		for k in t._rng.randi_range(3, 7):
			var bp := p + ax * t._rng.randf_range(-sx * 0.8, sx * 0.8) + az * t._rng.randf_range(-sz * 0.8, sz * 0.8)
			if t._too_close(bp, outer + 4.0):
				continue
			bp.y = t.ground_height(bp.x, bp.z) + 0.75
			TrackExtras._beam_box(t, bales, bp - ax * 0.6, bp + ax * 0.6, Vector2(0.75, 0.75), Color(0.82, 0.66, 0.36))
	TrackExtras._commit(t, "WheatFields", wheat, Track.surface_material(GRASS, 4.0, true))
	TrackExtras._commit(t, "RoundBales", bales, Track.surface_material(CONCRETE, 2.0, true))
	_chevrons(t, 0.01)


# --- Aozora Expressway (daytime elevated expressway) ------------------------------------------------

static func _day_expressway(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	var spans := TributeScenery._straights(t, 40, 0.003)
	# Covered sections (noise enclosures) over two straights.
	var covered: Array[Vector2i] = []
	for s: Vector2i in spans.slice(0, 2):
		var len := mini(int(s.y * 0.5), 70)
		var i0 := (s.x + s.y / 4) % n
		TributeScenery._cut_tunnel(t, st, fit, i0, len)
		covered.append(Vector2i(i0 - 6, len + 12))
	_sound_walls(t, st, 0.7, Color(0.72, 0.76, 0.78), covered)
	# Direction-sign gantries.
	var made := 0
	for s: Vector2i in spans:
		if made >= 5:
			break
		var i := (s.x + s.y - 12) % n
		var bad := false
		for r: Vector2i in covered:
			if (i - r.x + n) % n < r.y + 10:
				bad = true
		if bad:
			continue
		_sign_gantry(t, st, fit, i, false)
		made += 1
	TrackExtras._commit(t, "Expressway", st, Track.surface_material(CONCRETE, 4.0, true))
	_day_streets(t)
	# The skyline: towers round the city, a red and white lattice tower.
	var towers := TrackExtras._st()
	var placed: Array[Vector3] = []
	var tower_at: Array[Vector3] = []
	var ta := _anchor(t, 0)
	if not ta.is_empty():
		var tp := t.samples[ta[0]] + t._flat_out(ta[0], ta[1]) * 400.0
		tp.y = t.ground_height(tp.x, tp.z)
		tower_at.append(tp)
		placed.append(Vector3(tp.x, 40.0, tp.z))
	for k in 1200:
		if placed.size() >= 60:
			break
		var p := TributeScenery._roadside(t, 140.0, 650.0)
		if t._too_close(p, outer + 90.0) or not TributeScenery._free(p, 26.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		var h := t._rng.randf_range(50.0, 200.0)
		var half := Vector3(t._rng.randf_range(10.0, 22.0), h * 0.5, t._rng.randf_range(10.0, 22.0))
		t._city_building(towers, p, half, Basis(Vector3.UP, t._rng.randi_range(0, 3) * PI * 0.5), t._rng.randi_range(0, 5))
		placed.append(Vector3(p.x, 26.0, p.z))
	TrackExtras._commit(t, "Skyline", towers, Track.surface_material("res://assets/env/facade.png", 14.0, true)).extra_cull_margin = 1200.0
	var lt := TrackExtras._st()
	for p in (tower_at if not tower_at.is_empty() else _spots(t, 1, 220.0, 420.0, 40.0, placed)):
		_lattice_tower(t, lt, fit, p, 190.0)
	TrackExtras._commit(t, "LatticeTower", lt, Track.surface_material(CONCRETE, 4.0, true)).extra_cull_margin = 1200.0


## Streets on the ground under an elevated road by day: a grid of asphalt with lane lines and
## pavements, parked and moving cars, and blocks of low buildings between them.
static func _day_streets(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var b := t._bounds(240.0)
	var grid := 60.0
	var half_w := 6.0
	var step := 24.0
	var streets := TrackExtras._st()
	var bld := TrackExtras._st()
	var near := 240.0
	var x0 := floorf(b.position.x / grid) * grid
	var z0 := floorf(b.position.y / grid) * grid
	var nx := int(b.size.x / grid) + 2
	var nz := int(b.size.y / grid) + 2
	for axis in 2:
		for line in (nz if axis == 0 else nx):
			var fixed := (z0 if axis == 0 else x0) + line * grid
			var run_len := (nx if axis == 0 else nz) * grid
			var start := x0 if axis == 0 else z0
			var dir := Vector3.RIGHT if axis == 0 else Vector3.BACK
			var side := Vector3.BACK if axis == 0 else Vector3.RIGHT
			var u := 0.0
			while u < run_len:
				var a := Vector3(start + u, 0.0, fixed) if axis == 0 else Vector3(fixed, 0.0, start + u)
				var mid := a + dir * step * 0.5
				u += step
				if not t._too_close(mid, near) or TributeScenery._under_low_road(t, mid, outer + 2.0):
					continue
				var bb := a + dir * step
				var pa := Vector3(a.x, t.ground_height(a.x, a.z) + 0.07, a.z)
				var pb := Vector3(bb.x, t.ground_height(bb.x, bb.z) + 0.07, bb.z)
				t._lit_quad(streets, pa - side * half_w, pb - side * half_w, pb + side * half_w, pa + side * half_w, Color(0.3, 0.3, 0.32), Vector3.UP)
				t._lit_quad(streets, pa - side * 0.12 + dir * 2.0 + Vector3.UP * 0.02, pa - side * 0.12 + dir * 12.0 + Vector3.UP * 0.02, pa + side * 0.12 + dir * 12.0 + Vector3.UP * 0.02, pa + side * 0.12 + dir * 2.0 + Vector3.UP * 0.02, Color(0.95, 0.95, 0.92), Vector3.UP)
				for e: float in [-1.0, 1.0]:
					t._lit_quad(streets, pa + side * (half_w * e), pb + side * (half_w * e), pb + side * ((half_w + 2.5) * e) + Vector3.UP * 0.15, pa + side * ((half_w + 2.5) * e) + Vector3.UP * 0.15, Color(0.66, 0.66, 0.64), Vector3.UP)
					if t._rng.randf() < 0.4:
						var cp := pa.lerp(pb, t._rng.randf_range(0.2, 0.8)) + side * (2.8 * e)
						TributeScenery2._car_box(t, streets, cp - Vector3.UP * 0.07, TrackExtras._basis_along(dir), t._rng.randf() < 0.15)
	for gz in nz:
		for gx in nx:
			var c := Vector3(x0 + (gx + 0.5) * grid, 0.0, z0 + (gz + 0.5) * grid)
			if not t._too_close(c, near):
				continue
			for q in 4:
				var p := c + Vector3(t._rng.randf_range(-1.0, 1.0), 0.0, t._rng.randf_range(-1.0, 1.0)) * (grid * 0.5 - half_w - 12.0)
				var half := Vector3(t._rng.randf_range(7.0, 12.0), t._rng.randf_range(4.0, 10.0), t._rng.randf_range(7.0, 12.0))
				var r := maxf(half.x, half.z) * 1.42
				if TributeScenery._flat_near(t, p, outer + 6.0 + r):
					continue
				var ni := t.nearest_index(p)
				var d := Vector2(p.x - t.samples[ni].x, p.z - t.samples[ni].z).length()
				if d < 60.0 and t.samples[ni].y > 4.0:
					half.y = minf(half.y, maxf((t.samples[ni].y - 3.0) * 0.5, 2.0))
				p.y = t.ground_height(p.x, p.z)
				t._city_building(bld, p, half, Basis(Vector3.UP, t._rng.randi_range(0, 3) * PI * 0.5), 0 if t._rng.randf() < 0.7 else 4)
				break
	TrackExtras._commit(t, "DayStreets", streets, Track.surface_material(CONCRETE, 6.0, true))
	TrackExtras._commit(t, "LowBlocks", bld, Track.surface_material("res://assets/env/facade.png", 16.0, true))


## A red and white lattice broadcast tower with two observation decks.
static func _lattice_tower(t: Track, st: SurfaceTool, fit: SurfaceTool, p: Vector3, h: float) -> void:
	var red := Color(0.86, 0.28, 0.12)
	var white := Color(0.94, 0.94, 0.92)
	var levels := 12
	for k in levels:
		var y0 := h * k / levels
		var y1 := h * (k + 1) / levels
		var w0 := lerpf(22.0, 2.0, pow(float(k) / levels, 0.7))
		var w1 := lerpf(22.0, 2.0, pow(float(k + 1) / levels, 0.7))
		var col := red if k % 2 == 0 else white
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				TrackExtras._beam_box(t, st, p + Vector3(sx * w0, y0, sz * w0), p + Vector3(sx * w1, y1, sz * w1), Vector2(0.5, 0.5), col)
		for e: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var a := p + Vector3(e.x * w0 - e.y * w0, y0, e.y * w0 + e.x * w0)
			var bb := p + Vector3(e.x * w1 + e.y * w1, y1, e.y * w1 - e.x * w1)
			TrackExtras._beam_box(t, st, a, bb, Vector2(0.2, 0.2), col)
			TrackExtras._beam_box(t, st, p + Vector3(e.x * w1 - e.y * w1, y1, e.y * w1 + e.x * w1), p + Vector3(e.x * w1 + e.y * w1, y1, e.y * w1 - e.x * w1), Vector2(0.25, 0.25), col)
	for dk: float in [0.32, 0.6]:
		var w := lerpf(22.0, 2.0, pow(dk, 0.7)) + 2.5
		t._box_st(st, p + Vector3.UP * (h * dk), Vector3(w, 2.5, w), Basis.IDENTITY, white)
		t._box_st(fit, p + Vector3.UP * (h * dk + 0.4), Vector3(w + 0.05, 1.2, w + 0.05), Basis.IDENTITY, Color(0.6, 0.8, 0.95))
	TrackExtras._beam_box(t, st, p + Vector3.UP * h, p + Vector3.UP * (h + 30.0), Vector2(0.5, 0.5), white)
	t._flare(p + Vector3.UP * (h + 30.5), Color(1.0, 0.2, 0.1), 5.0)


# --- Sodium Loop (night ring road) ------------------------------------------------------------------

static func _night_highway(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	TributeScenery._thin_sprites(t, ["Trees_", "Pines", "Broadleaves"], 0.18)
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	_sound_walls(t, st, 0.8, Color(0.5, 0.52, 0.54), [])
	var spans := TributeScenery._straights(t, 35, 0.003)
	var used: Array[int] = []
	for s: Vector2i in spans.slice(0, 2):
		var i := (s.x + s.y / 2) % n
		if t.samples[i].y < 12.0:
			TributeScenery._flyover(t, st, fit, i, true)
			used.append(i)
	var made := 0
	for s: Vector2i in spans:
		if made >= 4:
			break
		var i := (s.x + s.y - 10) % n
		var near := false
		for u in used:
			if absi(u - i) < 30:
				near = true
		if near:
			continue
		_sign_gantry(t, st, fit, i, true)
		made += 1
	TrackExtras._commit(t, "RingRoad", st, Track.surface_material(CONCRETE, 4.0, true))
	TributeScenery.night_streets(t)
	var towers := TrackExtras._st()
	var placed: Array[Vector3] = []
	for k in 900:
		if placed.size() >= 30:
			break
		var p := TributeScenery._roadside(t, 150.0, 450.0)
		if t._too_close(p, outer + 80.0) or not TributeScenery._free(p, 24.0, placed):
			continue
		p.y = t.ground_height(p.x, p.z)
		TributeScenery2._tower(t, towers, fit, p, t._rng.randf_range(50.0, 170.0))
		placed.append(Vector3(p.x, 24.0, p.z))
	var mat := Track.surface_material_std("res://assets/env/facade.png", 14.0, true).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	TrackExtras._commit(t, "Skyscrapers", towers, mat).extra_cull_margin = 1200.0


# --- Kamena Bay (old Adriatic harbour town) ---------------------------------------------------------

static func _old_harbour(t: Track) -> void:
	var d := t.definition
	var shore := d.sea_shore_x
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	_sea_cliffs(t, Color(0.86, 0.82, 0.72), 18.0)
	# The old town on the lowest stretch nearest the sea.
	var best := 0
	var best_v := -INF
	for i in n:
		var v := t.samples[i].x - t.samples[i].y * 6.0
		if v > best_v:
			best_v = v
			best = i
	var tc := t.samples[best]
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	var houses := 0
	for k in 700:
		if houses >= 55:
			break
		var p := tc + Vector3(t._rng.randf_range(-150.0, 60.0), 0.0, t._rng.randf_range(-130.0, 130.0))
		var half := Vector3(t._rng.randf_range(3.5, 6.0), t._rng.randf_range(3.0, 5.5), t._rng.randf_range(3.5, 5.5))
		var r := maxf(half.x, half.z) * 1.3
		if p.x > shore - 16.0 or not TributeScenery2._clear(t, p, r, placed):
			continue
		var basis := TributeScenery2._facing_road(t, p).rotated(Vector3.UP, t._rng.randf_range(-0.1, 0.1))
		p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.3
		var tint: Color = LIMESTONE[t._rng.randi() % LIMESTONE.size()]
		t._house(walls, roofs, p, half, basis, TributeScenery2._vary(t, tint, 0.04), true)
		for wx: float in [-0.45, 0.45]:
			t._box_st(walls, p + basis.x * (wx * half.x) - basis.z * (half.z + 0.03) + Vector3.UP * (half.y * 2.0 - 1.8), Vector3(0.4, 0.65, 0.05), basis, Color(0.22, 0.4, 0.3))
		placed.append(Vector3(p.x, r, p.z))
		houses += 1
	for p in _spots(t, 1, 20.0, 70.0, 8.0, placed):
		_campanile(t, walls, roofs, p, 34.0, Color(0.9, 0.86, 0.76))
	# The fortress on the highest point near the sea.
	var hi := -1
	for i in n:
		if t.samples[i].x > shore - 260.0 and (hi < 0 or t.samples[i].y > t.samples[hi].y):
			hi = i
	if hi >= 0:
		for side: float in [1.0, -1.0]:
			var fc := t.samples[hi] + t._flat_out(hi, side) * (outer + 40.0)
			if t._in_sea(fc, 30.0) or not TributeScenery2._clear(t, fc, 30.0, placed):
				continue
			fc.y = t.ground_height(fc.x, fc.z)
			var stone := Color(0.8, 0.75, 0.64)
			var w := 26.0
			var corners: Array[Vector3] = [Vector3(-w, 0, -w), Vector3(w, 0, -w), Vector3(w, 0, w), Vector3(-w, 0, w)]
			for k in 4:
				var a := fc + corners[k]
				var bb := fc + corners[(k + 1) % 4]
				var ga := t.ground_height(a.x, a.z)
				var gb := t.ground_height(bb.x, bb.z)
				t._lit_quad(walls, Vector3(a.x, ga - 4.0, a.z), Vector3(bb.x, gb - 4.0, bb.z), Vector3(bb.x, fc.y + 9.0, bb.z), Vector3(a.x, fc.y + 9.0, a.z), stone, (a + bb) * 0.5 - fc)
				for q in 9:
					var mp := a.lerp(bb, (q + 0.5) / 9.0)
					t._box_st(walls, Vector3(mp.x, fc.y + 9.6, mp.z), Vector3(1.0, 0.6, 1.0), Basis.IDENTITY, stone)
				var ca := Vector3(a.x, ga, a.z)
				t._prism(walls, ca, _round(10), 5.0, ga - 4.0, fc.y + 12.0, 0.9, stone.darkened(0.05))
			t._box_st(walls, fc + Vector3.UP * 9.0, Vector3(7.0, 10.0, 7.0), Basis.IDENTITY, stone.lightened(0.03))
			for q in 4:
				var cp := fc + Vector3([-6.0, 6.0, -6.0, 6.0][q], 19.6, [-6.0, -6.0, 6.0, 6.0][q])
				t._box_st(walls, cp, Vector3(1.0, 0.7, 1.0), Basis.IDENTITY, stone)
			placed.append(Vector3(fc.x, 40.0, fc.z))
			break
	TrackExtras._commit(t, "OldTown", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "OldTownRoofs", roofs, Track.surface_material(ROOF, 2.0, true))
	# The harbour: a stone mole with a light at its end, fishing boats inside.
	var mole := TrackExtras._st()
	var hz := tc.z
	var mx := shore + 140.0
	TrackExtras._box(t, mole, Vector3(shore + 70.0, 0.4, hz - 60.0), Vector3(70.0, 1.6, 5.0), Basis.IDENTITY, Color(0.72, 0.7, 0.64))
	TrackExtras._box(t, mole, Vector3(mx, 0.4, hz - 10.0), Vector3(5.0, 1.6, 50.0), Basis.IDENTITY, Color(0.72, 0.7, 0.64))
	var lh := Vector3(mx, 2.0, hz + 36.0)
	t._prism(mole, lh, _round(10), 2.2, 2.0, 13.0, 0.85, Color(0.95, 0.95, 0.92))
	t._prism(mole, lh, _round(10), 1.6, 13.0, 15.0, 1.0, Color(0.2, 0.55, 0.3))
	t._flare(lh + Vector3.UP * 14.0, Color(0.3, 1.0, 0.4), 3.0)
	TrackExtras._box(t, mole, Vector3(shore + 6.0, 0.4, hz - 10.0), Vector3(6.0, 1.0, 60.0), Basis.IDENTITY, Color(0.66, 0.64, 0.58))
	for k in 10:
		var bp := Vector3(shore + t._rng.randf_range(25.0, 125.0), 0.0, hz + t._rng.randf_range(-45.0, 25.0))
		var basis := Basis(Vector3.UP, t._rng.randf_range(-0.3, 0.3) + PI * 0.5)
		var l := t._rng.randf_range(6.0, 10.0)
		TrackExtras._box(t, mole, bp + Vector3.UP * 0.5, Vector3(l * 0.2, 0.55, l * 0.5), basis, [Color(0.15, 0.35, 0.6), Color(0.8, 0.2, 0.12), Color(0.95, 0.95, 0.92), Color(0.2, 0.5, 0.35)][k % 4])
		TrackExtras._box(t, mole, bp + Vector3.UP * 1.4 - basis.z * (l * 0.15), Vector3(l * 0.12, 0.5, l * 0.15), basis, Color(0.95, 0.95, 0.9))
		TrackExtras._beam_box(t, mole, bp + Vector3.UP * 1.0, bp + Vector3.UP * 5.0, Vector2(0.06, 0.06), Color(0.7, 0.65, 0.55))
	TrackExtras._commit(t, "Harbour", mole, Track.surface_material(CONCRETE, 4.0, true))
	_boats(t, 10, shore + 200.0, shore + 700.0, 300.0)
	_scatter_sprites(t, "UmbrellaPines", TREE_BROAD, 220, 10.0, 200.0, Vector2(6.0, 9.0), [Color(0.3, 0.42, 0.22), Color(0.26, 0.38, 0.2)], Vector2(1.6, 1.0))


# --- Momiji Hills (temple hills in autumn) ----------------------------------------------------------

static func _temple_hills(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	TributeScenery2._recolour_trees(t, ["Trees_broad", "Trees_bush", "Trees_poplar", "TreeCards_broad", "TreeCards_bush", "TreeCards_poplar", "Broadleaves"], MAPLE, 0.2)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	var verm := Color(0.8, 0.22, 0.12)
	# The five-storey pagoda.
	for p in _spots(t, 1, 35.0, 120.0, 16.0, placed):
		p.y = TributeScenery2._ground_min(t, p, Vector3(8, 0, 8), Basis.IDENTITY)
		var pw := TrackExtras._st()
		var pr := TrackExtras._st()
		_pagoda(t, pw, pr, p, 5, 6.0)
		TrackExtras._commit(t, "Pagoda", pw, Track.surface_material(CONCRETE, 4.0, true))
		TrackExtras._commit(t, "PagodaRoofs", pr, Track.surface_material(CONCRETE, 3.0, true))
	# Temple halls on stone platforms, a smaller pagoda among them.
	for p in _spots(t, 3, 25.0, 140.0, 22.0, placed):
		var basis := TributeScenery2._facing_road(t, p)
		var half := Vector3(t._rng.randf_range(12.0, 16.0), 0.0, t._rng.randf_range(8.0, 10.0))
		p.y = TributeScenery2._ground_min(t, p, half, basis)
		var g := t.ground_height(p.x, p.z)
		t._box_st(walls, p + Vector3.UP * ((g - p.y) * 0.5 + 0.2), Vector3(half.x + 2.0, (g - p.y) * 0.5 + 1.2, half.z + 2.0), basis, Color(0.6, 0.58, 0.54))
		var fy := g + 1.4
		var wh := 6.0
		t._box_st(walls, Vector3(p.x, fy + wh * 0.5, p.z), Vector3(half.x, wh * 0.5, half.z), basis, Color(0.9, 0.88, 0.8))
		for q in int(half.x / 2.0) + 1:
			var x := -half.x + q * (half.x * 2.0 / int(half.x / 2.0))
			for f: float in [-1.0, 1.0]:
				t._box_st(walls, Vector3(p.x, fy + wh * 0.5, p.z) + basis.x * x + basis.z * ((half.z + 0.05) * f), Vector3(0.3, wh * 0.5, 0.08), basis, verm)
		_hip_roof(t, roofs, Vector3(p.x, fy + wh, p.z), Vector3(half.x + 3.5, 0.0, half.z + 3.5), basis, half.x * 0.5, 7.5, Color(0.26, 0.28, 0.3))
	# The great gate over the road on a straight.
	var spans := TributeScenery._straights(t, 30, 0.003)
	if not spans.is_empty():
		_torii(t, walls, (spans[0].x + spans[0].y / 3) % n)
	# Stone lanterns along the verges near the start.
	for i in range(int(n * 0.04), int(n * 0.2), 9):
		for side: float in [-1.0, 1.0]:
			var p := t.samples[i] + t._flat_out(i, side) * (outer + 3.0)
			if t._in_stand(i, side) or t._too_close(p, outer + 2.0) or t._near_stand(p):
				continue
			p.y = t.ground_height(p.x, p.z)
			_stone_lantern(t, walls, p)
	TrackExtras._commit(t, "Temples", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "TempleRoofs", roofs, Track.surface_material(CONCRETE, 3.0, true))
	_scatter_sprites(t, "Bamboo", TREE_PINE, 260, 6.0, 90.0, Vector2(6.0, 10.0), [Color(0.5, 0.7, 0.3), Color(0.45, 0.65, 0.28)], Vector2(0.5, 2.0))
	TributeScenery._far_hills(t, 600.0, 18, 90.0, 200.0, Color(0.58, 0.34, 0.2))


## A hip roof: eaves rectangle (half) rising to a ridge `ridge_half` long, `h` high, with the eave
## corners tipped up a little.
static func _hip_roof(t: Track, st: SurfaceTool, base: Vector3, half: Vector3, basis: Basis, ridge_half: float, h: float, col: Color) -> void:
	var tip := Vector3.UP * 0.8
	var e := [base - basis.x * half.x - basis.z * half.z + tip, base + basis.x * half.x - basis.z * half.z + tip, base + basis.x * half.x + basis.z * half.z + tip, base - basis.x * half.x + basis.z * half.z + tip]
	var r0 := base - basis.x * ridge_half + Vector3.UP * h
	var r1 := base + basis.x * ridge_half + Vector3.UP * h
	var e0: Vector3 = e[0]
	var e1: Vector3 = e[1]
	var e2: Vector3 = e[2]
	var e3: Vector3 = e[3]
	t._lit_quad(st, e0 - tip * 0.8, e1 - tip * 0.8, r1, r0, col, -basis.z + Vector3.UP)
	t._lit_quad(st, e2 - tip * 0.8, e3 - tip * 0.8, r0, r1, col, basis.z + Vector3.UP)
	t._tri_st(st, e1 - tip * 0.8, e2 - tip * 0.8, r1, col.darkened(0.08), basis.x + Vector3.UP)
	t._tri_st(st, e3 - tip * 0.8, e0 - tip * 0.8, r0, col.darkened(0.08), -basis.x + Vector3.UP)
	for k in 4:
		var c: Vector3 = e[k]
		t._tri_st(st, c, c - tip * 0.8 + (base - c).normalized() * 2.0 + (Vector3(c - base).normalized().cross(Vector3.UP)) * 1.2, c - tip * 0.8 + (base - c).normalized() * 2.0 - (Vector3(c - base).normalized().cross(Vector3.UP)) * 1.2, col, Vector3.UP)
	TrackExtras._beam_box(t, st, r0 - basis.x * 0.6, r1 + basis.x * 0.6, Vector2(0.4, 0.5), col.darkened(0.25))


static func _pagoda(t: Track, walls: SurfaceTool, roofs: SurfaceTool, p: Vector3, levels: int, w: float) -> void:
	var verm := Color(0.8, 0.22, 0.12)
	var y := p.y
	t._box_st(walls, Vector3(p.x, y + 0.4, p.z), Vector3(w + 2.0, 1.4, w + 2.0), Basis.IDENTITY, Color(0.62, 0.6, 0.56))
	y += 1.8
	for k in levels:
		var ww := w * (1.0 - k * 0.11)
		var hh := 4.2 if k == 0 else 3.4
		t._box_st(walls, Vector3(p.x, y + hh * 0.5, p.z), Vector3(ww, hh * 0.5, ww), Basis.IDENTITY, Color(0.92, 0.9, 0.84))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				t._box_st(walls, Vector3(p.x + sx * ww, y + hh * 0.5, p.z + sz * ww), Vector3(0.35, hh * 0.5, 0.35), Basis.IDENTITY, verm)
		y += hh
		_hip_roof(t, roofs, Vector3(p.x, y, p.z), Vector3(ww + 2.6, 0.0, ww + 2.6), Basis.IDENTITY, 0.0, 1.6, Color(0.24, 0.26, 0.28))
		y += 1.2
	TrackExtras._beam_box(t, walls, Vector3(p.x, y, p.z), Vector3(p.x, y + 9.0, p.z), Vector2(0.25, 0.25), Color(0.72, 0.6, 0.3))
	for q in 6:
		t._prism(walls, Vector3(p.x, 0, p.z), _round(8), 0.7, y + 1.5 + q * 1.1, y + 1.8 + q * 1.1, 1.0, Color(0.72, 0.6, 0.3))


## The great vermilion gate over the road at sample i: two pillars beyond the barriers, the upper
## lintel with a black cap and upturned ends, the tie beam below.
static func _torii(t: Track, st: SurfaceTool, i: int) -> void:
	var outer := TrackExtras._outer(t)
	var s := t.samples[i]
	var across := t._flat_out(i, 1.0)
	var verm := Color(0.85, 0.24, 0.1)
	var w := outer + 1.6
	var h := 11.0
	for e: float in [-1.0, 1.0]:
		var f: Vector3 = s + across * (w * e)
		var g := minf(t.ground_height(f.x, f.z), s.y) - 0.5
		t._prism(st, f, _round(10), 0.75, g, s.y + h, 0.92, verm)
		t._prism(st, f, _round(10), 0.95, g, g + 1.6, 1.0, Color(0.15, 0.14, 0.13))
	var span := w + 3.0
	TrackExtras._beam_box(t, st, s - across * (w + 1.2) + Vector3.UP * (h - 2.4), s + across * (w + 1.2) + Vector3.UP * (h - 2.4), Vector2(0.45, 0.4), verm)
	TrackExtras._beam_box(t, st, s - across * span + Vector3.UP * (h + 0.8), s + Vector3.UP * (h + 0.2), Vector2(0.6, 0.55), verm)
	TrackExtras._beam_box(t, st, s + Vector3.UP * (h + 0.2), s + across * span + Vector3.UP * (h + 0.8), Vector2(0.6, 0.55), verm)
	TrackExtras._beam_box(t, st, s - across * (span + 0.4) + Vector3.UP * (h + 1.6), s + Vector3.UP * (h + 1.0), Vector2(0.75, 0.3), Color(0.12, 0.11, 0.1))
	TrackExtras._beam_box(t, st, s + Vector3.UP * (h + 1.0), s + across * (span + 0.4) + Vector3.UP * (h + 1.6), Vector2(0.75, 0.3), Color(0.12, 0.11, 0.1))
	TrackExtras._beam_box(t, st, s + Vector3.UP * (h - 2.4), s + Vector3.UP * (h + 0.3), Vector2(0.3, 0.3), verm)


static func _stone_lantern(t: Track, st: SurfaceTool, p: Vector3) -> void:
	var stone := Color(0.6, 0.6, 0.56)
	t._prism(st, p, _round(6), 0.6, p.y - 0.3, p.y + 0.3, 1.0, stone)
	t._prism(st, p, _round(6), 0.22, p.y + 0.3, p.y + 1.3, 1.0, stone)
	t._box_st(st, p + Vector3.UP * 1.6, Vector3(0.45, 0.3, 0.45), Basis.IDENTITY, Color(0.85, 0.75, 0.45))
	TrackExtras._cone(t, st, p + Vector3.UP * 1.9, 0.75, p + Vector3.UP * 2.5, 6, stone)


# --- Azure Point Speedway (seaside banked oval) -----------------------------------------------------

static func _bay_oval(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var d := t.definition
	var shore := d.sea_shore_x
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	TributeScenery._big_grandstand(t, st)
	TributeScenery._main_stand_roof(t, st)
	# The infield road course: a twisting loop painted inside the oval, with kerbs.
	var b := t._bounds(0.0)
	var mid := Vector3(b.get_center().x, 0.0, b.get_center().y)
	var pad := TrackExtras._st()
	var scale := 1.0
	for tries in 5:
		var pts: Array[Vector3] = []
		for k in 72:
			var a := TAU * k / 72.0
			var rr := 1.0 + 0.18 * sin(a * 3.0) + 0.08 * cos(a * 5.0)
			pts.append(mid + Vector3(cos(a) * (b.size.x * 0.5 - outer - 70.0) * rr * scale, 0.0, sin(a) * (b.size.y * 0.5 - outer - 70.0) * rr * scale))
		var ok := true
		for p in pts:
			if t._too_close(p, outer + 18.0):
				ok = false
				break
		if ok:
			for k in 72:
				var a: Vector3 = pts[k]
				var bb: Vector3 = pts[(k + 1) % 72]
				var dir := (bb - a).normalized()
				var rt := Vector3(-dir.z, 0.0, dir.x)
				var y := 0.08
				var ga := t.ground_height(a.x, a.z)
				var gb := t.ground_height(bb.x, bb.z)
				t._lit_quad(pad, a - rt * 5.0 + Vector3.UP * (ga + y), bb - rt * 5.0 + Vector3.UP * (gb + y), bb + rt * 5.0 + Vector3.UP * (gb + y), a + rt * 5.0 + Vector3.UP * (ga + y), Color(0.3, 0.3, 0.32), Vector3.UP)
				for e: float in [-1.0, 1.0]:
					var kc := Color(0.8, 0.15, 0.12) if k % 2 == 0 else Color(0.92, 0.92, 0.92)
					t._lit_quad(pad, a + rt * (5.0 * e) + Vector3.UP * (ga + 0.1), bb + rt * (5.0 * e) + Vector3.UP * (gb + 0.1), bb + rt * (6.2 * e) + Vector3.UP * (gb + 0.1), a + rt * (6.2 * e) + Vector3.UP * (ga + 0.1), kc, Vector3.UP)
			break
		scale *= 0.85
	TrackExtras._commit(t, "InfieldCourse", pad, Track.surface_material("res://assets/env/asphalt.png", 6.0, true))
	# Scoreboard pylon at the infield end.
	var sp := mid + Vector3(0.0, 0.0, b.size.y * 0.18)
	if not t._too_close(sp, outer + 20.0):
		sp.y = t.ground_height(sp.x, sp.z)
		t._box_st(st, sp + Vector3.UP * 14.0, Vector3(3.5, 14.0, 2.0), Basis.IDENTITY, Color(0.2, 0.22, 0.26))
		for q in 10:
			var col: Color = [Color(1.0, 0.85, 0.3), Color(0.95, 0.95, 0.95)][q % 2]
			t._box_st(fit, sp + Vector3.UP * (26.0 - q * 2.3) + Vector3(0, 0, -2.05), Vector3(2.8, 0.7, 0.03), Basis.IDENTITY, col * 0.9)
			t._box_st(fit, sp + Vector3.UP * (26.0 - q * 2.3) + Vector3(0, 0, 2.05), Vector3(2.8, 0.7, 0.03), Basis.IDENTITY, col * 0.9)
		t._box_st(st, sp + Vector3.UP * 29.5, Vector3(4.0, 1.5, 2.4), Basis.IDENTITY, Color(0.1, 0.35, 0.7))
	TrackExtras._commit(t, "Speedway", st, Track.surface_material(CONCRETE, 4.0, true))
	# The marina on the bay: pontoons with moored yachts.
	var marina := TrackExtras._st()
	var sails := TrackExtras._st()
	var mz := b.get_center().y
	for q in 5:
		var pz := mz - 120.0 + q * 60.0
		TrackExtras._box(t, marina, Vector3(shore + 45.0, 0.45, pz), Vector3(45.0, 0.25, 1.6), Basis.IDENTITY, Color(0.75, 0.7, 0.62))
		for k in 7:
			for e: float in [-1.0, 1.0]:
				if t._rng.randf() < 0.3:
					continue
				var bp := Vector3(shore + 12.0 + k * 11.0, 0.0, pz + e * 6.0)
				_sailboat(t, marina, sails, bp, Basis(Vector3.UP, PI * 0.5), t._rng.randf_range(8.0, 12.0))
	TrackExtras._commit(t, "Marina", marina, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "MarinaSails", sails, Track.surface_material(CONCRETE, 3.0, true))
	TributeScenery2._palm_groves(t, 260, 10.0, 160.0, "BayPalms")
	_boats(t, 12, shore + 150.0, shore + 800.0, 400.0)


# --- Lago Serena (Italian lake) ---------------------------------------------------------------------

static func _italian_lake(t: Track) -> void:
	var d := t.definition
	var shore := d.sea_shore_x
	var outer := TrackExtras._outer(t)
	var b := t._bounds(0.0)
	_free_node(t, "Lighthouse")
	_free_node(t, "Beach")
	var z0 := b.position.y - 500.0
	var z1 := b.end.y + 500.0
	# The lakeside promenade: a stone quay with lamps, palms and benches.
	var quay := TrackExtras._st()
	TrackExtras._box(t, quay, Vector3(shore - 11.0, -0.5, (z0 + z1) * 0.5), Vector3(11.0, 0.85, (z1 - z0) * 0.5), Basis.IDENTITY, Color(0.78, 0.74, 0.66))
	TrackExtras._box(t, quay, Vector3(shore - 0.3, 0.75, (z0 + z1) * 0.5), Vector3(0.3, 0.4, (z1 - z0) * 0.5), Basis.IDENTITY, Color(0.86, 0.84, 0.78))
	var z := z0
	while z < z1:
		var lp := Vector3(shore - 3.0, 0.35, z)
		if not t._too_close(lp, outer + 2.0):
			TrackExtras._beam_box(t, quay, lp, lp + Vector3.UP * 4.5, Vector2(0.09, 0.09), Color(0.15, 0.17, 0.15))
			t._box_st(quay, lp + Vector3.UP * 4.7, Vector3(0.28, 0.35, 0.28), Basis.IDENTITY, Color(0.95, 0.93, 0.8))
			t._box_st(quay, lp + Vector3(-4.0, 0.5, 6.0), Vector3(0.5, 0.25, 1.4), Basis.IDENTITY, Color(0.4, 0.28, 0.18))
		z += 24.0
	TrackExtras._commit(t, "Promenade", quay, Track.surface_material(PAVING, 6.0, true))
	# Villas with gardens on the slopes, a lakeside campanile.
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	var pastel: Array = TributeScenery2.PASTELS
	for p in _spots(t, 12, 20.0, 150.0, 16.0, placed):
		var basis := TributeScenery2._facing_road(t, p).rotated(Vector3.UP, t._rng.randf_range(-0.2, 0.2))
		var half := Vector3(t._rng.randf_range(7.0, 10.0), t._rng.randf_range(4.5, 6.0), t._rng.randf_range(5.5, 7.0))
		p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.3
		var tint: Color = pastel[t._rng.randi() % pastel.size()]
		t._house(walls, roofs, p, half, basis, tint, true)
		for fl in 2:
			for q in 4:
				t._box_st(walls, p + basis.x * (-half.x * 0.75 + q * half.x * 0.5) - basis.z * (half.z + 0.03) + Vector3.UP * (2.4 + fl * 3.6), Vector3(0.45, 0.8, 0.05), basis, Color(0.22, 0.4, 0.3))
		for e: float in [-1.0, 1.0]:
			var hp := p - basis.z * (half.z + 6.0) + basis.x * (half.x * 0.6 * e)
			hp.y = t.ground_height(hp.x, hp.z)
			t._box_st(walls, hp + Vector3.UP * 0.5, Vector3(3.0, 0.7, 0.8), basis, Color(0.2, 0.4, 0.18))
	for p in _spots(t, 1, 15.0, 60.0, 8.0, placed):
		_campanile(t, walls, roofs, p, 30.0, Color(0.88, 0.8, 0.68))
	TrackExtras._commit(t, "Villas", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "VillaRoofs", roofs, Track.surface_material(ROOF, 2.0, true))
	# The island palace in the lake with its terraced garden.
	var isle := TrackExtras._st()
	var ic := Vector3(shore + 300.0, 0.0, b.get_center().y + b.size.y * 0.1)
	t._prism(isle, ic, t._jagged(12, 0.12), 90.0, -2.0, 1.5, 0.95, Color(0.7, 0.66, 0.58))
	for k in 5:
		var w := 60.0 - k * 9.0
		t._box_st(isle, ic + Vector3(-20.0 + k * 3.0, 1.5 + k * 2.6, 0.0), Vector3(w * 0.6, 1.3, w * 0.5), Basis.IDENTITY, Color(0.78, 0.74, 0.66))
		t._box_st(isle, ic + Vector3(-20.0 + k * 3.0, 2.9 + k * 2.6, 0.0), Vector3(w * 0.6 - 1.0, 0.12, w * 0.5 - 1.0), Basis.IDENTITY, Color(0.3, 0.5, 0.22))
	var pc := ic + Vector3(30.0, 1.5, 0.0)
	t._box_st(isle, pc + Vector3.UP * 8.0, Vector3(16.0, 8.0, 30.0), Basis.IDENTITY, Color(0.95, 0.88, 0.76))
	t._box_st(isle, pc + Vector3.UP * 16.4, Vector3(16.6, 0.4, 30.6), Basis.IDENTITY, Color(0.82, 0.5, 0.36))
	for fl in 3:
		for q in 10:
			t._box_st(isle, pc + Vector3(-16.05, 3.0 + fl * 4.5, -26.0 + q * 5.8), Vector3(0.05, 1.2, 0.8), Basis.IDENTITY, Color(0.3, 0.3, 0.34))
	_campanile(t, isle, isle, pc + Vector3(10.0, 0.0, 34.0), 26.0, Color(0.92, 0.86, 0.74))
	TrackExtras._commit(t, "IslandPalace", isle, Track.surface_material(CONCRETE, 4.0, true)).extra_cull_margin = 600.0
	var xf: Array[Transform3D] = []
	var tints := PackedColorArray()
	for k in 24:
		var pp := ic + Vector3(t._rng.randf_range(-70.0, 10.0), 0.0, t._rng.randf_range(-50.0, 50.0))
		pp.y = 1.5 + clampf((10.0 - (pp.x - ic.x + 20.0)) * 0.2, 0.0, 12.0)
		var h := t._rng.randf_range(10.0, 15.0)
		xf.append(Transform3D(Basis.from_scale(Vector3(h * 0.16, h * 0.5, 1.0)), pp))
		tints.append(Color(0.24, 0.34, 0.2))
	t._sprites("IslandCypresses", TREE_PINE, Vector2(1.0, 2.0), xf, tints)
	# The mountains across the water: green slopes, villages at their feet, snow peaks behind.
	var far := TrackExtras._st()
	var vill := TrackExtras._st()
	z = z0 - 1200.0
	while z < z1 + 1200.0:
		var p := Vector3(shore + t._rng.randf_range(1150.0, 1350.0), 0.0, z)
		var h := t._rng.randf_range(260.0, 520.0)
		var shape := t._jagged(9, 0.2)
		t._prism(far, p, shape, h * 1.1, -3.0, h * 0.55, 0.6, TributeScenery2._vary(t, Color(0.24, 0.4, 0.24), 0.08))
		t._prism(far, p, shape, h * 0.62, h * 0.52, h, 0.4, TributeScenery2._vary(t, Color(0.3, 0.44, 0.28), 0.08))
		for q in 6:
			var vp := Vector3(shore + t._rng.randf_range(880.0, 960.0), 0.0, z + t._rng.randf_range(-120.0, 120.0))
			t._box_st(vill, vp + Vector3.UP * 3.0, Vector3(t._rng.randf_range(4.0, 8.0), t._rng.randf_range(3.0, 6.0), t._rng.randf_range(4.0, 7.0)), Basis.IDENTITY, Color(0.95, 0.9, 0.82))
		z += t._rng.randf_range(260.0, 400.0)
	TrackExtras._commit(t, "FarShoreHills", far, Track.surface_material(GRASS, 30.0, true)).extra_cull_margin = 2500.0
	TrackExtras._commit(t, "FarShoreVillages", vill, Track.surface_material(CONCRETE, 6.0, true)).extra_cull_margin = 2500.0
	var rock := TrackExtras._st()
	var snow := TrackExtras._st()
	for k in 5:
		var p := Vector3(shore + t._rng.randf_range(1900.0, 2300.0), -10.0, lerpf(z0 - 800.0, z1 + 800.0, (k + 0.5) / 5.0))
		TributeScenery._pyramid_peak(t, rock, snow, p, t._rng.randf_range(400.0, 560.0), t._rng.randf_range(800.0, 1100.0), t._rng.randi_range(4, 6), 0.62)
	TributeScenery._commit_peaks(t, rock, snow)
	# The lake ferry and sailing boats.
	var ferry := TrackExtras._st()
	var fp := Vector3(shore + 150.0, 0.0, b.get_center().y - b.size.y * 0.2)
	TrackExtras._box(t, ferry, fp + Vector3.UP * 0.8, Vector3(5.0, 1.2, 17.0), Basis.IDENTITY, Color(0.95, 0.95, 0.93))
	TrackExtras._box(t, ferry, fp + Vector3.UP * 0.3, Vector3(5.05, 0.25, 17.05), Basis.IDENTITY, Color(0.15, 0.3, 0.6))
	TrackExtras._box(t, ferry, fp + Vector3.UP * 3.0, Vector3(4.2, 1.1, 12.0), Basis.IDENTITY, Color(0.92, 0.92, 0.9))
	TrackExtras._box(t, ferry, fp + Vector3.UP * 4.6, Vector3(4.6, 0.2, 13.0), Basis.IDENTITY, Color(0.2, 0.35, 0.6))
	TrackExtras._commit(t, "LakeFerry", ferry, Track.surface_material(CONCRETE, 3.0, true))
	_boats(t, 12, shore + 80.0, shore + 800.0, 300.0)


# --- Rebstock Village (wine villages) ---------------------------------------------------------------

static func _wine_villages(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var n := t.samples.size()
	TributeScenery._thin_sprites(t, ["Trees_broad", "Broadleaves", "TreeCards_broad"], 0.45)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	var placed: Array[Vector3] = []
	for frac: float in [0.04, 0.5]:
		var i0 := int(n * frac)
		for i in range(i0, i0 + int(n * 0.12), 3):
			for side: float in [-1.0, 1.0]:
				if t._rng.randf() < 0.3:
					continue
				var half := Vector3(t._rng.randf_range(3.5, 5.0), t._rng.randf_range(3.6, 4.6), t._rng.randf_range(4.0, 5.5))
				var p: Vector3 = t.samples[i % n] + t._flat_out(i % n, side) * (outer + 6.0 + half.z + t._rng.randf_range(0.0, 6.0))
				var r := maxf(half.x, half.z) + 1.2
				if t._too_close(p, outer + 3.0 + r * 0.8) or t._in_stand(i % n, side) or t._near_stand(p) or not TributeScenery._free(p, r, placed):
					continue
				var basis := Basis.looking_at(-t._flat_out(i % n, side), Vector3.UP)
				p.y = TributeScenery2._ground_min(t, p, half, basis) - 0.3
				var tint: Color = ALSACE[t._rng.randi() % ALSACE.size()]
				_half_timber(t, walls, roofs, p, half, basis, tint)
				placed.append(Vector3(p.x, r, p.z))
		TributeScenery._village_church(t, walls, roofs, i0 + int(n * 0.06), placed)
		# The fountain on the village square.
		for k in 40:
			var i := (i0 + int(n * 0.03) + k * 2) % n
			var side := 1.0 if k % 2 == 0 else -1.0
			var fc := t.samples[i] + t._flat_out(i, side) * (outer + 7.0)
			if not TributeScenery2._clear(t, fc, 4.0, placed):
				continue
			fc.y = t.ground_height(fc.x, fc.z)
			t._prism(walls, fc, _round(8), 3.0, fc.y - 0.3, fc.y + 0.9, 1.0, Color(0.72, 0.5, 0.42))
			t._prism(walls, fc, _round(8), 2.7, fc.y + 0.5, fc.y + 0.95, 1.0, Color(0.35, 0.55, 0.65))
			t._prism(walls, fc, _round(8), 0.45, fc.y + 0.9, fc.y + 3.6, 0.8, Color(0.72, 0.5, 0.42))
			t._prism(walls, fc, _round(6), 0.6, fc.y + 3.6, fc.y + 4.6, 0.5, Color(0.8, 0.62, 0.35))
			placed.append(Vector3(fc.x, 4.0, fc.z))
			break
	TrackExtras._commit(t, "HalfTimbered", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "VillageRoofs", roofs, Track.surface_material(ROOF, 2.0, true))
	_vineyards(t, 20, 12.0, 230.0, placed)
	TributeScenery._flowers(t, 300, [Color(0.9, 0.15, 0.15), Color(0.95, 0.4, 0.55), Color(0.98, 0.9, 0.4)])
	TributeScenery._far_hills(t, 700.0, 20, 150.0, 280.0, Color(0.32, 0.44, 0.36))


# --- Capo Mirto (granite scrub coast) ---------------------------------------------------------------

static func _scrub_coast(t: Track) -> void:
	var d := t.definition
	var shore := d.sea_shore_x
	TributeScenery._thin_sprites(t, ["Trees_broad", "Broadleaves", "TreeCards_broad", "Trees_pine", "Pines", "TreeCards_pine"], 0.3)
	_scatter_sprites(t, "Maquis", SHRUB, 5000, 3.0, 260.0, Vector2(2.0, 4.2), [Color(0.5, 0.66, 0.3), Color(0.6, 0.7, 0.34), Color(0.44, 0.58, 0.28), Color(0.72, 0.7, 0.42), Color(0.85, 0.75, 0.85)])
	_scatter_sprites(t, "Junipers", TREE_BROAD, 260, 8.0, 220.0, Vector2(3.0, 5.0), [Color(0.3, 0.4, 0.22), Color(0.36, 0.44, 0.24)], Vector2(1.5, 1.0))
	_sea_cliffs(t, Color(0.84, 0.64, 0.56), 20.0)
	# Pink granite tors: rounded boulders piled in heaps.
	var stones := TrackExtras._st()
	var placed: Array[Vector3] = []
	for p in _spots(t, 60, 4.0, 200.0, 9.0, placed):
		var g := t.ground_height(p.x, p.z)
		var y := g - 1.0
		for q in t._rng.randi_range(2, 5):
			var bp := p + Vector3(t._rng.randf_range(-4.0, 4.0), 0.0, t._rng.randf_range(-4.0, 4.0))
			var r := t._rng.randf_range(1.6, 4.2)
			var h := r * t._rng.randf_range(0.9, 1.4)
			t._prism(stones, bp, t._jagged(8, 0.15), r, y, y + h, 0.55, TributeScenery2._vary(t, Color(0.86, 0.66, 0.58), 0.07))
			y += h * 0.55
	# The stone tower on a rise (a truncated cone of dry-stone courses) and a round watchtower by the sea.
	for p in _spots(t, 1, 50.0, 180.0, 16.0, placed):
		var g := t.ground_height(p.x, p.z)
		var y := g - 1.0
		var r := 10.0
		for k in 7:
			t._prism(stones, p, _round(14), r, y, y + 2.4, 0.97, TributeScenery2._vary(t, Color(0.66, 0.6, 0.52), 0.04))
			y += 2.4
			r *= 0.95
		t._box_st(stones, p + Vector3(0.0, g - p.y + 1.2, -r - 0.3), Vector3(0.9, 1.2, 0.5), Basis.IDENTITY, Color(0.1, 0.09, 0.08))
	var b := t._bounds(0.0)
	var wt := Vector3(shore - 30.0, 0.0, b.position.y + b.size.y * 0.7)
	if not TributeScenery._flat_near(t, wt, TrackExtras._outer(t) + 14.0):
		var g := t.ground_height(wt.x, wt.z)
		t._prism(stones, wt, _round(12), 6.0, g - 4.0, g + 14.0, 0.88, Color(0.82, 0.74, 0.62))
		for q in 12:
			var a := TAU * q / 12.0
			t._box_st(stones, wt + Vector3(cos(a) * 4.8, g + 14.5, sin(a) * 4.8), Vector3(0.6, 0.6, 0.6), Basis(Vector3.UP, -a), Color(0.8, 0.72, 0.6))
	TrackExtras._commit(t, "GraniteTors", stones, Track.surface_material(GRANITE, 6.0, true))
	_boats(t, 16, shore + 60.0, shore + 800.0, 400.0)


## Metro Skyway: a covered section (noise enclosure) over the stretch named by tunnel_at and
## tunnel_samples while tunnel itself stays off; mirrored on the reversed layout. Direction boards
## that would stand inside it are removed.
static func skyway_cover(t: Track) -> void:
	var d := t.definition
	if d.tunnel or d.tunnel_at < 0.0:
		return
	var n := t.samples.size()
	var len := mini(d.tunnel_samples, n / 3)
	var i0 := int(d.tunnel_at * n) % n
	if d.reversed:
		i0 = posmod(n - i0 - len, n)
	var st := TrackExtras._st()
	TributeScenery._cut_tunnel(t, st, t._fitting_st(), i0, len)
	TrackExtras._commit(t, "SkywayCover", st, Track.surface_material(CONCRETE, 4.0, true))
	for c in t.get_children():
		if c is Node3D and String(c.name).begins_with("SkywaySign"):
			for k in range(-8, len + 8):
				if (c as Node3D).position.distance_to(t.samples[posmod(i0 + k, n)]) < 6.0:
					c.queue_free()
					break


# --- Landmarks on reworked Tribute layouts ------------------------------------------------------------
# Each landmark finds its moment from the shape of the road (so it stays put when the lap is driven
# in reverse) and keeps its footprint clear of the road, the embankments and the stands.

## Signed heading change from each sample to the next (positive = turning right).
static func _turns(t: Track) -> PackedFloat32Array:
	var n := t.samples.size()
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var a := t.tangents[i]
		var b := t.tangents[(i + 1) % n]
		out[i] = atan2(a.x * b.z - a.z * b.x, a.x * b.x + a.z * b.z)
	return out


static func _turn_sum(d: PackedFloat32Array, a: int, b: int) -> float:
	var n := d.size()
	var s := 0.0
	for k in range(a, b):
		s += d[posmod(k, n)]
	return s


static func _spacing(t: Track) -> float:
	var n := t.samples.size()
	var len := 0.0
	for i in n:
		len += Vector2(t.samples[(i + 1) % n].x - t.samples[i].x, t.samples[(i + 1) % n].z - t.samples[i].z).length()
	return len / n


## The sweeping curve with the most turning (curvature between kmin and kmax): [mid index, turn, radius].
static func _sweep_spot(t: Track, kmin: float, kmax: float) -> Array:
	var n := t.samples.size()
	var d := _turns(t)
	var s0 := 0
	for i in n:
		if t.curvature[i] < kmin:
			s0 = i
			break
	var best: Array = []
	var best_turn := 0.0
	var run := -1
	for k in n + 1:
		var i := (s0 + k) % n
		var inside := k < n and t.curvature[i] >= kmin and t.curvature[i] <= kmax
		if inside and run < 0:
			run = k
		elif not inside and run >= 0:
			var tot := _turn_sum(d, s0 + run, s0 + k)
			if absf(tot) > absf(best_turn):
				best_turn = tot
				var arc := (k - run) * _spacing(t)
				best = [(s0 + run + (k - run) / 2) % n, tot, arc / maxf(absf(tot), 0.01)]
			run = -1
	return best


## The tightest turn: the most heading change inside a window of `metres` either side: [index, turn].
static func _hairpin_spot(t: Track, metres: float) -> Array:
	var n := t.samples.size()
	var d := _turns(t)
	var w := maxi(3, int(metres / _spacing(t)))
	var s := _turn_sum(d, -w, w)
	var best_i := 0
	var best_s := 0.0
	for i in n:
		if absf(s) > absf(best_s):
			best_s = s
			best_i = i
		s += d[(i + w) % n] - d[posmod(i - w, n)]
	return [best_i, best_s]


## A chicane: a bend one way then the other, each between lo and hi radians inside `metres`, with no
## square corner (curvature above kmax) in it. Returns the index between the two bends or -1.
static func _chicane_spot(t: Track, metres: float, lo: float, hi: float, kmax: float) -> int:
	var n := t.samples.size()
	var d := _turns(t)
	var w := maxi(3, int(metres / _spacing(t)))
	var best := -1
	var best_score := 0.0
	for i in n:
		var a := _turn_sum(d, i - w, i)
		var b := _turn_sum(d, i, i + w)
		if signf(a) == signf(b) or absf(a) < lo or absf(b) < lo or absf(a) > hi or absf(b) > hi:
			continue
		var ok := true
		for k in range(-w, w):
			if t.curvature[posmod(i + k, n)] > kmax:
				ok = false
				break
		var score := minf(absf(a), absf(b))
		if ok and score > best_score:
			best_score = score
			best = i
	return best


## Straight runs (curvature below kmax) round the whole lap, longest first: [start, length].
static func _all_straights(t: Track, kmax: float) -> Array[Vector2i]:
	var n := t.samples.size()
	var s0 := 0
	for i in n:
		if t.curvature[i] >= kmax:
			s0 = i
			break
	var out: Array[Vector2i] = []
	var run := -1
	for k in n + 1:
		var i := (s0 + k) % n
		var ok := k < n and t.curvature[i] < kmax
		if ok and run < 0:
			run = k
		elif not ok and run >= 0:
			out.append(Vector2i((s0 + run) % n, k - run))
			run = -1
	out.sort_custom(func(a: Vector2i, c: Vector2i) -> bool: return a.y > c.y)
	return out


## The footprint (a rectangle of half-size hx, hz on `basis`) keeps `margin` beyond the barriers.
static func _fp_clear(t: Track, c: Vector3, hx: float, hz: float, basis: Basis, margin: float) -> bool:
	var outer := TrackExtras._outer(t)
	for qx: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for qz: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var p := c + basis.x * (hx * qx) + basis.z * (hz * qz)
			if t._too_close(p, outer + margin) or t._near_stand(p) or t._in_lake(p, 2.0):
				return false
			if t.definition.sea and t._in_sea(p, 2.0):
				return false
	return true


## Landmark k placed by the track data on a real-roads layout (D-082): circuit_marks holds lap
## fractions, negative = left of the road. Returns [sample index, side] or [] when not set.
static func _anchor(t: Track, k: int) -> Array:
	var d := t.definition
	if d.circuit_set != "" or k >= d.circuit_marks.size():
		return []
	var f := absf(d.circuit_marks[k])
	var side := 1.0 if d.circuit_marks[k] >= 0.0 else -1.0
	if d.reversed:
		f = 1.0 - f
		side = -side
	return [clampi(int(f * t.samples.size()), 0, t.samples.size() - 1), side]


static func _along(t: Track, i: int) -> Vector3:
	return Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()


## Shared scenery inside the ellipse (centre c, half-axes along basis.x / basis.z) is cleared away.
static func _clear_ellipse(t: Track, names: Array, c: Vector3, rx: float, rz: float, basis: Basis) -> void:
	var gone := func(p: Vector3) -> bool:
		var v := p - c
		var u := v.dot(basis.x) / rx
		var w := v.dot(basis.z) / rz
		return u * u + w * w < 1.0
	TributeScenery._clear_meshes(t, names, gone)
	TributeScenery._clear_sprites(t, gone)
	TributeScenery._clear_extras(t, gone)


# --- Via Notturna: the amphitheatre and the monument square --------------------------------------------

static func _rome_night(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var walls := TrackExtras._st()
	var fit := t._fitting_st()
	var sweep := _sweep_spot(t, 0.003, 0.02)
	if not _anchor(t, 0).is_empty():
		sweep = _anchor(t, 0)
	if not sweep.is_empty():
		var i: int = sweep[0]
		var turn: float = sweep[1]
		var a := _along(t, i)
		var basis := Basis(a, Vector3.UP, a.cross(Vector3.UP).normalized())
		var done := false
		for side: float in [signf(turn), -signf(turn)]:
			for scale: float in [1.0, 0.85, 0.7]:
				if done:
					break
				var rx := 50.0 * scale
				var rz := 41.0 * scale
				var c := t.samples[i] + t._flat_out(i, side) * (outer + 16.0 + rz)
				if not _fp_clear(t, c, rx + 4.0, rz + 4.0, basis, 6.0):
					continue
				_clear_ellipse(t, ["Town", "Roofs"], c, rx + 10.0, rz + 10.0, basis)
				c.y = TributeScenery2._ground_min(t, c, Vector3(rx, 0.0, rz), basis) - 0.5
				_amphitheatre(t, walls, fit, c, rx, rz, basis)
				done = true
			if done:
				break
	var hp := _hairpin_spot(t, 30.0)
	if not _anchor(t, 1).is_empty():
		hp = [_anchor(t, 1)[0], -_anchor(t, 1)[1]]
	var hi: int = hp[0]
	var hturn: float = hp[1]
	var ha := _along(t, hi)
	var hb := Basis(ha, Vector3.UP, ha.cross(Vector3.UP).normalized())
	for side: float in [-signf(hturn), signf(hturn)]:
		var c := t.samples[hi] + t._flat_out(hi, side) * (outer + 10.0 + 17.0)
		if not _fp_clear(t, c, 17.0, 17.0, hb, 4.0):
			continue
		_clear_ellipse(t, ["Town", "Roofs"], c, 26.0, 26.0, hb)
		c.y = TributeScenery2._ground_min(t, c, Vector3(17.0, 0.0, 17.0), hb)
		_monument_square(t, walls, fit, c, hb)
		break
	TrackExtras._commit(t, "RomeLandmarks", walls, Track.surface_material(CONCRETE, 4.0, true))


## An elliptical amphitheatre: three tiers of arches lit warm from inside, an attic storey, one side
## fallen to two tiers showing the inner ring, the cavea and the sand of the arena.
static func _amphitheatre(t: Track, st: SurfaceTool, fit: SurfaceTool, c: Vector3, rx: float, rz: float, basis: Basis) -> void:
	var stone := Color(0.78, 0.7, 0.56)
	var segs := 44
	var tier := 9.0
	var glow := Color(1.0, 0.72, 0.38)
	var ell := func(th: float, s: float, y: float) -> Vector3:
		return c + basis.x * (cos(th) * rx * s) + basis.z * (sin(th) * rz * s) + Vector3.UP * y
	for k in segs:
		var t0 := TAU * k / segs
		var t1 := TAU * (k + 1) / segs
		var ruined := k >= 30 and k <= 37
		var top := tier * 2.0 if ruined else tier * 3.0 + 5.0
		var p0: Vector3 = ell.call(t0, 1.0, 0.0)
		var p1: Vector3 = ell.call(t1, 1.0, 0.0)
		var mid := (p0 + p1) * 0.5
		var out := (mid - c)
		out.y = 0.0
		out = out.normalized()
		var tint := TributeScenery2._vary(t, stone, 0.05)
		t._lit_quad(st, p0, p1, p1 + Vector3.UP * top, p0 + Vector3.UP * top, tint, out)
		t._lit_quad(st, p0 + Vector3.UP * top + out * 0.6, p1 + Vector3.UP * top + out * 0.6, p1 + Vector3.UP * top, p0 + Vector3.UP * top, tint.darkened(0.1), Vector3.UP)
		var along := (p1 - p0).normalized()
		var sb := Basis(along, Vector3.UP, out)
		var w := (p1 - p0).length()
		var tiers := 2 if ruined else 3
		for q in tiers:
			var ay := q * tier + 4.2
			t._box_st(fit, mid + out * 0.12 + Vector3.UP * ay, Vector3(w * 0.27, 3.0, 0.06), sb, glow)
			t._box_st(st, mid + out * 0.2 + Vector3.UP * (q * tier + 0.3), Vector3(w * 0.5, 0.3, 0.25), sb, tint.darkened(0.12))
		if not ruined:
			for e: float in [-0.28, 0.28]:
				t._box_st(st, mid + along * (w * e) + out * 0.12 + Vector3.UP * (tier * 3.0 + 2.5), Vector3(0.5, 0.9, 0.06), sb, Color(0.3, 0.26, 0.2))
		var q0: Vector3 = ell.call(t0, 0.62, 0.0)
		var q1: Vector3 = ell.call(t1, 0.62, 0.0)
		t._lit_quad(st, q0, q1, q1 + Vector3.UP * 12.0, q0 + Vector3.UP * 12.0, stone.darkened(0.2), -out)
		var r0: Vector3 = ell.call(t0, 0.97, top - 3.0)
		var r1: Vector3 = ell.call(t1, 0.97, top - 3.0)
		t._lit_quad(st, q0 + Vector3.UP * 12.0, q1 + Vector3.UP * 12.0, r1, r0, stone.darkened(0.3), Vector3.UP - out)
		t._tri_st(st, c + Vector3.UP * 0.4, q0 + Vector3.UP * 0.4, q1 + Vector3.UP * 0.4, Color(0.8, 0.68, 0.5), Vector3.UP)
		if k % 6 == 0:
			t._flare(p0 + out * 6.0 + Vector3.UP * 1.0, glow, 4.0)


## A paved square with an obelisk on a stepped base and a round fountain, lamps at the corners.
static func _monument_square(t: Track, st: SurfaceTool, fit: SurfaceTool, c: Vector3, basis: Basis) -> void:
	var white := Color(0.92, 0.9, 0.84)
	TrackExtras._box(t, st, c + Vector3.UP * 0.1, Vector3(17.0, 0.35, 17.0), basis, Color(0.62, 0.58, 0.52))
	for k in 3:
		var h := 0.6
		TrackExtras._box(t, st, c + Vector3.UP * (0.45 + h * 0.5 + k * h), Vector3(5.0 - k * 1.1, h * 0.5, 5.0 - k * 1.1), basis, white.darkened(0.05 * k))
	var base := c + Vector3.UP * 2.3
	TrackExtras._box(t, st, base + Vector3.UP * 1.6, Vector3(1.9, 1.6, 1.9), basis, white)
	var h0 := base + Vector3.UP * 3.2
	var h1 := h0 + Vector3.UP * 24.0
	var w0 := 1.35
	var w1 := 0.85
	var cs: Array[Vector3] = [basis.x + basis.z, basis.x - basis.z, -basis.x - basis.z, -basis.x + basis.z]
	for k in 4:
		var a0: Vector3 = cs[k]
		var a1: Vector3 = cs[(k + 1) % 4]
		var nrm := (a0 + a1).normalized()
		t._lit_quad(st, h0 + a0 * w0, h0 + a1 * w0, h1 + a1 * w1, h1 + a0 * w1, Color(0.86, 0.8, 0.68), nrm)
		t._tri_st(st, h1 + a0 * w1, h1 + a1 * w1, h1 + Vector3.UP * 2.2, Color(0.95, 0.82, 0.5), nrm + Vector3.UP)
	var fc := c + basis.z * 10.5
	t._prism(st, fc, _round(16), 5.0, -0.2, 0.9, 1.0, white.darkened(0.1))
	t._prism(fit, fc, _round(16), 4.4, 0.85, 0.95, 1.0, Color(0.35, 0.6, 0.75))
	t._prism(st, fc, _round(8), 0.8, 0.9, 3.2, 0.8, white)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var lp := c + basis.x * (15.0 * sx) + basis.z * (15.0 * sz)
			TrackExtras._beam_box(t, st, lp, lp + Vector3.UP * 5.0, Vector2(0.1, 0.1), Color(0.12, 0.12, 0.12))
			t._box_st(fit, lp + Vector3.UP * 5.2, Vector3(0.3, 0.35, 0.3), Basis.IDENTITY, Color(1.0, 0.85, 0.6))
			t._flare(lp + Vector3.UP * 5.2, Color(1.0, 0.8, 0.5), 2.5)
	for k in 4:
		var a: Vector3 = cs[k]
		t._flare(c + Vector3.UP * 3.0 + a * 4.0, Color(1.0, 0.9, 0.75), 3.0)


# --- Midtown Grid: the plaza at the chicane --------------------------------------------------------------

static func _ny_plaza(t: Track) -> void:
	var outer := TrackExtras._outer(t)
	var i := _chicane_spot(t, 60.0, 0.2, 1.0, 0.03)
	var sides: Array[float] = [1.0, -1.0]
	if not _anchor(t, 0).is_empty():
		i = _anchor(t, 0)[0]
		sides = [_anchor(t, 0)[1], -_anchor(t, 0)[1]]
	if i < 0:
		return
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	for side: float in sides:
		var o := t._flat_out(i, side)
		var basis := Basis(Vector3.UP.cross(o).normalized(), Vector3.UP, o)
		var c := t.samples[i] + o * (outer + 16.0 + 34.0)
		if not _fp_clear(t, c, 40.0, 34.0, basis, 4.0):
			continue
		_clear_ellipse(t, ["City", "CityNeon", "CityBlink"], c, 62.0, 52.0, basis)
		c.y = TributeScenery2._ground_min(t, c, Vector3(40.0, 0.0, 34.0), basis)
		_plaza(t, st, fit, c, basis)
		break
	TrackExtras._commit(t, "PlazaLandmark", st, Track.surface_material(CONCRETE, 4.0, true))


## A paved plaza (front = towards the road, -basis.z) with a great stone arch, a fountain in front,
## clipped trees and four towers round the back, the tallest stepped back to a spire.
static func _plaza(t: Track, st: SurfaceTool, fit: SurfaceTool, c: Vector3, basis: Basis) -> void:
	var stone := Color(0.86, 0.84, 0.78)
	TrackExtras._box(t, st, c + Vector3.UP * 0.1, Vector3(40.0, 0.3, 34.0), basis, Color(0.7, 0.68, 0.64))
	var ac := c + basis.z * 6.0
	for e: float in [-1.0, 1.0]:
		TrackExtras._box(t, st, ac + basis.x * (7.5 * e) + Vector3.UP * 9.0, Vector3(3.2, 9.0, 3.0), basis, stone)
		TrackExtras._box(t, st, ac + basis.x * (7.5 * e) + Vector3.UP * 7.0 - basis.z * 3.1, Vector3(1.2, 3.5, 0.15), basis, stone.darkened(0.15))
	TrackExtras._box(t, st, ac + Vector3.UP * 20.5, Vector3(10.7, 2.5, 3.0), basis, stone)
	TrackExtras._box(t, st, ac + Vector3.UP * 23.6, Vector3(11.2, 0.6, 3.3), basis, stone.darkened(0.08))
	TrackExtras._box(t, st, ac + Vector3.UP * 20.5 - basis.z * 3.05, Vector3(6.0, 1.1, 0.06), basis, Color(0.3, 0.3, 0.32))
	var fc := c - basis.z * 16.0
	t._prism(st, fc, _round(16), 7.0, -0.2, 0.8, 1.0, stone.darkened(0.1))
	t._prism(st, fc, _round(16), 6.3, 0.75, 0.85, 1.0, Color(0.3, 0.55, 0.72))
	t._prism(st, fc, _round(8), 1.4, 0.8, 2.6, 0.7, stone)
	t._prism(st, fc, _round(8), 0.5, 2.6, 4.2, 0.6, Color(0.75, 0.88, 0.95))
	for sx: float in [-1.0, 1.0]:
		for q in 3:
			var tp := c + basis.x * (30.0 * sx) - basis.z * (24.0 - q * 14.0)
			TrackExtras._beam_box(t, st, tp, tp + Vector3.UP * 2.5, Vector2(0.25, 0.25), Color(0.35, 0.25, 0.15))
			t._prism(st, tp + Vector3.UP * 2.0, _round(6), 2.4, 0.0, 4.5, 0.6, Color(0.22, 0.42, 0.2))
	var towers: Array = [[Vector3(-30.0, 0.0, 44.0), 14.0, 95.0], [Vector3(30.0, 0.0, 44.0), 13.0, 120.0], [Vector3(-56.0, 0.0, 18.0), 11.0, 80.0], [Vector3(58.0, 0.0, 20.0), 12.0, 150.0]]
	for tw: Array in towers:
		var off: Vector3 = tw[0]
		var w: float = tw[1]
		var h: float = tw[2]
		var p := c + basis.x * off.x + basis.z * off.z
		if t._too_close(p, TrackExtras._outer(t) + w + 6.0):
			continue
		var col := TributeScenery2._vary(t, Color(0.74, 0.7, 0.62), 0.06)
		var y := 0.0
		var ww := w
		var steps := 3 if h > 130.0 else 2
		for s in steps:
			var sh := h * (0.62 if s == 0 else 0.22)
			TrackExtras._box(t, st, p + Vector3.UP * (y + sh * 0.5), Vector3(ww, sh * 0.5, ww), basis, col)
			for fl in range(int(y) + 4, int(y + sh) - 2, 4):
				for face: float in [-1.0, 1.0]:
					t._box_st(fit, p + Vector3.UP * fl + basis.z * ((ww + 0.05) * face), Vector3(ww * 0.8, 0.35, 0.04), basis, Color(0.95, 0.85, 0.55) if (fl / 4) % 3 == 0 else Color(0.35, 0.45, 0.55))
			y += sh
			ww *= 0.72
		if h > 130.0:
			TrackExtras._cone(t, st, p + Vector3.UP * y, ww * 0.9, p + Vector3.UP * (y + 34.0), 4, Color(0.8, 0.8, 0.82), PI * 0.25)


# --- Lakeshore GP: the main grandstand and race control, the lakeside tower and pier -------------------

static func _lake_gp(t: Track) -> void:
	var d := t.definition
	var outer := TrackExtras._outer(t)
	var st := TrackExtras._st()
	var fit := t._fitting_st()
	TributeScenery._big_grandstand(t, st)
	TributeScenery._main_stand_roof(t, st)
	var n := t.samples.size()
	var placed: Array[Vector3] = []
	for k: int in [PIT_MID, -PIT_MID]:
		var i := posmod(k, n)
		var o := t._flat_out(i, d.pit_side)
		var p := t.samples[i] + o * (outer + Track.PIT_GAP + Track.PIT_DEPTH + 9.0)
		var basis := Basis.looking_at(-o, Vector3.UP)
		if not _fp_clear(t, p, 8.0, 7.0, basis, Track.PIT_GAP + Track.PIT_DEPTH + 1.0):
			continue
		p.y = TributeScenery2._ground_min(t, p, Vector3(8.0, 0.0, 7.0), basis) - 0.3
		_race_control(t, st, fit, p, basis)
		placed.append(Vector3(p.x, 12.0, p.z))
		break
	if d.sea:
		var spans := _all_straights(t, 0.002)
		if spans.size() >= 2:
			var s1: Vector2i = spans[0]
			var s2: Vector2i = spans[1]
			var g1 := posmod(s2.x - (s1.x + s1.y), n)
			var g2 := posmod(s1.x - (s2.x + s2.y), n)
			var mx1 := t.samples[(s1.x + s1.y / 2) % n].x
			var mx2 := t.samples[(s2.x + s2.y / 2) % n].x
			var anchor := 0
			if g1 < g2:
				anchor = s2.x if mx2 > mx1 else (s1.x + s1.y) % n
			else:
				anchor = s1.x if mx1 > mx2 else (s2.x + s2.y) % n
			var z0 := t.samples[anchor].z
			var shore := d.sea_shore_x
			for k in 40:
				var dz := (k / 2) * 12.0 * (1.0 if k % 2 == 0 else -1.0)
				var p := Vector3(shore - 15.0, 0.0, z0 + dz)
				if not TributeScenery2._clear(t, p, 9.0, placed):
					continue
				p.y = t.ground_height(p.x, p.z)
				_lake_tower(t, st, fit, p, shore)
				break
	TrackExtras._commit(t, "LakeLandmarks", st, Track.surface_material(CONCRETE, 4.0, true))


const PIT_MID := 4


## Race control above the pits: a glazed three-storey block with a viewing deck and a flag mast.
static func _race_control(t: Track, st: SurfaceTool, fit: SurfaceTool, p: Vector3, basis: Basis) -> void:
	var white := Color(0.9, 0.9, 0.88)
	TrackExtras._box(t, st, p + Vector3.UP * 6.0, Vector3(6.0, 6.0, 5.0), basis, white)
	TrackExtras._box(t, st, p + Vector3.UP * 14.0, Vector3(8.0, 2.0, 7.0), basis, Color(0.25, 0.3, 0.36))
	t._box_st(fit, p + Vector3.UP * 14.0 - basis.z * 7.05, Vector3(7.6, 1.5, 0.05), basis, Color(0.6, 0.8, 0.95))
	TrackExtras._box(t, st, p + Vector3.UP * 16.3, Vector3(8.6, 0.3, 7.6), basis, white)
	for fl in 3:
		t._box_st(st, p + Vector3.UP * (2.5 + fl * 3.6) - basis.z * 5.05, Vector3(5.2, 0.9, 0.05), basis, Color(0.3, 0.42, 0.52))
	TrackExtras._beam_box(t, st, p + Vector3.UP * 16.5, p + Vector3.UP * 26.0, Vector2(0.12, 0.12), Color(0.8, 0.8, 0.8))
	t._box_st(st, p + Vector3.UP * 25.0 + basis.x * 1.3, Vector3(1.2, 0.8, 0.04), basis, Color(0.1, 0.1, 0.1))
	t._box_st(st, p + Vector3.UP * 17.6 - basis.z * 7.4, Vector3(6.0, 1.0, 0.06), basis, Color(0.85, 0.15, 0.12))


## A white lookout tower on the shore with a round deck, and a timber pier out to a boathouse.
static func _lake_tower(t: Track, st: SurfaceTool, fit: SurfaceTool, p: Vector3, shore: float) -> void:
	var white := Color(0.92, 0.92, 0.9)
	t._prism(st, p, _round(10), 2.6, -1.0, 30.0, 0.85, white)
	t._prism(st, p, _round(14), 6.0, 30.0, 31.0, 1.0, white.darkened(0.08))
	t._prism(st, p, _round(14), 5.0, 31.0, 34.0, 1.0, Color(0.35, 0.5, 0.62))
	t._prism(st, p, _round(14), 6.4, 34.0, 34.8, 1.0, Color(0.8, 0.25, 0.18))
	TrackExtras._cone(t, st, p + Vector3.UP * 34.8, 6.4, p + Vector3.UP * 39.0, 10, Color(0.8, 0.25, 0.18))
	t._flare(p + Vector3.UP * 39.5, Color(1.0, 0.2, 0.15), 2.0)
	var wood := Color(0.5, 0.36, 0.22)
	var y := 1.1
	var x0 := shore - 6.0
	var x1 := shore + 46.0
	var pz := p.z + 12.0
	TrackExtras._box(t, st, Vector3((x0 + x1) * 0.5, y, pz), Vector3((x1 - x0) * 0.5, 0.2, 2.2), Basis.IDENTITY, wood)
	var x := x0
	while x <= x1:
		for e: float in [-2.0, 2.0]:
			TrackExtras._beam_box(t, st, Vector3(x, -2.0, pz + e), Vector3(x, y, pz + e), Vector2(0.2, 0.2), wood.darkened(0.3))
		x += 6.0
	var bc := Vector3(x1 + 7.0, 0.0, pz)
	TrackExtras._box(t, st, Vector3(bc.x, y, bc.z), Vector3(8.0, 0.25, 7.0), Basis.IDENTITY, wood)
	var walls := TrackExtras._st()
	var roofs := TrackExtras._st()
	t._house(walls, roofs, bc + Vector3.UP * (y + 0.2), Vector3(6.0, 2.4, 5.0), Basis(Vector3.UP, PI * 0.5), Color(0.66, 0.42, 0.28), true, Color(0.3, 0.35, 0.3))
	TrackExtras._commit(t, "Boathouse", walls, Track.surface_material(CONCRETE, 4.0, true))
	TrackExtras._commit(t, "BoathouseRoof", roofs, Track.surface_material(ROOF, 2.0, true))
	TributeScenery3._sailboat(t, st, st, Vector3(x1 + 4.0, 0.0, pz - 9.0), Basis(Vector3.UP, 0.3), 8.0)
