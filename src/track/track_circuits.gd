class_name TrackCircuits
extends RefCounted
## Landmarks of the real-circuit reproductions (TrackDefinition.circuit_set, D-014), built after the
## shared scenery in the same flat-lit low-poly style: the figure-eight crossover, a big wheel behind
## the paddock, a footbridge, a snow-capped volcano on the horizon, a road bridge over the forest
## circuit, the harbour, yachts, casino and tunnel hotel of the street circuit, and the arch
## footbridge over the endurance circuit's hill. No real names,
## logos or sponsors: plain shapes and colours only.

const CONCRETE := "res://assets/env/concrete.png"
const STEEL := Color(0.78, 0.8, 0.82)


static func build(t: Track) -> void:
	match t.definition.circuit_set:
		"suzuka":
			_crossover_bridge(t)
			_big_wheel(t, _mark(t, 0, 0.03))
		"tsukuba":
			_footbridge(t, _mark(t, 0, 0.55), Color(0.86, 0.86, 0.84), Color(0.2, 0.36, 0.62))
		"fuji":
			_volcano(t)
		"nords":
			_road_overbridge(t, _mark(t, 0, 0.38))
		"monaco":
			_harbour(t)
			_casino(t, _mark(t, 0, 0.27))
			_tunnel_hotel(t)
		"lake_gp", "crossover":
			_crossover_bridge(t)
		"monza":
			_road_overbridge(t, _mark(t, 0, 0.6))
		"sarthe":
			_footbridge(t, _mark(t, 0, 0.048), Color(0.9, 0.9, 0.88), Color(0.86, 0.86, 0.84))
		# "silverstone", "interlagos", "daytona", "glen", "willow", "rbr": layout, terrain and
		# scenery only (the set still switches on the real-circuit ground rules in ground_reach).


## Sample index of landmark k (a fraction of the lap; mirrored on the reversed layout).
static func _mark(t: Track, k: int, fallback: float) -> int:
	var d := t.definition
	var f := d.circuit_marks[k] if k < d.circuit_marks.size() else fallback
	if d.reversed:
		f = 1.0 - f
	return clampi(int(f * t.samples.size()), 0, t.samples.size() - 1)


## Ground under the real circuits: the nearest road sets the height (no bias towards high roads),
## and at a figure-eight crossover the terrain takes its height from the lower road, so the stretch
## of the upper road near the crossing is left out when the ground looks for the nearest road.
static func ground_reach(t: Track, pts: PackedVector2Array, reach: PackedFloat32Array) -> PackedFloat32Array:
	if t.definition.circuit_set == "":
		return reach
	if t.definition.terrain_follows_road:
		# Where the ground follows the road it takes the height of the truly nearest road: on these
		# steep real circuits a higher road must not win the cells right beside a lower one.
		# A lower road even wins a little further out, so the steep slope up to a road above starts
		# clear of the lower road's barriers (the terrain cells are 24 m wide).
		for k in pts.size():
			reach[k] -= maxf(t.samples[k * 3].y, 0.0) * (Track.EMBANK_SLOPE + 0.6)
	var c := t.definition.crossover
	if c == Vector3.ZERO:
		return reach
	var at := Vector2(c.x, c.z)
	var low := _crossover_low(t)
	for k in pts.size():
		if pts[k].distance_to(at) < 75.0 and t.samples[k * 3].y > low + 4.0:
			reach[k] = -1.0e9
	return reach


const CROSSOVER_SPAN := 27.0


## True for samples of the upper road on the crossover bridge (no embankment under them).
static func on_crossover(t: Track, i: int) -> bool:
	var c := t.definition.crossover
	var s := t.samples[i]
	return Vector2(s.x - c.x, s.z - c.z).length() < CROSSOVER_SPAN and s.y > _crossover_low(t) + 4.0


