class_name TrackExtras
extends RefCounted
## Themed scenery sets for the fifth batch of tracks (TrackDefinition.extras), built after the
## shared scenery in the same procedural, flat-lit low-poly style: lit caverns, a derelict railway,
## a river mouth with a long arch bridge, an elevated night skyway and a beach resort. Everything is
## made of vertex-coloured quads on the shared surface material (or LowPoly materials), so the
## GT / PS1 / HD looks convert it like the rest of the scenery; lamps use the track's unlit light
## fittings, beams and flares.

const ROCK := "res://assets/env/granite.png"
const CONCRETE := "res://assets/env/concrete.png"
const GRAVEL := "res://assets/env/gravel.png"
const SAND := "res://assets/env/sand.png"
const LAMP := Color(1.0, 0.8, 0.5)


static func build(t: Track) -> void:
	var d := t.definition
	if d.tunnel_lamps:
		_cave_dressing(t)
	if not d.road_bridges.is_empty():
		_road_bridges(t)
	if not d.lakes.is_empty() and d.crater_radius <= 0.0:
		_level_water(t)
		_clear_water_trees(t)
	match d.extras:
		"caverns":
			_karst(t)
		"railway":
			_railway(t)
		"estuary":
			_boats(t)
			TributeScenery.natural_beach(t)
		"skyway":
			_skyway_signs(t)
			TributeScenery.night_streets(t)
			TributeScenery3.skyway_cover(t)
		"beach_resort":
			_beach_resort(t)
		_:
			TributeScenery.build(t)


# --- Helpers ---------------------------------------------------------------------------------------

static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _commit(t: Track, node_name: String, st: SurfaceTool, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else t).add_child(mi)
	return mi


static func _outer(t: Track) -> float:
	return t.half_width_total() + (Track.WALL_THICKNESS if t.definition.walls else 0.0)


## A box with every face in the same colour (flat-lit).
static func _box(t: Track, st: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, col: Color, bottom := false) -> void:
	var x := basis.x * half.x
	var y := basis.y * half.y
	var z := basis.z * half.z
	var p := [c - x - y - z, c + x - y - z, c + x - y + z, c - x - y + z, c - x + y - z, c + x + y - z, c + x + y + z, c - x + y + z]
	t._lit_quad(st, p[0], p[1], p[5], p[4], col, -basis.z)
	t._lit_quad(st, p[1], p[2], p[6], p[5], col * 0.92, basis.x)
	t._lit_quad(st, p[2], p[3], p[7], p[6], col, basis.z)
	t._lit_quad(st, p[3], p[0], p[4], p[7], col * 0.92, -basis.x)
	t._lit_quad(st, p[4], p[5], p[6], p[7], col, basis.y)
	if bottom:
		t._lit_quad(st, p[0], p[3], p[2], p[1], col * 0.7, -basis.y)


## A box between two points (a beam or post of the given half thickness).
static func _beam_box(t: Track, st: SurfaceTool, a: Vector3, b: Vector3, thick: Vector2, col: Color) -> void:
	var dir := b - a
	var len := dir.length()
	if len < 0.01:
		return
	var z := dir / len
	var up := Vector3.UP if absf(z.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	_box(t, st, (a + b) * 0.5, Vector3(thick.x, thick.y, len * 0.5), Basis(x, y, z), col, true)


## A cone or pyramid (tip up, or down when tip is below the base), `sides` faces.
static func _cone(t: Track, st: SurfaceTool, base: Vector3, radius: float, tip: Vector3, sides: int, col: Color, phase := 0.0) -> void:
	for k in sides:
		var a0 := TAU * k / sides + phase
		var a1 := TAU * (k + 1) / sides + phase
		var p0 := base + Vector3(cos(a0), 0, sin(a0)) * radius
		var p1 := base + Vector3(cos(a1), 0, sin(a1)) * radius
		var mid := (p0 + p1) * 0.5 - base
		t._tri_st(st, p0, p1, tip, col * (0.9 + 0.1 * cos(a0 * 2.0)), mid + (tip - base) * 0.2)


static func _basis_along(dir: Vector3) -> Basis:
	var f := Vector3(dir.x, 0.0, dir.z)
	if f.length_squared() < 1e-6:
		f = Vector3.FORWARD
	return Basis.looking_at(f.normalized(), Vector3.UP)


static func _label(t: Track, text: String, pos: Vector3, yaw: float, size: int, col: Color, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.outline_size = 0
	l.modulate = col
	l.shaded = not t._night()
	l.double_sided = false
	l.position = pos
	l.rotation.y = yaw
	(parent if parent else t).add_child(l)
	return l


## Every tunnel as (first sample, length in samples): the main one and the extra ones.
static func _tunnel_spans(t: Track) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if t.tunnel_length > 0:
		out.append(Vector2i(t.tunnel_start, t.tunnel_length))
	out.append_array(t.extra_tunnel_spans)
	return out


# --- Lit caverns ------------------------------------------------------------------------------------

## Inside every tunnel: warm lamps on alternate walls (unlit fittings, a glow on the rock and a pool
## of light on the road), hanging stalactites over the verges and lantern posts at both mouths.
static func _cave_dressing(t: Track) -> void:
	var n := t.samples.size()
	var inner := t.half_width_total() + Track.WALL_THICKNESS + 0.4
	var drips := _st()
	var fit := t._fitting_st()
	for span: Vector2i in _tunnel_spans(t):
		for k in range(3, span.y - 2, 5):
			var i := (span.x + k) % n
			var side := 1.0 if (k / 5) % 2 == 0 else -1.0
			var out := t._flat_out(i, side)
			var basis := _basis_along(t.tangents[i])
			var wall := t.samples[i] + out * (inner - 0.25) + Vector3.UP * 5.2
			t._box_st(fit, wall, Vector3(0.35, 0.22, 0.5), basis, Color(0.12, 0.1, 0.09))
			t._box_st(fit, wall - out * 0.3 + Vector3.DOWN * 0.18, Vector3(0.28, 0.05, 0.4), basis, LAMP)
			t._flare(wall - out * 0.5 + Vector3.DOWN * 0.25, LAMP.lightened(0.2), 3.0)
			# Glow washing the rock round the lamp, and a pool of light on the road below it.
			var ring := []
			for q in 10:
				var a := TAU * q / 10.0
				ring.append(wall - out * 0.1 + t.tangents[i] * cos(a) * 3.2 + Vector3.UP * sin(a) * 2.2)
			t._beam(wall - out * 0.15, ring, LAMP, 0.16, 0.0)
			var foot := t.samples[i] + out * (inner * 0.45) + t.ups[i] * 0.12
			var pool := []
			for q in 10:
				var a := TAU * q / 10.0
				pool.append(foot + (t.tangents[i] * cos(a) * 7.0 + t.rights[i] * sin(a) * 5.0))
			t._beam(foot + t.ups[i] * 0.05, pool, LAMP, 0.3, 0.0)
		# Stalactites over the verges, never over the road itself.
		for k in range(1, span.y, 2):
			var i := (span.x + k) % n
			for side in [-1.0, 1.0]:
				if t._rng.randf() < 0.45:
					continue
				var x: float = side * t._rng.randf_range(t.definition.road_width * 0.5 + 1.0, inner - 1.0)
				var h := Track.TUNNEL_SPRING + (Track.TUNNEL_HEIGHT - Track.TUNNEL_SPRING) * sqrt(maxf(1.0 - (x / inner) * (x / inner), 0.0))
				var top: Vector3 = t.samples[i] + t._flat_out(i, 1.0) * x + Vector3.UP * (h + 0.3)
				var len := t._rng.randf_range(0.8, 2.4)
				var tone := t._rng.randf_range(0.8, 1.1)
				_cone(t, drips, top, t._rng.randf_range(0.25, 0.6), top + Vector3.DOWN * len, 5, Color(0.3, 0.24, 0.19) * tone, t._rng.randf() * TAU)
		# Lantern posts at both mouths.
		for end: int in [0, span.y]:
			var i := (span.x + end) % n
			var away := -t.tangents[i] if end == 0 else t.tangents[i]
			for side in [-1.0, 1.0]:
				var base: Vector3 = t.samples[i] + t._flat_out(i, side) * (inner + 1.6) + away * 5.0
				base.y = t.samples[i].y - 0.6
				var b := _basis_along(away)
				t._box_st(fit, base + Vector3.UP * 2.6, Vector3(0.14, 3.2, 0.14), b, Color(0.22, 0.15, 0.1))
				t._box_st(fit, base + Vector3.UP * 5.9, Vector3(0.32, 0.4, 0.32), b, Color(0.14, 0.1, 0.08))
				t._box_st(fit, base + Vector3.UP * 5.9, Vector3(0.36, 0.26, 0.36), b, LAMP)
				t._flare(base + Vector3.UP * 5.9, LAMP, 3.4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_commit(t, "Stalactites", drips, mat)


## Karst country round the caverns: tall limestone towers with green caps, rock spurs and boulders.
static func _karst(t: Track) -> void:
	var st := _st()
	var green := _st()
	var outer := _outer(t)
	var rock := t.definition.scenery_color.lightened(0.45)
	var b := t._bounds(320.0)
	var made := 0
	var placed: Array[Vector3] = []
	for k in 900:
		if made >= 46:
			break
		var p := Vector3(t._rng.randf_range(b.position.x, b.end.x), 0.0, t._rng.randf_range(b.position.y, b.end.y))
		var r := t._rng.randf_range(16.0, 40.0)
		if t._too_close(p, outer + 45.0 + r):
			continue
		var crowded := false
		for q in placed:
			if Vector2(p.x - q.x, p.z - q.z).length() < r + q.y + 8.0:
				crowded = true
				break
		if crowded:
			continue
		placed.append(Vector3(p.x, r, p.z))
		var y0 := t.ground_height(p.x, p.z) - 2.0
		var h := t._rng.randf_range(1.5, 3.0) * r
		var shape := t._jagged(t._rng.randi_range(8, 10), 0.3)
		var c := rock * t._rng.randf_range(0.85, 1.05)
		c.a = 1.0
		# A rounded limestone tower (mogote): a wide foot, steep stepped flanks, a green cap.
		t._prism(st, p, shape, r * 1.2, y0, y0 + h * 0.3, 0.9, c.darkened(0.05))
		t._prism(st, p, shape, r * 1.08, y0 + h * 0.28, y0 + h * 0.62, 0.84, c)
		t._prism(st, p, shape, r * 0.9, y0 + h * 0.6, y0 + h * 0.84, 0.72, c.lightened(0.04))
		t._prism(green, p, shape, r * 0.66, y0 + h * 0.82, y0 + h, 0.4, Color(0.3, 0.45, 0.22) * t._rng.randf_range(0.85, 1.1))
		made += 1
	# Rocky spurs and boulders by the road.
	var n := t.samples.size()
	for i in range(0, n, 9):
		if t.in_tunnel(i, 8) or t._rng.randf() < 0.5:
			continue
		var side := 1.0 if t._rng.randf() < 0.5 else -1.0
		var p := t.samples[i] + t._flat_out(i, side) * (outer + t._rng.randf_range(6.0, 22.0) + t._embank_reach(t.samples[i].y))
		if t._too_close(p, outer + 5.0):
			continue
		var r := t._rng.randf_range(1.5, 4.5)
		p.y = t.ground_height(p.x, p.z) - 0.5
		t._prism(st, p, t._jagged(5, 0.35), r, p.y, p.y + r * t._rng.randf_range(0.8, 1.8), 0.55, rock * t._rng.randf_range(0.8, 1.0))
	_commit(t, "KarstTowers", st, Track.surface_material(ROCK, 18.0, true))
	_commit(t, "KarstCaps", green, Track.surface_material("res://assets/env/grass.png", 10.0, true))


# --- Bridges ----------------------------------------------------------------------------------------

static func _bridged(t: Track, i: int) -> bool:
	var s := t.samples[i]
	for rb in t.definition.road_bridges:
		if Vector2(s.x, s.z).distance_to(Vector2(rb.x, rb.y)) < rb.z:
			return true
	return false


## Bridges under the road_bridges stretches: a deck slab with side fascias, piers down to the ground
## and, by track theme, steel arches (river mouth), riveted girders (railway) or T-piers (skyway).
static func _road_bridges(t: Track) -> void:
	var n := t.samples.size()
	var style: String = {"railway": "girder", "estuary": "arch", "skyway": "skyway", "orchard_hills": "stone", "darkpine": "arch", "river_city": "arch", "day_expressway": "skyway"}.get(t.definition.extras, "concrete")
	var outer := _outer(t)
	var st := _st()
	var steel := _st()
	var deck_col := Color(0.62, 0.62, 0.6) if style != "girder" else Color(0.42, 0.3, 0.22)
	if style == "stone":
		deck_col = Color(0.8, 0.72, 0.58)
	var steel_col := Color(0.82, 0.84, 0.86) if style == "arch" else Color(0.45, 0.28, 0.18)
	# Runs of bridged samples (one closed run when the whole lap is bridged).
	var runs: Array[Vector2i] = []
	var all := true
	for i in n:
		if not _bridged(t, i):
			all = false
			break
	if all:
		runs.append(Vector2i(0, n))
	else:
		var i0 := 0
		while _bridged(t, i0):
			i0 += 1
		var k := 0
		while k < n:
			var i := (i0 + k) % n
			if _bridged(t, i):
				var len := 0
				while len < n and _bridged(t, (i + len) % n):
					len += 1
				runs.append(Vector2i(i, len))
				k += len
			else:
				k += 1
	var pier_gap := 36.0 if style == "skyway" else 30.0
	for run in runs:
		var since := pier_gap * 0.5
		for k in run.y + (0 if all else 1):
			var i := (run.x + k) % n
			var j := (i + 1) % n
			var ri := t._flat_out(i, 1.0) * outer
			var rj := t._flat_out(j, 1.0) * outer
			var si := t.samples[i] + Vector3.DOWN * 0.5
			var sj := t.samples[j] + Vector3.DOWN * 0.5
			var drop := Vector3.DOWN * (1.4 if style != "girder" else 2.2)
			if k < run.y or all:
				t._lit_quad(st, si - ri + drop, si + ri + drop, sj + rj + drop, sj - rj + drop, deck_col * 0.7, Vector3.DOWN)
				for side in [-1.0, 1.0]:
					var a: Vector3 = si + ri * side
					var bb: Vector3 = sj + rj * side
					t._lit_quad(steel if style == "girder" else st, a + Vector3.UP * 0.4, bb + Vector3.UP * 0.4, bb + drop, a + drop, steel_col if style == "girder" else deck_col, ri * side)
			since += t.samples[i].distance_to(t.samples[j])
			if since < pier_gap:
				continue
			since = 0.0
			var xo := t.definition.crossover
			if xo != Vector3.ZERO and Vector2(t.samples[i].x - xo.x, t.samples[i].z - xo.z).length() < outer + 10.0:
				continue
			var basis := _basis_along(t.tangents[i])
			var g := t.ground_height(t.samples[i].x, t.samples[i].z) - 1.0
			var top := t.samples[i].y - 0.5 + drop.y
			if top - g < 1.0:
				continue
			match style:
				"stone":
					pass
				"skyway":
					var c := t.samples[i]
					_box(t, st, Vector3(c.x, (top + g) * 0.5, c.z), Vector3(1.3, (top - g) * 0.5, 1.3), basis, Color(0.6, 0.6, 0.62))
					_box(t, st, Vector3(c.x, top - 0.7, c.z), Vector3(outer * 0.85, 0.7, 1.1), basis, Color(0.58, 0.58, 0.6))
				"girder":
					for side in [-1.0, 1.0]:
						var c: Vector3 = t.samples[i] + ri * side * 0.7
						_box(t, st, Vector3(c.x, (top + g) * 0.5, c.z), Vector3(1.6, (top - g) * 0.5, 2.2), basis, Color(0.5, 0.36, 0.28))
				_:
					for side in [-1.0, 1.0]:
						var c: Vector3 = t.samples[i] + ri * side * 0.55
						_box(t, st, Vector3(c.x, (top + g) * 0.5, c.z), Vector3(1.4, (top - g) * 0.5, 1.8), basis, Color(0.66, 0.66, 0.64))
					_box(t, st, t.samples[i] + Vector3.UP * (drop.y - 0.9), Vector3(outer * 0.8, 0.5, 1.4), basis, Color(0.6, 0.6, 0.58))
		if style == "arch" and not all:
			_arches(t, steel, run, outer, steel_col)
		if style == "girder" and not all:
			_truss(t, steel, run, outer, steel_col)
		if style == "stone" and not all:
			TributeScenery.stone_arches(t, st, run, outer)
	_commit(t, "RoadBridge", st, Track.surface_material(CONCRETE, 4.0, true))
	if style == "arch" or style == "girder":
		_commit(t, "BridgeSteel", steel, Track.surface_material(CONCRETE, 3.0, true))


## Two tied steel arches over the long river bridge, with hangers every few metres.
static func _arches(t: Track, st: SurfaceTool, run: Vector2i, outer: float, col: Color) -> void:
	var n := t.samples.size()
	var trim := int(run.y * 0.12)
	var a0 := run.x + trim
	var count := run.y - trim * 2
	if count < 20:
		return
	var span := t.distances[(a0 + count) % n] - t.distances[a0 % n]
	if span < 0.0:
		span += t.length
	var rise := clampf(span * 0.2, 18.0, 48.0)
	for side in [-1.0, 1.0]:
		var prev := Vector3.INF
		for k in range(0, count + 1, 2):
			var i := (a0 + k) % n
			var u := float(k) / count
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 0.4) + Vector3.UP * (0.6 + rise * 4.0 * u * (1.0 - u))
			if prev != Vector3.INF:
				_beam_box(t, st, prev, p, Vector2(0.7, 0.9), col)
			if k % 6 == 0 and k > 0 and k < count:
				var deck: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 0.4) + Vector3.UP * 0.6
				_beam_box(t, st, deck, p, Vector2(0.12, 0.12), col * 0.9)
			prev = p
	# Wind bracing across the top where the arches are high enough to clear the cars.
	for k in range(int(count * 0.25), int(count * 0.75), 8):
		var i := (a0 + k) % n
		var u := float(k) / count
		var h := 0.6 + rise * 4.0 * u * (1.0 - u)
		_beam_box(t, st, t.samples[i] + t._flat_out(i, -1.0) * (outer + 0.4) + Vector3.UP * h, t.samples[i] + t._flat_out(i, 1.0) * (outer + 0.4) + Vector3.UP * h, Vector2(0.3, 0.3), col)


## A rusty riveted through-truss along the railway's road bridge.
static func _truss(t: Track, st: SurfaceTool, run: Vector2i, outer: float, col: Color) -> void:
	var n := t.samples.size()
	var h := 5.0
	for side in [-1.0, 1.0]:
		var prev_top := Vector3.INF
		var prev_low := Vector3.INF
		for k in range(0, run.y + 1, 3):
			var i := (run.x + k) % n
			var low: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 0.35) + Vector3.UP * 0.4
			var top := low + Vector3.UP * h
			if prev_top != Vector3.INF:
				_beam_box(t, st, prev_top, top, Vector2(0.25, 0.3), col)
				_beam_box(t, st, prev_low, top, Vector2(0.12, 0.12), col * 0.9)
			_beam_box(t, st, low, top, Vector2(0.15, 0.15), col * 0.95)
			prev_top = top
			prev_low = low
	for k in range(0, run.y + 1, 6):
		var i := (run.x + k) % n
		_beam_box(t, st, t.samples[i] + t._flat_out(i, -1.0) * (outer + 0.35) + Vector3.UP * (h + 0.4),
			t.samples[i] + t._flat_out(i, 1.0) * (outer + 0.35) + Vector3.UP * (h + 0.4), Vector2(0.2, 0.2), col)