## Height of the lower road where the two roads cross.
static func _crossover_low(t: Track) -> float:
	if t.has_meta("crossover_low"):
		return t.get_meta("crossover_low")
	var c := t.definition.crossover
	var low := INF
	for s in t.samples:
		if Vector2(s.x - c.x, s.z - c.z).length() < 30.0:
			low = minf(low, s.y)
	t.set_meta("crossover_low", low)
	return low


## The crossover bridge: a concrete deck under the upper road with fascias, and two abutment walls
## standing just outside the lower road's barriers, carrying it.
static func _crossover_bridge(t: Track) -> void:
	var c := t.definition.crossover
	var st := _st()
	var n := t.samples.size()
	var outer := TrackExtras._outer(t)
	var deck := Color(0.7, 0.7, 0.68)
	var low_i := -1
	var up_i := -1
	var low := _crossover_low(t)
	for i in n:
		var s := t.samples[i]
		var d := Vector2(s.x - c.x, s.z - c.z).length()
		if d > 40.0:
			continue
		if s.y < low + 4.0:
			if low_i < 0 or d < Vector2(t.samples[low_i].x - c.x, t.samples[low_i].z - c.z).length():
				low_i = i
		elif up_i < 0 or d < Vector2(t.samples[up_i].x - c.x, t.samples[up_i].z - c.z).length():
			up_i = i
	if low_i < 0 or up_i < 0:
		return
	for i in n:
		if not on_crossover(t, i):
			continue
		var j := (i + 1) % n
		var ri := t._flat_out(i, 1.0) * outer
		var rj := t._flat_out(j, 1.0) * outer
		var si := t.samples[i] + Vector3.DOWN * 0.3
		var sj := t.samples[j] + Vector3.DOWN * 0.3
		var drop := Vector3.DOWN * 1.6
		t._lit_quad(st, si - ri + drop, si + ri + drop, sj + rj + drop, sj - rj + drop, deck * 0.7, Vector3.DOWN)
		for side in [-1.0, 1.0]:
			var a: Vector3 = si + ri * side
			var b: Vector3 = sj + rj * side
			t._lit_quad(st, a + Vector3.UP * 0.2, b + Vector3.UP * 0.2, b + drop, a + drop, deck, ri * side)
	# Abutments along the lower road, outside its barriers, up to the deck.
	var up := t.samples[up_i]
	var lo := t.samples[low_i]
	var lb := _flat_basis(t, low_i)
	var cross_sin := absf(t.tangents[low_i].normalized().cross(t.tangents[up_i].normalized()).y)
	var half_len := outer / maxf(cross_sin, 0.35) + 3.0
	var deck_bottom := up.y - 1.9
	for side in [-1.0, 1.0]:
		var foot := lo + t._flat_out(low_i, side) * (outer + 1.4)
		var g := t.ground_height(foot.x, foot.z) - 1.0
		_box(t, st, Vector3(foot.x, (g + deck_bottom) * 0.5, foot.z), Vector3(1.2, (deck_bottom - g) * 0.5, half_len), lb, deck * 0.9)
	_commit(t, "CrossoverBridge", st, Track.surface_material(CONCRETE, 4.0, true))


# --- Helpers ---------------------------------------------------------------------------------------