## Rivers and lagoons at ground level (the lakes list on a track without a crater): calm water
## discs over the sunken ground.
static func _level_water(t: Track) -> void:
	var st := _st()
	var lakes := t.definition.lakes
	var centre := Vector2.ZERO
	for l in lakes:
		centre += Vector2(l.x, l.y)
	centre /= lakes.size()
	for l in lakes:
		var segs := 24
		for s in segs:
			var a0 := TAU * s / segs
			var a1 := TAU * (s + 1) / segs
			for v in [Vector3(l.x, 0.18, l.y), Vector3(l.x + cos(a1) * l.z, 0.18, l.y + sin(a1) * l.z), Vector3(l.x + cos(a0) * l.z, 0.18, l.y + sin(a0) * l.z)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/track/lake.gdshader")
	mat.set_shader_parameter("water", t.definition.lake_colors[0] if t.definition.lake_colors.size() > 0 else Color(0.12, 0.36, 0.45))
	mat.set_shader_parameter("sky", t.definition.sky_horizon_color)
	mat.set_shader_parameter("centre", centre)
	mat.set_shader_parameter("radius", 5000.0)
	_commit(t, "RiverWater", st, mat)


## Sprite trees that the shared scenery stood in the river or lagoon are removed.
static func _clear_water_trees(t: Track) -> void:
	for c in t.get_children():
		if c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh:
			var mm := (c as MultiMeshInstance3D).multimesh
			for k in mm.instance_count:
				var xf := mm.get_instance_transform(k)
				if t._in_lake(xf.origin, 4.0):
					mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), xf.origin + Vector3.DOWN * 5.0))


## Small sailing boats and fishing boats on the sea and the lagoon.
static func _boats(t: Track) -> void:
	var st := _st()
	var d := t.definition
	var b := t._bounds(200.0)
	var spots: Array[Vector3] = []
	if d.sea:
		for k in 14:
			spots.append(Vector3(d.sea_shore_x + t._rng.randf_range(60.0, 700.0), 0.25, t._rng.randf_range(b.position.y, b.end.y)))
	for l in d.lakes:
		if l.z > 60.0 and t._rng.randf() < 0.7:
			spots.append(Vector3(l.x + t._rng.randf_range(-0.5, 0.5) * l.z, 0.18, l.y + t._rng.randf_range(-0.5, 0.5) * l.z))
	for p in spots:
		var basis := Basis(Vector3.UP, t._rng.randf() * TAU)
		var len := t._rng.randf_range(6.0, 11.0)
		var hull := Color(0.92, 0.92, 0.9) if t._rng.randf() < 0.6 else Color(0.2, 0.32, 0.6)
		_box(t, st, p + Vector3.UP * 0.5, Vector3(len * 0.18, 0.55, len * 0.5), basis, hull)
		_box(t, st, p + Vector3.UP * 1.1 + basis.z * len * 0.1, Vector3(len * 0.12, 0.3, len * 0.18), basis, Color(0.85, 0.82, 0.75))
		var mast := p + Vector3.UP * 1.0
		_beam_box(t, st, mast, mast + Vector3.UP * len * 1.1, Vector2(0.08, 0.08), Color(0.8, 0.78, 0.72))
		var sail: Color = [Color(0.97, 0.97, 0.95), Color(0.95, 0.85, 0.3), Color(0.85, 0.3, 0.25)][t._rng.randi() % 3]
		t._tri_st(st, mast + Vector3.UP * 0.6, mast + Vector3.UP * len * 1.05, mast + Vector3.UP * 0.6 - basis.z * len * 0.45, sail, basis.x)
		t._tri_st(st, mast + Vector3.UP * 0.6, mast - basis.z * len * 0.45 + Vector3.UP * 0.6, mast + Vector3.UP * len * 1.05, sail, -basis.x)
	_commit(t, "Boats", st, Track.surface_material(CONCRETE, 6.0, true))


# --- Derelict railway -------------------------------------------------------------------------------

const RUST := Color(0.5, 0.3, 0.2)
const SLEEPER := Color(0.3, 0.24, 0.19)
const BALLAST := Color(0.5, 0.47, 0.42)


## A rail line along a polyline of points: a ballast bed, sleepers and two rusty rails.
static func _rail_line(t: Track, bed: SurfaceTool, st: SurfaceTool, pts: Array[Vector3]) -> void:
	var gauge := 0.75
	var since := 0.0
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var f := b - a
		f.y = 0.0
		if f.length() < 0.01:
			continue
		var side := Vector3(-f.z, 0.0, f.x).normalized()
		t._lit_quad(bed, a - side * 1.8 + Vector3.UP * 0.06, b - side * 1.8 + Vector3.UP * 0.06, b + side * 1.8 + Vector3.UP * 0.06, a + side * 1.8 + Vector3.UP * 0.06, BALLAST, Vector3.UP)
		since += f.length()
		while since > 1.3:
			since -= 1.3
			var c := a.lerp(b, 1.0 - since / f.length()) + Vector3.UP * 0.12
			_box(t, st, c, Vector3(1.25, 0.07, 0.13), _basis_along(f), SLEEPER * t._rng.randf_range(0.8, 1.1))
		for s in [-1.0, 1.0]:
			var o: Vector3 = side * gauge * s + Vector3.UP * 0.26
			_beam_box(t, st, a + o, b + o, Vector2(0.06, 0.08), RUST)


## Points every 3 m from `from` along `dir` (flat), on the ground, until the line would come near
## the road (other than within `skip_near` m of the start) or reaches max_len.
static func _rail_path(t: Track, from: Vector3, dir: Vector3, max_len: float, clear: float, y := INF) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var d := 0.0
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	while d <= max_len:
		var p := from + dir * d
		p.y = t.ground_height(p.x, p.z) if y == INF else y
		if t._too_close(p, clear):
			break
		out.append(p)
		d += 3.0
	return out


static func _railway(t: Track) -> void:
	var n := t.samples.size()
	var outer := _outer(t)
	var bed := _st()
	var rails := _st()
	var bldg := _st()
	var fit := t._fitting_st()
	var sidings: Array = []
	# The yard: four sidings along the start straight on the right, a platform by the first.
	var side := 1.0
	var y0 := int(n * 0.02)
	var y1 := int(n * 0.16)
	for track_k in 4:
		var pts: Array[Vector3] = []
		for i in range(y0 + track_k * 4, y1 - track_k * 6):
			var off := outer + t._embank_reach(t.samples[i].y) + 10.0 + track_k * 5.0
			var p := t.samples[i] + t._flat_out(i, side) * off
			p.y = t.ground_height(p.x, p.z)
			if t._too_close(p, outer + 6.0):
				break
			pts.append(p)
		if pts.size() > 10:
			_rail_line(t, bed, rails, pts)
			sidings.append(pts)
			# Buffer stops at both ends.
			for e in [0, pts.size() - 1]:
				var f: Vector3 = pts[mini(e + 1, pts.size() - 1)] - pts[maxi(e - 1, 0)]
				_box(t, bldg, pts[e] + Vector3.UP * 0.7, Vector3(1.1, 0.7, 0.4), _basis_along(f), Color(0.55, 0.15, 0.12))
	if sidings.size() > 0:
		var first: Array = sidings[0]
		var a: Vector3 = first[int(first.size() * 0.2)]
		var b: Vector3 = first[int(first.size() * 0.55)]
		var f := b - a
		var basis := _basis_along(f)
		var toward := (t.samples[y0 + 10] - a)
		toward.y = 0.0
		var plat_side := -1.0 if toward.dot(basis.x) < 0.0 else 1.0
		var mid := (a + b) * 0.5 + basis.x * plat_side * 3.6
		var half_len := f.length() * 0.5
		_box(t, bldg, mid + Vector3.UP * 0.5, Vector3(2.4, 0.5, half_len), basis, Color(0.6, 0.58, 0.55))
		for q in range(-int(half_len / 8.0), int(half_len / 8.0) + 1):
			var post := mid + basis.z * q * 8.0
			_box(t, bldg, post + Vector3.UP * 2.8, Vector3(0.15, 1.9, 0.15), basis, Color(0.3, 0.35, 0.3))
		_box(t, bldg, mid + Vector3.UP * 4.8, Vector3(3.0, 0.15, half_len * 0.8), basis.rotated(basis.z, 0.08 * plat_side), Color(0.42, 0.45, 0.4))
		var sign_y := mid + Vector3.UP * 3.9 + basis.z * 4.0
		_box(t, bldg, sign_y, Vector3(0.08, 0.45, 2.6), basis, Color(0.12, 0.2, 0.42))
		for face in [1.0, -1.0]:
			var l := _label(t, "OLD JUNCTION", sign_y + basis.x * 0.1 * face, basis.get_euler().y + (PI * 0.5 if face > 0.0 else -PI * 0.5), 90, Color(0.9, 0.9, 0.88))
			l.pixel_size = 0.012
		# Abandoned wagons on the sidings, some off the rails.
		for s in range(1, sidings.size()):
			var pts: Array = sidings[s]
			var at := t._rng.randi_range(4, 12)
			while at < pts.size() - 6:
				var c: Vector3 = pts[at]
				var dir: Vector3 = pts[at + 3] - pts[at]
				var wb := _basis_along(dir)
				if t._rng.randf() < 0.25:
					wb = wb.rotated(wb.z, t._rng.randf_range(-0.12, 0.12)).rotated(Vector3.UP, t._rng.randf_range(-0.2, 0.2))
				_wagon(t, bldg, c, wb, t._rng.randi() % 3)
				at += t._rng.randi_range(5, 9) if t._rng.randf() < 0.6 else t._rng.randi_range(14, 24)
		# The engine shed beyond the yard, and a water tower beside it.
		var last: Array = sidings[sidings.size() - 1]
		var sc: Vector3 = last[int(last.size() * 0.6)]
		var sf: Vector3 = last[int(last.size() * 0.6) + 2] - sc
		var sb := _basis_along(sf)
		var away := sb.x * (1.0 if (sc - t.samples[y0 + 20]).dot(sb.x) > 0.0 else -1.0)
		var shed := sc + away * 22.0
		if not t._too_close(shed, outer + 18.0):
			_shed(t, bldg, shed, sb)
		var tower := sc + away * 10.0 - sb.z * 40.0
		if not t._too_close(tower, outer + 8.0):
			_water_tower(t, bldg, tower)
	# A branch line passing under the road bridge (both sides) and an old stone viaduct carrying a
	# line over the road further round.
	for rb in t.definition.road_bridges:
		var i := t.nearest_index(Vector3(rb.x, 0.0, rb.y))
		var across := t._flat_out(i, 1.0)
		var centre := Vector3(t.samples[i].x, 0.0, t.samples[i].z)
		for s in [-1.0, 1.0]:
			var pts := _rail_path(t, centre + across * s * 2.0, across * s, 260.0, outer + 6.0)
			if pts.is_empty():
				# The line starts under the bridge: skip the samples right beside it.
				pts = []
				var d := 0.0
				while d < 260.0:
					var p: Vector3 = centre + across * s * d
					p.y = t.ground_height(p.x, p.z)
					var near := false
					for q in t._samples_near(p, outer + 6.0):
						if absi(posmod(q - i + n / 2, n) - n / 2) > 25 and Vector2(t.samples[q].x - p.x, t.samples[q].z - p.z).length() < outer + 6.0 + t._embank_reach(t.samples[q].y):
							near = true
					if near:
						break
					pts.append(p)
					d += 3.0
			if pts.size() > 4:
				_rail_line(t, bed, rails, pts)
				if pts.size() > 30:
					_wagon(t, bldg, pts[pts.size() - 12], _basis_along(across), 0)
					_signal(t, bldg, fit, pts[12] + _basis_along(across).x * 2.6)
	var vi := int(n * 0.62)
	var best := vi
	for i in range(int(n * 0.55), int(n * 0.72)):
		if t.curvature[i] < t.curvature[best] and not t.in_tunnel(i, 10) and not _bridged(t, i):
			best = i
	_viaduct(t, bldg, bed, rails, best)
	# Signals along the yard.
	for s in sidings.size():
		var pts: Array = sidings[s]
		if pts.size() > 30 and s % 2 == 0:
			var p: Vector3 = pts[pts.size() - 8]
			var f2: Vector3 = pts[pts.size() - 6] - p
			_signal(t, bldg, fit, p + _basis_along(f2).x * 2.4)
	_commit(t, "Ballast", bed, Track.surface_material(GRAVEL, 3.0, true))
	_commit(t, "Rails", rails, Track.surface_material(CONCRETE, 2.0, true))
	_commit(t, "RailwayBuildings", bldg, Track.surface_material(CONCRETE, 3.0, true))