static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _commit(t: Track, node_name: String, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(mi)
	return mi


static func _box(t: Track, st: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, col: Color) -> void:
	TrackExtras._box(t, st, c, half, basis, col, true)


static func _beam(t: Track, st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	TrackExtras._beam_box(t, st, a, b, Vector2(r, r), col)


static func _flat_basis(t: Track, i: int) -> Basis:
	return TrackExtras._basis_along(t.tangents[i])


static func _side_away_from_pits(t: Track) -> float:
	return -signf(t.definition.pit_side) if t.definition.pit_building else 1.0


# --- Big wheel (figure-eight circuit) -------------------------------------------------------------

## A 50 m amusement-park wheel standing behind the grandstands on the far side of the main straight.
static func _big_wheel(t: Track, i: int) -> void:
	var st := _st()
	var side := _side_away_from_pits(t)
	var outer := TrackExtras._outer(t)
	var across := t._flat_out(i, side)
	var base := t.samples[i] + across * (outer + 150.0)
	for k in 30:
		if not t._too_close(base, outer + 40.0):
			break
		base += across * 10.0
	base.y = t.ground_height(base.x, base.z) - 0.5
	var radius := 25.0
	var hub := base + Vector3.UP * (radius + 6.0)
	# The wheel faces the straight (its plane holds the tangent direction).
	var along := Vector3(t.tangents[i].x, 0.0, t.tangents[i].z).normalized()
	var axle := along.cross(Vector3.UP).normalized()
	var segs := 28
	var white := Color(0.95, 0.95, 0.93)
	var cabins := [Color(0.85, 0.25, 0.22), Color(0.95, 0.8, 0.2), Color(0.25, 0.5, 0.85), Color(0.3, 0.7, 0.35)]
	for face in [-1.2, 1.2]:
		for k in segs:
			var a0 := TAU * k / segs
			var a1 := TAU * (k + 1) / segs
			var p0: Vector3 = hub + axle * face + (along * cos(a0) + Vector3.UP * sin(a0)) * radius
			var p1: Vector3 = hub + axle * face + (along * cos(a1) + Vector3.UP * sin(a1)) * radius
			_beam(t, st, p0, p1, 0.35, white)
			if k % 2 == 0:
				_beam(t, st, hub + axle * face, p0, 0.12, white)
	for k in segs:
		var a := TAU * k / segs
		var rim: Vector3 = hub + (along * cos(a) + Vector3.UP * sin(a)) * radius
		_beam(t, st, rim - axle * 1.2, rim + axle * 1.2, 0.15, white)
		if k % 2 == 0:
			_box(t, st, rim + Vector3.DOWN * 1.6, Vector3(1.1, 1.1, 1.1), Basis.looking_at(axle, Vector3.UP), cabins[(k / 2) % cabins.size()])
	_beam(t, st, hub - axle * 2.0, hub + axle * 2.0, 0.6, STEEL)
	for face in [-1.0, 1.0]:
		for leg in [-1.0, 1.0]:
			_beam(t, st, hub + axle * 1.8 * face, base + axle * 9.0 * face + along * 12.0 * leg, 0.55, STEEL)
	_box(t, st, base + Vector3.UP * 1.5, Vector3(6.0, 1.5, 4.0), Basis.looking_at(axle, Vector3.UP), Color(0.7, 0.7, 0.68))
	_commit(t, "BigWheel", st, Track.surface_material(CONCRETE, 6.0, true))


# --- Footbridge (club circuit) --------------------------------------------------------------------

## A spectator footbridge on an arch across the track (plain, no branding).
static func _footbridge(t: Track, i: int, deck_col: Color, arch_col: Color) -> void:
	var st := _st()
	var basis := _flat_basis(t, i)
	var half := TrackExtras._outer(t) + 2.0
	var c := t.samples[i]
	var right := basis.x
	var deck_y := 6.5
	for x in [-half, half]:
		var foot: Vector3 = c + right * x
		var g := t.ground_height(foot.x, foot.z) - 0.5
		_box(t, st, Vector3(foot.x, (g + c.y + deck_y) * 0.5, foot.z), Vector3(1.4, (c.y + deck_y - g) * 0.5, 2.0), basis, deck_col * 0.9)
		# stairs down the outside
		var out: Vector3 = foot + right * signf(x) * 4.0
		_beam(t, st, foot + Vector3.UP * (c.y + deck_y - foot.y), Vector3(out.x, g, out.z) + basis.z * 6.0, 0.9, deck_col * 0.85)
	_box(t, st, c + Vector3.UP * deck_y, Vector3(half, 0.45, 1.8), basis, deck_col)
	for z in [-1.7, 1.7]:
		_box(t, st, c + Vector3.UP * (deck_y + 1.0) + basis.z * z, Vector3(half, 0.55, 0.08), basis, arch_col)
	# shallow arch under the deck
	var segs := 12
	for k in segs:
		var u0 := -1.0 + 2.0 * k / segs
		var u1 := -1.0 + 2.0 * (k + 1) / segs
		var a: Vector3 = c + right * (u0 * half) + Vector3.UP * (deck_y - 0.4 - 1.6 * u0 * u0)
		var b: Vector3 = c + right * (u1 * half) + Vector3.UP * (deck_y - 0.4 - 1.6 * u1 * u1)
		for z in [-1.5, 1.5]:
			_beam(t, st, a + basis.z * z, b + basis.z * z, 0.3, arch_col)
	_commit(t, "Footbridge", st, Track.surface_material(CONCRETE, 6.0, true))


# --- Volcano on the horizon (speedway) ------------------------------------------------------------

## The great snow-capped volcano to the west, far beyond the circuit, with a long gentle skirt.
static func _volcano(t: Track) -> void:
	var st := _st()
	var b := t._bounds(0.0)
	var centre := Vector3(b.get_center().x, 0.0, b.get_center().y)
	var peak := centre + Vector3(-5200.0, 0.0, -600.0)
	var h := 1500.0
	var sides := 36
	var skirt := Color(0.26, 0.33, 0.46)
	var rock := Color(0.22, 0.26, 0.36)
	var snow := Color(0.96, 0.97, 1.0)
	# Concave profile: rings from the foot to the crater rim.
	var rings := [[3600.0, -80.0, skirt], [2300.0, h * 0.28, skirt], [1300.0, h * 0.6, rock], [760.0, h * 0.82, snow], [260.0, h, snow]]
	for r in rings.size() - 1:
		var r0: float = rings[r][0]
		var y0: float = rings[r][1]
		var r1: float = rings[r + 1][0]
		var y1: float = rings[r + 1][1]
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var w0 := 1.0 + 0.04 * sin(a0 * 5.0) if r >= 2 else 1.0
			var w1 := 1.0 + 0.04 * sin(a1 * 5.0) if r >= 2 else 1.0
			var p0 := peak + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p1 := peak + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var q0 := peak + Vector3(cos(a0) * r1 * w0, y1, sin(a0) * r1 * w0)
			var q1 := peak + Vector3(cos(a1) * r1 * w1, y1, sin(a1) * r1 * w1)
			var col: Color = rings[r + 1][2]
			if r == 2:
				# ragged snow line: snow streaks down every other face
				col = snow if (k * 7) % 5 < 2 else rock
			t._lit_quad(st, p0, p1, q1, q0, col, Vector3(cos(a0), 0.6, sin(a0)))
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		t._tri_st(st, peak + Vector3(cos(a0) * 260.0, h, sin(a0) * 260.0), peak + Vector3(cos(a1) * 260.0, h, sin(a1) * 260.0), peak + Vector3(0, h - 60.0, 0), snow * 0.85, Vector3.UP)
	# Far beyond the fog: its own material without fog, the colours already faded towards the haze.
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
uniform vec3 haze;
uniform vec3 sun_dir;
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float light = 0.72 + 0.28 * max(dot(n, normalize(sun_dir)), 0.0);
	ALBEDO = mix(COLOR.rgb * light, haze, 0.3);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var hz := t.definition.sky_horizon_color
	mat.set_shader_parameter("haze", Vector3(hz.r, hz.g, hz.b))
	mat.set_shader_parameter("sun_dir", Vector3(0.5, 0.8, 0.2))
	var mi := _commit(t, "Volcano", st, mat)
	mi.extra_cull_margin = 8000.0


# --- Road bridge over the forest circuit ----------------------------------------------------------

## A high road bridge carried over the circuit at the bottom of the valley: a deck on two tall piers
## either side of the track, with parapets.
static func _road_overbridge(t: Track, i: int) -> void:
	var st := _st()
	var basis := _flat_basis(t, i)
	var c := t.samples[i]
	var half := TrackExtras._outer(t) + 14.0
	var deck_y := 11.0
	var stone := Color(0.64, 0.62, 0.58)
	var span := half + 60.0
	_box(t, st, c + Vector3.UP * deck_y, Vector3(span, 0.8, 5.0), basis, stone)
	for z in [-4.8, 4.8]:
		_box(t, st, c + Vector3.UP * (deck_y + 1.2) + basis.z * z, Vector3(span, 0.5, 0.25), basis, stone * 1.05)
	for x in [-half, half, -half - 30.0, half + 30.0]:
		var foot: Vector3 = c + basis.x * x
		var g := t.ground_height(foot.x, foot.z) - 2.0
		var top := c.y + deck_y
		if top - g < 1.0:
			continue
		_box(t, st, Vector3(foot.x, (g + top) * 0.5, foot.z), Vector3(1.6, (top - g) * 0.5, 4.2), basis, stone * 0.9)
	# abutments down to the hillside at both ends
	for x in [-span, span]:
		var foot: Vector3 = c + basis.x * x
		var g := t.ground_height(foot.x, foot.z) - 2.0
		var top := c.y + deck_y
		if top > g:
			_box(t, st, Vector3(foot.x, (g + top) * 0.5, foot.z), Vector3(3.0, (top - g) * 0.5 + 0.5, 5.2), basis, stone * 0.85)
	_commit(t, "RoadOverbridge", st, Track.surface_material(CONCRETE, 6.0, true))


# --- Street circuit by the harbour -----------------------------------------------------------------

## Harbour water in the basin beside the track, moored yachts and a quay edge; sprite trees standing
## in the water are taken away.
static func _harbour(t: Track) -> void:
	var d := t.definition
	if d.lakes.is_empty():
		return
	TrackExtras._level_water(t)
	TrackExtras._clear_water_trees(t)
	var st := _st()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var placed: Array[Vector3] = []
	for l in d.lakes:
		var count := int(clampf(l.z / 14.0, 2.0, 12.0))
		for k in count:
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.15, 0.85) * l.z
			var p := Vector3(l.x + cos(a) * r, 0.18, l.y + sin(a) * r)
			var ok := true
			for q in placed:
				if Vector2(p.x - q.x, p.z - q.z).length() < 22.0:
					ok = false
					break
			if not ok or t._too_close(p, TrackExtras._outer(t) + 10.0):
				continue
			placed.append(p)
			_yacht(t, st, p, Basis(Vector3.UP, rng.randf() * TAU), rng.randf_range(16.0, 38.0), rng)
	_commit(t, "Yachts", st, Track.surface_material(CONCRETE, 6.0, true))


static func _yacht(t: Track, st: SurfaceTool, p: Vector3, b: Basis, len: float, rng: RandomNumberGenerator) -> void:
	var white := Color(0.97, 0.97, 0.95)
	var beam := len * 0.11 + 1.2
	var hull := white if rng.randf() < 0.75 else Color(0.14, 0.2, 0.36)
	_box(t, st, p + Vector3.UP * 0.9, Vector3(beam, 1.1, len * 0.42), b, hull)
	TrackExtras._cone(t, st, p + Vector3.UP * 0.9 - b.z * len * 0.42, beam, p + Vector3.UP * 1.6 - b.z * len * 0.6, 4, hull, PI * 0.25)
	_box(t, st, p + Vector3.UP * 2.6 + b.z * len * 0.06, Vector3(beam * 0.8, 0.7, len * 0.26), b, white)
	_box(t, st, p + Vector3.UP * 2.75 + b.z * len * 0.06, Vector3(beam * 0.82, 0.25, len * 0.18), b, Color(0.12, 0.16, 0.22))
	if len > 26.0:
		_box(t, st, p + Vector3.UP * 3.9 + b.z * len * 0.1, Vector3(beam * 0.6, 0.6, len * 0.14), b, white)
	if rng.randf() < 0.3:
		var mast := p + Vector3.UP * 2.0
		_beam(t, st, mast, mast + Vector3.UP * len * 0.9, 0.12, Color(0.85, 0.85, 0.82))


## The casino square: a cream palace with a central dome and corner turrets, gardens in front, on the
## outside of the square.
static func _casino(t: Track, i: int) -> void:
	var st := _st()
	var outer := TrackExtras._outer(t)
	var basis := _flat_basis(t, i)
	var side := 1.0
	var best := -1.0
	for s in [-1.0, 1.0]:
		var p := t.samples[i] + t._flat_out(i, s) * (outer + 40.0)
		var clear := 0.0
		while clear < 120.0 and not t._too_close(p + t._flat_out(i, s) * clear, outer + 6.0):
			clear += 10.0
		if clear > best:
			best = clear
			side = s
	var across := t._flat_out(i, side)
	var c := t.samples[i] + across * (outer + 62.0)
	c.y = t.ground_height(c.x, c.z) - 0.5
	var face := Basis.looking_at(-across, Vector3.UP)
	var cream := Color(0.93, 0.86, 0.7)
	var roof := Color(0.42, 0.52, 0.46)
	_box(t, st, c + Vector3.UP * 8.0, Vector3(26.0, 8.0, 12.0), face, cream)
	_box(t, st, c + Vector3.UP * 16.6, Vector3(26.5, 0.6, 12.5), face, cream * 0.92)
	TrackExtras._cone(t, st, c + Vector3.UP * 17.0, 9.0, c + Vector3.UP * 30.0, 12, roof)
	for x in [-24.0, 24.0]:
		var tc: Vector3 = c + face.x * x - face.z * 8.0
		_box(t, st, tc + Vector3.UP * 11.0, Vector3(3.2, 11.0, 3.2), face, cream * 1.02)
		TrackExtras._cone(t, st, tc + Vector3.UP * 22.0, 3.6, tc + Vector3.UP * 29.0, 8, roof)
	# arcade of windows along the front
	for k in 9:
		var x := -20.0 + k * 5.0
		_box(t, st, c + face.x * x - face.z * 12.1 + Vector3.UP * 5.0, Vector3(1.4, 2.6, 0.15), face, Color(0.3, 0.26, 0.22))
	# gardens: a low green lawn and a fountain between the palace and the road
	var g := c - face.z * 32.0
	_box(t, st, g + Vector3.UP * 0.3, Vector3(22.0, 0.3, 16.0), face, Color(0.3, 0.52, 0.26))
	_box(t, st, g + Vector3.UP * 0.8, Vector3(2.5, 0.5, 2.5), face, Color(0.6, 0.72, 0.8))
	_commit(t, "CasinoPalace", st, Track.surface_material(CONCRETE, 6.0, true))


## A grand hotel block built over the tunnel, with rows of balconies facing the sea.
static func _tunnel_hotel(t: Track) -> void:
	if t.tunnel_length <= 0:
		return
	var st := _st()
	var n := t.samples.size()
	var mid := (t.tunnel_start + t.tunnel_length / 2) % n
	var basis := _flat_basis(t, mid)
	var c := t.samples[mid]
	var len := t.tunnel_length * Track.SPACING * 0.45
	var top := c.y + Track.TUNNEL_HEIGHT + 2.0
	var white := Color(0.92, 0.9, 0.84)
	_box(t, st, Vector3(c.x, top + 14.0, c.z), Vector3(26.0, 14.0, len), basis, white)
	for k in 8:
		var y := top + 3.0 + k * 3.4
		for s in [-1.0, 1.0]:
			_box(t, st, Vector3(c.x, y, c.z) + basis.x * 26.4 * s, Vector3(0.6, 0.35, len * 0.96), basis, white * 0.86)
			_box(t, st, Vector3(c.x, y + 1.4, c.z) + basis.x * 26.1 * s, Vector3(0.3, 1.0, len * 0.94), basis, Color(0.32, 0.42, 0.5))
	_box(t, st, Vector3(c.x, top + 28.6, c.z), Vector3(27.0, 0.6, len + 1.0), basis, white * 0.8)
	_commit(t, "TunnelHotel", st, Track.surface_material(CONCRETE, 6.0, true))