## A goods wagon (0 box van, 1 open wagon, 2 tank wagon) on a rail, rusty and faded.
static func _wagon(t: Track, st: SurfaceTool, c: Vector3, b: Basis, kind: int) -> void:
	var paint: Color = [Color(0.45, 0.22, 0.16), Color(0.32, 0.3, 0.26), Color(0.25, 0.3, 0.35), Color(0.5, 0.42, 0.25)][t._rng.randi() % 4]
	paint *= t._rng.randf_range(0.85, 1.05)
	paint.a = 1.0
	var base := c + Vector3.UP * 0.3
	for e in [-1.0, 1.0]:
		_box(t, st, base + (b * Vector3(0, 0.45, e * 3.6)), Vector3(1.0, 0.35, 0.9), b, Color(0.16, 0.14, 0.13))
	_box(t, st, base + (b * Vector3(0, 1.0, 0)), Vector3(1.35, 0.15, 5.4), b, Color(0.2, 0.17, 0.15))
	match kind:
		0:
			_box(t, st, base + (b * Vector3(0, 2.6, 0)), Vector3(1.4, 1.45, 5.2), b, paint)
			_box(t, st, base + (b * Vector3(0, 4.1, 0)), Vector3(1.3, 0.1, 5.1), b, paint * 0.8)
			_box(t, st, base + (b * Vector3(1.42, 2.5, 0)), Vector3(0.05, 1.1, 1.0), b, Color(0.12, 0.1, 0.09))
		1:
			_box(t, st, base + (b * Vector3(0, 1.8, 0)), Vector3(1.4, 0.65, 5.2), b, paint)
		_:
			var tank := base + Vector3.UP * 2.3
			for q in 6:
				var a0 := TAU * q / 6.0
				var a1 := TAU * (q + 1) / 6.0
				var p0 := (b * Vector3(cos(a0) * 1.3, sin(a0) * 1.3, 0))
				var p1 := (b * Vector3(cos(a1) * 1.3, sin(a1) * 1.3, 0))
				var zz := b.z * 5.0
				t._lit_quad(st, tank + p0 - zz, tank + p1 - zz, tank + p1 + zz, tank + p0 + zz, paint * (0.85 + 0.15 * sin(a0)), (p0 + p1))
			for e in [-1.0, 1.0]:
				var cap: Vector3 = tank + b.z * 5.0 * e
				for q in 6:
					t._tri_st(st, cap, cap + (b * Vector3(cos(TAU * q / 6.0) * 1.3, sin(TAU * q / 6.0) * 1.3, 0)), cap + (b * Vector3(cos(TAU * (q + 1) / 6.0) * 1.3, sin(TAU * (q + 1) / 6.0) * 1.3, 0)), paint * 0.8, b.z * e)


## A brick engine shed with a pitched, rusted roof, dark door openings and broken windows.
static func _shed(t: Track, st: SurfaceTool, c: Vector3, b: Basis) -> void:
	var g := t.ground_height(c.x, c.z)
	var half := Vector3(11.0, 4.5, 30.0)
	var brick := Color(0.55, 0.32, 0.24)
	var mid := Vector3(c.x, g + half.y, c.z)
	_box(t, st, mid, half, b, brick)
	var ridge := mid + Vector3.UP * (half.y + 3.5)
	var roof := Color(0.42, 0.26, 0.18)
	for s in [-1.0, 1.0]:
		var e0: Vector3 = mid + b.x * (half.x + 0.6) * s + Vector3.UP * (half.y - 0.2) - b.z * (half.z + 0.5)
		var e1: Vector3 = e0 + b.z * (half.z * 2.0 + 1.0)
		var r0 := ridge - b.z * (half.z + 0.5)
		var r1 := ridge + b.z * (half.z + 0.5)
		# A hole or two in the roof sheets.
		t._lit_quad(st, e0, e1, r1, r0, roof, Vector3.UP + b.x * s)
		t._lit_quad(st, e0 + b.z * 8.0 + Vector3.UP * 0.05, e0 + b.z * 14.0 + Vector3.UP * 0.05, r0 + b.z * 14.0 + (e0 - r0) * 0.5 + Vector3.UP * 0.05, r0 + b.z * 8.0 + (e0 - r0) * 0.5 + Vector3.UP * 0.05, Color(0.1, 0.08, 0.07), Vector3.UP + b.x * s)
	for e in [-1.0, 1.0]:
		var face: Vector3 = mid + b.z * (half.z + 0.02) * e
		t._tri_st(st, face + b.x * (half.x + 0.6) + Vector3.UP * (half.y - 0.2), face - b.x * (half.x + 0.6) + Vector3.UP * (half.y - 0.2), ridge + b.z * (half.z + 0.02) * e, brick * 0.95, b.z * e)
		for door in [-1.0, 1.0]:
			var dc: Vector3 = face + b.z * 0.03 * e + b.x * door * 5.0 + Vector3.DOWN * 0.9
			t._lit_quad(st, dc - b.x * 2.4 + Vector3.DOWN * 3.6, dc + b.x * 2.4 + Vector3.DOWN * 3.6, dc + b.x * 2.4 + Vector3.UP * 2.6, dc - b.x * 2.4 + Vector3.UP * 2.6, Color(0.07, 0.06, 0.06), b.z * e)
	for s in [-1.0, 1.0]:
		for w in range(-3, 4):
			var wc: Vector3 = mid + b.x * (half.x + 0.03) * s + b.z * w * 8.0 + Vector3.UP * 1.4
			var col := Color(0.08, 0.08, 0.09) if (w + 7) % 3 != 0 else Color(0.35, 0.42, 0.45)
			t._lit_quad(st, wc - b.z * 2.0 - Vector3.UP * 1.5, wc + b.z * 2.0 - Vector3.UP * 1.5, wc + b.z * 2.0 + Vector3.UP * 1.5, wc - b.z * 2.0 + Vector3.UP * 1.5, col, b.x * s)
	# A tall brick chimney at one end.
	var ch := mid + b.z * (half.z - 4.0) + b.x * (half.x - 2.0)
	_box(t, st, Vector3(ch.x, g + 11.0, ch.z), Vector3(1.0, 11.0, 1.0), b, brick * 0.9)


static func _water_tower(t: Track, st: SurfaceTool, c: Vector3) -> void:
	var g := t.ground_height(c.x, c.z)
	var steel := Color(0.34, 0.24, 0.18)
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var foot := Vector3(c.x + cos(a) * 3.4, g, c.z + sin(a) * 3.4)
		_beam_box(t, st, foot, Vector3(c.x + cos(a) * 2.6, g + 10.0, c.z + sin(a) * 2.6), Vector2(0.2, 0.2), steel)
	var shape := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1])
	t._prism(st, Vector3(c.x, 0, c.z), shape, 3.8, g + 10.0, g + 15.5, 1.0, Color(0.4, 0.3, 0.22))
	_cone(t, st, Vector3(c.x, g + 15.5, c.z), 4.1, Vector3(c.x, g + 17.5, c.z), 8, Color(0.3, 0.22, 0.17))


static func _signal(t: Track, st: SurfaceTool, fit: SurfaceTool, p: Vector3) -> void:
	var g := t.ground_height(p.x, p.z)
	var base := Vector3(p.x, g, p.z)
	_box(t, st, base + Vector3.UP * 3.5, Vector3(0.12, 3.5, 0.12), Basis.IDENTITY, Color(0.3, 0.3, 0.3))
	_box(t, st, base + Vector3.UP * 6.4 + Vector3.RIGHT * 0.6, Vector3(0.8, 0.12, 0.06), Basis.IDENTITY.rotated(Vector3.FORWARD, 0.6), Color(0.7, 0.15, 0.12))
	t._box_st(fit, base + Vector3.UP * 6.9, Vector3(0.18, 0.18, 0.18), Basis.IDENTITY, Color(0.9, 0.2, 0.1))


## A stone railway viaduct crossing over the road at sample i: a big arch over the road, smaller
## arches beyond, a rail on top with a stranded van, and earth ramps at both ends.
static func _viaduct(t: Track, st: SurfaceTool, bed: SurfaceTool, rails: SurfaceTool, i: int) -> void:
	var outer := _outer(t)
	var across := t._flat_out(i, 1.0)
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var c := Vector3(t.samples[i].x, t.samples[i].y, t.samples[i].z)
	var deck := c.y + 10.0
	var half_w := 3.2
	var stone := Color(0.56, 0.52, 0.46)
	var reach := 0.0
	while reach < 140.0:
		var p := c + across * (reach + 4.0)
		var q := c - across * (reach + 4.0)
		var near := false
		for s in [p, q]:
			for k in t._samples_near(s, outer + 4.0):
				if absi(posmod(k - i + t.samples.size() / 2, t.samples.size()) - t.samples.size() / 2) > 30:
					near = true
		if near:
			break
		reach += 4.0
	if reach < outer + 12.0:
		return
	# Columns of stone: the opening over the road is one wide arch; beyond it, piers every 12 m.
	var x := -reach
	var piers: Array[float] = []
	piers.append(-reach)
	var main_half := outer + 2.0
	var xx := -main_half
	while xx - 12.0 > -reach:
		xx -= 12.0
		piers.append(xx)
	piers.append(-main_half)
	piers.append(main_half)
	xx = main_half
	while xx + 12.0 < reach:
		xx += 12.0
		piers.append(xx)
	piers.append(reach)
	piers.sort()
	for k in piers.size():
		var px: float = piers[k]
		var pc := c + across * px
		var g := t.ground_height(pc.x, pc.z) - 1.0 if absf(px) > main_half + 1.0 else c.y - 0.6
		_box(t, st, Vector3(pc.x, (deck + g) * 0.5, pc.z), Vector3(1.4, (deck - g) * 0.5, half_w), _basis_along(across), stone * t._rng.randf_range(0.92, 1.04))
		if k == piers.size() - 1:
			break
		var nx: float = piers[k + 1]
		var span := nx - px - 2.8
		var spring := c.y + (4.0 if span > 20.0 else 0.0)
		if absf(px + nx) > 1.0 or span < 20.0:
			spring = maxf(t.ground_height(pc.x, pc.z) + 3.0, c.y - 2.0)
		# Spandrel and arch soffit as strips across the span.
		var steps := 8
		for s in steps:
			var u0 := float(s) / steps
			var u1 := float(s + 1) / steps
			var ax0 := px + 1.4 + span * u0
			var ax1 := px + 1.4 + span * u1
			var r := span * 0.5
			var h0 := spring + minf(r, deck - 1.5 - spring) * sqrt(maxf(1.0 - pow((u0 - 0.5) * 2.0, 2.0), 0.0))
			var h1 := spring + minf(r, deck - 1.5 - spring) * sqrt(maxf(1.0 - pow((u1 - 0.5) * 2.0, 2.0), 0.0))
			for e in [-1.0, 1.0]:
				var a0: Vector3 = c + across * ax0 + along * half_w * e
				var a1: Vector3 = c + across * ax1 + along * half_w * e
				t._lit_quad(st, Vector3(a0.x, h0, a0.z), Vector3(a1.x, h1, a1.z), Vector3(a1.x, deck, a1.z), Vector3(a0.x, deck, a0.z), stone, along * e)
			var l0 := c + across * ax0 - along * half_w
			var r0 := c + across * ax0 + along * half_w
			var l1 := c + across * ax1 - along * half_w
			var r1 := c + across * ax1 + along * half_w
			t._lit_quad(st, Vector3(l0.x, h0, l0.z), Vector3(r0.x, h0, r0.z), Vector3(r1.x, h1, r1.z), Vector3(l1.x, h1, l1.z), stone * 0.6, Vector3.DOWN)
	# Deck, parapets, the rail and earth ramps down from both ends.
	var d0 := c - across * reach
	var d1 := c + across * reach
	_box(t, st, Vector3(c.x, deck + 0.3, c.z), Vector3(reach + 1.4, 0.3, half_w + 0.3), Basis(across, Vector3.UP, across.cross(Vector3.UP).normalized()), stone * 0.9)
	for e in [-1.0, 1.0]:
		var pc: Vector3 = c + along * (half_w + 0.1) * e
		_box(t, st, Vector3(pc.x, deck + 1.1, pc.z), Vector3(reach + 1.4, 0.5, 0.25), Basis(across, Vector3.UP, across.cross(Vector3.UP).normalized()), stone * 0.95)
	var rail: Array[Vector3] = []
	for k in int(reach * 2.0 / 3.0) + 1:
		rail.append(Vector3(d0.x, deck + 0.6, d0.z).lerp(Vector3(d1.x, deck + 0.6, d1.z), float(k) / int(reach * 2.0 / 3.0)))
	_rail_line(t, bed, rails, rail)
	_wagon(t, st, c + across * (reach * 0.5) + Vector3.UP * (deck + 0.3 - c.y), Basis(across.cross(Vector3.UP).normalized(), Vector3.UP, across).rotated(Vector3.UP, 0.0), 0)
	for e in [-1.0, 1.0]:
		var end: Vector3 = c + across * (reach + 1.4) * e
		var g := t.ground_height(end.x, end.z)
		var far: Vector3 = end + across * e * (deck - g) * 1.8
		for s in [-1.0, 1.0]:
			var o: Vector3 = along * (half_w + 2.0) * s
			t._lit_quad(st, Vector3(end.x, deck + 0.6, end.z) + o * 0.6, Vector3(end.x, g - 1.0, end.z) + o * 1.6, Vector3(far.x, g - 1.0, far.z) + o * 1.6, Vector3(far.x, g - 0.5, far.z) + o * 0.6, Color(0.45, 0.42, 0.3), o + Vector3.UP)
		t._lit_quad(st, Vector3(end.x, deck + 0.6, end.z) - along * (half_w + 1.2), Vector3(end.x, deck + 0.6, end.z) + along * (half_w + 1.2), Vector3(far.x, g - 0.5, far.z) + along * (half_w + 1.2), Vector3(far.x, g - 0.5, far.z) - along * (half_w + 1.2), Color(0.47, 0.44, 0.32), Vector3.UP)


# --- Night skyway -----------------------------------------------------------------------------------

const PLACES := [["CENTRO", "PORTO NOVO"], ["AEROPORTO", "RING 2"], ["MARINA", "EXIT 14"], ["ESTAÇÃO", "PARQUE"],
	["NORTE", "SUL"], ["PONTE", "DOCAS"], ["ALTO", "BAIXA"], ["ZONA 7", "FEIRA"]]


## Big green direction boards on steel gantries across the skyway, lit at night, with made-up
## destinations and arrows.
static func _skyway_signs(t: Track) -> void:
	var n := t.samples.size()
	var outer := _outer(t)
	var fit := t._fitting_st()
	var k := int(n * 0.06)
	var place := 0
	while k < n - 40:
		if t.curvature[k] < 0.006 and not t.in_tunnel(k, 20):
			var holder := Node3D.new()
			holder.name = "SkywaySign%d" % place
			var b := _basis_along(t.tangents[k])
			holder.transform = Transform3D(b, t.samples[k])
			t.add_child(holder)
			var half := outer + 0.6
			for x in [-half, half]:
				LowPoly.box(holder, Vector3(0.6, 9.0, 0.6), Vector3(x, 4.0, 0.0), LowPoly.material(Color(0.5, 0.52, 0.55)))
			LowPoly.box(holder, Vector3(half * 2.0, 0.5, 0.5), Vector3(0, 8.4, 0), LowPoly.material(Color(0.5, 0.52, 0.55)))
			var names: Array = PLACES[place % PLACES.size()]
			for s in 2:
				var x := (-1.0 if s == 0 else 1.0) * half * 0.48
				var board := LowPoly.box(holder, Vector3(half * 0.88, 2.6, 0.2), Vector3(x, 7.0, 0.35), t._sign_mat(Color(0.05, 0.36, 0.2)))
				board.name = "Board%d" % s
				var l := _label(t, "%s %s" % [names[s], "←" if s == 0 else "→"], Vector3(x, 7.2, 0.47), 0.0, 120, Color(0.95, 0.97, 0.95), holder)
				l.pixel_size = 0.011
				_label(t, ["EXIT %d" % (place + 3), "KM %d" % (2 + place * 3)][s], Vector3(x, 6.25, 0.47), 0.0, 64, Color(0.95, 0.95, 0.6), holder).pixel_size = 0.011
				if t._night():
					t._board_spots(holder.transform * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.45)), half * 0.8, 5.6, 2.6, 0.0)
			place += 1
			k += 120
		else:
			k += 6
	# Streets below the skyway: rows of sodium lamps at ground level.
	for i in range(0, n, 12):
		for side in [-1.0, 1.0]:
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (outer + 16.0)
			p.y = 0.0
			if t._too_close(p, outer + 10.0):
				continue
			t._box_st(fit, p + Vector3.UP * 3.0, Vector3(0.1, 3.0, 0.1), Basis.IDENTITY, Color(0.12, 0.12, 0.14))
			t._box_st(fit, p + Vector3.UP * 6.1, Vector3(0.3, 0.1, 0.2), Basis.IDENTITY, Color(1.0, 0.62, 0.25))
			t._flare(p + Vector3.UP * 5.9, Color(1.0, 0.62, 0.3), 3.0)
			var pool := []
			for q in 8:
				var a := TAU * q / 8.0
				pool.append(p + Vector3(cos(a) * 7.0, 0.08, sin(a) * 7.0))
			t._beam(p + Vector3.UP * 5.8, pool, Color(1.0, 0.6, 0.3), 0.1, 0.02)
	# A line of marker lights along the tops of the barriers.
	for i in range(0, n, 6):
		if t.in_tunnel(i, 2):
			continue
		for side in [-1.0, 1.0]:
			var p: Vector3 = t.samples[i] + t._flat_out(i, side) * (t.half_width_total() + Track.WALL_THICKNESS * 0.5) + Vector3.UP * (t.definition.wall_height + 0.05)
			t._box_st(fit, p, Vector3(0.12, 0.06, 0.12), Basis.IDENTITY, Color(0.4, 0.7, 1.0) if side > 0.0 else Color(1.0, 0.55, 0.25))


# --- Beach resort -----------------------------------------------------------------------------------

## The beach side of the coastal straight: a boardwalk on posts along the sand, striped umbrellas
## with loungers, painted beach huts, lifeguard towers, sand dunes with grass, and white resort
## hotels with balconies inland.
static func _beach_resort(t: Track) -> void:
	var d := t.definition
	var st := _st()
	var wood := _st()
	var dunes := _st()
	var b := t._bounds(0.0)
	var outer := _outer(t)
	var shore := d.sea_shore_x
	# Boardwalk: planks every metre along z, raised on posts, with a rail on the sea side.
	var bx := shore - 34.0
	var z0 := b.position.y - 60.0
	var z1 := b.end.y + 60.0
	var z := z0
	var segs: Array = []
	var cur: Array = []
	while z < z1:
		var p := Vector3(bx, 1.1, z)
		if t._too_close(p, outer + 3.0):
			if cur.size() > 1:
				segs.append(cur)
			cur = []
		else:
			cur.append(z)
		z += 4.0
	if cur.size() > 1:
		segs.append(cur)
	for sg in segs:
		var za: float = sg[0]
		var zb: float = sg[sg.size() - 1]
		_box(t, wood, Vector3(bx, 1.1, (za + zb) * 0.5), Vector3(2.2, 0.12, (zb - za) * 0.5), Basis.IDENTITY, Color(0.62, 0.46, 0.3))
		var zz := za
		while zz <= zb:
			for s in [-1.0, 1.0]:
				_box(t, wood, Vector3(bx + s * 2.0, 0.5, zz), Vector3(0.12, 0.6, 0.12), Basis.IDENTITY, Color(0.4, 0.3, 0.2))
			_box(t, wood, Vector3(bx + 2.1, 1.7, zz), Vector3(0.06, 0.5, 0.06), Basis.IDENTITY, Color(0.9, 0.9, 0.88))
			zz += 4.0
		_box(t, wood, Vector3(bx + 2.1, 2.2, (za + zb) * 0.5), Vector3(0.06, 0.06, (zb - za) * 0.5), Basis.IDENTITY, Color(0.92, 0.92, 0.9))
	# Umbrellas and loungers on the sand between the boardwalk and the sea.
	var stripes := [Color(0.9, 0.2, 0.2), Color(0.15, 0.4, 0.85), Color(0.98, 0.8, 0.15), Color(0.15, 0.65, 0.45), Color(0.95, 0.5, 0.15)]
	z = z0
	while z < z1:
		z += t._rng.randf_range(7.0, 16.0)
		var p := Vector3(shore - t._rng.randf_range(10.0, 26.0), 0.0, z)
		if t._too_close(p, outer + 3.0):
			continue
		var col: Color = stripes[t._rng.randi() % stripes.size()]
		_beam_box(t, st, p, p + Vector3.UP * 2.6, Vector2(0.05, 0.05), Color(0.9, 0.9, 0.88))
		for q in 8:
			var a0 := TAU * q / 8.0
			var a1 := TAU * (q + 1) / 8.0
			t._tri_st(st, p + Vector3.UP * 2.9, p + Vector3(cos(a0) * 1.9, 2.2, sin(a0) * 1.9), p + Vector3(cos(a1) * 1.9, 2.2, sin(a1) * 1.9), col if q % 2 == 0 else Color(0.97, 0.97, 0.95), Vector3.UP)
		for s in [-1.0, 1.0]:
			if t._rng.randf() < 0.7:
				_box(t, st, p + Vector3(s * 1.2, 0.25, 1.5), Vector3(0.35, 0.12, 0.95), Basis.IDENTITY, Color(0.95, 0.95, 0.92) if t._rng.randf() < 0.5 else col.lightened(0.3))
	# Beach huts in a row and lifeguard towers.
	var hut_cols := [Color(0.95, 0.45, 0.4), Color(0.4, 0.65, 0.95), Color(0.98, 0.85, 0.35), Color(0.5, 0.85, 0.6), Color(0.97, 0.97, 0.95)]
	z = z0 + 40.0
	var hut_n := 0
	while z < z1 - 40.0:
		var p := Vector3(shore - 42.0, 0.0, z)
		if not t._too_close(p, outer + 4.0):
			var c: Color = hut_cols[hut_n % hut_cols.size()]
			_box(t, st, p + Vector3.UP * 1.4, Vector3(1.4, 1.4, 1.3), Basis.IDENTITY, c)
			_box(t, st, p + Vector3(1.42, 1.2, 0), Vector3(0.04, 0.95, 0.6), Basis.IDENTITY, Color(0.2, 0.18, 0.18))
			t._lit_quad(st, p + Vector3(-1.6, 2.8, -1.5), p + Vector3(0, 3.8, -1.5), p + Vector3(0, 3.8, 1.5), p + Vector3(-1.6, 2.8, 1.5), Color(0.95, 0.95, 0.93), Vector3(-1, 1, 0))
			t._lit_quad(st, p + Vector3(0, 3.8, -1.5), p + Vector3(1.6, 2.8, -1.5), p + Vector3(1.6, 2.8, 1.5), p + Vector3(0, 3.8, 1.5), Color(0.95, 0.95, 0.93), Vector3(1, 1, 0))
			hut_n += 1
		z += 4.0 if hut_n % 8 != 0 else 60.0
	z = z0 + 120.0
	while z < z1:
		var p := Vector3(shore - 8.0, 0.0, z)
		if not t._too_close(p, outer + 3.0):
			for q in 4:
				var o := Vector3(1.0 if q % 2 == 0 else -1.0, 0.0, 1.0 if q < 2 else -1.0)
				_beam_box(t, wood, p + o * 1.2, p + o * 0.9 + Vector3.UP * 3.0, Vector2(0.1, 0.1), Color(0.92, 0.92, 0.9))
			_box(t, st, p + Vector3.UP * 4.0, Vector3(1.4, 1.0, 1.4), Basis.IDENTITY, Color(0.95, 0.95, 0.93))
			_box(t, st, p + Vector3.UP * 5.15, Vector3(1.7, 0.15, 1.7), Basis.IDENTITY, Color(0.85, 0.2, 0.15))
			_beam_box(t, st, p + Vector3(1.5, 5.2, 1.5), p + Vector3(1.5, 8.0, 1.5), Vector2(0.05, 0.05), Color(0.9, 0.9, 0.9))
			t._lit_quad(st, p + Vector3(1.5, 8.0, 1.5), p + Vector3(1.5, 7.2, 1.5), p + Vector3(1.5, 7.2, 2.7), p + Vector3(1.5, 8.0, 2.7), Color(0.9, 0.15, 0.1), Vector3.RIGHT)
		z += 260.0
	# Dunes: soft sand mounds on both sides of the road, with tufts of marram grass.
	var tufts: Array[Transform3D] = []
	var tuft_tints := PackedColorArray()
	var area := t._bounds(160.0)
	var made := 0
	for k in 1400:
		if made >= 120:
			break
		var p := Vector3(t._rng.randf_range(area.position.x, area.end.x), 0.0, t._rng.randf_range(area.position.y, area.end.y))
		var r := t._rng.randf_range(10.0, 26.0)
		if t._in_sea(p, 50.0 + r) or t._too_close(p, outer + 6.0 + r):
			continue
		var y0 := t.ground_height(p.x, p.z) - 0.6
		var h := r * t._rng.randf_range(0.18, 0.32)
		var shape := t._jagged(7, 0.25)
		t._prism(dunes, p, shape, r, y0, y0 + h * 0.6, 0.62, Color(0.96, 0.88, 0.68) * t._rng.randf_range(0.94, 1.03))
		t._prism(dunes, p, shape, r * 0.62, y0 + h * 0.58, y0 + h, 0.45, Color(0.98, 0.9, 0.7))
		for q in 3:
			var a := t._rng.randf() * TAU
			var tp := p + Vector3(cos(a), 0, sin(a)) * r * t._rng.randf_range(0.3, 0.8)
			tp.y = y0 + h * 0.5
			var s := t._rng.randf_range(1.2, 2.0)
			tufts.append(Transform3D(Basis.from_scale(Vector3(s, s * 0.8, 1.0)), tp))
			tuft_tints.append(Color(0.85, 0.9, 0.6))
		made += 1
	t._sprites("DuneGrass", "res://assets/env/shrub.png", Vector2(1.0, 1.0), tufts, tuft_tints)
	# Resort hotels inland: white blocks, rows of balconies, blue glass and a roof sign.
	var placed: Array[Vector3] = []
	var hotel := 0
	for k in 600:
		if hotel >= 9:
			break
		var p := Vector3(t._rng.randf_range(area.position.x, shore - 120.0), 0.0, t._rng.randf_range(area.position.y, area.end.y))
		var half := Vector3(t._rng.randf_range(12.0, 22.0), t._rng.randf_range(9.0, 22.0), t._rng.randf_range(6.0, 9.0))
		if t._too_close(p, outer + 30.0 + half.x):
			continue
		var crowded := false
		for q in placed:
			if Vector2(p.x - q.x, p.z - q.z).length() < half.x + q.y + 12.0:
				crowded = true
				break
		if crowded:
			continue
		placed.append(Vector3(p.x, half.x, p.z))
		var to_sea := Basis.looking_at(Vector3(1, 0, 0), Vector3.UP) if p.x < shore else Basis.IDENTITY
		var g := t.ground_height(p.x, p.z) - 0.5
		var c := Vector3(p.x, g + half.y, p.z)
		_box(t, st, c, half, to_sea, Color(0.96, 0.95, 0.92))
		var floors := int(half.y * 2.0 / 3.2)
		for f in floors:
			var y := g + 1.6 + f * 3.2
			for e in [-1.0, 1.0]:
				var face: Vector3 = Vector3(c.x, y, c.z) + to_sea.z * (half.z + 0.05) * e
				t._lit_quad(st, face - to_sea.x * (half.x - 1.0), face + to_sea.x * (half.x - 1.0), face + to_sea.x * (half.x - 1.0) + Vector3.UP * 1.6, face - to_sea.x * (half.x - 1.0) + Vector3.UP * 1.6, Color(0.35, 0.55, 0.7), to_sea.z * e)
				_box(t, st, face + to_sea.z * 0.7 * e + Vector3.DOWN * 0.1, Vector3(half.x - 0.6, 0.1, 0.7), to_sea, Color(0.92, 0.92, 0.9))
		var accent: Color = [Color(0.95, 0.6, 0.45), Color(0.4, 0.75, 0.85), Color(0.98, 0.8, 0.4)][hotel % 3]
		_box(t, st, c + Vector3.UP * (half.y + 0.4), Vector3(half.x * 0.4, 0.4, half.z * 0.8), to_sea, accent)
		hotel += 1
	_commit(t, "BeachResort", st, Track.surface_material(CONCRETE, 6.0, true))
	_commit(t, "Boardwalk", wood, Track.surface_material(CONCRETE, 3.0, true))
	_commit(t, "Dunes", dunes, Track.surface_material(SAND, 8.0, true, Color(1.0, 0.97, 0.9)))
