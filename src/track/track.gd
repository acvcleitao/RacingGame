class_name Track
extends Node3D
## Builds a drivable track from a TrackDefinition: road, kerbs, run-off shoulders, barriers,
## embankments down to the ground, start/finish line and scenery. Also answers questions about
## positions on the track (progress, lateral offset, reset points, grid slots).

const SPACING := 3.0
const EMBANK_SLOPE := 1.6
const LIFT := 0.03
const WALL_THICKNESS := 0.6
## Kerbs rise this much towards their outer edge.
const KERB_RISE := 0.07
const SHOULDER_STRIPS := 4
const TERRAIN_CELL := 24.0

## Height of the Azores glen waterfall (m).
const FALL_DROP := 56.0
var _fall_frame_cache: Array = []
var definition: TrackDefinition
var samples: PackedVector3Array = PackedVector3Array()
var tangents: PackedVector3Array = PackedVector3Array()
var rights: PackedVector3Array = PackedVector3Array()
var ups: PackedVector3Array = PackedVector3Array()
var bank_signed: PackedFloat32Array = PackedFloat32Array()
var curvature: PackedFloat32Array = PackedFloat32Array()
var distances: PackedFloat32Array = PackedFloat32Array()
var checkpoint_indices: PackedInt32Array = PackedInt32Array()
## Checkpoint numbers that end a timed sector (2 or 3 sectors a lap; the line ends the last one).
var sector_checkpoints: PackedInt32Array = PackedInt32Array()
var length: float = 0.0
var spawn_transform: Transform3D

var _bank_mag: PackedFloat32Array = PackedFloat32Array()
## Samples where a stone arch spans the street (medieval towns).
var arch_samples: PackedInt32Array = PackedInt32Array()
## Road width multiplier per sample (see TrackDefinition.width_scale).
var _wscale: PackedFloat32Array = PackedFloat32Array()
var _inner_sign: PackedFloat32Array = PackedFloat32Array()
var _inner_limit: PackedFloat32Array = PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _relief := FastNoiseLite.new()
var _terrain_origin := Vector2.ZERO
var _terrain_size := Vector2i.ZERO
var _terrain_h := PackedFloat32Array()
## Grandstand stretches: [first sample, sample count, side].
var _stands: Array = []
## Stretches kept clear for buildings (pits): same format as _stands.
var _blocked: Array = []
var _racing_line: RacingLine

static var _materials: Dictionary = {}

## Fictional trackside sponsors: [name, board colour, text colour].
const SPONSORS := [
	["VELOX OIL", Color(0.62, 0.12, 0.11), Color(0.85, 0.85, 0.82)],
	["KESTREL TYRES", Color(0.08, 0.08, 0.1), Color(0.78, 0.65, 0.15)],
	["NOVA FUEL", Color(0.12, 0.22, 0.45), Color(0.85, 0.85, 0.82)],
	["ZENITH BRAKES", Color(0.8, 0.8, 0.78), Color(0.55, 0.12, 0.1)],
	["RAPIDA", Color(0.75, 0.6, 0.15), Color(0.1, 0.1, 0.1)],
	["SUNRISE COLA", Color(0.66, 0.35, 0.12), Color(0.85, 0.85, 0.82)],
	["ORBITAL SPARK", Color(0.12, 0.35, 0.24), Color(0.85, 0.85, 0.82)],
]


func _ready() -> void:
	assert(definition != null, "Track needs a definition")
	_rng.seed = hash(definition.display_name)
	_relief.seed = _rng.seed
	_relief.frequency = 0.035
	_sample()
	_frames()
	_build_ground()
	_build_surfaces()
	_build_rubber()
	_build_start_line()
	_build_scenery()
	_build_night_extras()
	if definition.street_lights:
		_collect_glints()
	for k in definition.checkpoints:
		checkpoint_indices.append(int(float(k) * samples.size() / definition.checkpoints))
	var sectors := 3 if length >= 2500.0 else 2
	for j in range(1, sectors):
		var k := clampi(roundi(float(definition.checkpoints) * j / sectors), 1, definition.checkpoints - 1)
		if not sector_checkpoints.has(k):
			sector_checkpoints.append(k)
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


## Road width multiplier at sample i (1 on constant-width tracks).
func width_scale_at(i: int) -> float:
	return _wscale[i] if i < _wscale.size() else 1.0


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
		var w1 := definition.width_scale[i] if i < definition.width_scale.size() else 1.0
		var w2 := definition.width_scale[(i + 1) % n] if (i + 1) % n < definition.width_scale.size() else 1.0
		var steps := maxi(2, int(p1.distance_to(p2) / SPACING))
		for s in steps:
			var t := float(s) / steps
			var pt := _catmull_rom(p0, p1, p2, p3, t)
			# The curve can overshoot in height next to hills, sinking flat road below the ground;
			# keep elevation between the two control points it joins.
			pt.y = clampf(pt.y, minf(p1.y, p2.y), maxf(p1.y, p2.y))
			samples.append(pt)
			_bank_mag.append(lerpf(b1, b2, t))
			_wscale.append(lerpf(w1, w2, t * t * (3.0 - 2.0 * t)))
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
	# Crater tracks have lake basins below zero: the fallback ground sits under them.
	var base_y := -9.0 if definition.crater_radius > 0.0 else 0.0
	shape.position = Vector3(0, base_y - 1.0, 0)
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(4000, 4000)
	mi.mesh = plane
	mi.position.y = base_y
	mi.material_override = surface_material_std(definition.ground_texture, 8.0, false, definition.ground_color)
	body.add_child(mi)
	add_child(body)
	_build_terrain()


## Point on the banked cross-section. On the inside of tight corners, offsets are capped so run-off


## Rubber laid down by earlier races, painted once onto the asphalt: a darker groove along the
## racing line, heavy braking streaks before corners and a few sliding arcs at corner exits.
func _build_rubber() -> void:
	var line := racing_line()
	var n := samples.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_road := definition.road_width * 0.5 - 0.3
	var noise := FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.02
	# Groove: two wheel tracks plus a wide faint band, darker where the noise says so.
	for band in [[-0.8, 0.55, 0.16], [0.8, 0.55, 0.16], [0.0, 2.6, 0.07]]:
		for i in n:
			var j := (i + 1) % n
			var a0: float = clampf(0.5 + noise.get_noise_1d(i * 3.0 + band[0] * 50.0) * 0.9, 0.0, 1.0) * band[2]
			var a1: float = clampf(0.5 + noise.get_noise_1d(j * 3.0 + band[0] * 50.0) * 0.9, 0.0, 1.0) * band[2]
			var o0: float = clampf(line.offsets[i] + band[0], -half_road, half_road)
			var o1: float = clampf(line.offsets[j] + band[0], -half_road, half_road)
			_rubber_quad(st, i, j, o0, o1, band[1], a0, a1)
	# Braking zones: where a grip-limited speed plan has to slow down for the corner ahead.
	var grip := 1.3 * Vehicle.GRAVITY
	var plan := PackedFloat32Array()
	plan.resize(n)
	for i in n:
		plan[i] = minf(sqrt(grip / maxf(line.curvature[i], 0.0005)), 90.0)
	var corner := plan.duplicate()
	for _round in 2:
		for k in range(n - 1, -1, -1):
			plan[k] = minf(plan[k], sqrt(plan[(k + 1) % n] * plan[(k + 1) % n] + 2.0 * 8.0 * line.step[k]))
	for i in n:
		var braking := plan[i] < corner[i] - 1.0 and plan[(i + 1) % n] < plan[i]
		if not braking or _rng.randf() > 0.12:
			continue
		var length := _rng.randi_range(4, 14)
		for s in _rng.randi_range(2, 4):
			var off := line.offsets[i] + _rng.randf_range(-1.1, 1.1)
			var alpha := _rng.randf_range(0.18, 0.38)
			var drift := _rng.randf_range(-0.04, 0.04)
			for k in length:
				var a := (i + k) % n
				var b := (a + 1) % n
				var fade0 := alpha * sin(PI * float(k) / length)
				var fade1 := alpha * sin(PI * float(k + 1) / length)
				_rubber_quad(st, a, b, clampf(off + drift * k, -half_road, half_road), clampf(off + drift * (k + 1), -half_road, half_road), 0.26, fade0, fade1)
	# Sliding arcs after the tightest corners.
	for i in n:
		if line.curvature[i] < 0.02 or _rng.randf() > 0.05:
			continue
		var length := _rng.randi_range(5, 10)
		var start := line.offsets[i]
		var sweep := _rng.randf_range(1.5, 3.5) * (-1.0 if line.offsets[i] > 0.0 else 1.0)
		for w in [-0.75, 0.75]:
			for k in length:
				var a := (i + k) % n
				var b := (a + 1) % n
				var t0 := float(k) / length
				var t1 := float(k + 1) / length
				var o0 := clampf(start + w + sweep * t0 * t0, -half_road, half_road)
				var o1 := clampf(start + w + sweep * t1 * t1, -half_road, half_road)
				_rubber_quad(st, a, b, o0, o1, 0.24, 0.3 * sin(PI * t0), 0.3 * sin(PI * t1))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Rubber"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _rubber_quad(st: SurfaceTool, i: int, j: int, o0: float, o1: float, width: float, a0: float, a1: float) -> void:
	var h := width * 0.5
	var c0 := Color(0.03, 0.03, 0.035, a0)
	var c1 := Color(0.03, 0.03, 0.035, a1)
	var p := [_point(i, o0 - h, 0.012), _point(i, o0 + h, 0.012), _point(j, o1 + h, 0.012), _point(j, o1 - h, 0.012)]
	for idx in [0, 2, 1, 0, 3, 2]:
		st.set_color(c0 if idx < 2 else c1)
		st.add_vertex(p[idx])
## and barriers never fold back across the road.
func _point(i: int, offset: float, height: float = 0.0) -> Vector3:
	offset *= _wscale[i]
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
	var line_white := Color(0.78, 0.78, 0.76) if definition.scenery != "deep_forest" else Color(0.55, 0.56, 0.52)
	# M16 (D-056) GT look: road, edge lines and kerbs carry textures laid along the track.
	var gt := GameSettings.gt_style and not d.town_edge and d.road_surface == Surface.TARMAC
	var gt2 := gt and GameSettings.gt_iter >= 2
	var lines := _Builder.new()
	for i in n:
		var j := (i + 1) % n
		var vi := distances[i]
		var vj := vi + samples[i].distance_to(samples[j])
		if gt:
			_gt_strips(road, lines, kerbs, i, j, vi, vj, road_half, kerb_out)
		else:
			road.quad(_point(i, -road_half), _point(j, -road_half), _point(j, road_half), _point(i, road_half), d.road_color, ups[i])
		# Edge lines
		if not d.town_edge and not gt and d.road_surface == Surface.TARMAC:
			road.quad(_point(i, -road_half, 0.005), _point(j, -road_half, 0.005), _point(j, -road_half + 0.25, 0.005), _point(i, -road_half + 0.25, 0.005), line_white, ups[i])
			road.quad(_point(i, road_half - 0.25, 0.005), _point(j, road_half - 0.25, 0.005), _point(j, road_half, 0.005), _point(i, road_half, 0.005), line_white, ups[i])
		var kc := Color(0.6, 0.15, 0.13) if (i / 2) % 2 == 0 else Color(0.78, 0.78, 0.76)
		if definition.scenery == "deep_forest":
			# Weathered, damp kerbs: no bright white glowing in the dark forest.
			kc = Color(0.42, 0.13, 0.11) if (i / 2) % 2 == 0 else Color(0.5, 0.52, 0.48)
		if d.town_edge:
			kc = Color(0.7, 0.68, 0.62) if (i / 2) % 2 == 0 else Color(0.62, 0.6, 0.55)
		if not gt:
			kerbs.quad(_point(i, -kerb_out, 0.01 + KERB_RISE), _point(j, -kerb_out, 0.01 + KERB_RISE), _point(j, -road_half, 0.01), _point(i, -road_half, 0.01), kc, ups[i])
			kerbs.quad(_point(i, road_half, 0.01), _point(j, road_half, 0.01), _point(j, kerb_out, 0.01 + KERB_RISE), _point(i, kerb_out, 0.01 + KERB_RISE), kc, ups[i])
		if d.shoulder_width > 0.0:
			var sc := d.shoulder_color
			for side in [-1.0, 1.0]:
				for k in SHOULDER_STRIPS:
					var t0 := float(k) / SHOULDER_STRIPS
					var t1 := float(k + 1) / SHOULDER_STRIPS
					var o0: float = side * (kerb_out + t0 * d.shoulder_width)
					var o1: float = side * (kerb_out + t1 * d.shoulder_width)
					var a := _point(i, o0, _shoulder_h(i, t0, side))
					var b := _point(j, o0, _shoulder_h(j, t0, side))
					var c := _point(j, o1, _shoulder_h(j, t1, side))
					var e := _point(i, o1, _shoulder_h(i, t1, side))
					var nrm: Vector3 = (b - a).cross(e - a).normalized()
					if nrm.dot(ups[i]) < 0.0:
						nrm = -nrm
					if gt2:
						# Iteration 2: worn, dusty grass beside the kerb blending into the verge.
						var c0 := _verge_color(sc, t0)
						var c1 := _verge_color(sc, t1)
						if side < 0.0:
							shoulders.quad_c(e, c, b, a, c1, c1, c0, c0, nrm)
						else:
							shoulders.quad_c(a, b, c, e, c0, c0, c1, c1, nrm)
					elif side < 0.0:
						shoulders.quad(e, c, b, a, sc, nrm)
					else:
						shoulders.quad(a, b, c, e, sc, nrm)
		var outer := sh_out
		if d.walls:
			for side in [-1.0, 1.0]:
				var inner_o: float = side * sh_out
				var outer_o: float = side * (sh_out + WALL_THICKNESS)
				var h := d.wall_height
				var wc := d.wall_color if (i / 4) % 2 == 0 else d.wall_color.darkened(0.08)
				if gt2:
					# Iteration 2: concrete panels painted in the texture (4 m each), one shade.
					var w0 := vi / 4.0
					var w1 := vj / 4.0
					wc = d.wall_color.lightened(0.15)
					walls.quad_uv(_point(i, inner_o), _point(j, inner_o), _point(j, inner_o, h), _point(i, inner_o, h), Vector2(w0, 1), Vector2(w1, 1), Vector2(w1, 0), Vector2(w0, 0), wc, -rights[i] * side)
					walls.quad_uv(_point(i, inner_o, h), _point(j, inner_o, h), _point(j, outer_o, h), _point(i, outer_o, h), Vector2(w0, 0.0), Vector2(w1, 0.0), Vector2(w1, 0.06), Vector2(w0, 0.06), wc, ups[i])
					walls.quad_uv(_point(i, outer_o, h), _point(j, outer_o, h), _point(j, outer_o), _point(i, outer_o), Vector2(w0, 0), Vector2(w1, 0), Vector2(w1, 1), Vector2(w0, 1), wc, rights[i] * side)
				else:
					walls.quad(_point(i, inner_o), _point(j, inner_o), _point(j, inner_o, h), _point(i, inner_o, h), wc, -rights[i] * side)
					walls.quad(_point(i, inner_o, h), _point(j, inner_o, h), _point(j, outer_o, h), _point(i, outer_o, h), wc, ups[i])
					walls.quad(_point(i, outer_o, h), _point(j, outer_o, h), _point(j, outer_o), _point(i, outer_o), wc, rights[i] * side)
			outer = sh_out + WALL_THICKNESS
		for side in [-1.0, 1.0]:
			var ei := _point(i, side * outer)
			var ej := _point(j, side * outer)
			if (ei.y < 0.1 and ej.y < 0.1) or _on_bridge(i):
				continue
			var drop_i := minf(ei.y, 9.0) if d.terrain_follows_road else ei.y
			var drop_j := minf(ej.y, 9.0) if d.terrain_follows_road else ej.y
			var fi := _flat_out(i, side) * (drop_i * EMBANK_SLOPE)
			var fj := _flat_out(j, side) * (drop_j * EMBANK_SLOPE)
			var gi := Vector3(ei.x + fi.x, ei.y - drop_i, ei.z + fi.z)
			var gj := Vector3(ej.x + fj.x, ej.y - drop_j, ej.z + fj.z)
			embank.quad(ei, ej, gj, gi, d.ground_color.darkened(0.1), Vector3.UP)

	var asphalt := surface_material(d.road_texture, d.road_tile)
	if d.rain:
		asphalt = asphalt.duplicate()
		asphalt.set_shader_parameter("tint", Color(0.72, 0.74, 0.78))
		asphalt.set_shader_parameter("rough", 0.22)
		asphalt.set_shader_parameter("spec", 0.85)
	if gt:
		var wet := d.rain
		asphalt = gt_strip_material("res://assets/env/gt/gt2_road.png" if gt2 else "res://assets/env/gt/gt_road.png", wet)
		_finish(lines, "EdgeLines", Surface.TARMAC, false, gt_strip_material("res://assets/env/gt/gt_line.png", wet))
		_finish(kerbs, "Kerbs", Surface.KERB, true, gt_strip_material("res://assets/env/gt/gt_kerb.png", wet))
	else:
		_finish(kerbs, "Kerbs", Surface.KERB, true, asphalt)
	_finish(road, "Road", d.road_surface, true, asphalt)
	_finish(shoulders, "Shoulders", d.shoulder_surface, true, surface_material(d.shoulder_texture, 6.0))
	_finish(walls, "Walls", Surface.TARMAC, true, gt_strip_material("res://assets/env/gt/gt2_barrier.png") if gt2 else surface_material(d.wall_texture, 4.0))
	_finish(embank, "Embankments", Surface.GRASS, true, surface_material(d.ground_texture, 8.0))
	if d.walls and d.catch_fence:
		_build_fence(sh_out + WALL_THICKNESS, d.wall_height)



## GT look (M16): one sample's road (24 m texture tiles), edge lines (8 m) and kerbs (4 m: red,
## white) with u across and v along the track.
func _gt_strips(road: _Builder, lines: _Builder, kerbs: _Builder, i: int, j: int, vi: float, vj: float, road_half: float, kerb_out: float) -> void:
	var up := ups[i]
	var r0 := vi / 24.0
	var r1 := vj / 24.0
	road.quad_uv(_point(i, -road_half), _point(j, -road_half), _point(j, road_half), _point(i, road_half),
		Vector2(0, r0), Vector2(0, r1), Vector2(1, r1), Vector2(1, r0), definition.road_color, up)
	var l0 := vi / 8.0
	var l1 := vj / 8.0
	var lw := 0.25
	var lc := Color.WHITE if definition.scenery != "deep_forest" else Color(0.7, 0.71, 0.66)
	lines.quad_uv(_point(i, -road_half, 0.005), _point(j, -road_half, 0.005), _point(j, -road_half + lw, 0.005), _point(i, -road_half + lw, 0.005),
		Vector2(0, l0), Vector2(0, l1), Vector2(1, l1), Vector2(1, l0), lc, up)
	lines.quad_uv(_point(i, road_half - lw, 0.005), _point(j, road_half - lw, 0.005), _point(j, road_half, 0.005), _point(i, road_half, 0.005),
		Vector2(0, l0), Vector2(0, l1), Vector2(1, l1), Vector2(1, l0), lc, up)
	var k0 := vi / 4.0
	var k1 := vj / 4.0
	var kc := Color.WHITE if definition.scenery != "deep_forest" else Color(0.62, 0.6, 0.56)
	kerbs.quad_uv(_point(i, -kerb_out, 0.01 + KERB_RISE), _point(j, -kerb_out, 0.01 + KERB_RISE), _point(j, -road_half, 0.01), _point(i, -road_half, 0.01),
		Vector2(0, k0), Vector2(0, k1), Vector2(1, k1), Vector2(1, k0), kc, up)
	kerbs.quad_uv(_point(i, road_half, 0.01), _point(j, road_half, 0.01), _point(j, kerb_out, 0.01 + KERB_RISE), _point(i, kerb_out, 0.01 + KERB_RISE),
		Vector2(1, k0), Vector2(1, k1), Vector2(0, k1), Vector2(0, k0), kc, up)


## Iteration 2 verge: dusty, worn grass at the kerb (t = 0) to the track's grass colour by a
## quarter of the way out, easing towards the ground colour at the outer edge.
func _verge_color(sc: Color, t: float) -> Color:
	var dust := sc.lerp(Color(0.66, 0.6, 0.46), 0.5)
	var c := dust.lerp(sc, smoothstep(0.0, 0.3, t))
	return c.lerp(definition.ground_color, smoothstep(0.6, 1.0, t) * 0.5)


## GT look (M16): a texture laid along the track by the mesh UVs, matt (wet: darker and glossy).
static func gt_strip_material(tex_path: String, wet: bool = false) -> ShaderMaterial:
	var key := "gtstrip|%s|%s" % [tex_path, wet]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://src/track/ps1_surface.gdshader")
	m.set_shader_parameter("albedo_tex", load(tex_path))
	m.set_shader_parameter("use_uv", true)
	m.set_shader_parameter("spec", 0.0)
	m.set_shader_parameter("rough", 1.0)
	if wet:
		m.set_shader_parameter("tint", Color(0.72, 0.74, 0.78))
		m.set_shader_parameter("rough", 0.22)
		m.set_shader_parameter("spec", 0.85)
	_materials[key] = m
	return m


## Height of the grass beside the track at sample i, t = 0 at the kerb .. 1 at the outer edge:
## continues the kerb's raised edge, then a low mound that varies along the track.
func _shoulder_h(i: int, t: float, side: float) -> float:
	var amp := definition.shoulder_bump * clampf(0.5 + _relief.get_noise_2d(i * 1.0, side * 90.0) * 0.9, 0.1, 1.0)
	return KERB_RISE * (1.0 - t) * (1.0 - t) + amp * sin(PI * t)


## Low-poly rolling terrain beyond the track: flat near the circuit (and its embankments), rising
## into gentle hills further out, back to flat at the edge of the grid. Coarse cells, period style.
func _build_terrain() -> void:
	if definition.terrain_height <= 0.0:
		return
	var bounds := _bounds(360.0)
	var mountain := definition.mountain_radius > 0.0
	var crater := definition.crater_radius > 0.0
	if mountain:
		var pk := definition.mountain_peak
		var reach_r := definition.mountain_radius * 0.75
		bounds = bounds.merge(Rect2(pk.x - reach_r, pk.z - reach_r, reach_r * 2.0, reach_r * 2.0))
	if crater:
		var cr := definition.crater_radius * 1.12
		var cc := definition.crater_center
		bounds = bounds.merge(Rect2(cc.x - cr, cc.y - cr, cr * 2.0, cr * 2.0))
	_terrain_origin = bounds.position
	_terrain_size = Vector2i(int(ceil(bounds.size.x / TERRAIN_CELL)) + 1, int(ceil(bounds.size.y / TERRAIN_CELL)) + 1)
	var hills := FastNoiseLite.new()
	hills.seed = _rng.randi()
	hills.frequency = 0.004
	hills.fractal_octaves = 3
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var pts := PackedVector2Array()
	var reach := PackedFloat32Array()
	for i in range(0, samples.size(), 3):
		pts.append(Vector2(samples[i].x, samples[i].z))
		reach.append(outer + maxf(samples[i].y, 0.0) * EMBANK_SLOPE + 18.0)
	reach = TrackCircuits.ground_reach(self, pts, reach)
	_terrain_h.resize(_terrain_size.x * _terrain_size.y)
	var track_box := _bounds(500.0)
	for gz in _terrain_size.y:
		for gx in _terrain_size.x:
			var p := _terrain_origin + Vector2(gx, gz) * TERRAIN_CELL
			if mountain:
				var edge_m := minf(minf(gx, _terrain_size.x - 1 - gx), minf(gz, _terrain_size.y - 1 - gz)) * TERRAIN_CELL
				_terrain_h[gz * _terrain_size.x + gx] = _mountain_ground(p, pts, outer, hills, track_box) * smoothstep(0.0, 120.0, edge_m)
				continue
			if crater:
				_terrain_h[gz * _terrain_size.x + gx] = _fall_plateau(p, _crater_ground(p, pts, outer, hills), outer)
				continue
			var d := INF
			var near_k := 0
			for k in pts.size():
				var dk := p.distance_to(pts[k]) - reach[k]
				if dk < d:
					d = dk
					near_k = k
			var edge := minf(minf(gx, _terrain_size.x - 1 - gx), minf(gz, _terrain_size.y - 1 - gz)) * TERRAIN_CELL
			var h := 0.0
			if definition.terrain_follows_road:
				# Ground just below the nearest road height, rising into hills further out.
				var road_y := maxf(samples[near_k * 3].y - 2.5, 0.0)
				var flat_d := p.distance_to(pts[near_k]) - (outer + 18.0)
				h = road_y + smoothstep(0.0, 90.0, maxf(flat_d, 0.0)) * (0.55 + 0.45 * hills.get_noise_2dv(p)) * definition.terrain_height
				h *= smoothstep(0.0, 120.0, edge)
			elif d > 0.0:
				h = smoothstep(0.0, 70.0, d) * smoothstep(0.0, 90.0, edge) * (0.55 + 0.45 * hills.get_noise_2dv(p)) * definition.terrain_height
			if definition.sea:
				h *= smoothstep(definition.sea_shore_x - 25.0, definition.sea_shore_x - 90.0, p.x)
			for wl in definition.lakes:
				# Water at ground level (rivers, lagoons): the ground sinks to it.
				h *= smoothstep(wl.z, wl.z + 70.0, p.distance_to(Vector2(wl.x, wl.y)))
			_terrain_h[gz * _terrain_size.x + gx] = h
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var snow_line := definition.mountain_peak.y * 0.62
	for gz in _terrain_size.y - 1:
		for gx in _terrain_size.x - 1:
			var a := _terrain_vertex(gx, gz)
			var b := _terrain_vertex(gx + 1, gz)
			var c := _terrain_vertex(gx + 1, gz + 1)
			var e := _terrain_vertex(gx, gz + 1)
			if a.y + b.y + c.y + e.y <= 0.0 and not crater:
				continue
			for tri in [[a, c, b], [a, e, c]]:
				if mountain:
					st.set_color(_mountain_color(tri, snow_line))
				for v in tri:
					st.add_vertex(v)
					faces.append(v)
	if faces.is_empty():
		return
	st.generate_normals()
	var body := StaticBody3D.new()
	body.name = "Terrain"
	body.set_meta("surface", Surface.GRASS)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = surface_material(definition.ground_texture, 8.0, false, definition.ground_color)
	if mountain:
		mi.material_override = surface_material(_rock_texture(), 10.0, true)
	body.add_child(mi)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


## Crater ground at p: flat floor, steep walls up to the rim and a gentle fall outside, basins
## under the lakes and under the bridge; near the road it sits just below the road.
## Azores glen: the road point at the waterfall, the flat direction away from the crater (towards
## the fall) and the flat direction of travel.
func _fall_frame() -> Array:
	if _fall_frame_cache.is_empty():
		var fi := int(samples.size() * 0.5)
		var up := _flat_out(fi, 1.0)
		var road := samples[fi]
		var c := definition.crater_center
		if up.dot(Vector3(c.x - road.x, 0.0, c.y - road.z)) > 0.0:
			up = -up
		var along := tangents[fi]
		along.y = 0.0
		_fall_frame_cache = [road, up, along.normalized()]
	return _fall_frame_cache


## Azores glen: a wooded plateau rises behind the waterfall so the basalt cliff is the edge of high
## ground (not a lone tower); a stream runs across it in a shallow channel to the lip of the fall.
func _fall_plateau(p: Vector2, g: float, outer: float) -> float:
	if definition.scenery != "azores":
		return g
	var f := _fall_frame()
	var road: Vector3 = f[0]
	var rel := Vector3(p.x - road.x, 0.0, p.y - road.z)
	var uo := rel.dot(f[1])
	var ao := rel.dot(f[2])
	if uo < outer + 22.0 or uo > outer + 320.0 or absf(ao + 20.0) > 150.0:
		return g
	var w := smoothstep(outer + 22.0, outer + 34.0, uo) * (1.0 - smoothstep(55.0, 140.0, absf(ao + 20.0))) \
		* (1.0 - smoothstep(170.0, 300.0, uo))
	if w <= 0.0:
		return g
	# keep clear of any other stretch of road
	for i in _samples_near(Vector3(p.x, 0.0, p.y), outer + 45.0):
		w *= smoothstep(outer + 20.0, outer + 45.0, Vector2(samples[i].x, samples[i].z).distance_to(p))
	var top := road.y - 1.9 + FALL_DROP - 1.0
	var channel := (1.0 - smoothstep(3.0, 9.0, absf(ao))) * smoothstep(outer + 30.0, outer + 45.0, uo)
	top -= channel * 2.2
	return maxf(g, lerpf(g, top, w))


func _crater_ground(p: Vector2, pts: PackedVector2Array, outer: float, hills: FastNoiseLite) -> float:
	var r := p.distance_to(definition.crater_center)
	var big_r := definition.crater_radius
	var floor_r := definition.crater_floor_radius
	var rim := definition.crater_rim_height
	var base := 1.5 + hills.get_noise_2dv(p) * 2.0
	if r >= big_r:
		base = maxf(rim - (r - big_r) * 0.14, rim * 0.4) + hills.get_noise_2dv(p) * 10.0
	elif r > floor_r:
		var t := (r - floor_r) / (big_r - floor_r)
		base = lerpf(base, rim * (1.0 + hills.get_noise_2dv(p * 2.0) * 0.08), t * t * (3.0 - 2.0 * t))
	for l in definition.lakes:
		var dl := p.distance_to(Vector2(l.x, l.y))
		base = minf(base, lerpf(-7.0, base, smoothstep(l.z - 15.0, l.z + 25.0, dl)))
	var near_i := -1
	var d := INF
	var cands := _samples_near(Vector3(p.x, 0.0, p.y), outer + 150.0)
	for i in cands:
		var dk := p.distance_squared_to(Vector2(samples[i].x, samples[i].z))
		if dk < d:
			d = dk
			near_i = i
	if near_i < 0 or _on_bridge(near_i):
		return base
	var flat_d := sqrt(d) - (outer + 16.0)
	var road_y := samples[near_i].y - 2.5
	if _glen_edge(near_i) and _lake_side(Vector3(p.x, 0.0, p.y), near_i):
		# Cliff edge: the ground falls away just past the barrier, opening the view over the lakes.
		var fd := sqrt(d) - (outer + 3.0)
		var cliff := lerpf(road_y, minf(base, road_y - 32.0), smoothstep(0.0, 14.0, fd))
		return lerpf(cliff, base, smoothstep(70.0, 140.0, fd)) if base < cliff else cliff
	# Between two stacked stretches of road (switchbacks) the ground ramps straight from one to
	# the other instead of sagging towards the crater wall in between.
	var n := samples.size()
	var near2 := -1
	var d2 := INF
	for i in cands:
		var gap := absi(i - near_i)
		if mini(gap, n - gap) < 60:
			continue
		var dk := p.distance_squared_to(Vector2(samples[i].x, samples[i].z))
		if dk < d2:
			d2 = dk
			near2 = i
	if near2 >= 0:
		var da := sqrt(d)
		var db := sqrt(d2)
		var between := (1.0 - smoothstep(outer + 100.0, outer + 140.0, db)) * smoothstep(0.0, 25.0, flat_d) * smoothstep(outer + 16.0, outer + 40.0, db)
		if between > 0.0:
			var ramp := lerpf(road_y, samples[near2].y - 2.5, da / maxf(da + db, 0.001))
			return lerpf(lerpf(road_y, base, smoothstep(0.0, 70.0, flat_d)), ramp, between)
	return lerpf(road_y, base, smoothstep(0.0, 70.0, flat_d))


func _in_lake(p: Vector3, margin: float = 0.0) -> bool:
	for l in definition.lakes:
		if Vector2(p.x - l.x, p.z - l.y).length() < l.z + margin:
			return true
	return false


func _on_bridge(i: int) -> bool:
	for rb in definition.road_bridges:
		if Vector2(samples[i].x, samples[i].z).distance_to(Vector2(rb.x, rb.y)) < rb.z:
			return true
	if definition.crossover != Vector3.ZERO and TrackCircuits.on_crossover(self, i):
		return true
	if definition.bridge_half_length <= 0.0:
		return false
	var p := samples[i]
	return _in_lake(p, 6.0) or Vector2(p.x, p.z).distance_to(definition.bridge_at) < definition.bridge_half_length


## Mountain ground at p: near the road the ground sits just below it on a shelf, then climbs
## towards the summit on one side and drops towards the valley on the other at the mountain's
## slope (blending the two nearest stretches of road, so switchbacks share one hillside); far from
## the road it is the mountain itself, a rugged cone from the summit down to the valley floor (0).
func _mountain_ground(p: Vector2, pts: PackedVector2Array, outer: float, hills: FastNoiseLite, track_box: Rect2) -> float:
	var pk := definition.mountain_peak
	var peak := Vector2(pk.x, pk.z)
	var dp := p.distance_to(peak)
	var massif := pk.y * (1.0 - dp / definition.mountain_radius) * (0.9 + 0.1 * hills.get_noise_2dv(p * 1.7))
	if not track_box.has_point(p):
		return maxf(massif, 0.0)
	var k1 := -1
	var d1 := INF
	for k in pts.size():
		var dk := p.distance_squared_to(pts[k])
		if dk < d1:
			d1 = dk
			k1 = k
	d1 = sqrt(d1)
	var k2 := -1
	var d2 := INF
	var nk := pts.size()
	for k in nk:
		if absi(posmod(k - k1 + nk / 2, nk) - nk / 2) < 25:
			continue
		var dk := p.distance_squared_to(pts[k])
		if dk < d2:
			d2 = dk
			k2 = k
	d2 = sqrt(d2)
	var h1 := _slope_from_road(p, k1, d1, pts, outer, hills, peak)
	var h := h1
	if k2 >= 0 and d2 < d1 + 90.0:
		var h2 := _slope_from_road(p, k2, d2, pts, outer, hills, peak)
		var w := clampf((d2 - d1) / 90.0, 0.0, 1.0)
		w = 0.5 + 0.5 * w
		h = lerpf(h2, h1, w)
	# Never let the hillside of a neighbouring switchback rise over this stretch of road.
	h = minf(h, samples[k1 * 3].y - 1.5 + maxf(d1 - (outer + 4.0), 0.0) * 0.9)
	var far := smoothstep(170.0, 420.0, d1)
	return maxf(lerpf(h, massif, far), 0.0)


func _slope_from_road(p: Vector2, k: int, d: float, pts: PackedVector2Array, outer: float, hills: FastNoiseLite, peak: Vector2) -> float:
	var road_y := samples[k * 3].y - 2.5
	var flat_d := maxf(d - (outer + 9.0), 0.0)
	var uphill := pts[k].distance_to(peak) - p.distance_to(peak)
	var shelf := smoothstep(0.0, 40.0, flat_d)
	var rise := uphill * definition.mountain_peak.y / definition.mountain_radius
	var rugged := hills.get_noise_2dv(p * 3.0) * minf(flat_d, 120.0) * 0.06
	return road_y + shelf * (rise + rugged)


## Flat colour per terrain triangle: snow above the snow line, bare rock on steep faces, alpine
## grass elsewhere.
func _mountain_color(tri: Array, snow_line: float) -> Color:
	var a: Vector3 = tri[0]
	var b: Vector3 = tri[1]
	var c: Vector3 = tri[2]
	var nrm := (b - a).cross(c - a).normalized()
	var y := (a.y + b.y + c.y) / 3.0
	var steep := 1.0 - absf(nrm.y)
	var grass := definition.ground_color * 1.45
	var rock := Color(0.78, 0.77, 0.8)
	var snow := Color(1.7, 1.72, 1.8)
	var col := grass.lerp(rock, smoothstep(0.34, 0.48, steep))
	col = col.lerp(snow, smoothstep(snow_line - 25.0, snow_line + 25.0, y + _relief.get_noise_2d(a.x * 0.2, a.z * 0.2) * 30.0) * (1.0 - smoothstep(0.45, 0.6, steep) * 0.5))
	col.a = 1.0
	return col


func _terrain_vertex(gx: int, gz: int) -> Vector3:
	var p := _terrain_origin + Vector2(gx, gz) * TERRAIN_CELL
	return Vector3(p.x, _terrain_h[gz * _terrain_size.x + gx], p.y)


## Ground height of the terrain at a world position (0 where there is no relief).
func ground_height(x: float, z: float) -> float:
	if _terrain_h.is_empty():
		return 0.0
	var g := (Vector2(x, z) - _terrain_origin) / TERRAIN_CELL
	var gx := int(floor(g.x))
	var gz := int(floor(g.y))
	if gx < 0 or gz < 0 or gx >= _terrain_size.x - 1 or gz >= _terrain_size.y - 1:
		return 0.0
	var fx := g.x - gx
	var fz := g.y - gz
	var w := _terrain_size.x
	# Same triangle split as the mesh (diagonal from (0,0) to (1,1)).
	var h00 := _terrain_h[gz * w + gx]
	var h11 := _terrain_h[(gz + 1) * w + gx + 1]
	if fx >= fz:
		var h10 := _terrain_h[gz * w + gx + 1]
		return h00 + (h10 - h00) * fx + (h11 - h10) * fz
	var h01 := _terrain_h[(gz + 1) * w + gx]
	return h00 + (h11 - h01) * fx + (h01 - h00) * fz

func _flat_out(i: int, side: float) -> Vector3:
	var r := rights[i]
	r.y = 0.0
	return r.normalized() * side


## Textured, world-projected (triplanar) surface material, PS1-style crisp texels. Vertex colours
## (or `tint`) multiply the texture, so one detail texture serves several colours.
## Built on the PS1 surface shader, which adds the vertex wobble of the PS1 picture (D-051).
static func surface_material(tex_path: String, tile_m: float, vertex_colors: bool = true, tint: Color = Color.WHITE) -> ShaderMaterial:
	var key := "ps1|%s|%s|%s|%s" % [tex_path, tile_m, vertex_colors, tint.to_html()]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = load("res://src/track/ps1_surface.gdshader")
	if tex_path != "":
		m.set_shader_parameter("albedo_tex", load(tex_path))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("uv_scale", 1.0 / tile_m)
	m.set_shader_parameter("use_vcol", vertex_colors)
	_materials[key] = m
	return m


## The same look as a standard material (for variants the shader does not cover, such as unshaded).
static func surface_material_std(tex_path: String, tile_m: float, vertex_colors: bool = true, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [tex_path, tile_m, vertex_colors, tint.to_html()]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	if tex_path != "":
		m.albedo_texture = load(tex_path)
	m.albedo_color = tint
	m.vertex_color_use_as_albedo = vertex_colors
	m.vertex_color_is_srgb = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile_m
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.95
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = m
	return m


func _finish(b: _Builder, node_name: String, surface: String, collide: bool, mat: Material) -> void:
	if b.verts.is_empty():
		return
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.verts
	arrays[Mesh.ARRAY_NORMAL] = b.normals
	arrays[Mesh.ARRAY_COLOR] = b.colors
	if b.uvs.size() == b.verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = b.uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_meta("surface", surface)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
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
	var w := definition.road_width * width_scale_at(0)
	var cells := 12
	var cell := w / cells
	for row in 2:
		for c in cells:
			var mat := white if (c + row) % 2 == 0 else black
			LowPoly.box(holder, Vector3(cell, 0.02, cell), Vector3(-w * 0.5 + cell * (c + 0.5), 0.015, -row * cell), mat)
	# Gantry: lattice-grey towers and a white banner facing the approaching cars.
	var steel := LowPoly.material(Color(0.55, 0.57, 0.6))
	var post_x := w * 0.5 + definition.kerb_width + 1.0
	for side in [-1.0, 1.0]:
		for k in 4:
			var corner := Vector3((k % 2) * 0.8 - 0.4, 0.0, (k / 2) * 0.8 - 0.4)
			LowPoly.box(holder, Vector3(0.12, 8.0, 0.12), Vector3(side * post_x, 4.0, 0.0) + corner, steel)
		for level in 8:
			LowPoly.box(holder, Vector3(0.9, 0.08, 0.9), Vector3(side * post_x, 0.5 + level, 0.0), steel)
	LowPoly.box(holder, Vector3(post_x * 2.0 + 1.0, 1.8, 0.3), Vector3(0, 7.2, 0), _sign_mat(Color(0.95, 0.95, 0.95)))
	if _night():
		for face in [0.0, PI]:
			_board_spots(holder.transform * Transform3D(Basis(Vector3.UP, face), Vector3.ZERO), post_x * 2.0, 7.2 - 0.9, 1.8, 0.15)
	for face in [1.0, -1.0]:
		var label := Label3D.new()
		label.text = "START" if face > 0.0 else "FINISH"
		label.font_size = 160
		label.pixel_size = 0.009
		label.outline_size = 0
		label.modulate = Color(0.08, 0.08, 0.1)
		label.shaded = false
		label.double_sided = false
		label.position = Vector3(0, 7.2, 0.16 * face)
		label.rotation.y = 0.0 if face > 0.0 else PI
		holder.add_child(label)
	var lights := StartLights.new()
	lights.name = "StartLights"
	lights.position = Vector3(0, 5.4, 0.05)
	holder.add_child(lights)


func _build_scenery() -> void:
	_plan_stands()
	match definition.scenery:
		"rocks":
			_build_desert()
		"coast":
			_build_coast()
		"alpine":
			_pine_share = 1.0
			_build_forest()
			_plan_backdrop(760.0 if definition.mountain_radius > 0.0 else 170.0)
			_build_landforms(half_width_total() + WALL_THICKNESS, ALPINE_KINDS, true)
		"city":
			_build_city()
		"town":
			_build_town()
		"deep_forest":
			_build_deep_forest()
		"azores":
			_build_azores()
		_:
			_build_forest()
	if definition.sea and definition.scenery != "coast":
		_build_sea()
	if definition.hoardings:
		_build_hoardings()
	if definition.walls:
		_build_trackside_banners()
	_build_stands()
	if definition.pit_building:
		_build_pits()
	if definition.sponsor_bridge:
		_build_bridge()
	_build_corner_furniture()
	if tunnel_length > 0:
		_build_tunnel()
	if not extra_tunnel_spans.is_empty() and not definition.tunnel_windows:
		var main_span := Vector2i(tunnel_start, tunnel_length)
		for k in extra_tunnel_spans.size():
			tunnel_start = extra_tunnel_spans[k].x
			tunnel_length = extra_tunnel_spans[k].y
			var before := get_child_count()
			_build_tunnel()
			if get_child_count() > before:
				get_child(get_child_count() - 1).name = "Tunnel%d" % (k + 2)
		tunnel_start = main_span.x
		tunnel_length = main_span.y
	if definition.street_lights:
		_build_street_lights()
	if definition.scenery == "alpine":
		var ring_h := 430.0 if definition.mountain_radius > 0.0 else 120.0
		if definition.backdrop_height > 0.0:
			ring_h = definition.backdrop_height
		var wall_tex := definition.backdrop_texture if definition.backdrop_texture != "" else "res://assets/env/mountain_wall.png"
		_build_backdrop_ring(wall_tex, ring_h, ring_h * 2.2)
	elif definition.scenery == "city":
		if TimeOfDay.default_for(definition) == TimeOfDay.Kind.DAY:
			_build_backdrop_ring("res://assets/env/skyline_day.png", 110.0, 320.0)
		else:
			_build_backdrop_ring("res://assets/env/skyline.png", 110.0, 320.0, true)
	if definition.scenery in ["trees", "coast", "alpine"] and definition.tree_walls:
		if GameSettings.gt_style and GameSettings.gt_iter >= 2:
			# Iteration 2: a simple painted tree line of distinct crowns, varying in height.
			_build_painted_walls("TreeWalls", "res://assets/env/gt/gt2_treeline.png", [[14.0, 11.0, 1.0, 22.0, true, true, 0.35], [34.0, 16.0, 0.8, 30.0, false, false, 0.3]])
		else:
			_build_painted_walls("TreeWalls", "res://assets/env/tree_wall.png", [[10.0, 10.0, 1.0, 16.0, true, false], [30.0, 17.0, 0.78, 24.0, false, false]])
	elif definition.scenery == "rocks" and definition.cliff_walls:
		_build_painted_walls("CliffWalls", "res://assets/env/cliff_wall.png", [[34.0, 22.0, 1.0, 30.0, false, false, 0.4]])
		_build_backdrop_ring("res://assets/env/cliff_wall.png", 85.0, 200.0)
	if definition.extras != "" or definition.tunnel_lamps or not definition.road_bridges.is_empty():
		TrackExtras.build(self)
	if definition.circuit_set != "":
		TrackCircuits.build(self)


## Rows of sprite trees close to the track (a forest wall, as on classic circuits) plus a scattered
## outer belt.
func _build_forest(density := 1.0, gap := 5.0) -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var clear := outer + gap
	var pines: Array[Transform3D] = []
	var broads: Array[Transform3D] = []
	var pine_tints := PackedColorArray()
	var broad_tints := PackedColorArray()
	var n := samples.size()
	for i in range(0, n, 2):
		for side in [-1.0, 1.0]:
			var count := _rng.randi_range(int(density) - 1, int(2.0 * density)) if density > 1.0 else _rng.randi_range(0, 2)
			for c in count:
				var d := clear + _rng.randf_range(0.0, 34.0)
				var p := samples[i] + _flat_out(i, side) * (d + _embank_reach(samples[i].y)) + tangents[i] * _rng.randf_range(-3.0, 3.0)
				p.y = 0.0
				_add_tree(p, clear, pines, broads, pine_tints, broad_tints)
	var bounds := _bounds(220.0)
	var placed := 0
	var attempts := 0
	while placed < int(400 * density) and attempts < int(8000 * density):
		attempts += 1
		var p := Vector3(_rng.randf_range(bounds.position.x, bounds.end.x), 0.0, _rng.randf_range(bounds.position.y, bounds.end.y))
		if _add_tree(p, clear + 30.0, pines, broads, pine_tints, broad_tints):
			placed += 1
	if GameSettings.gt_style and GameSettings.gt_iter >= 2:
		# M16 iteration 2 (D-057): low-poly trees near, painted cut-outs far, in clumps.
		GtTrees.build(self, pines, pine_tints, broads, broad_tints, definition.sun_color, hash(definition.display_name))
		return
	_sprites("Pines", "res://assets/env/tree_pine.png", Vector2(1.0, 2.0), pines, pine_tints)
	_sprites("Broadleaves", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), broads, broad_tints)


func _add_tree(p: Vector3, clear: float, pines: Array[Transform3D], broads: Array[Transform3D], pt: PackedColorArray, bt: PackedColorArray) -> bool:
	p.y = ground_height(p.x, p.z) - 0.2
	if definition.mountain_radius > 0.0 and p.y > definition.mountain_peak.y * 0.55:
		return false
	if _in_sea(p, 30.0) or _in_lake(p, 6.0):
		return false
	if _near_stand(p):
		return false
	if _too_close(p, clear):
		return false
	var pine := _rng.randf() < _pine_share
	var h := (_rng.randf_range(9.0, 16.0) if pine else _rng.randf_range(7.0, 12.0)) * _tree_scale
	# Giant trees stand back by part of their own crown so they never hang over the barriers.
	if _tree_scale > 1.2 and _too_close(p, clear + h * 0.2):
		return false
	var xf := Transform3D(Basis.from_scale(Vector3(h * 0.5, h * 0.5, 1.0)), p)
	# Darker trees with a spread of shades, from blue-black pines to dull olive, as on 90s circuits.
	var shade := _rng.randf_range(0.48, 0.85)
	var warm := _rng.randf_range(-0.08, 0.1)
	var tint := Color(shade * (0.95 + warm), shade, shade * (0.95 - warm))
	if pine:
		pines.append(xf)
		pt.append(tint)
	else:
		broads.append(xf)
		bt.append(tint)
	return true


## Deep forest (claustrophobic): very dense, very tall trees right up to the barriers, ferns under
## them, mossy boulders, low banks of mist and flocks of birds over the canopy.
func _build_deep_forest() -> void:
	_pine_share = 0.7
	_tree_scale = 2.0
	_build_forest(3.0, 1.5)
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var n := samples.size()
	var ferns: Array[Transform3D] = []
	var fern_tints := PackedColorArray()
	var rocks := SurfaceTool.new()
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moss := Color(0.36, 0.5, 0.26)
	var mist_x: Array[Transform3D] = []
	for i in range(0, n, 2):
		for side in [-1.0, 1.0]:
			for c in _rng.randi_range(1, 3):
				var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(1.6, 9.0) + _embank_reach(samples[i].y)) + tangents[i] * _rng.randf_range(-3.0, 3.0)
				p.y = ground_height(p.x, p.z) - 0.1
				if _too_close(p, outer + 1.4) or _near_stand(p):
					continue
				var s := _rng.randf_range(0.8, 1.7)
				ferns.append(Transform3D(Basis.from_scale(Vector3(s, s, 1.0)), p))
				var g := _rng.randf_range(0.55, 0.85)
				fern_tints.append(Color(g * 0.8, g, g * 0.7))
			if _rng.randf() < 0.07:
				var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(2.0, 7.0) + _embank_reach(samples[i].y))
				var gy := ground_height(p.x, p.z)
				if not _too_close(p, outer + 1.5):
					var r := _rng.randf_range(0.8, 2.4)
					var shape := PackedFloat32Array()
					for k in 6:
						shape.append(_rng.randf_range(0.7, 1.1))
					_prism(rocks, Vector3(p.x, gy, p.z), shape, r, gy - 0.4, gy + r * _rng.randf_range(0.7, 1.2), 0.55, moss * _rng.randf_range(0.8, 1.1))
		if i % 24 == 0:
			for side in [-1.0, 1.0]:
				var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(4.0, 30.0))
				p.y = ground_height(p.x, p.z) + _rng.randf_range(0.5, 3.0)
				var w := _rng.randf_range(26.0, 48.0)
				mist_x.append(Transform3D(Basis.from_scale(Vector3(w, w * 0.22, 1.0)), p))
	_sprites("Ferns", "res://assets/env/shrub.png", Vector2(1.0, 1.0), ferns, fern_tints)
	var rm := MeshInstance3D.new()
	rm.name = "MossyRocks"
	rm.mesh = rocks.commit()
	rm.material_override = surface_material("res://assets/env/rock.png", 3.0, true)
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rm)
	_build_mist(mist_x)
	var flocks := PackedVector3Array()
	for k in 6:
		var i := (n * k) / 6 + _rng.randi_range(0, n / 12)
		var c := samples[i % n] + _flat_out(i % n, 1.0 if k % 2 == 0 else -1.0) * _rng.randf_range(30.0, 70.0)
		c.y = ground_height(c.x, c.z) + _tree_scale * 16.0 + _rng.randf_range(4.0, 14.0)
		flocks.append(c)
	var birds := Birds.new()
	birds.name = "Birds"
	birds.centres = flocks
	add_child(birds)


## The glen along the top of the crater wall (the middle fifth of the lap): giant trees packed up to
## the barriers on both sides, ferns, mossy boulders and low mist, and a waterfall dropping down a
## rock face into a pool beside the road on the uphill side.
## Azores glen stretches where the road runs along a cliff edge on the lake side (either side of
## the waterfall, which sits at half distance).
func _glen_edge(i: int) -> bool:
	if definition.scenery != "azores":
		return false
	var f := float(i) / samples.size()
	return (f > 0.425 and f < 0.47) or (f > 0.53 and f < 0.575)


## True if p is on the crater-centre (lake) side of the road at sample i.
func _lake_side(p: Vector3, i: int) -> bool:
	var c := definition.crater_center
	return Vector2(p.x, p.z).distance_to(c) < Vector2(samples[i].x, samples[i].z).distance_to(c)


## Where the glen waterfall's pool sits (flat x, z), so other scenery can keep clear of it.
func _glen_fall_spot(outer: float) -> Vector2:
	var fi := int(samples.size() * 0.5)
	var up := _flat_out(fi, 1.0)
	var road := samples[fi]
	if ground_height(road.x - up.x * 60.0, road.z - up.z * 60.0) > ground_height(road.x + up.x * 60.0, road.z + up.z * 60.0):
		up = -up
	var c := road + up * (outer + 20.0)
	return Vector2(c.x, c.z)


## True inside the basalt formation round the waterfall (it starts about 75 m before the fall).
func _in_fall_rocks(p: Vector3, outer: float) -> bool:
	var spot := _glen_fall_spot(outer)
	var q := Vector2(p.x, p.z)
	if q.distance_to(spot) < 55.0:
		return true
	var fi := int(samples.size() * 0.5)
	var back := Vector2(samples[fi - 18].x, samples[fi - 18].z)
	var fwd := Vector2(samples[fi].x, samples[fi].z)
	var side := (spot - fwd).normalized()
	return q.distance_to(back + side * (outer + 24.0)) < 48.0


func _azores_glen(outer: float) -> void:
	var n := samples.size()
	var i0 := int(n * 0.4)
	var i1 := int(n * 0.6)
	var keep_scale := _tree_scale
	var keep_share := _pine_share
	_tree_scale = 2.0
	_pine_share = 0.75
	var pines: Array[Transform3D] = []
	var broads: Array[Transform3D] = []
	var pt := PackedColorArray()
	var bt := PackedColorArray()
	var ferns: Array[Transform3D] = []
	var fern_tints := PackedColorArray()
	var rocks := SurfaceTool.new()
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moss := Color(0.34, 0.47, 0.25)
	var mist: Array[Transform3D] = []
	var fall_i := int(n * 0.5)
	var fall_side := 1.0
	var fs := _glen_fall_spot(outer)
	if _flat_out(fall_i, 1.0).dot(Vector3(fs.x - samples[fall_i].x, 0.0, fs.y - samples[fall_i].z)) < 0.0:
		fall_side = -1.0
	for i in range(i0, i1, 2):
		if absi(i - fall_i) < 8:
			continue
		for side in [-1.0, 1.0]:
			var edge := _glen_edge(i) and _lake_side(samples[i] + _flat_out(i, side) * 20.0, i)
			if edge:
				continue
			if side == fall_side and i > fall_i - 30 and i < fall_i + 16:
				continue
			for c in _rng.randi_range(2, 6):
				var p := samples[i] + _flat_out(i, side) * (outer + 1.5 + _rng.randf_range(0.0, 40.0)) + tangents[i] * _rng.randf_range(-3.0, 3.0)
				_add_tree(p, outer + 1.5, pines, broads, pt, bt)
			for c in _rng.randi_range(1, 3):
				var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(1.6, 9.0))
				p.y = ground_height(p.x, p.z) - 0.1
				if _too_close(p, outer + 1.4):
					continue
				var sc := _rng.randf_range(0.8, 1.7)
				ferns.append(Transform3D(Basis.from_scale(Vector3(sc, sc, 1.0)), p))
				var g := _rng.randf_range(0.55, 0.85)
				fern_tints.append(Color(g * 0.8, g, g * 0.7))
			if _rng.randf() < 0.08:
				var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(2.0, 7.0))
				var gy := ground_height(p.x, p.z)
				if not _too_close(p, outer + 1.5):
					var r := _rng.randf_range(0.8, 2.4)
					var shape := PackedFloat32Array()
					for k in 6:
						shape.append(_rng.randf_range(0.7, 1.1))
					_prism(rocks, Vector3(p.x, gy, p.z), shape, r, gy - 0.4, gy + r * _rng.randf_range(0.7, 1.2), 0.55, moss * _rng.randf_range(0.8, 1.1))
		if i % 20 == 0:
			for side in [-1.0, 1.0]:
				var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(4.0, 26.0))
				p.y = ground_height(p.x, p.z) + _rng.randf_range(0.5, 3.0)
				var w := _rng.randf_range(24.0, 44.0)
				mist.append(Transform3D(Basis.from_scale(Vector3(w, w * 0.22, 1.0)), p))
	# Forest on the plateau behind the fall, either side of the stream.
	var ff := _fall_frame()
	for k in 220:
		var ao := _rng.randf_range(-110.0, 70.0)
		if absf(ao) < 11.0:
			continue
		var uo := _rng.randf_range(outer + 40.0, outer + 190.0)
		var tp: Vector3 = (ff[0] as Vector3) + (ff[1] as Vector3) * uo + (ff[2] as Vector3) * ao
		_add_tree(tp, outer + 1.5, pines, broads, pt, bt)
	for k in pt.size():
		pt[k] = Color(pt[k].r * 0.62, pt[k].g * 0.82, pt[k].b * 0.64)
	_tree_scale = keep_scale
	_pine_share = keep_share
	# The waterfall, on whichever side the wall rises.
	var up := _flat_out(fall_i, 1.0)
	var road := samples[fall_i]
	if ground_height(road.x - up.x * 60.0, road.z - up.z * 60.0) > ground_height(road.x + up.x * 60.0, road.z + up.z * 60.0):
		up = -up
	var along := tangents[fall_i]
	along.y = 0.0
	along = along.normalized()
	var face_basis := Basis(along, Vector3.UP, -up)
	var pool_c := road + up * (outer + 18.0)
	var water_y := road.y - 1.9
	var cliff_c := road + up * (outer + 30.0)
	var hill := road + up * (outer + 48.0)
	var drop := FALL_DROP
	# A basalt escarpment along the hillside: it rises out of the slope about 75 m before the fall,
	# stepped in three rows of columns and sinks back into the hill after it. Round the fall it opens
	# into an amphitheatre: the front rows step down so the water is seen from the approach, and the
	# back wall towers over the pool with the fall dropping out of its cleft.
	var sgn := 1.0 if up.dot(_flat_out(fall_i, 1.0)) > 0.0 else -1.0
	var off := -78.0
	while off <= 36.0:
		var si := clampi(fall_i + int(off / SPACING), 0, n - 1)
		var dir := _flat_out(si, sgn)
		var prof := smoothstep(-78.0, -14.0, off) * (1.0 - smoothstep(6.0, 36.0, off))
		var cleft := absf(off) < 15.0
		for row in 3:
			if cleft and row < 2:
				continue
			var depth: float = outer + [19.0, 25.0, 31.0][row] + _rng.randf_range(-1.5, 1.5)
			if absf(off) < 14.0:
				depth += 3.0 * (1.0 - absf(off) / 14.0)
			var cc := samples[si] + dir * depth + along * _rng.randf_range(-1.0, 1.0)
			if _too_close(cc, outer + 10.0):
				continue
			var gy := ground_height(cc.x, cc.z)
			var near := 1.0 - (smoothstep(14.0, 64.0, -off) if off < 0.0 else smoothstep(14.0, 34.0, off))
			var base: float = [lerpf(0.32, 0.1, near), lerpf(0.55, 0.18, near), lerpf(0.8, 1.04, near)][row]
			var h: float = drop * base * lerpf(0.22, 1.0, prof) * _rng.randf_range(0.85, 1.12)
			var top := minf(maxf(water_y + h, gy + 1.2 + prof * 3.0), water_y + drop + 3.0)
			var shape := PackedFloat32Array()
			for k in 6:
				shape.append(_rng.randf_range(0.8, 1.1))
			var tone := _rng.randf_range(0.82, 1.08)
			var r := _rng.randf_range(2.6, 3.8) + row * 0.4
			_prism(rocks, Vector3(cc.x, 0.0, cc.z), shape, r, minf(gy, water_y) - 4.0, top, _rng.randf_range(0.7, 0.9), Color(0.27, 0.29, 0.27) * tone)
			# moss and grass caps on the stepped tops
			if _rng.randf() < 0.55:
				_prism(rocks, Vector3(cc.x, 0.0, cc.z), shape, r * 0.92, top - 0.3, top + 0.35, 0.8, moss * tone)
			if row == 0 and _rng.randf() < 0.5:
				var fc := cc - dir * _rng.randf_range(2.5, 4.0)
				fc.y = ground_height(fc.x, fc.z) - 0.1
				if not _too_close(fc, outer + 1.4):
					var fsc := _rng.randf_range(0.9, 1.6)
					ferns.append(Transform3D(Basis.from_scale(Vector3(fsc, fsc, 1.0)), fc))
					fern_tints.append(Color(0.5, 0.62, 0.4))
		off += _rng.randf_range(3.6, 4.8)
	# Fallen blocks and boulders round the pool and at the foot of the escarpment.
	for k in 18:
		var ang := PI * (k / 17.0) + _rng.randf_range(-0.15, 0.15)
		var bc := pool_c + (along * cos(ang) * 1.25 + up * sin(ang) * 0.8) * _rng.randf_range(12.5, 15.5)
		if _too_close(bc, outer + 1.0):
			continue
		var shape := PackedFloat32Array()
		for j in 6:
			shape.append(_rng.randf_range(0.7, 1.1))
		var r := _rng.randf_range(1.0, 2.8)
		_prism(rocks, Vector3(bc.x, 0.0, bc.z), shape, r, water_y - 1.0, water_y + r * _rng.randf_range(0.6, 1.2), 0.5, (moss if _rng.randf() < 0.5 else Color(0.3, 0.31, 0.29)) * _rng.randf_range(0.8, 1.1))
	var rm := MeshInstance3D.new()
	rm.name = "GlenRocks"
	rm.mesh = rocks.commit()
	rm.material_override = surface_material("res://assets/env/rock.png", 11.0, true)
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rm)
	# The water: a broad main curtain and three side strands falling out of the cleft, hugging the
	# rock and curving out a little, each with its own pattern, a ring of foam and a cloud of spray
	# where they land.
	var lip := road + up * (outer + 31.0)
	lip.y = water_y + drop - 2.2
	var foot := road + up * (outer + 27.0)
	foot.y = water_y + 0.05
	# The curtain is turned a little towards drivers coming up the road.
	var face := (-up - along * 0.5).normalized()
	var wdir := (along - up * 0.5).normalized()
	var strands := [[0.0, 2.2, 5.2, 0.0, 0.0], [-4.6, 0.7, 2.0, 0.1, 3.7], [4.2, 0.9, 2.6, 0.05, 7.1], [7.4, 0.35, 1.2, 0.28, 9.3]]
	for sd in strands:
		var fall := SurfaceTool.new()
		fall.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows := 32
		var top_c: Vector3 = lip + wdir * float(sd[0]) - Vector3.UP * drop * float(sd[3])
		var foot_c: Vector3 = foot + wdir * float(sd[0]) * 1.4
		for r in rows:
			var t0 := float(r) / rows
			var t1 := float(r + 1) / rows
			var pts: Array[Vector3] = []
			var ws: Array[float] = []
			for t in [t0, t1]:
				var c := top_c.lerp(foot_c, t)
				# fall clings to the rock at first, then arcs outwards
				c -= up * (t * (1.0 - t) * 3.0)
				c += wdir * sin(t * 13.0 + float(sd[4])) * 0.4
				pts.append(c)
				ws.append(lerpf(float(sd[1]), float(sd[2]), sqrt(t)))
			var quad := [pts[0] - wdir * ws[0], pts[0] + wdir * ws[0], pts[1] + wdir * ws[1], pts[1] - wdir * ws[1]]
			var uvs := [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]
			for v in [0, 1, 2, 0, 2, 3]:
				fall.set_normal(face)
				fall.set_uv(uvs[v])
				fall.add_vertex(quad[v])
		var fm := MeshInstance3D.new()
		fm.name = "Waterfall"
		fm.mesh = fall.commit()
		var wmat := ShaderMaterial.new()
		wmat.shader = load("res://src/track/waterfall.gdshader")
		wmat.set_shader_parameter("seed", float(sd[4]))
		fm.material_override = wmat
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fm)
	# The stream on the plateau, running to the lip.
	var river := SurfaceTool.new()
	river.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ry := lip.y + 0.05
	var rp := [lip - wdir * 5.5 + up * 2.0, lip + wdir * 5.5 + up * 2.0, lip + wdir * 4.0 + up * 90.0, lip - wdir * 4.0 + up * 90.0]
	for v in [0, 2, 1, 0, 3, 2]:
		var q: Vector3 = rp[v]
		river.set_normal(Vector3.UP)
		river.add_vertex(Vector3(q.x, ry, q.z))
	var rmesh := MeshInstance3D.new()
	rmesh.name = "FallStream"
	rmesh.mesh = river.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.2, 0.38, 0.4)
	rmat.roughness = 0.15
	rmat.metallic_specular = 0.8
	rmesh.material_override = rmat
	add_child(rmesh)
	var foam := MeshInstance3D.new()
	foam.name = "FallFoam"
	var fdisc := CylinderMesh.new()
	fdisc.top_radius = 8.0
	fdisc.bottom_radius = 8.0
	fdisc.height = 0.05
	fdisc.radial_segments = 16
	foam.mesh = fdisc
	var fmat := ShaderMaterial.new()
	fmat.shader = load("res://src/track/waterfall.gdshader")
	fmat.set_shader_parameter("pool", true)
	foam.material_override = fmat
	foam.position = Vector3(foot.x, water_y + 0.13, foot.z) - up * 1.5
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(foam)
	var pool := MeshInstance3D.new()
	pool.name = "FallPool"
	var disc := CylinderMesh.new()
	disc.top_radius = 13.0
	disc.bottom_radius = 13.0
	disc.height = 0.2
	disc.radial_segments = 20
	pool.mesh = disc
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.16, 0.34, 0.36)
	pm.roughness = 0.15
	pm.metallic_specular = 0.8
	pool.material_override = pm
	pool.position = Vector3(pool_c.x, water_y, pool_c.z)
	add_child(pool)
	for k in 9:
		var mp := foot + along * _rng.randf_range(-8.0, 8.0) + up * _rng.randf_range(-8.0, 2.0)
		mp.y = water_y + _rng.randf_range(0.0, 7.0)
		var w := _rng.randf_range(12.0, 24.0)
		mist.append(Transform3D(Basis.from_scale(Vector3(w, w * 0.4, 1.0)), mp))
	_sprites("GlenTrees", "res://assets/env/tree_pine.png", Vector2(0.7, 2.0), pines, pt)
	_sprites("GlenBroadleaves", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), broads, bt)
	_sprites("GlenFerns", "res://assets/env/shrub.png", Vector2(1.0, 1.0), ferns, fern_tints)
	_build_mist(mist)


## Banks of mist (mist.gdshader) from per-bank transforms: position and width/height in the scale.
func _build_mist(xforms: Array[Transform3D]) -> void:
	if xforms.is_empty():
		return
	var img := Image.create(64, 32, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.12
	for y in 32:
		for x in 64:
			var dx := (x + 0.5) / 32.0 - 1.0
			var dy := (y + 0.5) / 16.0 - 1.0
			var v := clampf(1.0 - (dx * dx + dy * dy), 0.0, 1.0)
			v = v * v * (0.7 + 0.3 * noise.get_noise_2d(x, y))
			img.set_pixel(x, y, Color(v, v, v))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/track/mist.gdshader")
	mat.set_shader_parameter("puff", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("color", definition.fog_color.lightened(0.25))
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Mist"
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 30.0
	add_child(mi)


## Azores crater: two crater lakes (blue and green) joined under a stone bridge, a village of white
## houses with basalt trim and a church, blue hydrangea hedges along the roads, dark cedar forest on
## the crater walls, pastures with basalt stone walls, mist on the rim and the viewpoint sign.
func _build_azores() -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var n := samples.size()
	_build_lakes()
	if definition.bridge_half_length > 0.0:
		_build_stone_bridge(outer)
	var basalt := Color(0.2, 0.2, 0.22)
	# Hydrangea hedges.
	var hedges: Array[Transform3D] = []
	var hedge_tints := PackedColorArray()
	for i in range(0, n, 2):
		if _on_bridge(i):
			continue
		for side in [-1.0, 1.0]:
			if _rng.randf() < 0.15:
				continue
			var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(0.8, 2.2)) + tangents[i] * _rng.randf_range(-1.5, 1.5)
			p.y = ground_height(p.x, p.z) - 0.1
			if _in_lake(p, 2.0) or _too_close(p, outer + 0.5):
				continue
			var s := _rng.randf_range(1.3, 1.8)
			hedges.append(Transform3D(Basis.from_scale(Vector3(s * 1.6, s, 1.0)), p))
			var v := _rng.randf_range(0.85, 1.1)
			hedge_tints.append(Color(v * _rng.randf_range(0.9, 1.05), v, v))
	_sprites("Hydrangeas", "res://assets/env/hydrangea.png", Vector2(2.0, 1.0), hedges, hedge_tints)
	# Village.
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var placed: Array[Vector4] = []
	if definition.village_radius > 0.0:
		# Houses line the road through the village, closer together towards the centre.
		var vr := definition.village_radius
		for side in [-1.0, 1.0]:
			var i := 0
			while i < n:
				var s2 := Vector2(samples[i].x, samples[i].z)
				var dv := s2.distance_to(definition.village_at) / vr
				var half := Vector3(_rng.randf_range(4.0, 6.5), 0.0, _rng.randf_range(4.0, 6.0))
				half.y = (2 if dv < 0.45 and _rng.randf() < 0.7 else 1) * 1.8 + 0.4
				if dv < 1.25 and _rng.randf() < 1.1 - dv * 0.8:
					var c := samples[i] + _flat_out(i, side) * (outer * _wscale[i] + 2.0 + half.z)
					var basis := Basis.looking_at(-_flat_out(i, side), Vector3.UP)
					if not _in_lake(c, half.z + 6.0) and _house_free(c, half, basis, outer + 1.2, placed):
						c.y = ground_height(c.x, c.z) - 0.6
						_azores_house(walls, roofs, c, half, basis, basalt)
						placed.append(Vector4(c.x, c.z, maxf(half.x, half.z), 0))
				i += int(half.x * 2.0 / SPACING) + (1 if dv < 0.6 else 3)
		# Back streets: blocks of houses on a street grid, dense in the centre and thinning out.
		var step := 15.0
		var cells := int(vr * 1.3 / step)
		for gz in range(-cells, cells + 1):
			for gx in range(-cells, cells + 1):
				var c := Vector3(definition.village_at.x + gx * step + _rng.randf_range(-2.0, 2.0), 0.0, definition.village_at.y + gz * step + _rng.randf_range(-2.0, 2.0))
				var dv := Vector2(c.x, c.z).distance_to(definition.village_at) / vr
				if dv > 1.3 or _rng.randf() > pow(maxf(1.0 - dv * 0.8, 0.0), 1.6) * 0.95:
					continue
				var half := Vector3(_rng.randf_range(4.0, 6.2), 0.0, _rng.randf_range(4.0, 6.0))
				half.y = (2 if dv < 0.4 and _rng.randf() < 0.6 else 1) * 1.8 + 0.4
				var basis := Basis(Vector3.UP, (PI * 0.5) * (_rng.randi() % 4) + _rng.randf_range(-0.05, 0.05))
				if _in_lake(c, half.z + 8.0) or not _house_free(c, half, basis, outer + 3.0, placed):
					continue
				c.y = ground_height(c.x, c.z) - 0.6
				_azores_house(walls, roofs, c, half, basis, basalt)
				placed.append(Vector4(c.x, c.z, maxf(half.x, half.z), 0))
		_azores_church(walls, roofs, outer, placed, basalt)
	var wm := MeshInstance3D.new()
	wm.name = "Village"
	wm.mesh = walls.commit()
	wm.material_override = surface_material("res://assets/env/town_facade.png", 3.4, true)
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wm)
	var rm := MeshInstance3D.new()
	rm.name = "VillageRoofs"
	rm.mesh = roofs.commit()
	rm.material_override = surface_material("res://assets/env/roof_tiles.png", 2.0, true)
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rm)
	# Cedar forest on the crater walls and a few trees on the pastures.
	_pine_share = 0.85
	_tree_scale = 1.4
	var pines: Array[Transform3D] = []
	var broads: Array[Transform3D] = []
	var pt := PackedColorArray()
	var bt := PackedColorArray()
	var cr := definition.crater_radius
	var b := Rect2(definition.crater_center - Vector2(cr, cr), Vector2(cr, cr) * 2.0)
	var made := 0
	var tries := 0
	var cc := definition.crater_center
	while made < 6500 and tries < 60000:
		tries += 1
		var p := Vector3(_rng.randf_range(b.position.x, b.end.x), 0.0, _rng.randf_range(b.position.y, b.end.y))
		var r := Vector2(p.x, p.z).distance_to(cc)
		var on_wall := r > definition.crater_floor_radius + 120.0 and r < definition.crater_radius - 60.0
		if not on_wall and _rng.randf() > 0.06:
			continue
		var crowded := false
		for q in placed:
			if Vector2(p.x - q.x, p.z - q.y).length() < q.z * 1.5 + 3.0:
				crowded = true
				break
		if _in_fall_rocks(p, outer):
			continue
		var by_edge := false
		for si in _samples_near(p, 70.0):
			if _glen_edge(si) and _lake_side(p, si) and Vector2(p.x, p.z).distance_to(Vector2(samples[si].x, samples[si].z)) < 70.0:
				by_edge = true
				break
		if by_edge:
			continue
		if not crowded and _add_tree(p, outer + 6.0, pines, broads, pt, bt):
			made += 1
	for k in pt.size():
		pt[k] = Color(pt[k].r * 0.6, pt[k].g * 0.8, pt[k].b * 0.62)
	_sprites("Cedars", "res://assets/env/tree_pine.png", Vector2(0.7, 2.0), pines, pt)
	_azores_glen(outer)
	_sprites("PastureTrees", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), broads, bt)
	# Pastures: low basalt stone walls in a patchwork on the crater floor and outside the rim.
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 0
	tries = 0
	while segs < 420 and tries < 9000:
		tries += 1
		var p := Vector3(_rng.randf_range(b.position.x, b.end.x), 0.0, _rng.randf_range(b.position.y, b.end.y))
		var r := Vector2(p.x, p.z).distance_to(cc)
		if r > definition.crater_floor_radius + 180.0 or Vector2(p.x, p.z).distance_to(definition.village_at) < definition.village_radius * 1.1:
			continue
		var dir := Vector3.RIGHT.rotated(Vector3.UP, _rng.randi_range(0, 3) * PI * 0.5 + _rng.randf_range(-0.2, 0.2))
		var length := _rng.randf_range(30.0, 80.0)
		var a := p
		var e := p + dir * length
		if _too_close(a, outer + 4.0) or _too_close(e, outer + 4.0) or _in_lake(a, 4.0) or _in_lake(e, 4.0) or _too_close((a + e) * 0.5, outer + 4.0):
			continue
		var steps := int(length / 6.0)
		var clear := true
		for k in steps + 1:
			if _too_close(a.lerp(e, float(k) / steps), outer + 4.0):
				clear = false
				break
		if not clear:
			continue
		for k in steps:
			var q0 := a.lerp(e, float(k) / steps)
			var q1 := a.lerp(e, float(k + 1) / steps)
			var mid := (q0 + q1) * 0.5
			mid.y = ground_height(mid.x, mid.z) + 0.45
			_box_st(stone, mid, Vector3(0.35, 0.65, q0.distance_to(q1) * 0.5 + 0.1), Basis.looking_at(dir, Vector3.UP), basalt.lightened(_rng.randf_range(0.0, 0.15)))
		segs += 1
	_build_farmland(outer, basalt)
	var sm := MeshInstance3D.new()
	sm.name = "StoneWalls"
	sm.mesh = stone.commit()
	sm.material_override = surface_material("res://assets/env/rock.png", 2.0, true)
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sm)
	# Mist drifting over the rim, and the viewpoint sign at the top.
	var mist: Array[Transform3D] = []
	var top_i := 0
	for i in n:
		if samples[i].y > samples[top_i].y:
			top_i = i
		if i % 14 == 0 and samples[i].y > 55.0:
			var side := 1.0 if _rng.randf() < 0.5 else -1.0
			var p := samples[i] + _flat_out(i, side) * (outer + _rng.randf_range(6.0, 40.0))
			p.y = ground_height(p.x, p.z) + _rng.randf_range(1.0, 6.0)
			var w := _rng.randf_range(30.0, 60.0)
			mist.append(Transform3D(Basis.from_scale(Vector3(w, w * 0.2, 1.0)), p))
	_build_mist(mist)
	var out := _flat_out(top_i, 1.0)
	if Vector2(samples[top_i].x + out.x, samples[top_i].z + out.z).distance_to(cc) < Vector2(samples[top_i].x, samples[top_i].z).distance_to(cc):
		out = -out
	var sign_p := samples[top_i] + out * (outer + 3.0)
	sign_p.y = ground_height(sign_p.x, sign_p.z)
	var holder := Node3D.new()
	holder.name = "Viewpoint"
	holder.transform = Transform3D(Basis.looking_at(out, Vector3.UP), sign_p)
	add_child(holder)
	var post := LowPoly.material(Color(0.35, 0.25, 0.16))
	for x in [-1.4, 1.4]:
		LowPoly.box(holder, Vector3(0.12, 2.2, 0.12), Vector3(x, 1.1, 0.0), post)
	LowPoly.box(holder, Vector3(3.4, 0.8, 0.1), Vector3(0, 1.9, 0), LowPoly.material(Color(0.45, 0.3, 0.18)))
	var label := Label3D.new()
	label.text = "MIRADOURO\nDA CALDEIRA"
	label.font_size = 64
	label.pixel_size = 0.0085
	label.modulate = Color(0.95, 0.92, 0.82)
	label.outline_size = 0
	label.position = Vector3(0, 1.9, 0.06)
	label.rotation.y = PI
	label.double_sided = true
	holder.add_child(label)


## Farmland on the crater floor: scattered farmhouses and herds of black-and-white cows on the
## pastures.
func _build_farmland(outer: float, basalt: Color) -> void:
	var cr := definition.crater_floor_radius + 150.0
	var cc := definition.crater_center
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var placed: Array[Vector4] = []
	var farms := 0
	for attempt in 600:
		if farms >= 28:
			break
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * cr
		var c := Vector3(cc.x + cos(a) * r, 0.0, cc.y + sin(a) * r)
		if Vector2(c.x, c.z).distance_to(definition.village_at) < definition.village_radius * 1.3 or _in_lake(c, 25.0):
			continue
		var half := Vector3(_rng.randf_range(5.0, 7.0), 2.2, _rng.randf_range(4.0, 5.0))
		var basis := Basis(Vector3.UP, _rng.randf() * TAU)
		if not _house_free(c, half, basis, outer + 14.0, placed):
			continue
		c.y = ground_height(c.x, c.z) - 0.6
		_azores_house(walls, roofs, c, half, basis, basalt)
		_box_st(walls, c + basis.x * (half.x + 3.5) + Vector3.UP * 1.0, Vector3(3.0, 2.0, half.z * 0.8), basis, Color(0.55, 0.52, 0.48))
		placed.append(Vector4(c.x, c.z, half.x + 6.0, 0))
		farms += 1
	var fm := MeshInstance3D.new()
	fm.name = "Farms"
	fm.mesh = walls.commit()
	fm.material_override = surface_material("res://assets/env/town_facade.png", 3.4, true)
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fm)
	var fr := MeshInstance3D.new()
	fr.name = "FarmRoofs"
	fr.mesh = roofs.commit()
	fr.material_override = surface_material("res://assets/env/roof_tiles.png", 2.0, true)
	fr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fr)
	# Cows: a few herds of small low-poly cows grazing.
	var cows := SurfaceTool.new()
	cows.begin(Mesh.PRIMITIVE_TRIANGLES)
	var herds := 0
	for attempt in 300:
		if herds >= 16:
			break
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * cr
		var hc := Vector3(cc.x + cos(a) * r, 0.0, cc.y + sin(a) * r)
		if _in_lake(hc, 30.0) or _too_close(hc, outer + 25.0) or Vector2(hc.x, hc.z).distance_to(definition.village_at) < definition.village_radius * 1.2:
			continue
		herds += 1
		for k in _rng.randi_range(5, 12):
			var p := hc + Vector3(_rng.randf_range(-22.0, 22.0), 0.0, _rng.randf_range(-22.0, 22.0))
			if _too_close(p, outer + 12.0) or _in_lake(p, 8.0):
				continue
			p.y = ground_height(p.x, p.z)
			_cow(cows, p, Basis(Vector3.UP, _rng.randf() * TAU))
	var cm := MeshInstance3D.new()
	cm.name = "Cows"
	cm.mesh = cows.commit()
	var cmat := StandardMaterial3D.new()
	cmat.vertex_color_use_as_albedo = true
	cmat.roughness = 1.0
	cm.material_override = cmat
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cm)


## A small black-and-white cow (Azorean dairy herd), about 2.3 m long.
func _cow(st: SurfaceTool, p: Vector3, basis: Basis) -> void:
	var white := Color(0.92, 0.9, 0.86)
	var black := Color(0.08, 0.08, 0.09)
	var body := white if _rng.randf() < 0.5 else black
	var patch := black if body == white else white
	_box_st(st, p + Vector3.UP * 1.05, Vector3(0.5, 0.42, 1.05), basis, body, true)
	_box_st(st, p + Vector3.UP * 1.12 + basis.z * (_rng.randf_range(-0.4, 0.4)) + basis.x * 0.5, Vector3(0.02, 0.3, 0.35), basis, patch)
	_box_st(st, p + Vector3.UP * 1.12 + basis.z * (_rng.randf_range(-0.4, 0.4)) - basis.x * 0.5, Vector3(0.02, 0.3, 0.35), basis, patch)
	var head := p + Vector3.UP * (1.1 if _rng.randf() < 0.5 else 0.55) - basis.z * 1.25
	_box_st(st, head, Vector3(0.24, 0.24, 0.32), basis, black, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box_st(st, p + basis.x * (sx * 0.32) + basis.z * (sz * 0.75) + Vector3.UP * 0.33, Vector3(0.08, 0.33, 0.08), basis, body.darkened(0.2))


## White Azorean house: whitewashed walls, dark basalt corner pilasters, plinth and window band,
## and a red tiled gable roof.
func _azores_house(walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, basalt: Color) -> void:
	_house(walls, roofs, c, half, basis, Color(1.0, 0.99, 0.96), true)
	var h := half.y * 2.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box_st(walls, c + basis.x * (sx * half.x) + basis.z * (sz * half.z) + Vector3.UP * (h * 0.5 - 1.0), Vector3(0.35, h * 0.5 + 1.0, 0.35), basis, basalt)
	_box_st(walls, c + Vector3.UP * 0.1, Vector3(half.x + 0.08, 0.7, half.z + 0.08), basis, basalt)
	_box_st(walls, c + Vector3.UP * (h - 0.15), Vector3(half.x + 0.1, 0.18, half.z + 0.1), basis, basalt)


## The village church: a tall white nave with basalt trim facing the road, and a bell tower.
func _azores_church(walls: SurfaceTool, roofs: SurfaceTool, outer: float, placed: Array[Vector4], basalt: Color) -> void:
	var n := samples.size()
	for attempt in 60:
		var i := _rng.randi() % n
		if Vector2(samples[i].x, samples[i].z).distance_to(definition.village_at) > definition.village_radius * 0.7:
			continue
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var half := Vector3(6.5, 5.5, 11.0)
		var basis := Basis.looking_at(-_flat_out(i, side), Vector3.UP).rotated(Vector3.UP, PI * 0.5)
		var c := samples[i] + _flat_out(i, side) * (outer + 8.0 + half.z)
		if _in_lake(c, 20.0) or not _house_free(c, half, basis, outer + 3.0, placed):
			continue
		c.y = ground_height(c.x, c.z) - 0.6
		_azores_house(walls, roofs, c, half, basis, basalt)
		var tower_c := c + basis.z * (half.z + 2.6)
		_bell_tower(walls, roofs, tower_c, Vector3(2.6, 9.5, 2.6))
		placed.append(Vector4(c.x, c.z, half.z + 4.0, 0))
		return


## Lake water discs (lake.gdshader) at the lake level.
func _build_lakes() -> void:
	for k in definition.lakes.size():
		var l := definition.lakes[k]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 40
		var rr := l.z + 30.0
		for s in segs:
			var a0 := TAU * s / segs
			var a1 := TAU * (s + 1) / segs
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(l.x, -1.0, l.y))
			st.add_vertex(Vector3(l.x + cos(a1) * rr, -1.0, l.y + sin(a1) * rr))
			st.add_vertex(Vector3(l.x + cos(a0) * rr, -1.0, l.y + sin(a0) * rr))
		var mi := MeshInstance3D.new()
		mi.name = "Lake%d" % k
		mi.mesh = st.commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/track/lake.gdshader")
		mat.set_shader_parameter("water", definition.lake_colors[k] if k < definition.lake_colors.size() else Color(0.1, 0.32, 0.5))
		mat.set_shader_parameter("sky", definition.sky_horizon_color)
		mat.set_shader_parameter("centre", Vector2(l.x, l.y))
		mat.set_shader_parameter("radius", l.z)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Old stone bridge where the road crosses between the lakes: a tall, gently curving viaduct of dark
## basalt with a row of round arches springing from the water, solid spandrels up to the road, moss
## along the top and a cutwater at every pier.
func _build_stone_bridge(outer: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var moss_st := SurfaceTool.new()
	moss_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := samples.size()
	var first := -1
	for i in n:
		if _on_bridge(i) and not _on_bridge((i - 1 + n) % n):
			first = i
			break
	if first < 0:
		return
	# Points every metre along the bridge, from shore to shore (plus a few metres of abutment).
	var pts: Array[Vector3] = []
	var outs: Array[Vector3] = []
	var start := (first - 4 + n) % n
	var k := 0
	while k < n:
		var i := (start + k) % n
		var j := (i + 1) % n
		for sub in 3:
			var t := sub / 3.0
			pts.append(samples[i].lerp(samples[j], t))
			outs.append(_flat_out(i, 1.0).lerp(_flat_out(j, 1.0), t).normalized())
		k += 1
		if k > 8 and not _on_bridge(i) and not _on_bridge((i + 4) % n):
			break
	var stone := Color(0.3, 0.3, 0.31)
	var moss := Color(0.3, 0.42, 0.22)
	var bed := -7.5
	var water := -1.0
	var period := 17.0
	var pier := 3.4
	var half_w := outer + 0.6
	var along := 0.0
	var prev_soffit := INF
	for q in pts.size() - 1:
		var p0 := pts[q]
		var p1 := pts[q + 1]
		var seg := p0.distance_to(p1)
		var u0 := fmod(along, period)
		var u1 := fmod(along + seg, period)
		along += seg
		var soffit0 := _arch_y(u0, period, pier, water, p0.y)
		var soffit1 := _arch_y(u1 if u1 > u0 else period, period, pier, water, p1.y)
		var deck0 := p0.y - 0.35
		var deck1 := p1.y - 0.35
		for side in [-1.0, 1.0]:
			var o0: Vector3 = outs[q] * (side * half_w)
			var o1: Vector3 = outs[q + 1] * (side * half_w)
			var a0 := Vector3(p0.x + o0.x, soffit0, p0.z + o0.z)
			var a1 := Vector3(p1.x + o1.x, soffit1, p1.z + o1.z)
			_lit_quad(st, a0, a1, Vector3(a1.x, deck1, a1.z), Vector3(a0.x, deck0, a0.z), stone * (0.92 + 0.08 * sin(along * 0.7)), outs[q] * side)
			# Moss creeping over the top course and dripping from the cornice.
			_lit_quad(moss_st, Vector3(a0.x, deck0 - 0.9, a0.z), Vector3(a1.x, deck1 - 0.9, a1.z), Vector3(a1.x, deck1 + 0.02, a1.z), Vector3(a0.x, deck0 + 0.02, a0.z), moss, outs[q] * side)
		var l0 := Vector3(p0.x - outs[q].x * half_w, soffit0, p0.z - outs[q].z * half_w)
		var r0 := Vector3(p0.x + outs[q].x * half_w, soffit0, p0.z + outs[q].z * half_w)
		var l1 := Vector3(p1.x - outs[q + 1].x * half_w, soffit1, p1.z - outs[q + 1].z * half_w)
		var r1 := Vector3(p1.x + outs[q + 1].x * half_w, soffit1, p1.z + outs[q + 1].z * half_w)
		_lit_quad(st, l0, r0, r1, l1, stone.darkened(0.35), Vector3.DOWN)
		if u1 < u0 or q == 0:
			# A pier: cutwater on both faces, down to the lake bed.
			var fwd := (p1 - p0)
			fwd.y = 0.0
			var basis := Basis.looking_at(fwd.normalized(), Vector3.UP)
			var pc := Vector3(p1.x, (water + 1.5 + bed) * 0.5, p1.z)
			for side in [-1.0, 1.0]:
				var tip: Vector3 = pc + outs[q] * (side * (half_w + 1.6))
				var base_l: Vector3 = pc + outs[q] * (side * half_w) - basis.z * (pier * 0.5)
				var base_r: Vector3 = pc + outs[q] * (side * half_w) + basis.z * (pier * 0.5)
				var top_y := water + 1.6
				_lit_quad(st, Vector3(base_l.x, bed, base_l.z), Vector3(tip.x, bed, tip.z), Vector3(tip.x, top_y, tip.z), Vector3(base_l.x, top_y + 0.8, base_l.z), stone.darkened(0.1), basis.z * -1.0 + outs[q] * side)
				_lit_quad(st, Vector3(tip.x, bed, tip.z), Vector3(base_r.x, bed, base_r.z), Vector3(base_r.x, top_y + 0.8, base_r.z), Vector3(tip.x, top_y, tip.z), stone.darkened(0.1), basis.z + outs[q] * side)
		prev_soffit = soffit1
	var mi := MeshInstance3D.new()
	mi.name = "StoneBridge"
	mi.mesh = st.commit()
	mi.material_override = surface_material("res://assets/env/rock.png", 2.5, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var mm := MeshInstance3D.new()
	mm.name = "BridgeMoss"
	mm.mesh = moss_st.commit()
	mm.material_override = surface_material("res://assets/env/grass.png", 3.0, true)
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)


## Underside of the bridge at position u within one arch period: the lake bed under a pier, a round
## arch (springing from just above the water) elsewhere, never higher than 3 m under the deck.
func _arch_y(u: float, period: float, pier: float, water: float, deck: float) -> float:
	if u < pier * 0.5 or u > period - pier * 0.5:
		return -7.5
	var span := period - pier
	var x := (u - pier * 0.5) / span * 2.0 - 1.0
	var spring := maxf(water + 1.6, deck - 5.0 - span * 0.5)
	var rise := minf(span * 0.5, deck - 3.0 - spring)
	return spring + rise * sqrt(maxf(1.0 - x * x, 0.0))


## Desert: textured mesas and buttes, with sprite shrubs and cacti near the road.
func _build_desert() -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	_plan_backdrop(170.0)
	_build_landforms(outer)
	var shrubs: Array[Transform3D] = []
	var cacti: Array[Transform3D] = []
	var st := PackedColorArray()
	var ct := PackedColorArray()
	var n := samples.size()
	for i in range(0, n, 2):
		for side in [-1.0, 1.0]:
			for c in _rng.randi_range(0, 3):
				var d := outer + 3.0 + _rng.randf_range(0.0, 45.0)
				var p := samples[i] + _flat_out(i, side) * (d + _embank_reach(samples[i].y)) + tangents[i] * _rng.randf_range(-3.0, 3.0)
				p.y = ground_height(p.x, p.z) - 0.1
				if _too_close(p, outer + 3.0):
					continue
				var shade := _rng.randf_range(0.62, 0.92)
				if _rng.randf() < 0.22:
					var h := _rng.randf_range(3.0, 6.0)
					cacti.append(Transform3D(Basis.from_scale(Vector3(h * 0.5, h * 0.5, 1.0)), p))
					ct.append(Color(shade, shade, shade))
				else:
					var s := _rng.randf_range(1.0, 2.2)
					shrubs.append(Transform3D(Basis.from_scale(Vector3(s, s, 1.0)), p))
					st.append(Color(shade, shade, shade))
	_sprites("Shrubs", "res://assets/env/shrub.png", Vector2(1.0, 1.0), shrubs, st)
	_sprites("Cacti", "res://assets/env/cactus.png", Vector2(1.0, 2.0), cacti, ct)


## One MultiMesh of camera-facing sprites. `aspect` is the quad size before per-instance scaling.
func _sprites(node_name: String, tex_path: String, aspect: Vector2, xforms: Array[Transform3D], tints: PackedColorArray) -> void:
	if xforms.is_empty():
		return
	var quad := QuadMesh.new()
	quad.size = aspect
	quad.center_offset = Vector3(0.0, aspect.y * 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/track/billboard.gdshader")
	mat.set_shader_parameter("sprite", load(tex_path))
	mat.set_shader_parameter("tint", definition.sun_color.lerp(Color.WHITE, 0.5) * 0.95)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = xforms.size()
	for k in xforms.size():
		mm.set_instance_transform(k, xforms[k])
		mm.set_instance_color(k, tints[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


## Chain-link catch fence on top of the barriers, both sides.
func _build_fence(offset: float, wall_h: float) -> void:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var height := 2.6
	var n := samples.size()
	var gt2 := GameSettings.gt_style and GameSettings.gt_iter >= 2
	for side in [-1.0, 1.0]:
		for i in n:
			var j := (i + 1) % n
			var a := _point(i, side * offset, wall_h)
			var b := _point(j, side * offset, wall_h)
			var a2 := a + Vector3.UP * height
			var b2 := b + Vector3.UP * height
			var u0 := distances[i] / 4.0
			var u1 := u0 + a.distance_to(b) / 4.0
			for v in [[a, u0, 1.0], [b, u1, 1.0], [b2, u1, 0.0], [a, u0, 1.0], [b2, u1, 0.0], [a2, u0, 0.0]]:
				verts.append(v[0])
				uvs.append(Vector2(v[1], v[2] * (1.0 if gt2 else 1.3)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/env/gt/gt2_fence.png" if gt2 else "res://assets/env/fence.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.85, 0.85)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.uv1_scale = Vector3(1.0, 1.0, 1.0)
	if gt2:
		# Iteration 2: thin wires blend into a soft grey with distance instead of sparkling, which
		# matters most at the low 3D resolutions of the Authentic picture.
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.albedo_color = Color(0.78, 0.79, 0.8)
	var mi := MeshInstance3D.new()
	mi.name = "CatchFence"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# The fence is solid: cars that climb the barrier are stopped instead of flying out.
	var body := StaticBody3D.new()
	body.name = "CatchFenceBody"
	body.set_meta("surface", Surface.TARMAC)
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(verts)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


## Advertising boards behind the barriers along the straighter parts of the track.
func _build_hoardings() -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0) + 1.5
	var n := samples.size()
	var next_d := 40.0
	var k := 0
	for i in n:
		if distances[i] < next_d:
			continue
		if curvature[i] > 0.006 or absf(bank_signed[i]) > 0.05 or in_tunnel(i, 6):
			continue
		next_d = distances[i] + _rng.randf_range(45.0, 80.0)
		var side := 1.0 if k % 2 == 0 else -1.0
		var brand := _rng.randi() % BannerBrands.BRANDS.size()
		k += 1
		var base := samples[i] + _flat_out(i, side) * outer
		base.y = maxf(samples[i].y, 0.0)
		var z := -_flat_out(i, side)
		var basis := Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z)
		var holder := Node3D.new()
		holder.transform = Transform3D(basis, base)
		add_child(holder)
		var legs := LowPoly.material(Color(0.4, 0.4, 0.42))
		for x in [-3.5, 3.5]:
			LowPoly.box(holder, Vector3(0.15, 1.2, 0.15), Vector3(x, 0.6, 0.0), legs)
		LowPoly.box(holder, Vector3(9.0, 1.8, 0.2), Vector3(0, 2.1, 0), _sign_mat(BannerBrands.BRANDS[brand][2]))
		var face := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(8.8, 1.1)
		face.mesh = qm
		face.position = Vector3(0, 2.1, 0.11)
		face.material_override = _board_material(brand)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(face)
		if _night():
			_board_spots(holder.transform, 9.0, 1.2, 1.8, 0.1)



## Sponsor banners on the inner face of the walls (D-042, D-043): not everywhere, only where a real
## circuit sells the space: both sides of the start/finish straight and the outside of the biggest
## corners, each a short run of one or two brands. They glow on night tracks.
func _build_trackside_banners() -> void:
	var n := samples.size()
	var sh_out := definition.road_width * 0.5 + definition.kerb_width + definition.shoulder_width
	var bh := clampf(definition.wall_height - 0.2, 0.6, 1.3)
	var y0 := clampf((definition.wall_height - bh) * 0.5, 0.06, 0.25)
	var span := maxi(2, roundi(bh * 8.0 / SPACING))
	var runs: Array = []
	# start/finish straight: just past the line (and the pits) on both sides
	for side in [-1.0, 1.0]:
		runs.append([PIT_AFTER + 2, 6, side])
	# the biggest corners, at least 250 m apart, a run on the outside leading into the apex
	var zones := clampi(int(length / 900.0) + 2, 3, 8)
	var picked: Array[int] = []
	var order: Array = range(n)
	order.sort_custom(func(x: int, y: int) -> bool: return curvature[x] > curvature[y])
	for i: int in order:
		if picked.size() >= zones or curvature[i] < 0.004:
			break
		var ok := absf(distances[i]) > 120.0 and length - distances[i] > 120.0
		for q in picked:
			var dd := absf(distances[i] - distances[q])
			if minf(dd, length - dd) < 250.0:
				ok = false
		if ok:
			picked.append(i)
	for i in picked:
		var turn := tangents[i].cross(tangents[(i + 6) % n]).dot(ups[i])
		var side := 1.0 if turn > 0.0 else -1.0
		var cnt := _rng.randi_range(3, 6)
		runs.append([posmod(i - span * (cnt - 1), n), cnt, side])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for run in runs:
		var side: float = run[2]
		var o: float = side * (sh_out - 0.04)
		var brands := [_rng.randi() % BannerBrands.BRANDS.size(), _rng.randi() % BannerBrands.BRANDS.size()]
		for r in int(run[1]):
			var i: int = int(run[0]) + r * span
			if i >= n - span or not _banner_free(i, span, side):
				continue
			var uv := BannerBrands.uv_rect(brands[r % 2])
			for k in span:
				var a := i + k
				var b := a + 1
				var t0 := float(k) / span
				var t1 := float(k + 1) / span
				if side > 0.0:
					t0 = 1.0 - t0
					t1 = 1.0 - t1
				var u0 := uv.position.x + uv.size.x * t0
				var u1 := uv.position.x + uv.size.x * t1
				var v_top := uv.position.y + 0.004
				var v_bot := uv.end.y - 0.004
				var nrm: Vector3 = -rights[a] * side
				var quad := [[_point(a, o, y0), Vector2(u0, v_bot)], [_point(b, o, y0), Vector2(u1, v_bot)],
					[_point(b, o, y0 + bh), Vector2(u1, v_top)], [_point(a, o, y0 + bh), Vector2(u0, v_top)]]
				for q in [0, 1, 2, 0, 2, 3]:
					st.set_normal(nrm)
					st.set_uv(quad[q][1])
					st.add_vertex(quad[q][0])
			count += 1
	if count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "TracksideBanners"
	mi.mesh = st.commit()
	mi.material_override = banner_material(_night())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## True when a banner can hang on the wall from sample i over span samples: not in a tunnel, not
## where the pits or a tunnel mouth sit on that side.
func _banner_free(i: int, span: int, side: float) -> bool:
	var n := samples.size()
	for k in [0, span]:
		if in_tunnel((i + k) % n, 2):
			return false
	for b in _blocked:
		if b[2] != side:
			continue
		var d := posmod(i - int(b[0]), n)
		if d < int(b[1]) or posmod(int(b[0]) - i, n) < span:
			return false
	return true



## One brand's strip of the atlas, for a single hoarding face.
func _board_material(brand: int) -> StandardMaterial3D:
	var key := Vector2i(brand, 1 if _night() else 0)
	if _banner_mats.has(key):
		return _banner_mats[key]
	var m: StandardMaterial3D = banner_material(_night()).duplicate()
	var r := BannerBrands.uv_rect(brand)
	m.uv1_scale = Vector3(r.size.x, r.size.y, 1.0)
	m.uv1_offset = Vector3(r.position.x, r.position.y, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_BACK
	_banner_mats[key] = m
	return m


static var _banner_mats := {}


## The atlas material shared by wall banners and hoardings; lit from within on night tracks.
static func banner_material(night: bool) -> StandardMaterial3D:
	if _banner_mats.has(night):
		return _banner_mats[night]
	var m := StandardMaterial3D.new()
	var tex: Texture2D = load("res://assets/env/banners.png")
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	if night:
		m.emission_enabled = true
		m.emission_texture = tex
		m.emission_energy_multiplier = 0.55
	_banner_mats[night] = m
	return m


# --- Painted-image scenery (D-026) ---------------------------------------------------------------

const STAND_GAP := 3.0
const STAND_DEPTH := 9.0
const STAND_FRONT_H := 2.5
const STAND_RISE := 7.0


## Chooses where the grandstands go: spread around the lap, on the outside of the bend there.
func _plan_stands() -> void:
	_blocked.clear()
	if definition.pit_building:
		_blocked.append([posmod(-PIT_BEFORE, samples.size()), PIT_BEFORE + PIT_AFTER, definition.pit_side])
	_stands.clear()
	var n := samples.size()
	var count := definition.grandstands
	for s in count:
		var length := _rng.randi_range(14, 22)
		var start := int((float(s) + _rng.randf_range(0.15, 0.55)) / count * n) % n
		var turn := tangents[start].cross(tangents[(start + 6) % n]).dot(ups[start])
		var side := 1.0 if turn > 0.0 else -1.0
		if absf(turn) < 0.01:
			side = 1.0 if _rng.randf() < 0.5 else -1.0
		for b in _blocked:
			if b[2] == side and (posmod(start - b[0], n) <= b[1] or posmod(b[0] - start, n) <= length):
				side = -side
		_stands.append([start, length, side])
	_plan_tunnel()


func _near_stand(p: Vector3) -> bool:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	for st in _stands + _blocked:
		for k in range(0, st[1] + 1, 2):
			var i: int = (st[0] + k) % samples.size()
			var c := samples[i] + _flat_out(i, st[2]) * (outer + STAND_GAP + STAND_DEPTH * 0.5)
			if Vector2(p.x - c.x, p.z - c.z).length() < STAND_DEPTH + 6.0:
				return true
	return false


func _in_stand(i: int, side: float) -> bool:
	var n := samples.size()
	for st in _stands + _blocked:
		if st[2] == side and posmod(i - st[0], n) <= st[1] + 1:
			return true
	return false


static func _strip_material(tex_path: String, cutout: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(tex_path)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	if cutout:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
	return m


## Grandstands: a sloping plane painted with a crowd texture, raised on see-through steel lattice.
func _build_stands() -> void:
	if _stands.is_empty():
		return
	var n := samples.size()
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var seats := SurfaceTool.new()
	seats.begin(Mesh.PRIMITIVE_TRIANGLES)
	var truss := SurfaceTool.new()
	truss.begin(Mesh.PRIMITIVE_TRIANGLES)
	for st in _stands:
		var side: float = st[2]
		var front := []
		var back := []
		var dist := [0.0]
		for k in st[1] + 1:
			var i: int = (st[0] + k) % n
			var y := maxf(samples[i].y, 0.0)
			var f := samples[i] + _flat_out(i, side) * (outer + STAND_GAP)
			var b := samples[i] + _flat_out(i, side) * (outer + STAND_GAP + STAND_DEPTH)
			front.append(Vector3(f.x, y + STAND_FRONT_H, f.z))
			back.append(Vector3(b.x, y + STAND_FRONT_H + STAND_RISE, b.z))
			if k > 0:
				dist.append(dist[k - 1] + (front[k] - front[k - 1]).length())
		var shade := Color(1, 1, 1)
		for k in st[1]:
			var u0: float = dist[k] / 8.0
			var u1: float = dist[k + 1] / 8.0
			_uv_quad(seats, front[k], front[k + 1], back[k + 1], back[k], Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0), shade)
			for edge in [front, back]:
				var top0: Vector3 = edge[k]
				var top1: Vector3 = edge[k + 1]
				var g0 := Vector3(top0.x, ground_height(top0.x, top0.z) - 0.3, top0.z)
				var g1 := Vector3(top1.x, ground_height(top1.x, top1.z) - 0.3, top1.z)
				_uv_quad(truss, g0, g1, top1, top0, Vector2(u0 * 2.0, (top0.y - g0.y) / 4.0), Vector2(u1 * 2.0, (top1.y - g1.y) / 4.0), Vector2(u1 * 2.0, 0), Vector2(u0 * 2.0, 0), shade)
		for end in [0, st[1]]:
			var f: Vector3 = front[end]
			var b: Vector3 = back[end]
			var fg := Vector3(f.x, ground_height(f.x, f.z) - 0.3, f.z)
			var bg := Vector3(b.x, ground_height(b.x, b.z) - 0.3, b.z)
			var wd := STAND_DEPTH / 4.0
			_uv_quad(truss, fg, bg, b, f, Vector2(0, (f.y - fg.y) / 4.0), Vector2(wd, (b.y - bg.y) / 4.0), Vector2(wd, 0), Vector2(0, 0), shade)
	var mesh := seats.commit()
	truss.commit(mesh)
	if GameSettings.gt_style and GameSettings.gt_iter >= 2:
		# Iteration 2: simple painted crowd and a solid painted frame instead of a see-through lattice.
		mesh.surface_set_material(0, _strip_material("res://assets/env/gt/gt2_crowd.png", false))
		mesh.surface_set_material(1, _strip_material("res://assets/env/gt/gt2_stand_side.png", false))
	else:
		mesh.surface_set_material(0, _strip_material("res://assets/env/crowd.png", false))
		mesh.surface_set_material(1, _strip_material("res://assets/env/truss.png", true))
	var mi := MeshInstance3D.new()
	mi.name = "Grandstands"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Forest walls: long painted strips of tree line that follow the circuit at two distances, the far
## one taller and darker, so the woods read as deep without thousands of trees.
## Painted backdrop strips (forest or cliffs) following the track at a distance. Each layer is
## [extra distance, height, shade, texture tile length, skip grandstands, break into gaps] plus an
## optional variation amount: height and texture stretch then wander along the track so the
## painted image never repeats identically.
func _build_painted_walls(node_name: String, tex_path: String, layers: Array) -> void:
	var n := samples.size()
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in layers:
		var extra: float = layer[0]
		var height: float = layer[1]
		var tint := Color(layer[2], layer[2], layer[2] * 1.04)
		var tile: float = layer[3]
		var vary: float = layer[6] if layer.size() > 6 else 0.0
		for side in [-1.0, 1.0]:
			var prev := Vector3.INF
			var prev_h := height
			var u := _rng.randf() * 4.0
			for i in range(0, n + 2, 2):
				var idx := i % n
				var p: Vector3 = samples[idx] + _flat_out(idx, side) * (outer + extra + _embank_reach(samples[idx].y))
				var ok: bool = not _too_close(p, outer + extra - 3.0) and not (layer[4] and _in_stand(idx, side))
				if layer[5] and _relief.get_noise_2d(idx * 0.5, side * 77.0 + extra) < -0.3:
					ok = false
				if in_tunnel(idx, 14) or _in_sea(p, 90.0):
					ok = false
				if not ok:
					prev = Vector3.INF
					continue
				p.y = ground_height(p.x, p.z) - 0.8
				var h := height * (1.0 + _relief.get_noise_2d(idx * 0.6, side * 40.0 + extra) * vary * 1.6)
				var stretch := 1.0 + _relief.get_noise_2d(idx * 0.25 + 500.0, side * 40.0) * vary * 1.4
				if prev != Vector3.INF:
					var seg := (p - prev).length()
					if seg < 20.0:
						var u1 := u + seg / (tile * stretch)
						_uv_quad(st, prev, p, p + Vector3.UP * h, prev + Vector3.UP * prev_h, Vector2(u, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u, 0), tint)
						u = u1
				prev = p
				prev_h = h
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = _strip_material(tex_path, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)



const PIT_BEFORE := 16
const PIT_AFTER := 8
const PIT_GAP := 4.0
const PIT_DEPTH := 11.0
const PIT_HEIGHT := 7.0


## Pit building along the main straight: a long block whose track-facing side is a painted garage
## front, the rest plain concrete.
func _build_pits() -> void:
	var n := samples.size()
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var side := definition.pit_side
	var front := SurfaceTool.new()
	front.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	var count := PIT_BEFORE + PIT_AFTER
	var fr := []
	var bk := []
	for k in count + 1:
		var i := posmod(k - PIT_BEFORE, n)
		var y := maxf(samples[i].y, 0.0) - 0.3
		var f := samples[i] + _flat_out(i, side) * (outer + PIT_GAP)
		var b := samples[i] + _flat_out(i, side) * (outer + PIT_GAP + PIT_DEPTH)
		fr.append(Vector3(f.x, y, f.z))
		bk.append(Vector3(b.x, y, b.z))
	var up := Vector3.UP * PIT_HEIGHT
	var grey := Color(1, 1, 1)
	for k in count:
		var f0: Vector3 = fr[k]
		var f1: Vector3 = fr[k + 1]
		var b0: Vector3 = bk[k]
		var b1: Vector3 = bk[k + 1]
		var u1 := u + f0.distance_to(f1) / 16.0
		_uv_quad(front, f0, f1, f1 + up, f0 + up, Vector2(u, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u, 0), grey)
		_uv_quad(shell, f0 + up, f1 + up, b1 + up, b0 + up, Vector2(u * 4.0, 0), Vector2(u1 * 4.0, 0), Vector2(u1 * 4.0, 2.7), Vector2(u * 4.0, 2.7), grey)
		_uv_quad(shell, b1, b0, b0 + up, b1 + up, Vector2(u1 * 4.0, 1.7), Vector2(u * 4.0, 1.7), Vector2(u * 4.0, 0), Vector2(u1 * 4.0, 0), grey)
		u = u1
	for end in [0, count]:
		var f: Vector3 = fr[end]
		var b: Vector3 = bk[end]
		_uv_quad(shell, f, b, b + up, f + up, Vector2(0, 1.7), Vector2(2.7, 1.7), Vector2(2.7, 0), Vector2(0, 0), grey)
	var mesh := front.commit()
	shell.commit(mesh)
	mesh.surface_set_material(0, _strip_material("res://assets/env/pit_facade.png", false))
	mesh.surface_set_material(1, _strip_material("res://assets/env/concrete.png", false))
	var mi := MeshInstance3D.new()
	mi.name = "PitBuilding"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A sponsor bridge spanning the track on two pillars, on the straightest stretch away from the start.
## Night tracks (with street lights) light their signs: banners and boards glow so they stay readable.
func _night() -> bool:
	return definition.street_lights


func _sign_mat(color: Color) -> Material:
	if not _night():
		return LowPoly.material(color)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m


# --- Night lighting: floodlit boards, light beams and lamp flares ---------------------------------

const FLOOD_COLOR := Color(1.0, 0.93, 0.78)
var _flare_pts := PackedVector3Array()
var _flare_cols := PackedColorArray()
var _flare_sizes := PackedFloat32Array()
## Additive light volumes (beams, washes) and solid unlit fittings, built once at the end.
var _beams: SurfaceTool
var _fittings: SurfaceTool


func _flare(p: Vector3, col: Color, size: float) -> void:
	_flare_pts.append(p)
	_flare_cols.append(col)
	_flare_sizes.append(size)


func _beam_st() -> SurfaceTool:
	if _beams == null:
		_beams = SurfaceTool.new()
		_beams.begin(Mesh.PRIMITIVE_TRIANGLES)
	return _beams


func _fitting_st() -> SurfaceTool:
	if _fittings == null:
		_fittings = SurfaceTool.new()
		_fittings.begin(Mesh.PRIMITIVE_TRIANGLES)
	return _fittings


## A light volume: a fan of triangles from `apex` (alpha a0) to the closed outline `far` (alpha a1).
func _beam(apex: Vector3, far: Array, col: Color, a0: float, a1: float) -> void:
	var st := _beam_st()
	for k in far.size():
		var p: Vector3 = far[k]
		var q: Vector3 = far[(k + 1) % far.size()]
		for v in [[apex, a0], [p, a1], [q, a1]]:
			st.set_color(Color(col.r, col.g, col.b, v[1]))
			st.add_vertex(v[0])


## Floodlights for a board: fittings on short arms below its front edge, each throwing a visible beam
## up across the face, plus a light wash fading upwards. `xf` maps board space (x across, y up, +z
## out of the face) into the track; the face is at z = face_z.
func _board_spots(xf: Transform3D, width: float, bottom: float, height: float, face_z: float) -> void:
	var count := clampi(roundi(width / 4.5), 2, 7)
	var seg := width / count
	var fit := _fitting_st()
	var b := xf.basis
	for k in count:
		var x := -width * 0.5 + seg * (k + 0.5)
		var f := Vector3(x, bottom - 0.45, face_z + 1.1)
		_box_st(fit, xf * Vector3(x, bottom - 0.45, face_z + 0.55), Vector3(0.04, 0.04, 0.55), b, Color(0.12, 0.12, 0.14))
		_box_st(fit, xf * f, Vector3(0.22, 0.14, 0.2), b, Color(0.1, 0.1, 0.12))
		_box_st(fit, xf * (f + Vector3(0.0, 0.15, -0.04)), Vector3(0.18, 0.02, 0.14), b, FLOOD_COLOR)
		var top := bottom + height * 0.95
		var z := face_z + 0.03
		var far := [xf * Vector3(x - seg * 0.55, bottom, z), xf * Vector3(x + seg * 0.55, bottom, z),
			xf * Vector3(x + seg * 0.62, top, z), xf * Vector3(x - seg * 0.62, top, z)]
		_beam(xf * (f + Vector3(0.0, 0.18, 0.0)), far, FLOOD_COLOR, 0.12, 0.0)
		_flare(xf * (f + Vector3(0.0, 0.25, 0.08)), FLOOD_COLOR, 2.2)
	# Wash: bright along the bottom edge of the face, fading out towards the top.
	var st := _beam_st()
	var z2 := face_z + 0.04
	var c0 := Color(FLOOD_COLOR.r, FLOOD_COLOR.g, FLOOD_COLOR.b, 0.28)
	var c1 := Color(FLOOD_COLOR.r, FLOOD_COLOR.g, FLOOD_COLOR.b, 0.0)
	var p0 := xf * Vector3(-width * 0.5, bottom, z2)
	var p1 := xf * Vector3(width * 0.5, bottom, z2)
	var p2 := xf * Vector3(width * 0.5, bottom + height, z2)
	var p3 := xf * Vector3(-width * 0.5, bottom + height, z2)
	for v in [[p0, c0], [p1, c0], [p2, c1], [p0, c0], [p2, c1], [p3, c1]]:
		st.set_color(v[1])
		st.add_vertex(v[0])


## Builds the collected flares, beams and fittings (night tracks).
## Night tracks: every neon sign and lamp as a light the cars reflect (see car_paint.gdshader),
## hashed on a GLINT_CELL grid so each car can find the nearest few quickly.
func _collect_glints() -> void:
	glint_pts.clear()
	glint_cols.clear()
	glint_lamp.clear()
	_glint_hash.clear()
	for i in _flare_pts.size():
		_add_glint(_flare_pts[i], _flare_cols[i] if i < _flare_cols.size() else Color(1, 0.9, 0.7), 0.45, true)
	for n in find_children("*", "Label3D", true, false):
		var label := n as Label3D
		if label.visible:
			var c := label.outline_modulate
			_add_glint(to_local(label.global_position), Color(c.r, c.g, c.b), 3.0)


func _add_glint(p: Vector3, col: Color, strength: float, lamp: bool = false) -> void:
	var key := Vector2i(floori(p.x / GLINT_CELL), floori(p.z / GLINT_CELL))
	var bucket: PackedInt32Array = _glint_hash.get(key, PackedInt32Array())
	for k in bucket:
		if glint_pts[k].distance_squared_to(p) < 4.0:
			return
	bucket.append(glint_pts.size())
	_glint_hash[key] = bucket
	glint_pts.append(p)
	glint_cols.append(Color(col.r, col.g, col.b, strength))
	glint_lamp.append(1 if lamp else 0)


## Indices of the glints within `radius` of p (track-local), nearest first, at most `count`.
func glints_near(p: Vector3, radius: float, count: int) -> PackedInt32Array:
	var found: Array = []
	var r := ceili(radius / GLINT_CELL)
	var cx := floori(p.x / GLINT_CELL)
	var cz := floori(p.z / GLINT_CELL)
	var r2 := radius * radius
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var bucket: PackedInt32Array = _glint_hash.get(Vector2i(cx + dx, cz + dz), PackedInt32Array())
			for k in bucket:
				var d := glint_pts[k].distance_squared_to(p)
				if d < r2:
					found.append(Vector2(d, k))
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out := PackedInt32Array()
	for j in mini(count, found.size()):
		out.append(int(found[j].y))
	return out


func _build_night_extras() -> void:
	if _fittings:
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.vertex_color_use_as_albedo = true
		fm.vertex_color_is_srgb = true
		var mi := MeshInstance3D.new()
		mi.name = "LightFittings"
		mi.mesh = _fittings.commit()
		mi.material_override = fm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_fittings = null
	if _beams:
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.vertex_color_use_as_albedo = true
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.disable_fog = true
		var bi := MeshInstance3D.new()
		bi.name = "LightBeams"
		bi.mesh = _beams.commit()
		bi.material_override = bm
		bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bi)
		_beams = null
	Flares.build(self, "LampFlares", _flare_pts, _flare_cols, 1.5, _flare_sizes)


func _build_bridge() -> void:
	var n := samples.size()
	var best := -1
	var best_score := INF
	for i in range(int(n * 0.3), int(n * 0.7)):
		if in_tunnel(i, 20):
			continue
		var score := 0.0
		for k in range(-6, 7):
			score += curvature[posmod(i + k, n)] + absf(bank_signed[posmod(i + k, n)]) * 0.05
		if score < best_score:
			best_score = score
			best = i
	if best < 0:
		return
	var holder := Node3D.new()
	holder.name = "SponsorBridge"
	var basis := frame_basis(best)
	var fwd := -basis.z
	fwd.y = 0.0
	basis = Basis.looking_at(fwd.normalized(), Vector3.UP)
	holder.transform = Transform3D(basis, samples[best])
	add_child(holder)
	var sponsor: Array = SPONSORS[_rng.randi() % SPONSORS.size()]
	var half := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0) + 1.0
	var steel := LowPoly.material(Color(0.42, 0.43, 0.46))
	for x in [-half, half]:
		var foot: Vector3 = holder.transform * Vector3(x, 0, 0)
		var bottom := ground_height(foot.x, foot.z) - samples[best].y - 1.0 if definition.terrain_follows_road else -maxf(samples[best].y, 0.0) - 1.0
		LowPoly.box(holder, Vector3(1.2, 7.0 - bottom, 1.2), Vector3(x, (7.0 + bottom) * 0.5, 0), steel)
	LowPoly.box(holder, Vector3(half * 2.0 + 1.2, 1.6, 1.8), Vector3(0, 7.4, 0), _sign_mat(sponsor[1]))
	if _night():
		for face in [0.0, PI]:
			_board_spots(holder.transform * Transform3D(Basis(Vector3.UP, face), Vector3.ZERO), half * 2.0, 7.4 - 0.8, 1.6, 0.9)
	for face in [1.0, -1.0]:
		var label := Label3D.new()
		label.text = sponsor[0]
		label.font_size = 160
		label.pixel_size = 0.009
		label.outline_size = 0
		label.modulate = sponsor[2]
		label.shaded = true
		label.double_sided = false
		label.shaded = not _night()
		label.position = Vector3(0, 7.4, 0.91 * face)
		label.rotation.y = 0.0 if face > 0.0 else PI
		holder.add_child(label)


## Corner furniture for the big braking zones: 150 / 100 / 50 m countdown boards on the approach
## and a wall of tyre stacks along the outside of the corner.
func _build_corner_furniture() -> void:
	var n := samples.size()
	var line := racing_line()
	var grip := 1.3 * Vehicle.GRAVITY
	var corner := PackedFloat32Array()
	corner.resize(n)
	for i in n:
		corner[i] = minf(sqrt(grip / maxf(line.curvature[i], 0.0005)), 90.0)
	var plan := corner.duplicate()
	for _round in 2:
		for k in range(n - 1, -1, -1):
			plan[k] = minf(plan[k], sqrt(plan[(k + 1) % n] * plan[(k + 1) % n] + 2.0 * 8.0 * line.step[k]))
	var edge := half_width_total() - 1.2
	var tyre_xf: Array[Transform3D] = []
	var tyre_col := PackedColorArray()
	var last_anchor := -1000
	for b in n:
		var prev := posmod(b - 1, n)
		if not (plan[b] < corner[b] - 1.0 and plan[prev] >= corner[prev] - 1.0):
			continue
		var a := b
		while plan[(a + 1) % n] < plan[a] and posmod(a - b, n) < 80:
			a = (a + 1) % n
		if plan[b] - plan[a] < 12.0 or posmod(a - last_anchor, n) < 40:
			continue
		last_anchor = a
		var turn := tangents[a].cross(tangents[(a + 6) % n]).dot(ups[a])
		var side := 1.0 if turn > 0.0 else -1.0
		for d in [150.0, 100.0, 50.0]:
			var i := a
			var back := 0.0
			while back < d and posmod(a - i, n) < n / 3:
				i = posmod(i - 1, n)
				back += line.step[i]
			if curvature[i] > 0.012 or _in_stand(i, side):
				continue
			_distance_board(i, side, edge, int(d))
		for k in range(0, 16):
			var i := (a + k) % n
			if _in_stand(i, side):
				continue
			var base := _point(i, side * (half_width_total() - 0.55))
			for level in 4:
				var xf := Transform3D(Basis(), base + Vector3.UP * (0.15 + level * 0.29))
				tyre_xf.append(xf)
				tyre_col.append((Color(0.5, 0.52, 0.48) if definition.scenery == "deep_forest" else Color(0.86, 0.86, 0.84)) if k % 2 == 0 else Color(0.1, 0.1, 0.11))
	if tyre_xf.is_empty():
		return
	var stacks := TyreStacks.new()
	stacks.name = "TyreStacks"
	add_child(stacks)
	stacks.setup(tyre_xf, tyre_col)


func _distance_board(i: int, side: float, offset: float, metres: int) -> void:
	var holder := Node3D.new()
	var base := _point(i, side * offset)
	var face := -tangents[i]
	face.y = 0.0
	holder.transform = Transform3D(Basis.looking_at(-face.normalized(), Vector3.UP), base)
	add_child(holder)
	LowPoly.box(holder, Vector3(0.12, 1.6, 0.12), Vector3(0, 0.8, 0), LowPoly.material(Color(0.4, 0.4, 0.42)))
	LowPoly.box(holder, Vector3(1.8, 1.2, 0.08), Vector3(0, 2.1, 0), _sign_mat(Color(0.9, 0.9, 0.88)))
	var label := Label3D.new()
	label.text = str(metres)
	label.font_size = 128
	label.pixel_size = 0.009
	label.outline_size = 0
	label.modulate = Color(0.08, 0.08, 0.1)
	label.shaded = not _night()
	label.double_sided = false
	label.position = Vector3(0, 2.1, 0.05)
	holder.add_child(label)

const TUNNEL_LENGTH := 26
const TUNNEL_HEIGHT := 8.0
const TUNNEL_SPRING := 4.0
const ARCH_SEGMENTS := 8
const MOUNTAIN_HALF := 62.0
const MOUNTAIN_CELL := 5.0
const MOUNTAIN_HEIGHT := 24.0
const TUNNEL_SHADE := 0.35

## First sample and length (in samples) of the rock tunnel, 0 = no tunnel.
var tunnel_start: int = 0
var tunnel_length: int = 0
## Further tunnels (TrackDefinition.extra_tunnels): (first sample, length in samples) each.
var extra_tunnel_spans: Array[Vector2i] = []


## How much light reaches a car at sample i: 1 in the open, down to TUNNEL_SHADE deep inside the
## tunnel, fading over the first and last few metres.
func tunnel_shade(i: int) -> float:
	for t: Vector2i in extra_tunnel_spans:
		if posmod(i - t.x + 2, samples.size()) <= t.y + 4:
			var ke := posmod(i - t.x, samples.size())
			if ke > t.y:
				ke -= samples.size()
			return lerpf(1.0, TUNNEL_SHADE, clampf(minf(ke + 2, t.y + 2 - ke) / 6.0, 0.0, 1.0))
	if tunnel_length == 0 or not in_tunnel(i, 2):
		return 1.0
	var k := posmod(i - tunnel_start, samples.size())
	if k > tunnel_length:
		k -= samples.size()
	var depth := clampf(minf(k + 2, tunnel_length + 2 - k) / 6.0, 0.0, 1.0)
	if definition.tunnel_windows:
		return lerpf(1.0, GALLERY_PILLAR_SHADE if _gallery_pillar(k) else GALLERY_WINDOW_SHADE, depth)
	return lerpf(1.0, TUNNEL_SHADE, depth)


func in_tunnel(i: int, margin: int = 0) -> bool:
	for t: Vector2i in extra_tunnel_spans:
		if posmod(i - t.x + margin, samples.size()) <= t.y + margin * 2:
			return true
	if tunnel_length == 0:
		return false
	return posmod(i - tunnel_start + margin, samples.size()) <= tunnel_length + margin * 2


## Picks the calmest stretch (straight, flat, unbanked, away from the start and the grandstands)
## for the tunnel and reserves it on both sides so no other scenery is built there.
func _plan_tunnel() -> void:
	tunnel_start = 0
	tunnel_length = 0
	extra_tunnel_spans.clear()
	for et in definition.extra_tunnels:
		var es := int(et.x * samples.size()) % samples.size()
		if definition.reversed:
			es = posmod(samples.size() - es - int(et.y), samples.size())
		extra_tunnel_spans.append(Vector2i(es, int(et.y)))
		for side in [-1.0, 1.0]:
			_blocked.append([posmod(es - 4, samples.size()), int(et.y) + 8, side])
	if not definition.tunnel:
		return
	var n := samples.size()
	var span := definition.tunnel_samples
	if definition.tunnel_at >= 0.0:
		tunnel_start = int(definition.tunnel_at * n) % n
		if definition.reversed:
			tunnel_start = posmod(n - tunnel_start - span, n)
		tunnel_length = span
		for side in [-1.0, 1.0]:
			_blocked.append([posmod(tunnel_start - 4, n), span + 8, side])
		return
	var best := -1
	var best_score := INF
	for i0 in range(int(n * 0.15), int(n * 0.85)):
		var score := 0.0
		var ok := true
		for k in range(-30, span + 5):
			var i := posmod(i0 + k, n)
			var crest := samples[posmod(i - 6, n)].y - 2.0 * samples[i].y + samples[(i + 6) % n].y
			if crest < -0.5:
				ok = false
				break
			if k < -4:
				continue
			if _in_stand(i, 1.0) or _in_stand(i, -1.0):
				ok = false
				break
			var dip := absf(samples[posmod(i - 1, n)].y - 2.0 * samples[i].y + samples[(i + 1) % n].y)
			score += curvature[i] * 40.0 + absf(bank_signed[i]) * 2.0 + dip * 6.0
		if ok and score < best_score:
			best_score = score
			best = i0
	if best < 0:
		return
	tunnel_start = best
	tunnel_length = span
	for side in [-1.0, 1.0]:
		_blocked.append([posmod(best - 4, n), span + 8, side])


## A rounded rock tunnel through a rugged plateau: dark unshaded walls and arch inside (the period
## trick instead of real lighting), a low-poly mountain outside that slopes down into the desert,
## and a painted shadow over the road and barriers.
func _build_tunnel() -> void:
	if definition.tunnel_windows:
		_build_gallery()
		return
	var n := samples.size()
	var inner := half_width_total() + WALL_THICKNESS + 0.4
	var rock_tint := definition.scenery_color.lightened(0.45)
	var inside := SurfaceTool.new()
	inside.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outside := SurfaceTool.new()
	outside.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color(0.2, 0.16, 0.14)
	var roof := Color(0.1, 0.08, 0.07)
	if definition.tunnel_lamps:
		# Lamplit caverns: warm light on the rock, fading into the dark vault.
		dark = Color(0.46, 0.35, 0.24)
		roof = Color(0.16, 0.12, 0.1)
	# Cross-section of the bore: straight walls up to the spring line, then a rounded arch.
	var profile: Array[Vector2] = [Vector2(-inner, -1.0), Vector2(-inner, TUNNEL_SPRING)]
	for s_i in range(1, ARCH_SEGMENTS):
		var th := PI - PI * float(s_i) / ARCH_SEGMENTS
		profile.append(Vector2(inner * cos(th), TUNNEL_SPRING + (TUNNEL_HEIGHT - TUNNEL_SPRING) * sin(th)))
	profile.append(Vector2(inner, TUNNEL_SPRING))
	profile.append(Vector2(inner, -1.0))
	var rows := []
	for k in tunnel_length + 1:
		var i := (tunnel_start + k) % n
		rows.append({"i": i, "c": samples[i], "r": _flat_out(i, 1.0), "d": distances[i], "k": k})
	for k in tunnel_length:
		var a: Dictionary = rows[k]
		var b: Dictionary = rows[k + 1]
		var u0: float = a["d"] / 8.0
		var u1: float = b["d"] / 8.0
		var arc := 0.0
		for q in profile.size() - 1:
			var p0: Vector2 = profile[q]
			var p1: Vector2 = profile[q + 1]
			var seg := p0.distance_to(p1)
			var col := dark.lerp(roof, clampf((p0.y + p1.y) * 0.5 / TUNNEL_HEIGHT, 0.0, 1.0))
			_uv_quad(inside, _bore(a, p0), _bore(b, p0), _bore(b, p1), _bore(a, p1),
				Vector2(u0, arc / 8.0), Vector2(u1, arc / 8.0), Vector2(u1, (arc + seg) / 8.0), Vector2(u0, (arc + seg) / 8.0), col)
			arc += seg
		var fa := clampf(minf(k, tunnel_length - k) / 3.0, 0.0, 1.0) * 0.62
		var fb := clampf(minf(k + 1, tunnel_length - k - 1) / 3.0, 0.0, 1.0) * 0.62
		var lift_a: Vector3 = ups[int(a["i"])] * (LIFT + 0.05)
		var lift_b: Vector3 = ups[int(b["i"])] * (LIFT + 0.05)
		var ra2: Vector3 = rights[int(a["i"])] * (inner - 0.2)
		var rb2: Vector3 = rights[int(b["i"])] * (inner - 0.2)
		_shadow_quad(shade, a["c"] + lift_a - ra2, b["c"] + lift_b - rb2, b["c"] + lift_b + rb2, a["c"] + lift_a + ra2, fa, fb)
		if definition.walls:
			var face := half_width_total() - 0.03
			var wall_up := Vector3.UP * (definition.wall_height + 0.6)
			for side in [-1.0, 1.0]:
				var wa2: Vector3 = a["c"] + rights[int(a["i"])] * side * face + Vector3.DOWN * 0.5
				var wb2: Vector3 = b["c"] + rights[int(b["i"])] * side * face + Vector3.DOWN * 0.5
				_shadow_quad(shade, wa2, wb2, wb2 + wall_up, wa2 + wall_up, fa, fb)
	# The mountain: a grid across the track whose plateau top falls away to the desert floor.
	var xs: Array[float] = []
	var x := -MOUNTAIN_HALF
	while x <= MOUNTAIN_HALF + 0.01:
		xs.append(x)
		x += MOUNTAIN_CELL
	var grid := []
	for k in tunnel_length + 1:
		var line: Array[Vector3] = []
		for xv in xs:
			line.append(_mountain_point(rows[k], xv, inner))
		grid.append(line)
	for k in tunnel_length:
		for j in xs.size() - 1:
			var a: Vector3 = grid[k][j]
			var b: Vector3 = grid[k + 1][j]
			var c: Vector3 = grid[k + 1][j + 1]
			var d: Vector3 = grid[k][j + 1]
			var tone := 0.86 + _relief.get_noise_2d(k * 9.0, j * 9.0) * 0.18
			_lit_quad(outside, a, b, c, d, rock_tint * tone, Vector3.UP)
	# Portal faces: rock from the arch (or the ground beside it) up to the mountain's silhouette.
	for end in [0, tunnel_length]:
		var row: Dictionary = rows[end]
		var out_dir: Vector3 = -tangents[int(row["i"])] if end == 0 else tangents[int(row["i"])]
		var cols: Array[float] = xs.duplicate()
		for q in profile:
			cols.append(q.x)
		cols.sort()
		var prev_low := Vector3.INF
		var prev_top := Vector3.INF
		var prev_x := 0.0
		for xv in cols:
			var top := _mountain_point(row, xv, inner)
			var low: Vector3 = row["c"] + row["r"] * xv
			if absf(xv) < inner - 0.01:
				low.y += TUNNEL_SPRING + (TUNNEL_HEIGHT - TUNNEL_SPRING) * sqrt(maxf(1.0 - (xv / inner) * (xv / inner), 0.0))
			elif absf(xv) <= inner + 0.01 and prev_low != Vector3.INF and absf(prev_x) < inner - 0.01:
				low.y += TUNNEL_SPRING
			else:
				low.y = minf(low.y - 3.0, top.y)
			top.y = maxf(top.y, low.y)
			if prev_low != Vector3.INF and xv - prev_x > 0.01:
				_lit_quad(outside, prev_low, low, top, prev_top, rock_tint.darkened(0.06), out_dir)
			prev_low = low
			prev_top = top
			prev_x = xv
	var holder := Node3D.new()
	holder.name = "Tunnel"
	add_child(holder)
	var inside_mat := _strip_material(_rock_texture(), false)
	inside_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inside_mat.vertex_color_is_srgb = true
	var inside_mi := MeshInstance3D.new()
	inside_mi.name = "Inside"
	inside_mi.mesh = inside.commit()
	inside_mi.material_override = inside_mat
	inside_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(inside_mi)
	var outside_mi := MeshInstance3D.new()
	outside_mi.name = "Mountain"
	outside_mi.mesh = outside.commit()
	outside_mi.material_override = surface_material(_rock_texture(), 14.0, true)
	outside_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(outside_mi)
	var shade_mat := StandardMaterial3D.new()
	shade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade_mat.vertex_color_use_as_albedo = true
	shade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shade_mi := MeshInstance3D.new()
	shade_mi.name = "RoadShade"
	shade_mi.mesh = shade.commit()
	shade_mi.material_override = shade_mat
	shade_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(shade_mi)


func _bore(row: Dictionary, q: Vector2) -> Vector3:
	return row["c"] + row["r"] * q.x + Vector3.UP * q.y


## A point on the mountain over the tunnel at lateral offset x: a rugged plateau above the bore
## that slopes down and sinks under the desert floor at the edges (or near other parts of the track).
func _mountain_point(row: Dictionary, x: float, inner: float) -> Vector3:
	var c: Vector3 = row["c"]
	var k: int = row["k"]
	var p: Vector3 = c + row["r"] * x
	if definition.tunnel_windows:
		return _gallery_slope_point(row, x, inner)
	var t := clampf((absf(x) - inner - 6.0) / (MOUNTAIN_HALF - inner - 6.0), 0.0, 1.0)
	var top := MOUNTAIN_HEIGHT + _relief.get_noise_2d(k * 3.0, x * 0.8) * 6.0
	var fall := 1.0 - pow(t, 1.4)
	var rugged := _relief.get_noise_2d(k * 7.0 + 300.0, x * 2.0) * 4.0 * t * (1.0 - t) * 4.0
	var base := lerpf(c.y, ground_height(p.x, p.z), t)
	var y := base + top * fall + rugged - 3.0 * t
	var edge := k == 0 or k == tunnel_length
	if edge and absf(x) > inner + 2.0:
		var jag := _relief.get_noise_1d(x * 3.0 + k) * 2.0
		p += (tangents[int(row["i"])] * (-1.0 if k == 0 else 1.0)) * jag
	if _near_other_track(p, row["i"], 24.0):
		y = minf(y, base - 3.0)
	p.y = y
	return p


## Hillside over a gallery: rises from the roof's back edge and meets the mountain's own ground
## at the far edge (sinking just under it), rugged in between, so the gallery is dug into the slope.
func _gallery_slope_point(row: Dictionary, x: float, inner: float) -> Vector3:
	var c: Vector3 = row["c"]
	var k: int = row["k"]
	var p: Vector3 = c + row["r"] * x
	var t := clampf((absf(x) - inner - 0.5) / (MOUNTAIN_HALF - inner - 0.5), 0.0, 1.0)
	var roof := c.y + GALLERY_HEIGHT + 3.1
	var ground := ground_height(p.x, p.z) - 1.2
	var s := t * t * (3.0 - 2.0 * t)
	var y := lerpf(roof, maxf(ground, roof), s)
	y += _relief.get_noise_2d(k * 7.0 + 300.0, x * 2.0) * 5.0 * sin(t * PI) + sin(t * PI) * 3.0
	var edge := k == 0 or k == tunnel_length
	if edge and absf(x) > inner + 2.0:
		p += (tangents[int(row["i"])] * (-1.0 if k == 0 else 1.0)) * _relief.get_noise_1d(x * 3.0 + k) * 2.0
	p.y = y
	return p


func _near_other_track(p: Vector3, own: int, clear: float) -> bool:
	var n := samples.size()
	for i in range(0, n, 2):
		if absi(posmod(i - own + n / 2, n) - n / 2) < 40:
			continue
		var s := samples[i]
		if Vector2(p.x - s.x, p.z - s.z).length() < clear:
			return true
	return false


## Flat-shaded quad whose normal is turned towards `hint` (for the triplanar rock material).
func _lit_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, hint: Vector3) -> void:
	var nrm := (b - a).cross(d - a)
	if nrm.length_squared() < 1e-6:
		nrm = (c - a).cross(d - b)
	nrm = nrm.normalized()
	if nrm.dot(hint) < 0.0:
		nrm = -nrm
	for v in [a, b, c, a, c, d]:
		st.set_normal(nrm)
		st.set_color(color)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(v)


const BACKDROP_STEPS := 72

var _backdrop_center := Vector2.ZERO
var _backdrop_radius := PackedFloat32Array()


## Works out, for every direction from the circuit's centre, how far the backdrop ring stands:
## `margin` beyond the farthest piece of track that way (smoothed).
func _plan_backdrop(margin: float) -> void:
	_backdrop_center = _bounds(0.0).get_center()
	var radius := PackedFloat32Array()
	radius.resize(BACKDROP_STEPS)
	for sp in samples:
		var v := Vector2(sp.x, sp.z) - _backdrop_center
		var idx := int(fposmod(v.angle(), TAU) / TAU * BACKDROP_STEPS) % BACKDROP_STEPS
		for o in range(-2, 3):
			var j := posmod(idx + o, BACKDROP_STEPS)
			radius[j] = maxf(radius[j], v.length())
	_backdrop_radius.resize(BACKDROP_STEPS)
	for s_i in BACKDROP_STEPS:
		var m := 0.0
		for o in range(-3, 4):
			m = maxf(m, radius[posmod(s_i + o, BACKDROP_STEPS)])
		_backdrop_radius[s_i] = m + margin


## Distance from the circuit's centre to the backdrop ring in the direction of p.
func _backdrop_limit(p: Vector3) -> float:
	if _backdrop_radius.is_empty():
		return INF
	var v := Vector2(p.x, p.z) - _backdrop_center
	return _backdrop_radius[int(fposmod(v.angle(), TAU) / TAU * BACKDROP_STEPS) % BACKDROP_STEPS]


## Background landforms in the blocky low-poly style: distant mountains, stepped plateaus, tall
## buttes, long canyon ridges and boulders, all faceted prisms in one mesh with a coarse rock texture.
## [count, min clear from track, radius range, height range, kind]
const DESERT_KINDS := [
	[9, 140.0, Vector2(55, 95), Vector2(45, 85), "mountain"],
	[16, 70.0, Vector2(22, 42), Vector2(12, 22), "plateau"],
	[14, 40.0, Vector2(6, 12), Vector2(22, 44), "butte"],
	[8, 60.0, Vector2(14, 22), Vector2(14, 26), "ridge"],
	[45, 14.0, Vector2(2.5, 7), Vector2(2.5, 7), "boulder"],
]
const ALPINE_KINDS := [
	[12, 150.0, Vector2(60, 110), Vector2(80, 140), "mountain"],
	[10, 70.0, Vector2(16, 26), Vector2(18, 34), "ridge"],
	[40, 16.0, Vector2(2.5, 6), Vector2(2.5, 6), "boulder"],
]
const SNOW := Color(0.93, 0.95, 0.99)

var _pine_share := 0.6
var _tree_scale := 1.0


func _build_landforms(outer: float, kinds: Array = DESERT_KINDS, snow := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint := definition.scenery_color.lightened(0.45)
	var placed: Array[Vector3] = []
	for kind in kinds:
		var count: int = kind[0]
		var clear: float = kind[1]
		var rr: Vector2 = kind[2]
		var hr: Vector2 = kind[3]
		var made := 0
		var tries := 0
		while made < count and tries < 4000:
			tries += 1
			var b := _bounds(900.0 if definition.mountain_radius > 0.0 else 260.0)
			var p := Vector3(_rng.randf_range(b.position.x, b.end.x), 0.0, _rng.randf_range(b.position.y, b.end.y))
			var radius := _rng.randf_range(rr.x, rr.y)
			if _too_close(p, outer + clear + radius):
				continue
			if definition.mountain_radius > 0.0 and kind[4] != "boulder":
				# On a mountain the big landforms stand across the valley, leaving the view open.
				var pk := Vector2(definition.mountain_peak.x, definition.mountain_peak.z)
				if Vector2(p.x, p.z).distance_to(pk) < definition.mountain_radius + radius or _too_close(p, 420.0 + radius):
					continue
				radius *= 2.2
			if Vector2(p.x, p.z).distance_to(_backdrop_center) + radius > _backdrop_limit(p) - 15.0:
				continue
			var crowded := false
			for q in placed:
				if Vector2(p.x - q.x, p.z - q.z).length() < radius + q.y:
					crowded = true
					break
			if crowded:
				continue
			placed.append(Vector3(p.x, radius * 0.8, p.z))
			var h := _rng.randf_range(hr.x, hr.y)
			if _in_sea(p, radius + 20.0):
				continue
			var y0 := ground_height(p.x, p.z) - 2.0
			var c := tint * _rng.randf_range(0.82, 1.06)
			c.a = 1.0
			match kind[4]:
				"mountain":
					var sides := _rng.randi_range(6, 7)
					var shape := _jagged(sides, 0.25)
					_prism(st, p, shape, radius, y0, y0 + h * 0.45, 0.55, c)
					if snow:
						_prism(st, p, shape, radius * 0.55, y0 + h * 0.36, y0 + h * 0.72, 0.5, c.darkened(0.05))
						_prism(st, p, shape, radius * 0.3, y0 + h * 0.68, y0 + h, 0.12, SNOW)
					else:
						_prism(st, p, shape, radius * 0.55, y0 + h * 0.36, y0 + h, 0.12, c.darkened(0.05))
				"plateau":
					var shape := _jagged(_rng.randi_range(5, 7), 0.3)
					var tiers := _rng.randi_range(1, 3)
					var r := radius
					var y := y0
					for t in tiers:
						var th := h if t == 0 else h * _rng.randf_range(0.35, 0.6)
						_prism(st, p, shape, r, y, y + th, 0.86, c.darkened(0.04 * t))
						y += th * 0.75
						r *= _rng.randf_range(0.5, 0.7)
				"butte":
					_prism(st, p, _jagged(_rng.randi_range(5, 6), 0.2), radius, y0, y0 + h, 0.7, c)
				"ridge":
					var shape := _jagged(6, 0.15)
					var dir := _rng.randf() * PI
					var stretch := _rng.randf_range(2.5, 4.0)
					for k in shape.size():
						var ang := TAU * k / shape.size()
						shape[k] *= 1.0 + (stretch - 1.0) * absf(cos(ang - dir))
					_prism(st, p, shape, radius, y0, y0 + h, 0.75, c)
				"boulder":
					_prism(st, p, _jagged(5, 0.35), radius, y0 + 1.5, y0 + 2.0 + h, 0.55, c.darkened(0.06))
			made += 1
	var mi := MeshInstance3D.new()
	mi.name = "Landforms"
	mi.mesh = st.commit()
	mi.material_override = surface_material(_rock_texture(), 26.0, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Radius multipliers for an irregular polygon of `sides` corners.
func _jagged(sides: int, amount: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for k in sides:
		out.append(1.0 + _rng.randf_range(-amount, amount))
	return out


## A faceted prism: an irregular polygon (radius * shape[k] at evenly spaced angles, randomly
## rotated) rising from y0 to y1 and narrowing to `taper` at the top, with a flat cap.
func _prism(st: SurfaceTool, center: Vector3, shape: PackedFloat32Array, radius: float, y0: float, y1: float, taper: float, color: Color) -> void:
	var n := shape.size()
	var rot := _rng.randf() * TAU
	var bottom: Array[Vector3] = []
	var top: Array[Vector3] = []
	var t := taper * _rng.randf_range(0.82, 1.15)
	var tilt := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.0, 0.18)
	var lean := Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12)) * radius
	var mid_y := y1
	for k in n:
		var ang := rot + TAU * k / n
		var d := Vector3(cos(ang), 0.0, sin(ang)) * radius * shape[k]
		bottom.append(Vector3(center.x, y0, center.z) + d)
		var dt := d * t * _rng.randf_range(0.9, 1.1)
		var rise := (dt.x * tilt.x + dt.z * tilt.y) + _rng.randf_range(-0.04, 0.04) * (y1 - y0)
		top.append(Vector3(center.x, y1 + rise, center.z) + dt + lean)
	var mid := Vector3(center.x, mid_y, center.z) + lean
	for k in n:
		var j := (k + 1) % n
		var out := (bottom[k] + bottom[j]) * 0.5 - Vector3(center.x, y0, center.z)
		_lit_quad(st, bottom[k], bottom[j], top[j], top[k], color, out)
		for v in [top[k], top[j], mid]:
			st.set_normal(Vector3.UP)
			st.set_color(color.lightened(0.08))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(v)


## A continuous ring of painted cliffs around the whole circuit, so no view looks out onto an empty
## horizon (each direction sits a fixed distance beyond the farthest piece of track).
func _build_backdrop_ring(tex_path: String, height: float, tile: float, glow := false) -> void:
	if _backdrop_radius.is_empty():
		_plan_backdrop(170.0)
	var center := _backdrop_center
	var smooth := _backdrop_radius
	var steps := smooth.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := 0.0
	for s_i in steps:
		var a0 := TAU * s_i / steps
		var a1 := TAU * (s_i + 1) / steps
		var p0 := center + Vector2.from_angle(a0) * smooth[s_i]
		var p1 := center + Vector2.from_angle(a1) * smooth[(s_i + 1) % steps]
		var q0 := Vector3(p0.x, ground_height(p0.x, p0.y) - 2.0, p0.y)
		var q1 := Vector3(p1.x, ground_height(p1.x, p1.y) - 2.0, p1.y)
		var h0 := height * (1.0 + _relief.get_noise_1d(s_i * 9.0 + 900.0) * 0.6)
		var h1 := height * (1.0 + _relief.get_noise_1d((s_i + 1) % steps * 9.0 + 900.0) * 0.6)
		var u1 := u + q0.distance_to(q1) / (tile * (1.0 + _relief.get_noise_1d(s_i * 5.0 + 1700.0) * 0.5))
		_uv_quad(st, q0, q1, q1 + Vector3.UP * h1, q0 + Vector3.UP * h0, Vector2(u, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u, 0), Color(0.8, 0.8, 0.82))
		u = u1
	var mi := MeshInstance3D.new()
	mi.name = "BackdropRing"
	mi.mesh = st.commit()
	mi.material_override = _strip_material(tex_path, true)
	if glow:
		var m := _strip_material(tex_path, true)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _shadow_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, fa: float, fb: float) -> void:
	var ca := Color(0.0, 0.0, 0.0, fa)
	var cb := Color(0.0, 0.0, 0.0, fb)
	for v in [[a, ca], [b, cb], [c, cb], [a, ca], [c, cb], [d, ca]]:
		st.set_color(v[1])
		st.add_vertex(v[0])


func _uv_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, color: Color) -> void:
	var nrm := (b - a).cross(d - a).normalized()
	var pts := [a, b, c, d]
	var uvs := [ua, ub, uc, ud]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_normal(nrm)
		st.set_color(color)
		st.set_uv(uvs[idx])
		st.add_vertex(pts[idx])

func _bounds(margin: float) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for s in samples:
		lo = Vector2(minf(lo.x, s.x), minf(lo.y, s.z))
		hi = Vector2(maxf(hi.x, s.x), maxf(hi.y, s.z))
	return Rect2(lo - Vector2(margin, margin), hi - lo + Vector2(margin, margin) * 2.0)


## How far an embankment spreads from the road edge at road height y (none where the ground
## follows the road).
func _embank_reach(y: float) -> float:
	return 0.0 if definition.terrain_follows_road else maxf(y, 0.0) * EMBANK_SLOPE


const GLINT_CELL := 30.0
var glint_pts := PackedVector3Array()
var glint_cols := PackedColorArray()
## 1 where the glint is a street lamp that also lights the car body, 0 for signs.
var glint_lamp := PackedByteArray()
var _glint_hash: Dictionary = {}
const NEAR_CELL := 40.0
var _near_hash: Dictionary = {}
var _near_extra := -1.0


## Buckets of every other sample by 40 m cell, so nearness queries only look at samples close by.
func _near_buckets() -> void:
	_near_hash.clear()
	_near_extra = 0.0
	for i in range(0, samples.size(), 2):
		var key := Vector2i(floori(samples[i].x / NEAR_CELL), floori(samples[i].z / NEAR_CELL))
		if not _near_hash.has(key):
			_near_hash[key] = PackedInt32Array()
		var arr: PackedInt32Array = _near_hash[key]
		arr.append(i)
		_near_hash[key] = arr
		_near_extra = maxf(_near_extra, half_width_total() * (_wscale[i] - 1.0) + _embank_reach(samples[i].y))


## Sample indices (every other one) within `r` metres (plus the widest road widening) of p.
func _samples_near(p: Vector3, r: float) -> PackedInt32Array:
	if _near_extra < 0.0:
		_near_buckets()
	var out := PackedInt32Array()
	var reach := r + _near_extra
	var c0 := Vector2i(floori((p.x - reach) / NEAR_CELL), floori((p.z - reach) / NEAR_CELL))
	var c1 := Vector2i(floori((p.x + reach) / NEAR_CELL), floori((p.z + reach) / NEAR_CELL))
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var key := Vector2i(cx, cz)
			if _near_hash.has(key):
				out.append_array(_near_hash[key])
	return out


func _too_close(p: Vector3, clear: float) -> bool:
	var c2 := clear * clear
	var candidates := _samples_near(p, clear) if clear < 300.0 else PackedInt32Array(range(0, samples.size(), 2))
	for i in candidates:
		var s := samples[i]
		var lim := clear + half_width_total() * (_wscale[i] - 1.0) + _embank_reach(s.y)
		if Vector2(s.x - p.x, s.z - p.z).length_squared() < maxf(c2, lim * lim):
			return true
	return false


# --- New locations: coast, city (and helpers) -----------------------------------------------------

## True where p lies over the sea (or within `margin` of the shore) on a coast track.
func _rock_texture() -> String:
	return "res://assets/env/granite.png" if definition.scenery in ["alpine", "coast", "city"] or definition.extras == "caverns" else "res://assets/env/rock.png"


func _in_sea(p: Vector3, margin: float = 0.0) -> bool:
	return definition.sea and p.x > definition.sea_shore_x - margin


## Coast: palms along the shore side and the beach, broadleaf and pine trees inland, the sea with a
## sandy beach and a lighthouse on the shore.
func _build_coast() -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var clear := outer + 4.0
	var palms: Array[Transform3D] = []
	var palm_tints := PackedColorArray()
	var pines: Array[Transform3D] = []
	var broads: Array[Transform3D] = []
	var pt := PackedColorArray()
	var bt := PackedColorArray()
	_pine_share = 0.3
	var n := samples.size()
	for i in range(0, n, 2):
		for side in [-1.0, 1.0]:
			for c in _rng.randi_range(0, 2):
				var d := clear + _rng.randf_range(0.0, 32.0)
				var p := samples[i] + _flat_out(i, side) * (d + _embank_reach(samples[i].y)) + tangents[i] * _rng.randf_range(-3.0, 3.0)
				p.y = ground_height(p.x, p.z) - 0.2
				if _too_close(p, clear) or _near_stand(p) or _in_sea(p, 6.0):
					continue
				if p.x > definition.sea_shore_x - 150.0:
					_add_palm(p, palms, palm_tints)
				else:
					_add_tree(p, clear, pines, broads, pt, bt)
	var bounds := _bounds(220.0)
	for k in 900:
		var p := Vector3(_rng.randf_range(bounds.position.x, bounds.end.x), 0.0, _rng.randf_range(bounds.position.y, bounds.end.y))
		if p.x > definition.sea_shore_x - 45.0 and p.x < definition.sea_shore_x - 6.0:
			p.y = 0.0
			if not _too_close(p, clear + 6.0):
				_add_palm(p, palms, palm_tints)
		elif k % 3 == 0:
			_add_tree(p, clear + 30.0, pines, broads, pt, bt)
	_sprites("Palms", "res://assets/env/palm.png", Vector2(1.0, 2.0), palms, palm_tints)
	_sprites("Pines", "res://assets/env/tree_pine.png", Vector2(1.0, 2.0), pines, pt)
	_sprites("Broadleaves", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), broads, bt)
	_build_sea()
	_build_lighthouse()


func _add_palm(p: Vector3, palms: Array[Transform3D], tints: PackedColorArray) -> void:
	var h := _rng.randf_range(8.0, 13.0)
	var xf := Transform3D(Basis.from_scale(Vector3(h * 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0), h * 0.5, 1.0)), p)
	palms.append(xf)
	var shade := _rng.randf_range(0.75, 1.0)
	tints.append(Color(shade, shade, shade * 0.95))


## The sea: an animated water plane from the shore out to the horizon, over a sandy beach band.
func _build_sea() -> void:
	var b := _bounds(2500.0)
	var shore := definition.sea_shore_x
	var sand := MeshInstance3D.new()
	sand.name = "Beach"
	var sp := PlaneMesh.new()
	sp.size = Vector2(46.0, b.size.y)
	sand.mesh = sp
	sand.position = Vector3(shore - 13.0, 0.06, b.get_center().y)
	sand.material_override = surface_material("res://assets/env/sand.png", 6.0, false, Color(0.95, 0.88, 0.7))
	add_child(sand)
	var water := MeshInstance3D.new()
	water.name = "Sea"
	var wp := PlaneMesh.new()
	wp.size = Vector2(3000.0, b.size.y)
	water.mesh = wp
	water.position = Vector3(shore + 1500.0, 0.25, b.get_center().y)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/track/water.gdshader")
	mat.set_shader_parameter("shore_x", shore)
	mat.set_shader_parameter("sky", definition.sky_horizon_color)
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## A striped lighthouse on the beach near the end of the coastal straight.
func _build_lighthouse() -> void:
	var b := _bounds(0.0)
	var holder := Node3D.new()
	holder.name = "Lighthouse"
	holder.position = Vector3(definition.sea_shore_x - 14.0, 0.0, b.position.y + 40.0)
	add_child(holder)
	var white := LowPoly.material(Color(0.92, 0.92, 0.9))
	var red := LowPoly.material(Color(0.72, 0.1, 0.1))
	var stone := LowPoly.material(Color(0.55, 0.53, 0.5))
	LowPoly.box(holder, Vector3(9.0, 2.0, 9.0), Vector3(0, 1.0, 0), stone)
	for k in 8:
		var w := 5.2 - k * 0.35
		LowPoly.box(holder, Vector3(w, 3.0, w), Vector3(0, 3.5 + k * 3.0, 0), red if k % 2 == 0 else white)
	LowPoly.box(holder, Vector3(3.6, 0.5, 3.6), Vector3(0, 26.2, 0), stone)
	LowPoly.box(holder, Vector3(2.4, 2.4, 2.4), Vector3(0, 27.6, 0), LowPoly.material(Color(1.0, 0.92, 0.55), true))
	LowPoly.box(holder, Vector3(2.8, 1.0, 2.8), Vector3(0, 29.3, 0), red)


## A box (8 corners from centre, half-size and orientation) into a SurfaceTool, flat-lit.
func _box_st(st: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, color: Color, top := true) -> void:
	var x := basis.x * half.x
	var y := basis.y * half.y
	var z := basis.z * half.z
	var p := [c - x - y - z, c + x - y - z, c + x - y + z, c - x - y + z, c - x + y - z, c + x + y - z, c + x + y + z, c - x + y + z]
	_lit_quad(st, p[0], p[1], p[5], p[4], color, -basis.z)
	_lit_quad(st, p[1], p[2], p[6], p[5], color, basis.x)
	_lit_quad(st, p[2], p[3], p[7], p[6], color, basis.z)
	_lit_quad(st, p[3], p[0], p[4], p[7], color, -basis.x)
	if top:
		_lit_quad(st, p[4], p[5], p[6], p[7], color.darkened(0.5), basis.y)


const NEON_COLORS := [Color(1.0, 0.2, 0.6), Color(0.2, 0.9, 1.0), Color(1.0, 0.85, 0.2), Color(0.4, 1.0, 0.4), Color(1.0, 0.3, 0.2), Color(0.75, 0.4, 1.0)]
## Parody brands for the city's signs: plays on Portuguese companies (like the car makers, D-013),
## each with its own made-up emblem, colour and slogan, never the real logo or slogan (D-037).
## [name, emblem, slogan, colour]
const CITY_BRANDS := [
	["SAGRAS", "crown", "SABE A VITÓRIA", Color(1.0, 0.2, 0.2)],
	["SUPER BOCA", "bars", "ABRE A BOCA!", Color(1.0, 0.25, 0.2)],
	["DELTO CAFÉS", "cup", "BICA A TODA A HORA", Color(1.0, 0.75, 0.3)],
	["GULP", "drop", "ENCHE O DEPÓSITO", Color(1.0, 0.5, 0.1)],
	["PINGO DOSE", "heart", "DOSE CERTA, PREÇO CERTO", Color(0.4, 1.0, 0.4)],
	["CONTINENTO", "chevron", "TUDO NUM SÓ CONTINENTO", Color(1.0, 0.2, 0.25)],
	["SUMOLA", "sun", "LARANJA QUE PICA!", Color(1.0, 0.6, 0.1)],
	["COMPALO", "leaf", "FRUTA A SÉRIO", Color(0.5, 1.0, 0.3)],
	["MIO", "wave", "LIGA-TE AO MIO", Color(0.2, 0.9, 1.0)],
	["NÓZES", "ring", "SOMOS TODOS NÓZES", Color(1.0, 0.85, 0.2)],
	["WURTEN", "bolt", "LIGA À CORRENTE", Color(1.0, 0.2, 0.2)],
	["CAIXA GERALDA", "diamond", "O SEU DINHEIRO EM CAIXA", Color(0.2, 0.6, 1.0)],
	["MILÉNIO BPC", "disc", "O BANCO DO NOVO MILÉNIO", Color(1.0, 0.2, 0.6)],
	["TAPA AIR", "chevron", "VOAR É COM A TAPA", Color(0.3, 1.0, 0.5)],
	["CTC CORREIOS", "star", "A CARTA CHEGA. UM DIA.", Color(1.0, 0.2, 0.2)],
	["ÁGUA LUSA", "drop", "ÁGUA DA SERRA", Color(0.3, 0.8, 1.0)],
	["LICOR BEIRA", "bottle", "UM CÁLICE PELA PÁTRIA", Color(1.0, 0.7, 0.2)],
	["PASTÉIS DE BELÉN", "sun", "QUENTINHOS COM CANELA", Color(1.0, 0.85, 0.3)],
	["VISTA ALEGRA", "crown", "PORCELANA DE REIS", Color(0.6, 0.7, 1.0)],
	["RENOVO", "heart", "O PAPEL MAIS FOFO", Color(1.0, 0.4, 0.75)],
	["KRISTAL", "diamond", "CRISTALINA E GELADA", Color(0.5, 0.9, 1.0)],
	["NICOLAU CAFÉ", "cup", "O CAFÉ DA BAIXA", Color(1.0, 0.6, 0.3)],
	["BACALHAU & CIA", "fish", "O FIEL AMIGO", Color(0.3, 0.7, 1.0)],
	["MIMOSO", "drop", "LEITINHO DOS AÇORES", Color(0.4, 0.9, 1.0)],
	["OLÉ GELADOS", "heart", "UM GELADO? OLÉ!", Color(1.0, 0.3, 0.4)],
	["CHIPI CHAPO", "star", "O LANCHE DO RECREIO", Color(1.0, 0.8, 0.2)],
	["FRIZZÉ", "bars", "COM GÁS E LIMÃO", Color(0.5, 1.0, 0.5)],
	["SIK NOTÍCIAS", "wave", "SEMPRE EM DIRETO", Color(1.0, 0.85, 0.2)],
	["SANTA CASCA", "star", "HOJE PODE SER O SEU DIA", Color(0.75, 0.4, 1.0)],
	["CORTIÇA LUSA", "leaf", "ROLHAS PARA O MUNDO", Color(1.0, 0.65, 0.35)],
	["SARDINHA REAL", "fish", "EM LATA DESDE 1910", Color(0.4, 0.85, 1.0)],
	["GALO DE OURO", "crown", "VINHO DO NOSSO", Color(1.0, 0.75, 0.2)]]
const NEON_WORDS_PT := ["CAFÉ", "TASCA", "BAR", "HOTEL", "FADO", "24H", "PASTELARIA", "OFICINA", "PEÇAS", "MARISQUEIRA", "ABERTO",
	"KARAOKE", "SNACK-BAR", "CERVEJARIA", "FARMÁCIA", "TABACARIA", "RESTAURANTE", "PENSÃO", "BOWLING", "ARCADA"]

var _glow: SurfaceTool
var _blink: SurfaceTool
## Rectangles (x across the face, y up) already used on the building face being dressed.
var _face: Array[Rect2] = []


## Night city: towers of varied shapes (boxes, stepped, octagonal, twin slabs, low shops) lining the
## circuit and filling the blocks beyond, with neon in many places: words on faces, blade signs
## sticking out over the pavement, logo billboards on roofs, shopfront strips, edge tubes and signs
## hung across the road.
func _build_city() -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_glow = SurfaceTool.new()
	_glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blink = SurfaceTool.new()
	_blink.begin(Mesh.PRIMITIVE_TRIANGLES)
	var placed: Array[Vector4] = []
	var n := samples.size()
	var labels := 0
	var i := 0
	while i < n:
		for side in [-1.0, 1.0]:
			var kind := _rng.randi() % 6
			var half := Vector3(_rng.randf_range(7.0, 13.0), _rng.randf_range(8.0, 34.0), _rng.randf_range(7.0, 13.0))
			if kind == 4:
				half.y = _rng.randf_range(3.0, 5.0)
			var set_back := outer + 7.0 + half.z + _rng.randf_range(0.0, 6.0)
			var c := samples[i] + _flat_out(i, side) * set_back
			c.y = 0.0
			if not _city_free(c, half, outer + 5.0, placed):
				continue
			var basis := Basis.looking_at(-_flat_out(i, side), Vector3.UP)
			var top := _city_building(st, c, half, basis, kind)
			placed.append(Vector4(c.x, c.z, maxf(half.x, half.z), 0))
			var face := c - _flat_out(i, side) * (half.z + 0.3)
			if top > 45.0:
				_flare(c + Vector3.UP * (top + 0.6), Color(1.0, 0.15, 0.1), 2.6)
			if labels > 560:
				continue
			# Each face is dressed from a set of slots so signs never overlap.
			_face.clear()
			if half.y > 3.5 and _rng.randf() < 0.8:
				_shop_strip(face, basis, half)
				labels += 1
			var picks := [0, 1, 2, 3, 4, 5, 6]
			picks.shuffle()
			var roof_used := false
			for pick in picks.slice(0, 5):
				match pick:
					0:
						if half.y > 12.0 and _big_screen(face, basis, half):
							labels += 1
					1, 2:
						if _neon_sign(face, basis, half):
							labels += 1
					3:
						if _blade_sign(face, basis, half):
							labels += 2
					4, 5:
						if _poster(face, basis, half):
							labels += 2
					6:
						if top > 6.0 and not roof_used:
							_logo_board(c + Vector3.UP * top, basis, minf(half.x * 1.6, 18.0), true)
							roof_used = true
							labels += 2
		i += _rng.randi_range(6, 9)
	# Signs hung across the road on light gantries, away from the start line and tunnel.
	var k := int(n * 0.12)
	while k < int(n * 0.92):
		if not in_tunnel(k, 10) and curvature[k] < 0.02:
			_road_sign(k)
			labels += 1
		k += _rng.randi_range(30, 45)
	var b := _bounds(260.0)
	for q in 700:
		var c := Vector3(_rng.randf_range(b.position.x, b.end.x), 0.0, _rng.randf_range(b.position.y, b.end.y))
		var half := Vector3(_rng.randf_range(9.0, 20.0), _rng.randf_range(15.0, 70.0), _rng.randf_range(9.0, 20.0))
		if _city_free(c, half, outer + 40.0, placed):
			# Turned (roughly) to face the circuit so their signs are seen from the road.
			var to_road := samples[nearest_index(c)] - c
			to_road.y = 0.0
			var basis := Basis.looking_at(to_road.normalized(), Vector3.UP).rotated(Vector3.UP, _rng.randf_range(-0.25, 0.25))
			var top := _city_building(st, c, half, basis, _rng.randi() % 4)
			placed.append(Vector4(c.x, c.z, maxf(half.x, half.z), 0))
			if top > 45.0:
				_flare(c + Vector3.UP * (top + 0.6), Color(1.0, 0.15, 0.1), 3.0)
			if labels < 900:
				_face.clear()
				var face := c - basis.z * (half.z + 0.3)
				for pick in [_rng.randi() % 4, _rng.randi() % 4]:
					match pick:
						0:
							if _big_screen(face, basis, half):
								labels += 2
						1:
							if _poster(face, basis, half):
								labels += 2
						_:
							if _neon_sign(face, basis, half):
								labels += 1
				if _rng.randf() < 0.35:
					_logo_board(c + Vector3.UP * top, basis, minf(half.x * 1.8, 24.0), true)
					labels += 2
	_wall_neon()
	_corner_chevrons()
	_light_strings()
	_build_searchlights()
	_build_blimp()
	var mat := surface_material_std("res://assets/env/facade.png", 16.0, true).duplicate() as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.name = "City"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.vertex_color_use_as_albedo = true
	glow_mat.vertex_color_is_srgb = true
	glow_mat.disable_fog = true
	glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gm := MeshInstance3D.new()
	gm.name = "CityNeon"
	gm.mesh = _glow.commit()
	gm.material_override = glow_mat
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gm)
	_glow = null
	var blink_mat := ShaderMaterial.new()
	blink_mat.shader = load("res://src/track/neon_blink.gdshader")
	var bm := MeshInstance3D.new()
	bm.name = "CityBlink"
	bm.mesh = _blink.commit()
	bm.material_override = blink_mat
	bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bm)
	_blink = null


func _city_free(c: Vector3, half: Vector3, clear: float, placed: Array[Vector4]) -> bool:
	var r := maxf(half.x, half.z) * 1.42
	if _too_close(c, clear + r):
		return false
	for q in placed:
		if Vector2(c.x - q.x, c.z - q.y).length() < r + q.z * 1.2:
			return false
	return true


## One building; returns the height of its roof. Kinds: 0 box tower with a crown, 1 stepped tower,
## 2 octagonal tower, 3 twin slabs, 4 low shop block, 5 tower on a wide podium.
func _city_building(st: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, kind: int) -> float:
	var tint := Color(1, 1, 1) * _rng.randf_range(0.6, 1.0)
	tint.a = 1.0
	match kind:
		1:
			var y := 0.0
			var h := half
			for tier in 3:
				var th := h.y * (0.9 if tier == 0 else 0.55)
				_box_st(st, c + Vector3.UP * (y + th - 1.0), Vector3(h.x, th, h.z), basis, tint)
				y += th * 2.0
				h = Vector3(h.x * 0.72, h.y, h.z * 0.72)
			return y - 1.0
		2:
			_prism_st(st, c, minf(half.x, half.z), half.y * 2.0, 8, tint)
			return half.y * 2.0
		3:
			var sx := half.x * 0.42
			for s in [-1.0, 1.0]:
				var hy := half.y * (1.0 if s < 0.0 else _rng.randf_range(0.7, 1.15))
				_box_st(st, c + basis.x * (s * half.x * 0.55) + Vector3.UP * (hy - 1.0), Vector3(sx, hy, half.z * 0.8), basis, tint)
			_box_st(st, c + Vector3.UP * (half.y * 0.9), Vector3(half.x * 0.2, 1.2, half.z * 0.5), basis, tint * 0.8)
			return half.y * 2.0 - 1.0
		4:
			_box_st(st, c + Vector3.UP * (half.y - 1.0), half, basis, tint * 0.8)
			return half.y * 2.0 - 1.0
		5:
			_box_st(st, c + Vector3.UP * 3.0, Vector3(half.x * 1.1, 4.0, half.z * 1.1), basis, tint * 0.85)
			_box_st(st, c + Vector3.UP * (half.y + 6.0), Vector3(half.x * 0.6, half.y, half.z * 0.6), basis, tint)
			return half.y * 2.0 + 7.0
		_:
			_box_st(st, c + Vector3.UP * (half.y - 1.0), half, basis, tint)
			if half.y > 25.0 and _rng.randf() < 0.5:
				var top := Vector3(half.x * 0.6, _rng.randf_range(4.0, 10.0), half.z * 0.6)
				_box_st(st, c + Vector3.UP * (half.y * 2.0 - 1.0 + top.y), top, basis, tint * 0.8)
				return half.y * 2.0 - 1.0 + top.y * 2.0
			return half.y * 2.0 - 1.0


## A vertical prism (sides only plus a dark roof) for round-ish towers.
func _prism_st(st: SurfaceTool, c: Vector3, r: float, h: float, sides: int, color: Color) -> void:
	for k in sides:
		var a0 := TAU * k / sides
		var a1 := TAU * (k + 1) / sides
		var p0 := c + Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := c + Vector3(cos(a1), 0, sin(a1)) * r
		var mid := ((p0 + p1) * 0.5 - c).normalized()
		_lit_quad(st, p0 + Vector3.DOWN, p1 + Vector3.DOWN, p1 + Vector3.UP * h, p0 + Vector3.UP * h, color, mid)
		_lit_quad(st, c + Vector3.UP * h, c + Vector3.UP * h, p1 + Vector3.UP * h, p0 + Vector3.UP * h, color.darkened(0.5), Vector3.UP)


func _neon_label(text: String, col: Color, pixel: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = pixel
	label.line_spacing = -18.0
	label.modulate = col.lightened(0.35)
	label.outline_modulate = Color(col.r, col.g, col.b, 0.85)
	label.outline_size = 24
	label.shaded = false
	label.double_sided = false
	label.name = "Neon"
	return label


## Claims a rectangle on the face being dressed (x across, y up); false if it overlaps a sign
## already there or leaves the face.
func _face_take(r: Rect2, half: Vector3) -> bool:
	if r.position.x < -half.x - 0.01 or r.end.x > half.x + 0.01 or r.position.y < 0.0:
		return false
	for q in _face:
		if q.grow(0.6).intersects(r):
			return false
	_face.append(r)
	return true


## Approximate size of a neon label: [width, height] in metres.
func _label_size(text: String, pixel: float) -> Vector2:
	var lines := text.split("\n")
	var longest := 0
	for l in lines:
		longest = maxi(longest, l.length())
	return Vector2(longest * 60.0 * pixel, lines.size() * 100.0 * pixel)


func _brand() -> Array:
	return CITY_BRANDS[_rng.randi() % CITY_BRANDS.size()]


## A neon word on a tower face: horizontal across the face or vertical down its edge.
func _neon_sign(face_center: Vector3, basis: Basis, half: Vector3) -> bool:
	var word: String = NEON_WORDS_PT[_rng.randi() % NEON_WORDS_PT.size()] if _rng.randf() < 0.4 else String(_brand()[0])
	var col: Color = NEON_COLORS[_rng.randi() % NEON_COLORS.size()]
	var vertical := _rng.randf() < 0.45
	var text := "\n".join(word.split("")) if vertical else word
	var pixel := 0.03 if vertical else minf(0.035, half.x * 1.7 / (word.length() * 60.0))
	var size := _label_size(text, pixel)
	for attempt in 5:
		var h := _rng.randf_range(5.5 + size.y * 0.5, maxf(6.0 + size.y * 0.5, half.y * 2.0 - size.y * 0.5 - 1.0))
		var x := _rng.randf_range(-half.x + size.x * 0.5, half.x - size.x * 0.5) if not vertical else (half.x - 1.5) * (1.0 if _rng.randf() < 0.5 else -1.0)
		if _face_take(Rect2(x - size.x * 0.5, h - size.y * 0.5, size.x, size.y), half):
			var label := _neon_label(text, col, pixel)
			label.transform = Transform3D(basis.rotated(Vector3.UP, PI), face_center + basis.x * x + Vector3.UP * h)
			add_child(label)
			return true
	return false


## A vertical blade sign sticking out from the building corner, readable from down the road, with
## chasing bulbs down its edge.
func _blade_sign(face_center: Vector3, basis: Basis, half: Vector3) -> bool:
	var word: String = NEON_WORDS_PT[_rng.randi() % NEON_WORDS_PT.size()] if _rng.randf() < 0.4 else String(_brand()[0])
	var col: Color = NEON_COLORS[_rng.randi() % NEON_COLORS.size()]
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var h := minf(half.y * 1.2, 14.0)
	var x := side * (half.x - 1.0)
	if not _face_take(Rect2(x - 1.6, 5.0, 3.2, h + 1.0), half):
		side = -side
		x = -x
		if not _face_take(Rect2(x - 1.6, 5.0, 3.2, h + 1.0), half):
			return false
	var root := face_center + basis.x * x + Vector3.UP * (h * 0.5 + 5.4)
	var panel_c := root - basis.z * 1.4
	var panel := Vector3(0.12, h * 0.5 + 0.4, 1.1)
	_box_st(_glow, panel_c, panel + Vector3(-0.04, 0.12, 0.12), basis, col.darkened(0.2))
	var bulbs := int(h / 0.9)
	for k in bulbs:
		for e in [-1.0, 1.0]:
			var bp: Vector3 = panel_c + Vector3.UP * (-h * 0.5 + 0.45 + k * 0.9) - basis.z * (e * 1.25)
			_blink_box(bp, Vector3(0.16, 0.16, 0.16), basis, Color(1.0, 0.85, 0.5), float(k) / 4.0, 0.0)
	var pixel := minf(0.028, h / (word.length() * 110.0))
	for face in [1.0, -1.0]:
		var label := _neon_label("\n".join(word.split("")), Color(1, 1, 1).lerp(col, 0.4), pixel)
		label.outline_modulate = Color(0.05, 0.03, 0.08, 1.0)
		label.transform = Transform3D(basis.rotated(Vector3.UP, PI * 0.5 * face), panel_c + basis.x * (0.1 * face))
		add_child(label)
	return true


## An advertising poster on the face: lit panel in the brand colour, its emblem, name and slogan,
## framed by chasing bulbs.
func _poster(face_center: Vector3, basis: Basis, half: Vector3) -> bool:
	var brand := _brand()
	var col: Color = brand[3]
	var w := minf(half.x * 1.3, _rng.randf_range(9.0, 16.0))
	var h := w * 0.5
	for attempt in 5:
		var y := _rng.randf_range(6.0 + h * 0.5, maxf(6.5 + h * 0.5, half.y * 2.0 - h * 0.5 - 1.0))
		var x := _rng.randf_range(-half.x + w * 0.5, half.x - w * 0.5)
		if not _face_take(Rect2(x - w * 0.5 - 0.3, y - h * 0.5 - 0.3, w + 0.6, h + 0.6), half):
			continue
		var c := face_center + basis.x * x + Vector3.UP * y - basis.z * 0.12
		var face := -basis.z
		var back := col.darkened(0.78)
		_box_st(_glow, c, Vector3(w * 0.5, h * 0.5, 0.08), basis, back)
		# A bright diagonal band behind the emblem.
		var p0 := c - basis.x * (w * 0.5) + Vector3.UP * (h * 0.5) + face * 0.1
		var p1 := c - basis.x * (w * 0.5 - h * 1.1) + Vector3.UP * (h * 0.5) + face * 0.1
		var p2 := c - basis.x * (w * 0.5 - h * 0.6) - Vector3.UP * (h * 0.5) + face * 0.1
		var p3 := c - basis.x * (w * 0.5) - Vector3.UP * (h * 0.5) + face * 0.1
		_lit_quad(_glow, p3, p2, p1, p0, col.darkened(0.35), face)
		_emblem(c - basis.x * (w * 0.5 - h * 0.45) + face * 0.14, basis, h * 0.3, String(brand[1]), Color(1.0, 0.97, 0.9))
		var name_px := minf(0.05, (w - h * 1.1) / (String(brand[0]).length() * 62.0))
		var label := _neon_label(String(brand[0]), Color(1, 1, 1).lerp(col, 0.25), name_px)
		label.transform = Transform3D(basis.rotated(Vector3.UP, PI), c + basis.x * (h * 0.5) + Vector3.UP * (h * 0.14) + face * 0.16)
		add_child(label)
		var slogan := _neon_label(String(brand[2]), Color(1, 1, 1), minf(0.022, (w - h * 1.1) / (String(brand[2]).length() * 62.0)))
		slogan.outline_size = 10
		slogan.transform = Transform3D(basis.rotated(Vector3.UP, PI), c + basis.x * (h * 0.5) - Vector3.UP * (h * 0.24) + face * 0.16)
		add_child(slogan)
		_bulb_frame(c + face * 0.12, basis, w + 0.4, h + 0.4)
		return true
	return false


## Chasing marquee bulbs around a rectangle facing -basis.z.
func _bulb_frame(c: Vector3, basis: Basis, w: float, h: float) -> void:
	var step := 0.8
	var k := 0
	var bulb := Vector3(0.12, 0.12, 0.06)
	var warm := Color(1.0, 0.88, 0.55)
	var nx := int(w / step)
	var ny := int(h / step)
	for q in nx + 1:
		var x := -w * 0.5 + w * q / nx
		_blink_box(c + basis.x * x + Vector3.UP * (h * 0.5), bulb, basis, warm, float(k) / 3.0, 0.0)
		_blink_box(c + basis.x * -x - Vector3.UP * (h * 0.5), bulb, basis, warm, float(k + nx + ny) / 3.0, 0.0)
		k += 1
	for q in ny + 1:
		var y := h * 0.5 - h * q / ny
		_blink_box(c + basis.x * (w * 0.5) + Vector3.UP * y, bulb, basis, warm, float(nx + q) / 3.0, 0.0)
		_blink_box(c - basis.x * (w * 0.5) - Vector3.UP * y, bulb, basis, warm, float(2 * nx + ny + q) / 3.0, 0.0)


## A small box on the animated layer: `phase` offsets it in time, `mode` picks the effect.
func _blink_box(c: Vector3, half: Vector3, basis: Basis, col: Color, phase: float, mode: float) -> void:
	var corners := []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				corners.append(c + basis.x * (sx * half.x) + basis.y * (sy * half.y) + basis.z * (sz * half.z))
	var faces := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
	for f in faces:
		var q: Array = f
		for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
			for idx in t:
				_blink.set_color(col)
				_blink.set_uv(Vector2(phase, mode))
				_blink.add_vertex(corners[idx])


func _blink_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, phase: float, mode_a: float, mode_b: float) -> void:
	for v in [[a, mode_a], [b, mode_a], [c, mode_b], [a, mode_a], [c, mode_b], [d, mode_b]]:
		_blink.set_color(col)
		_blink.set_uv(Vector2(phase, v[1]))
		_blink.add_vertex(v[0])


## A logo billboard: dark panel, neon frame, a glowing emblem and the brand name; on a roof when
## `on_roof` (with two legs).
func _logo_board(base: Vector3, basis: Basis, width: float, on_roof: bool) -> void:
	var brand := _brand()
	var col: Color = brand[3]
	var w := maxf(width, 8.0)
	var h := w * 0.32
	var c := base + Vector3.UP * (h * 0.5 + (1.6 if on_roof else 0.0))
	var face := -basis.z
	if on_roof:
		for s in [-1.0, 1.0]:
			_box_st(_glow, base + basis.x * (s * w * 0.35) + Vector3.UP * 0.8, Vector3(0.15, 0.8, 0.15), basis, Color(0.12, 0.12, 0.14))
	_box_st(_glow, c, Vector3(w * 0.5, h * 0.5, 0.2), basis, Color(0.04, 0.03, 0.07))
	var t := 0.16
	var front := c + face * 0.24
	_box_st(_glow, front + Vector3.UP * (h * 0.5 - t), Vector3(w * 0.5, t, 0.06), basis, col)
	_box_st(_glow, front - Vector3.UP * (h * 0.5 - t), Vector3(w * 0.5, t, 0.06), basis, col)
	_box_st(_glow, front + basis.x * (w * 0.5 - t), Vector3(t, h * 0.5, 0.06), basis, col)
	_box_st(_glow, front - basis.x * (w * 0.5 - t), Vector3(t, h * 0.5, 0.06), basis, col)
	var emblem_c := front - basis.x * (w * 0.5 - h * 0.55) + face * 0.04
	var r := h * 0.32
	var accent: Color = NEON_COLORS[(_rng.randi() % (NEON_COLORS.size() - 1) + NEON_COLORS.find(col) + 1) % NEON_COLORS.size()]
	_emblem(emblem_c, basis, r, brand[1], accent)
	var label := _neon_label(String(brand[0]), Color(1, 1, 1).lerp(col, 0.3), minf(0.04, (w - h * 1.2) / (String(brand[0]).length() * 70.0)))
	label.transform = Transform3D(basis.rotated(Vector3.UP, PI), front + basis.x * (h * 0.5) + Vector3.UP * (h * 0.1) + face * 0.06)
	add_child(label)
	var slogan := _neon_label(String(brand[2]), Color(1, 1, 0.9), minf(0.018, (w - h * 1.2) / (String(brand[2]).length() * 62.0)))
	slogan.outline_size = 10
	slogan.transform = Transform3D(basis.rotated(Vector3.UP, PI), front + basis.x * (h * 0.5) - Vector3.UP * (h * 0.27) + face * 0.06)
	add_child(slogan)
	if on_roof:
		_board_spots(Transform3D(basis.rotated(Vector3.UP, PI), c), w, -h * 0.5, h, 0.24)


## Flat glowing emblem shapes, facing -basis.z.
func _emblem(c: Vector3, basis: Basis, r: float, shape: String, col: Color) -> void:
	var face := -basis.z
	match shape:
		"ring", "disc":
			var segs := 12
			for k in segs:
				var a0 := TAU * k / segs
				var a1 := TAU * (k + 1) / segs
				var p0 := c + (basis.x * cos(a0) + Vector3.UP * sin(a0)) * r
				var p1 := c + (basis.x * cos(a1) + Vector3.UP * sin(a1)) * r
				if shape == "disc":
					_glow_tri(c, p0, p1, col, face)
				else:
					var q0 := c + (p0 - c) * 0.62
					var q1 := c + (p1 - c) * 0.62
					_glow_tri(q0, p0, p1, col, face)
					_glow_tri(q0, p1, q1, col, face)
		"triangle":
			_glow_tri(c + Vector3.UP * r, c + (-basis.x * 0.87 - Vector3.UP * 0.5) * r, c + (basis.x * 0.87 - Vector3.UP * 0.5) * r, col, face)
		"diamond":
			var top := c + Vector3.UP * r
			var bot := c - Vector3.UP * r
			_glow_tri(top, c - basis.x * r * 0.7, bot, col, face)
			_glow_tri(top, bot, c + basis.x * r * 0.7, col, face)
		"sun":
			_glow_ellipse(c, basis.x * r * 0.5, Vector3.UP * r * 0.5, col, face)
			for k in 8:
				var a := TAU * k / 8.0
				var d := basis.x * cos(a) + Vector3.UP * sin(a)
				var sd := basis.x * cos(a + 0.2) + Vector3.UP * sin(a + 0.2)
				var sd2 := basis.x * cos(a - 0.2) + Vector3.UP * sin(a - 0.2)
				_glow_tri(c + d * r, c + sd * r * 0.62, c + sd2 * r * 0.62, col, face)
		"chevron":
			for o in [-0.35, 0.25]:
				var p: Vector3 = c + basis.x * (o * r)
				_glow_quad(p + (-basis.x * 0.3 + Vector3.UP * 0.75) * r, p + basis.x * 0.35 * r, p + basis.x * 0.62 * r, p + (-basis.x * 0.03 + Vector3.UP * 0.75) * r, col, face)
				_glow_quad(p + basis.x * 0.35 * r, p + (-basis.x * 0.3 - Vector3.UP * 0.75) * r, p + (-basis.x * 0.03 - Vector3.UP * 0.75) * r, p + basis.x * 0.62 * r, col, face)
		"bars":
			for k in 3:
				var x0 := -0.75 + k * 0.55
				var top := -0.2 + k * 0.45
				_glow_quad(_ep(c, basis, r, x0, -0.8), _ep(c, basis, r, x0 + 0.38, -0.8), _ep(c, basis, r, x0 + 0.38, top), _ep(c, basis, r, x0, top), col, face)
		"wave":
			for j in 3:
				var y0 := -0.5 + j * 0.5
				for k in 8:
					var xa := -0.9 + k * 0.225
					var xb := xa + 0.225
					var ya := y0 + sin(xa * 4.0) * 0.14
					var yb := y0 + sin(xb * 4.0) * 0.14
					_glow_quad(_ep(c, basis, r, xa, ya - 0.08), _ep(c, basis, r, xb, yb - 0.08), _ep(c, basis, r, xb, yb + 0.08), _ep(c, basis, r, xa, ya + 0.08), col, face)
		"bolt":
			_glow_tri(_ep(c, basis, r, 0.3, 1.0), _ep(c, basis, r, -0.5, -0.12), _ep(c, basis, r, 0.18, -0.12), col, face)
			_glow_tri(_ep(c, basis, r, -0.3, -1.0), _ep(c, basis, r, 0.5, 0.12), _ep(c, basis, r, -0.18, 0.12), col, face)
		"cup":
			_glow_quad(_ep(c, basis, r, -0.35, -0.5), _ep(c, basis, r, 0.35, -0.5), _ep(c, basis, r, 0.5, 0.35), _ep(c, basis, r, -0.5, 0.35), col, face)
			_glow_quad(_ep(c, basis, r, -0.75, -0.7), _ep(c, basis, r, 0.75, -0.7), _ep(c, basis, r, 0.75, -0.58), _ep(c, basis, r, -0.75, -0.58), col, face)
			for k in 6:
				var a0 := -PI * 0.5 + PI * k / 6.0
				var a1 := -PI * 0.5 + PI * (k + 1) / 6.0
				var hc := _ep(c, basis, r, 0.5, 0.0)
				_glow_quad(hc + (basis.x * cos(a0) + Vector3.UP * sin(a0)) * r * 0.16, hc + (basis.x * cos(a1) + Vector3.UP * sin(a1)) * r * 0.16, hc + (basis.x * cos(a1) + Vector3.UP * sin(a1)) * r * 0.3, hc + (basis.x * cos(a0) + Vector3.UP * sin(a0)) * r * 0.3, col, face)
			for k in 3:
				var x := -0.25 + k * 0.25
				_glow_quad(_ep(c, basis, r, x - 0.04, 0.5), _ep(c, basis, r, x + 0.04, 0.5), _ep(c, basis, r, x + 0.1, 0.9), _ep(c, basis, r, x + 0.02, 0.9), col, face)
		"crown":
			_glow_quad(_ep(c, basis, r, -0.7, -0.5), _ep(c, basis, r, 0.7, -0.5), _ep(c, basis, r, 0.7, -0.1), _ep(c, basis, r, -0.7, -0.1), col, face)
			_glow_tri(_ep(c, basis, r, -0.7, -0.1), _ep(c, basis, r, -0.25, -0.1), _ep(c, basis, r, -0.62, 0.6), col, face)
			_glow_tri(_ep(c, basis, r, -0.3, -0.1), _ep(c, basis, r, 0.3, -0.1), _ep(c, basis, r, 0.0, 0.78), col, face)
			_glow_tri(_ep(c, basis, r, 0.25, -0.1), _ep(c, basis, r, 0.7, -0.1), _ep(c, basis, r, 0.62, 0.6), col, face)
		"drop":
			_glow_ellipse(_ep(c, basis, r, 0.0, -0.25), basis.x * r * 0.5, Vector3.UP * r * 0.5, col, face)
			_glow_tri(_ep(c, basis, r, -0.46, -0.1), _ep(c, basis, r, 0.46, -0.1), _ep(c, basis, r, 0.0, 0.9), col, face)
		"fish":
			_glow_ellipse(_ep(c, basis, r, -0.15, 0.0), basis.x * r * 0.6, Vector3.UP * r * 0.34, col, face)
			_glow_tri(_ep(c, basis, r, 0.38, 0.0), _ep(c, basis, r, 0.85, 0.38), _ep(c, basis, r, 0.85, -0.38), col, face)
		"heart":
			_glow_ellipse(_ep(c, basis, r, -0.27, 0.18), basis.x * r * 0.33, Vector3.UP * r * 0.33, col, face)
			_glow_ellipse(_ep(c, basis, r, 0.27, 0.18), basis.x * r * 0.33, Vector3.UP * r * 0.33, col, face)
			_glow_tri(_ep(c, basis, r, -0.59, 0.1), _ep(c, basis, r, 0.59, 0.1), _ep(c, basis, r, 0.0, -0.78), col, face)
		"leaf":
			var ax := (basis.x + Vector3.UP).normalized()
			var ay := (Vector3.UP - basis.x).normalized()
			_glow_ellipse(c, ax * r * 0.8, ay * r * 0.34, col, face)
			_glow_quad(_ep(c, basis, r, -0.62, -0.68), _ep(c, basis, r, -0.52, -0.72), _ep(c, basis, r, -0.3, -0.38), _ep(c, basis, r, -0.4, -0.34), col, face)
		"bottle":
			_glow_quad(_ep(c, basis, r, -0.28, -0.9), _ep(c, basis, r, 0.28, -0.9), _ep(c, basis, r, 0.28, 0.2), _ep(c, basis, r, -0.28, 0.2), col, face)
			_glow_quad(_ep(c, basis, r, -0.28, 0.2), _ep(c, basis, r, 0.28, 0.2), _ep(c, basis, r, 0.1, 0.45), _ep(c, basis, r, -0.1, 0.45), col, face)
			_glow_quad(_ep(c, basis, r, -0.1, 0.45), _ep(c, basis, r, 0.1, 0.45), _ep(c, basis, r, 0.1, 0.92), _ep(c, basis, r, -0.1, 0.92), col, face)
		_:
			for k in 5:
				var a := PI * 0.5 + TAU * k / 5.0
				var tip := c + (basis.x * cos(a) + Vector3.UP * sin(a)) * r
				var l := c + (basis.x * cos(a + 0.63) + Vector3.UP * sin(a + 0.63)) * r * 0.4
				var rr := c + (basis.x * cos(a - 0.63) + Vector3.UP * sin(a - 0.63)) * r * 0.4
				_glow_tri(tip, l, c, col, face)
				_glow_tri(tip, c, rr, col, face)


## Point of an emblem at (x, y) in units of its radius.
func _ep(c: Vector3, basis: Basis, r: float, x: float, y: float) -> Vector3:
	return c + basis.x * (x * r) + Vector3.UP * (y * r)


func _glow_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, normal: Vector3) -> void:
	_glow_tri(a, b, c, col, normal)
	_glow_tri(a, c, d, col, normal)


func _glow_ellipse(c: Vector3, ax: Vector3, ay: Vector3, col: Color, normal: Vector3) -> void:
	var segs := 12
	for k in segs:
		var a0 := TAU * k / segs
		var a1 := TAU * (k + 1) / segs
		_glow_tri(c, c + ax * cos(a0) + ay * sin(a0), c + ax * cos(a1) + ay * sin(a1), col, normal)


func _glow_tri(a: Vector3, b: Vector3, c: Vector3, col: Color, normal: Vector3) -> void:
	for v in [a, b, c]:
		_glow.set_normal(normal)
		_glow.set_color(col)
		_glow.set_uv(Vector2.ZERO)
		_glow.add_vertex(v)


## A glowing shopfront low on the face: a lit window, a neon strip, the shop's name above the door
## and, for a brand, its slogan on the awning.
func _shop_strip(face_center: Vector3, basis: Basis, half: Vector3) -> void:
	_face.append(Rect2(-half.x, 0.0, half.x * 2.0, 5.2))
	var branded := _rng.randf() < 0.6
	var brand := _brand()
	var col: Color = brand[3] if branded else NEON_COLORS[_rng.randi() % NEON_COLORS.size()]
	_box_st(_glow, face_center + Vector3.UP * 3.2, Vector3(half.x * 0.9, 0.18, 0.15), basis, col)
	_box_st(_glow, face_center + Vector3.UP * 1.3, Vector3(half.x * 0.7, 1.2, 0.05), basis, Color(1.0, 0.92, 0.7).darkened(0.25))
	var awning := face_center + Vector3.UP * 3.0 - basis.z * 0.9
	_box_st(_glow, awning, Vector3(half.x * 0.8, 0.08, 0.9), basis, col.darkened(0.55))
	var word := String(brand[0]) if branded else String(NEON_WORDS_PT[_rng.randi() % NEON_WORDS_PT.size()])
	var label := _neon_label(word, col, minf(0.03, half.x * 1.6 / (word.length() * 60.0)))
	label.transform = Transform3D(basis.rotated(Vector3.UP, PI), face_center + Vector3.UP * 4.4 - basis.z * 0.2)
	add_child(label)
	if branded:
		var slogan := _neon_label(String(brand[2]), Color(1, 1, 1), minf(0.012, half.x * 1.4 / (String(brand[2]).length() * 60.0)))
		slogan.outline_size = 8
		slogan.transform = Transform3D(basis.rotated(Vector3.UP, PI), awning - basis.z * 0.92 + Vector3.UP * 0.02)
		add_child(slogan)


## A giant video screen high on a tower face: an animated picture (moving colour bands, scene cuts
## and flashes) with a brand name and slogan across it.
func _big_screen(face_center: Vector3, basis: Basis, half: Vector3) -> bool:
	var brand := _brand()
	var w := half.x * 1.5
	var h := w * 0.56
	for attempt in 4:
		var y := _rng.randf_range(h * 0.5 + 6.0, maxf(h * 0.5 + 6.5, half.y * 2.0 - h * 0.5 - 2.0))
		if not _face_take(Rect2(-w * 0.5 - 0.4, y - h * 0.5 - 0.4, w + 0.8, h + 0.8), half):
			continue
		var c := face_center + Vector3.UP * y - basis.z * 0.15
		_box_st(_glow, c - basis.z * -0.1, Vector3(w * 0.5 + 0.4, h * 0.5 + 0.4, 0.1), basis, Color(0.05, 0.05, 0.07))
		var p0 := c - basis.x * (w * 0.5) - Vector3.UP * (h * 0.5) - basis.z * 0.05
		var p1 := c + basis.x * (w * 0.5) - Vector3.UP * (h * 0.5) - basis.z * 0.05
		_blink_quad(p0, p1, p1 + Vector3.UP * h, p0 + Vector3.UP * h, brand[3], _rng.randf() * 4.0, 2.0, 3.0)
		var label := _neon_label(String(brand[0]), Color(1, 1, 1), minf(0.09, w / (String(brand[0]).length() * 75.0)))
		label.outline_modulate = Color(0.05, 0.03, 0.08, 1.0)
		label.transform = Transform3D(basis.rotated(Vector3.UP, PI), c - basis.z * 0.12 + Vector3.UP * (h * 0.1))
		add_child(label)
		var slogan := _neon_label(String(brand[2]), Color(1, 1, 0.85), minf(0.04, w * 0.9 / (String(brand[2]).length() * 62.0)))
		slogan.outline_modulate = Color(0.05, 0.03, 0.08, 1.0)
		slogan.transform = Transform3D(basis.rotated(Vector3.UP, PI), c - basis.z * 0.12 - Vector3.UP * (h * 0.28))
		add_child(slogan)
		return true
	return false


## Neon tubes up the two front corners of a building.
func _edge_tubes(c: Vector3, half: Vector3, basis: Basis, height: float) -> void:
	var col: Color = NEON_COLORS[_rng.randi() % NEON_COLORS.size()]
	for s in [-1.0, 1.0]:
		var p: Vector3 = c + basis.x * (s * (half.x + 0.1)) - basis.z * (half.z + 0.1) + Vector3.UP * (height * 0.5)
		_box_st(_glow, p, Vector3(0.14, height * 0.5, 0.14), basis, col)


## A logo sign hung across the road on a thin gantry, facing the cars.
func _road_sign(i: int) -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0) + 0.8
	var fwd := tangents[i]
	fwd.y = 0.0
	var basis := Basis.looking_at(fwd.normalized(), Vector3.UP).rotated(Vector3.UP, PI)
	var base := samples[i]
	for s in [-1.0, 1.0]:
		var p: Vector3 = base + _flat_out(i, s) * outer
		_box_st(_glow, Vector3(p.x, base.y + 4.0, p.z), Vector3(0.18, 5.5, 0.18), basis, Color(0.14, 0.14, 0.16))
		_box_st(_glow, Vector3(p.x, base.y + 4.0, p.z) - basis.z * 0.2, Vector3(0.07, 5.3, 0.07), basis, NEON_COLORS[_rng.randi() % NEON_COLORS.size()])
	_box_st(_glow, base + Vector3.UP * 9.4, Vector3(outer, 0.15, 0.15), basis, Color(0.14, 0.14, 0.16))
	_logo_board(base + Vector3.UP * 9.6, basis, minf(outer * 1.4, 16.0), false)


## Flashing chevron arrows on the outside wall of every corner, pointing the way, lit one after another.
func _corner_chevrons() -> void:
	if not definition.walls:
		return
	var n := samples.size()
	var inner := half_width_total() + 0.2
	var i := 0
	var seq := 0
	while i < n:
		var j := (i + 4) % n
		var turn := tangents[i].cross(tangents[j]).y
		if curvature[i] < 0.012 or in_tunnel(i, 4):
			i += 2
			seq = 0
			continue
		var side := 1.0 if turn > 0.0 else -1.0
		var dir := rights[i] * -side
		dir.y = 0.0
		dir = dir.normalized()
		var base := _point(i, side * inner, definition.wall_height + 0.95)
		var fwd := tangents[i]
		fwd.y = 0.0
		var basis := Basis.looking_at(-fwd.normalized(), Vector3.UP)
		_box_st(_glow, base, Vector3(0.9, 0.62, 0.05), basis, Color(0.03, 0.03, 0.05))
		var c := base - fwd.normalized() * 0.08
		var tip := c + dir * 0.5
		var top := c - dir * 0.15 + Vector3.UP * 0.45
		var bot := c - dir * 0.15 - Vector3.UP * 0.45
		var col := Color(1.0, 0.75, 0.1)
		_blink_quad(top, tip, tip - dir * 0.32, top - dir * 0.32, col, float(seq) / 3.0, 0.0, 0.0)
		_blink_quad(tip, bot, bot - dir * 0.32, tip - dir * 0.32, col, float(seq) / 3.0, 0.0, 0.0)
		seq += 1
		i += 4


## Strings of coloured bulbs hung across the road between thin poles, pulsing.
func _light_strings() -> void:
	var n := samples.size()
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0) + 0.6
	var k := int(n * 0.05)
	while k < n - 10:
		if in_tunnel(k, 6) or curvature[k] > 0.03:
			k += 7
			continue
		var a := samples[k] + _flat_out(k, -1.0) * outer
		var b := samples[k] + _flat_out(k, 1.0) * outer
		var fwd := tangents[k]
		fwd.y = 0.0
		var basis := Basis.looking_at(fwd.normalized(), Vector3.UP)
		for p in [a, b]:
			_box_st(_glow, p + Vector3.UP * 4.0, Vector3(0.1, 4.0, 0.1), basis, Color(0.12, 0.12, 0.14))
		var bulbs := 18
		var phase := _rng.randf() * 3.0
		for q in bulbs + 1:
			var t := float(q) / bulbs
			var p: Vector3 = a.lerp(b, t) + Vector3.UP * (7.8 - sin(t * PI) * 1.4)
			var col: Color = NEON_COLORS[q % NEON_COLORS.size()]
			_blink_box(p, Vector3(0.14, 0.14, 0.14), basis, col, phase + float(q) * 0.13, 1.0)
		k += _rng.randi_range(18, 30)


## An advertising blimp circling slowly over the city with an animated screen and a brand on each
## side.
func _build_blimp() -> void:
	var b := _bounds(0.0)
	var pivot := _Sweep.new()
	pivot.name = "Blimp"
	pivot.position = Vector3(b.get_center().x, 0.0, b.get_center().y)
	pivot.speed = 0.035
	add_child(pivot)
	var radius := maxf(b.size.x, b.size.y) * 0.32
	var body := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 14
	sphere.rings = 7
	body.mesh = sphere
	body.scale = Vector3(7.0, 7.0, 28.0)
	body.position = Vector3(radius, 120.0, 0.0)
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.32, 0.33, 0.38)
	hull.emission_enabled = true
	hull.emission = Color(0.08, 0.08, 0.12)
	body.material_override = hull
	pivot.add_child(body)
	var saved := _blink
	_blink = SurfaceTool.new()
	_blink.begin(Mesh.PRIMITIVE_TRIANGLES)
	var brand := _brand()
	var centre := Vector3(radius, 120.0, 0.0)
	for side in [-1.0, 1.0]:
		var x: float = centre.x + side * 6.6
		var p0 := Vector3(x, centre.y - 3.2, -14.0)
		var p1 := Vector3(x, centre.y - 3.2, 14.0)
		_blink_quad(p0, p1, p1 + Vector3.UP * 6.4, p0 + Vector3.UP * 6.4, brand[3], _rng.randf() * 3.0, 2.0, 3.0)
		var label := _neon_label(String(brand[0]), Color(1, 1, 1), 0.06)
		label.position = Vector3(x + side * 0.2, centre.y + 0.8, 0.0)
		label.rotation.y = PI * 0.5 * side
		pivot.add_child(label)
		var slogan := _neon_label(String(brand[2]), Color(1, 1, 0.85), minf(0.03, 26.0 / (String(brand[2]).length() * 62.0)))
		slogan.position = Vector3(x + side * 0.2, centre.y - 1.8, 0.0)
		slogan.rotation.y = PI * 0.5 * side
		pivot.add_child(slogan)
	_box_st_blink_gondola(centre)
	var screen := MeshInstance3D.new()
	screen.mesh = _blink.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/track/neon_blink.gdshader")
	screen.material_override = mat
	pivot.add_child(screen)
	_blink = saved


func _box_st_blink_gondola(centre: Vector3) -> void:
	_blink_box(centre + Vector3(0.0, -7.4, 2.0), Vector3(1.4, 0.9, 4.0), Basis(), Color(0.9, 0.85, 0.6), 0.0, 1.0)
	_blink_box(centre + Vector3(0.0, 0.0, 28.2), Vector3(0.4, 0.4, 0.4), Basis(), Color(1.0, 0.1, 0.1), 0.0, 0.0)


## Neon tubes along the top of the barriers on both sides, changing colour every few dozen metres.
func _wall_neon() -> void:
	if not definition.walls:
		return
	var inner := half_width_total() + 0.05
	var h := definition.wall_height + 0.06
	var n := samples.size()
	var col: Color = NEON_COLORS[0]
	for i in n:
		if i % 14 == 0:
			col = NEON_COLORS[(i / 14) % NEON_COLORS.size()]
		if in_tunnel(i, 1):
			continue
		var j := (i + 1) % n
		for side in [-1.0, 1.0]:
			var a := _point(i, side * inner, h)
			var b := _point(j, side * inner, h)
			_lit_quad(_glow, a, b, b + Vector3.UP * 0.14, a + Vector3.UP * 0.14, col, -rights[i] * side)


## Searchlights: a few pale beams sweeping the sky from rooftops around the city.
func _build_searchlights() -> void:
	var b := _bounds(200.0)
	for k in 5:
		var root := Vector3(lerpf(b.position.x, b.end.x, _rng.randf()), _rng.randf_range(40.0, 90.0), lerpf(b.position.y, b.end.y, _rng.randf()))
		var pivot := _Sweep.new()
		pivot.name = "Searchlight%d" % k
		pivot.position = root
		pivot.speed = _rng.randf_range(0.12, 0.3) * (1.0 if _rng.randf() < 0.5 else -1.0)
		pivot.rotation.y = _rng.randf() * TAU
		add_child(pivot)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tip := Vector3(0.0, 520.0, -260.0)
		var ring := []
		for q in 8:
			var a := TAU * q / 8.0
			ring.append(tip + Vector3(cos(a), 0.0, sin(a)) * 26.0)
		var col := Color(0.75, 0.82, 1.0)
		for q in 8:
			for v in [[Vector3.ZERO, 0.16], [ring[q], 0.0], [ring[(q + 1) % 8], 0.0]]:
				st.set_color(Color(col.r, col.g, col.b, v[1]))
				st.add_vertex(v[0])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		_flare(root + Vector3.UP * 0.5, col, 5.0)


## Slowly turning holder for a searchlight beam.
class _Sweep extends Node3D:
	var speed := 0.2

	func _process(delta: float) -> void:
		rotate_y(speed * delta)


## Street lights along both sides (staggered pairs every 30 m): grey posts with an arm over the road and a glowing lamp, and a
## soft pool of light on the asphalt beneath each one (additive, period trick instead of lights).
func _build_street_lights() -> void:
	var n := samples.size()
	var edge := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0) + 0.6
	var posts := SurfaceTool.new()
	posts.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps := SurfaceTool.new()
	lamps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pools := SurfaceTool.new()
	pools.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamp_col := Color(1.0, 0.78, 0.45)
	for slot in range(0, n * 2):
		var i := (slot / 2) * 10 + (5 if slot % 2 == 1 else 0)
		if i >= n or in_tunnel(i, 4):
			continue
		var side := 1.0 if slot % 2 == 0 else -1.0
		var out := _flat_out(i, side)
		var base := samples[i] + out * edge
		base.y = samples[i].y - 0.5
		var basis := Basis.looking_at(-out, Vector3.UP)
		_box_st(posts, base + Vector3.UP * 4.5, Vector3(0.15, 5.0, 0.15), basis, Color(0.3, 0.31, 0.34))
		var arm_end := base - out * 3.2 + Vector3.UP * 9.3
		_box_st(posts, (base + Vector3.UP * 9.3 + arm_end) * 0.5, Vector3(0.1, 0.1, 1.7), basis, Color(0.3, 0.31, 0.34))
		_box_st(lamps, arm_end + Vector3.DOWN * 0.15, Vector3(0.5, 0.12, 0.3), basis, lamp_col)
		_flare(arm_end + Vector3.DOWN * 0.35, lamp_col.lightened(0.2), 4.2)
		var foot := samples[i] - out * 3.2 + ups[i] * 0.1
		var ring := []
		for q in 8:
			var a := TAU * q / 8.0
			ring.append(foot + (tangents[i] * cos(a) + rights[i] * sin(a)) * 4.2)
		_beam(arm_end + Vector3.DOWN * 0.3, ring, lamp_col, 0.035, 0.0)
		var centre := samples[i] - out * maxf(definition.road_width * 0.5 - 3.5, 0.0) + ups[i] * (LIFT + 0.08)
		var segs := 10
		var radius := 9.0
		for sgi in segs:
			var a0 := TAU * sgi / segs
			var a1 := TAU * (sgi + 1) / segs
			var p0 := centre + (tangents[i] * cos(a0) + rights[i] * sin(a0)) * radius
			var p1 := centre + (tangents[i] * cos(a1) + rights[i] * sin(a1)) * radius
			for v in [[centre, 0.24], [p1, 0.0], [p0, 0.0]]:
				pools.set_color(Color(lamp_col.r, lamp_col.g, lamp_col.b, v[1]))
				pools.add_vertex(v[0])
	var pm := MeshInstance3D.new()
	pm.name = "LampPosts"
	pm.mesh = posts.commit()
	pm.material_override = LowPoly.material(Color(1, 1, 1))
	var post_mat := StandardMaterial3D.new()
	post_mat.vertex_color_use_as_albedo = true
	post_mat.vertex_color_is_srgb = true
	pm.material_override = post_mat
	add_child(pm)
	var lm := MeshInstance3D.new()
	lm.name = "Lamps"
	lm.mesh = lamps.commit()
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_mat.albedo_color = lamp_col.lightened(0.3)
	lamp_mat.disable_fog = true
	lm.material_override = lamp_mat
	add_child(lm)
	var pool := MeshInstance3D.new()
	pool.name = "LightPools"
	pool.mesh = pools.commit()
	var pool_mat := StandardMaterial3D.new()
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.vertex_color_use_as_albedo = true
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pool_mat.disable_fog = true
	pool.material_override = pool_mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)


class _Builder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, normal: Vector3) -> void:
		for v in [a, b, c, a, c, d]:
			verts.append(v)
			normals.append(normal)
			colors.append(color)

	## A quad with a colour per corner (Gouraud blends between them: soft transitions).
	func quad_c(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color, normal: Vector3) -> void:
		var p := [a, b, c, a, c, d]
		var k := [ca, cb, cc, ca, cc, cd]
		for n in 6:
			verts.append(p[n])
			normals.append(normal)
			colors.append(k[n])

	## A quad with texture coordinates (M16: textures laid along the track).
	func quad_uv(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, color: Color, normal: Vector3) -> void:
		quad(a, b, c, d, color, normal)
		for t in [ua, ub, uc, ua, uc, ud]:
			uvs.append(t)


# --- Gallery: a tunnel cut into the cliff with windows on the valley side ---------------------------

const GALLERY_HEIGHT := 7.0
const GALLERY_SILL := 1.1
const GALLERY_LINTEL := 1.2
const GALLERY_WALL := 0.9
const GALLERY_PILLAR_SHADE := 0.55
const GALLERY_WINDOW_SHADE := 0.85


## Every third row of the gallery is a pillar; the two between are open windows.
func _gallery_pillar(k: int) -> bool:
	return posmod(k, 3) == 0 or k <= 1 or k >= tunnel_length - 1


## Which side (+1 right, -1 left) of the gallery faces away from the mountain, towards the valley.
func gallery_valley_side() -> float:
	var mid := (tunnel_start + tunnel_length / 2) % samples.size()
	var away := samples[mid] - definition.mountain_peak
	away.y = 0.0
	return 1.0 if rights[mid].dot(away) > 0.0 else -1.0


## A concrete gallery built into the cliff: solid wall and flat roof on the mountain side, a row of
## pillars with big open windows on the valley side (sunlight falls through them in stripes), the
## rock face rising above the roof, and the mountain beyond.
func _build_gallery() -> void:
	var n := samples.size()
	var inner := half_width_total() + WALL_THICKNESS + 0.4
	var vs := gallery_valley_side()
	var inside := SurfaceTool.new()
	inside.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outside := SurfaceTool.new()
	outside.begin(Mesh.PRIMITIVE_TRIANGLES)
	var concrete_out := SurfaceTool.new()
	concrete_out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shade := SurfaceTool.new()
	shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_in := Color(0.55, 0.54, 0.5)
	var ceiling := Color(0.36, 0.35, 0.34)
	var reveal := Color(0.92, 0.86, 0.72)
	var rock_tint := definition.scenery_color.lightened(0.45)
	# Outside, the gallery is dressed in the mountain's own stone so it reads as part of the cliff.
	var concrete := rock_tint.darkened(0.08)
	var turf := definition.ground_color
	var h := GALLERY_HEIGHT
	var top := h + 0.8
	var outer_x := inner + GALLERY_WALL
	var rows := []
	for k in tunnel_length + 1:
		var i := (tunnel_start + k) % n
		rows.append({"i": i, "c": samples[i], "r": _flat_out(i, vs), "d": distances[i], "k": k})
	for k in tunnel_length:
		var a: Dictionary = rows[k]
		var b: Dictionary = rows[k + 1]
		var pillar := _gallery_pillar(k)
		# Mountain-side wall and ceiling (x negative = towards the mountain in row space).
		_lit_quad(inside, _bore(a, Vector2(-inner, -1.0)), _bore(b, Vector2(-inner, -1.0)), _bore(b, Vector2(-inner, h)), _bore(a, Vector2(-inner, h)), wall_in, a["r"])
		_lit_quad(inside, _bore(a, Vector2(-inner, h)), _bore(b, Vector2(-inner, h)), _bore(b, Vector2(outer_x, h)), _bore(a, Vector2(outer_x, h)), ceiling, Vector3.DOWN)
		# Valley side: sill and lintel always, the middle only at pillars.
		var spans := [Vector2(-1.0, GALLERY_SILL), Vector2(h - GALLERY_LINTEL, h)]
		if pillar:
			spans = [Vector2(-1.0, h)]
		for sp in spans:
			_lit_quad(inside, _bore(a, Vector2(inner, sp.x)), _bore(b, Vector2(inner, sp.x)), _bore(b, Vector2(inner, sp.y)), _bore(a, Vector2(inner, sp.y)), wall_in, -a["r"])
			_lit_quad(concrete_out, _bore(a, Vector2(outer_x, sp.x - 2.0)), _bore(b, Vector2(outer_x, sp.x - 2.0)), _bore(b, Vector2(outer_x, sp.y)), _bore(a, Vector2(outer_x, sp.y)), concrete, a["r"])
		_lit_quad(concrete_out, _bore(a, Vector2(outer_x, h)), _bore(b, Vector2(outer_x, h)), _bore(b, Vector2(outer_x, top)), _bore(a, Vector2(outer_x, top)), concrete, a["r"])
		if not pillar:
			# Window reveals: sill top and lintel underside catch the sun.
			_lit_quad(inside, _bore(a, Vector2(inner, GALLERY_SILL)), _bore(b, Vector2(inner, GALLERY_SILL)), _bore(b, Vector2(outer_x, GALLERY_SILL)), _bore(a, Vector2(outer_x, GALLERY_SILL)), reveal, Vector3.UP)
			_lit_quad(inside, _bore(a, Vector2(inner, h - GALLERY_LINTEL)), _bore(b, Vector2(inner, h - GALLERY_LINTEL)), _bore(b, Vector2(outer_x, h - GALLERY_LINTEL)), _bore(a, Vector2(outer_x, h - GALLERY_LINTEL)), ceiling.lightened(0.2), Vector3.DOWN)
			if _gallery_pillar(k - 1):
				_lit_quad(inside, _bore(a, Vector2(inner, GALLERY_SILL)), _bore(a, Vector2(outer_x, GALLERY_SILL)), _bore(a, Vector2(outer_x, h - GALLERY_LINTEL)), _bore(a, Vector2(inner, h - GALLERY_LINTEL)), reveal, tangents[int(a["i"])])
			if _gallery_pillar(k + 1):
				_lit_quad(inside, _bore(b, Vector2(inner, GALLERY_SILL)), _bore(b, Vector2(outer_x, GALLERY_SILL)), _bore(b, Vector2(outer_x, h - GALLERY_LINTEL)), _bore(b, Vector2(inner, h - GALLERY_LINTEL)), wall_in, -tangents[int(b["i"])])
		# Roof: turf over the slab, ending in a jagged rock lip that overhangs the windows.
		var ja := _relief.get_noise_2d(k * 17.0, 3.0) * 0.5
		var jb := _relief.get_noise_2d((k + 1) * 17.0, 3.0) * 0.5
		var lip_a := _bore(a, Vector2(outer_x + 0.9 + ja, top + 0.25))
		var lip_b := _bore(b, Vector2(outer_x + 0.9 + jb, top + 0.25))
		_lit_quad(concrete_out, _bore(a, Vector2(-inner - 0.5, top + 2.3)), _bore(b, Vector2(-inner - 0.5, top + 2.3)), lip_b, lip_a, turf, Vector3.UP)
		_lit_quad(concrete_out, lip_a, lip_b, _bore(b, Vector2(outer_x + 0.5 + jb * 0.5, h - 0.2 + jb)), _bore(a, Vector2(outer_x + 0.5 + ja * 0.5, h - 0.2 + ja)), rock_tint.darkened(0.15), a["r"])
		# Light on the road: dark under the pillars, bright stripes under the windows.
		var fa := _gallery_alpha(k)
		var fb := _gallery_alpha(k + 1)
		var lift_a: Vector3 = ups[int(a["i"])] * (LIFT + 0.05)
		var lift_b: Vector3 = ups[int(b["i"])] * (LIFT + 0.05)
		var ra2: Vector3 = a["r"] * (inner - 0.2)
		var rb2: Vector3 = b["r"] * (inner - 0.2)
		_shadow_quad(shade, a["c"] + lift_a - ra2, b["c"] + lift_b - rb2, b["c"] + lift_b + rb2, a["c"] + lift_a + ra2, fa, fb)
	# The cliff above the roof and the mountain behind (row space: only the mountain side).
	var xs: Array[float] = []
	var x := -MOUNTAIN_HALF
	while x <= -inner - 0.5 + 0.01:
		xs.append(x)
		x += MOUNTAIN_CELL
	if xs[xs.size() - 1] < -inner - 0.51:
		xs.append(-inner - 0.5)
	var grid := []
	for k in tunnel_length + 1:
		var line: Array[Vector3] = []
		for xv in xs:
			line.append(_mountain_point(rows[k], xv, inner))
		grid.append(line)
	for k in tunnel_length:
		for j in xs.size() - 1:
			var tone := 0.86 + _relief.get_noise_2d(k * 9.0, j * 9.0) * 0.18
			var col := (rock_tint * tone).lerp(turf, clampf(0.55 + _relief.get_noise_2d(k * 5.0 + 90.0, j * 11.0) * 0.9, 0.0, 0.9))
			_lit_quad(outside, grid[k][j], grid[k + 1][j], grid[k + 1][j + 1], grid[k][j + 1], col, Vector3.UP)
		var last := xs.size() - 1
		var ra := _bore(rows[k], Vector2(-inner - 0.5, top + 2.3))
		var rb := _bore(rows[k + 1], Vector2(-inner - 0.5, top + 2.3))
		_lit_quad(outside, ra, rb, grid[k + 1][last], grid[k][last], rock_tint * 0.9, rows[k]["r"])
	# Portal faces at both ends: concrete frame around the opening and rock up to the cliff line.
	for end in [0, tunnel_length]:
		var row: Dictionary = rows[end]
		var out_dir: Vector3 = -tangents[int(row["i"])] if end == 0 else tangents[int(row["i"])]
		_lit_quad(concrete_out, _bore(row, Vector2(-inner - 0.5, h)), _bore(row, Vector2(outer_x, h)), _bore(row, Vector2(outer_x, top)), _bore(row, Vector2(-inner - 0.5, top)), concrete.darkened(0.05), out_dir)
		var prev := Vector3.INF
		var prev_low := Vector3.INF
		for xv in xs:
			var hi := _mountain_point(row, xv, inner)
			var low: Vector3 = row["c"] + row["r"] * xv
			low.y = minf(low.y - 3.0, hi.y)
			if xv >= -inner - 0.51:
				low = _bore(row, Vector2(-inner - 0.5, top))
			if prev != Vector3.INF:
				_lit_quad(outside, prev_low, low, hi, prev, rock_tint.darkened(0.06), out_dir)
			prev = hi
			prev_low = low
	var holder := Node3D.new()
	holder.name = "Tunnel"
	add_child(holder)
	var inside_mat := _strip_material("res://assets/env/concrete.png", false)
	inside_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inside_mat.vertex_color_is_srgb = true
	inside_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var inside_mi := MeshInstance3D.new()
	inside_mi.name = "Inside"
	inside_mi.mesh = inside.commit()
	inside_mi.material_override = inside_mat
	inside_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(inside_mi)
	var conc := MeshInstance3D.new()
	conc.name = "GalleryConcrete"
	conc.mesh = concrete_out.commit()
	conc.material_override = surface_material(_rock_texture(), 6.0, true)
	conc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(conc)
	var outside_mi := MeshInstance3D.new()
	outside_mi.name = "Mountain"
	outside_mi.mesh = outside.commit()
	outside_mi.material_override = surface_material(_rock_texture(), 14.0, true)
	outside_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(outside_mi)
	var shade_mat := StandardMaterial3D.new()
	shade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade_mat.vertex_color_use_as_albedo = true
	shade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shade_mi := MeshInstance3D.new()
	shade_mi.name = "RoadShade"
	shade_mi.mesh = shade.commit()
	shade_mi.material_override = shade_mat
	shade_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(shade_mi)


func _gallery_alpha(k: int) -> float:
	var fade := clampf(minf(k, tunnel_length - k) / 3.0, 0.0, 1.0)
	return fade * (0.5 if _gallery_pillar(k) else 0.12)


# --- Old town: houses, bell towers, a castle on the hill, cypresses ---------------------------------

const TOWN_TINTS := [Color(0.97, 0.8, 0.52), Color(0.93, 0.64, 0.44), Color(0.99, 0.93, 0.8), Color(0.95, 0.74, 0.68),
	Color(0.97, 0.87, 0.58), Color(0.86, 0.84, 0.78), Color(0.9, 0.7, 0.5)]
const TOWN_STONE := Color(0.84, 0.78, 0.66)
## Weathered stone and old lime-wash for the medieval quarter.
const OLD_TINTS := [Color(0.92, 0.86, 0.74), Color(0.84, 0.8, 0.72), Color(0.95, 0.83, 0.64), Color(0.78, 0.74, 0.68),
	Color(0.9, 0.77, 0.6), Color(0.86, 0.72, 0.6), Color(0.7, 0.68, 0.64)]
const OLD_ROOF := Color(0.72, 0.6, 0.52)
const OLD_BEAM := Color(0.3, 0.2, 0.13)


## Old town: two rows of stucco houses with tiled gable roofs along both sides of the street,
## a few bell towers, a castle beside the highest point of the circuit, cypress and olive trees
## between the houses and on the hills beyond.
func _build_town() -> void:
	var outer := half_width_total() + (WALL_THICKNESS if definition.walls else 0.0)
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var placed: Array[Vector4] = []
	var no_houses: Array[Vector4] = []
	var n := samples.size()
	for side in [-1.0, 1.0]:
		for row in 2:
			var i := _rng.randi_range(0, 4)
			while i < n:
				var half := Vector3(_rng.randf_range(4.0, 7.0), 0.0, _rng.randf_range(4.5, 7.0))
				var floors := _rng.randi_range(2, 4) + row
				half.y = floors * 1.7
				var set_back := outer + 2.2 + half.z + row * _rng.randf_range(15.0, 19.0)
				var clear := outer + 0.8
				if definition.town_edge:
					# Street walls: tall houses shoulder to shoulder, fronts flush with the barrier.
					half.y = (floors + 1) * 1.7
					set_back = outer * _wscale[i] + half.z + row * (half.z * 2.0 + _rng.randf_range(1.0, 4.0))
					clear = outer - 0.4 + row * 6.0
				var c := samples[i] + _flat_out(i, side) * set_back
				var basis := Basis.looking_at(-_flat_out(i, side), Vector3.UP)
				var free := _house_free(c, half, basis, clear, no_houses if definition.town_edge and row == 0 else placed)
				if not in_tunnel(i, 6) and not _in_stand(i, side) and free:
					c.y = ground_height(c.x, c.z) - 0.6
					var tints: Array = OLD_TINTS if definition.medieval else TOWN_TINTS
					var tint: Color = tints[_rng.randi() % tints.size()] * _rng.randf_range(0.9, 1.04)
					tint.a = 1.0
					if definition.medieval and row == 0 and _rng.randf() < 0.12:
						_tower_house(walls, roofs, c, Vector3(minf(half.x, 4.0), _rng.randf_range(12.0, 17.0), minf(half.z, 4.0)), basis, tint)
					elif definition.medieval:
						_old_house(walls, roofs, c, half, basis, tint, row == 0 and floors >= 3)
					else:
						_house(walls, roofs, c, half, basis, tint, _rng.randf() < 0.8)
					placed.append(Vector4(c.x, c.z, maxf(half.x, half.z), 0))
				i += int(half.x * 2.0 / SPACING) + (0 if definition.town_edge and row == 0 else 1)
	# Bell towers among the second row.
	var towers := 0
	var tries := 0
	while towers < 3 and tries < 200:
		tries += 1
		var i := _rng.randi() % n
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var c := samples[i] + _flat_out(i, side) * (outer + 30.0 + _rng.randf_range(0.0, 15.0))
		var half := Vector3(2.4, 13.0, 2.4)
		if _house_free(c, half, Basis(), outer + 6.0, placed):
			c.y = ground_height(c.x, c.z) - 0.6
			_bell_tower(walls, roofs, c, half)
			placed.append(Vector4(c.x, c.z, 4.0, 0))
			towers += 1
	_build_castle(walls, roofs, outer, placed)
	# Cypresses and olive trees between and beyond the houses.
	var pines: Array[Transform3D] = []
	var broads: Array[Transform3D] = []
	var pt := PackedColorArray()
	var bt := PackedColorArray()
	var b := _bounds(260.0)
	var made := 0
	tries = 0
	while made < 520 and tries < 9000:
		tries += 1
		var p := Vector3(_rng.randf_range(b.position.x, b.end.x), 0.0, _rng.randf_range(b.position.y, b.end.y))
		if _too_close(p, outer + 12.0):
			continue
		var crowded := false
		for q in placed:
			if Vector2(p.x - q.x, p.z - q.y).length() < q.z * 1.5 + 2.0:
				crowded = true
				break
		if crowded:
			continue
		p.y = ground_height(p.x, p.z) - 0.2
		var shade := _rng.randf_range(0.5, 0.8)
		if _rng.randf() < 0.55:
			var h := _rng.randf_range(10.0, 17.0)
			pines.append(Transform3D(Basis.from_scale(Vector3(h * 0.17, h * 0.5, 1.0)), p))
			pt.append(Color(shade * 0.7, shade * 0.85, shade * 0.7))
		else:
			var h := _rng.randf_range(5.0, 8.0)
			broads.append(Transform3D(Basis.from_scale(Vector3(h * 0.6, h * 0.5, 1.0)), p))
			bt.append(Color(shade * 0.9, shade * 0.95, shade * 0.8))
		made += 1
	_sprites("Cypresses", "res://assets/env/tree_pine.png", Vector2(1.0, 2.0), pines, pt)
	_sprites("Olives", "res://assets/env/tree_broad.png", Vector2(1.0, 2.0), broads, bt)
	if definition.medieval:
		_street_arches(walls, roofs, outer)
	var wm := MeshInstance3D.new()
	wm.name = "Town"
	wm.mesh = walls.commit()
	wm.material_override = surface_material("res://assets/env/old_facade.png" if definition.medieval else "res://assets/env/town_facade.png", 3.4, true)
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wm)
	var rm := MeshInstance3D.new()
	rm.name = "Roofs"
	rm.mesh = roofs.commit()
	rm.material_override = surface_material("res://assets/env/roof_tiles.png", 2.0, true)
	rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rm)


## True when a building footprint keeps `clear` metres from every part of the track (checked at
## its corners and centre) and does not overlap buildings already placed.
func _house_free(c: Vector3, half: Vector3, basis: Basis, clear: float, placed: Array[Vector4]) -> bool:
	for k in 5:
		var off := Vector3.ZERO
		if k < 4:
			off = basis.x * half.x * (1.0 if k % 2 == 0 else -1.0) + basis.z * half.z * (1.0 if k < 2 else -1.0)
		if _too_close(c + off, clear):
			return false
	var r := maxf(half.x, half.z)
	for q in placed:
		if Vector2(c.x - q.x, c.z - q.y).length() < (r + q.z) * 0.92:
			return false
	return true


## A house: stucco walls (3 m below ground for slopes) and a tiled gable roof along the street, or
## a flat roof with a low parapet.
func _house(walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, tint: Color, gable: bool, roof_col := Color(1, 1, 1)) -> void:
	var h := half.y * 2.0
	_box_st(walls, c + Vector3.UP * (h * 0.5 - 1.5), Vector3(half.x, h * 0.5 + 1.5, half.z), basis, tint, not gable)
	var top := c + Vector3.UP * h
	if not gable:
		_box_st(walls, top + Vector3.UP * 0.4, Vector3(half.x, 0.4, half.z), basis, tint.darkened(0.05))
		return
	var ox := basis.x * (half.x + 0.35)
	var oz := basis.z * (half.z + 0.45)
	var ridge := Vector3.UP * minf(half.z * 0.55, 3.2)
	var white := roof_col
	_lit_quad(roofs, top - ox - oz, top + ox - oz, top + ox + ridge, top - ox + ridge, white, -basis.z + Vector3.UP)
	_lit_quad(roofs, top + ox + oz, top - ox + oz, top - ox + ridge, top + ox + ridge, white, basis.z + Vector3.UP)
	var gx := basis.x * half.x
	var gz := basis.z * half.z
	_tri_st(walls, top - gx - gz, top - gx + gz, top - gx + ridge, tint, -basis.x)
	_tri_st(walls, top + gx + gz, top + gx - gz, top + gx + ridge, tint, basis.x)


## Medieval house: stone walls and a weathered tiled roof; facing the street, the upper floors can
## jut out over the lane on a dark timber beam.
func _old_house(walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, tint: Color, jetty: bool) -> void:
	var roof := OLD_ROOF * _rng.randf_range(0.85, 1.05)
	roof.a = 1.0
	_house(walls, roofs, c, half, basis, tint, true, roof)
	if jetty:
		var front := -basis.z
		var low := 4.6
		var h := half.y * 2.0
		var jc := c + front * (half.z + 0.35) + Vector3.UP * ((low + h) * 0.5)
		_box_st(walls, jc, Vector3(half.x, (h - low) * 0.5, 0.45), basis, tint.darkened(0.04))
		_box_st(walls, c + front * (half.z + 0.45) + Vector3.UP * (low - 0.12), Vector3(half.x + 0.1, 0.16, 0.6), basis, OLD_BEAM)
		for k in int(half.x / 1.6):
			var x := -half.x + 0.8 + k * 1.6
			_box_st(walls, c + basis.x * x + front * (half.z + 0.5) + Vector3.UP * (low - 0.45), Vector3(0.09, 0.3, 0.5), basis, OLD_BEAM)


## A tall, narrow medieval tower house with slit windows and battlements.
func _tower_house(walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3, basis: Basis, tint: Color) -> void:
	var h := half.y * 2.0
	var stone := tint.darkened(0.08)
	_box_st(walls, c + Vector3.UP * (h * 0.5 - 1.5), Vector3(half.x, h * 0.5 + 1.5, half.z), basis, stone, true)
	var front := -basis.z
	for k in int((h - 6.0) / 4.0):
		_box_st(walls, c + front * (half.z + 0.02) + Vector3.UP * (6.0 + k * 4.0), Vector3(0.25, 0.9, 0.04), basis, Color(0.08, 0.07, 0.07))
	var top := c + Vector3.UP * h
	for sx in 3:
		for sz in [-1.0, 1.0]:
			var x := -half.x + 0.6 + sx * (half.x - 0.6)
			_box_st(walls, top + basis.x * x + basis.z * (sz * (half.z - 0.3)) + Vector3.UP * 0.6, Vector3(0.45, 0.6, 0.3), basis, stone)
			_box_st(walls, top + basis.z * x + basis.x * (sz * (half.x - 0.3)) + Vector3.UP * 0.6, Vector3(0.3, 0.6, 0.45), basis, stone)


## Two-tier stone aqueducts that cross the street and run on over the rooftops: tall arches below
## (none standing on the road; spans widen to clear it), small arches above and a water channel.
func _street_arches(_walls: SurfaceTool, _roofs: SurfaceTool, outer: float) -> void:
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := samples.size()
	var count := 0
	var i := int(n * 0.15)
	while i < int(n * 0.9) and count < 2:
		if curvature[i] > 0.02 or curvature[(i + 4) % n] > 0.02 or curvature[(i - 4 + n) % n] > 0.02:
			i += 3
			continue
		arch_samples.append(i)
		_aqueduct(walls, i, outer)
		count += 1
		i += int(n * 0.4)
	if count > 0:
		var mi := MeshInstance3D.new()
		mi.name = "Aqueducts"
		mi.mesh = walls.commit()
		mi.material_override = surface_material("res://assets/env/stone_paving.png", 7.0, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _aqueduct(walls: SurfaceTool, i: int, outer: float) -> void:
	var stone := Color(0.78, 0.74, 0.66)
	var across := _flat_out(i, 1.0)
	var along := Vector3(-across.z, 0.0, across.x)
	var basis := Basis(across, Vector3.UP, along)
	var base := samples[i]
	var reach := 85.0
	var lower_w := 2.4
	# Lower-tier piers every 11 m, except where they would stand on (or next to) the road.
	var piers: Array[float] = []
	var t := -reach
	while t <= reach + 0.01:
		var p := base + across * t
		if not _too_close(p, outer * 1.4 + 2.0):
			piers.append(t)
		t += 11.0
	if piers.size() < 2:
		return
	var widest := 0.0
	for k in piers.size() - 1:
		widest = maxf(widest, piers[k + 1] - piers[k])
	var deck1 := base.y + maxf(15.0, minf(widest * 0.5, 22.0) + 7.0)
	var deck2 := deck1 + 7.0
	for k in piers.size():
		var pc := base + across * piers[k]
		var g := ground_height(pc.x, pc.z) - 0.8
		_box_st(walls, Vector3(pc.x, (g + deck1) * 0.5, pc.z), Vector3(lower_w * 0.5, (deck1 - g) * 0.5, 1.4), basis, stone.darkened(0.04 * (k % 2)))
		if k < piers.size() - 1:
			_arch_span(walls, base, across, basis, piers[k] + lower_w * 0.5, piers[k + 1] - lower_w * 0.5, deck1, base.y + 6.0, 1.4, stone)
	# Cornice, upper tier of small arches, the channel and its parapets.
	var t0 := piers[0] - 1.2
	var t1 := piers[piers.size() - 1] + 1.2
	var mid := base + across * ((t0 + t1) * 0.5)
	_box_st(walls, Vector3(mid.x, deck1 + 0.25, mid.z), Vector3((t1 - t0) * 0.5, 0.25, 1.6), basis, stone.lightened(0.08))
	var up := t0
	while up < t1 - 1.0:
		var e := minf(up + 5.5, t1)
		var pc := base + across * (up + 0.6)
		_box_st(walls, Vector3(pc.x, (deck1 + deck2) * 0.5, pc.z), Vector3(0.6, 3.5, 1.15), basis, stone)
		if e - up > 2.5:
			_arch_span(walls, base, across, basis, up + 1.2, e, deck2 - 0.6, deck1 + 0.5, 1.15, stone)
		up = e
	var endc := base + across * t1
	_box_st(walls, Vector3(endc.x, (deck1 + deck2) * 0.5, endc.z), Vector3(0.6, 3.5, 1.15), basis, stone)
	_box_st(walls, Vector3(mid.x, deck2 - 0.3, mid.z), Vector3((t1 - t0) * 0.5, 0.3, 1.25), basis, stone.lightened(0.05))
	for side in [-1.0, 1.0]:
		var pw: Vector3 = mid + along * (side * 1.0)
		_box_st(walls, Vector3(pw.x, deck2 + 0.45, pw.z), Vector3((t1 - t0) * 0.5, 0.45, 0.25), basis, stone.darkened(0.06))


## One arch between x0 and x1 (along `across` from base): a round arch (elliptical if it would come
## lower than `lowest`) under a flat top at `top`, built from thin wedge boxes.
func _arch_span(walls: SurfaceTool, base: Vector3, across: Vector3, basis: Basis, x0: float, x1: float, top: float, lowest: float, half_depth: float, stone: Color) -> void:
	var half := (x1 - x0) * 0.5
	if half <= 0.2:
		return
	var crown := top - 1.0
	var rise := minf(half, crown - lowest)
	var spring := crown - rise
	var segs := clampi(int(half * 1.2), 4, 18)
	for k in segs:
		var a0 := x0 + (x1 - x0) * k / segs
		var a1 := x0 + (x1 - x0) * (k + 1) / segs
		var u := ((a0 + a1) * 0.5 - x0) / half - 1.0
		var y := spring + rise * sqrt(maxf(1.0 - u * u, 0.0))
		var c := base + across * ((a0 + a1) * 0.5)
		_box_st(walls, Vector3(c.x, (y + top) * 0.5, c.z), Vector3((a1 - a0) * 0.5 + 0.03, (top - y) * 0.5, half_depth), basis, stone)
	for s in [x0, x1]:
		var c: Vector3 = base + across * s
		var g := ground_height(c.x, c.z) - 0.8
		if spring > g:
			_box_st(walls, Vector3(c.x, (g + spring) * 0.5, c.z), Vector3(0.05, (spring - g) * 0.5, half_depth), basis, stone)


func _tri_st(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, hint: Vector3) -> void:
	var nrm := (b - a).cross(c - a).normalized()
	if nrm.dot(hint) < 0.0:
		nrm = -nrm
	for v in [a, b, c]:
		st.set_normal(nrm)
		st.set_color(color)
		st.set_uv(Vector2.ZERO)
		st.add_vertex(v)


## A square stone bell tower with dark belfry openings and a tiled pyramid roof.
func _bell_tower(walls: SurfaceTool, roofs: SurfaceTool, c: Vector3, half: Vector3) -> void:
	var h := half.y * 2.0
	_box_st(walls, c + Vector3.UP * (h * 0.5 - 1.5), Vector3(half.x, h * 0.5 + 1.5, half.z), Basis(), TOWN_STONE, false)
	for face in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var side := Vector3(face.z, 0, face.x).abs()
		_box_st(walls, c + Vector3.UP * (h - 2.6) + face * (half.x + 0.02), side * 0.7 + Vector3.UP * 1.4 + face.abs() * 0.05, Basis(), Color(0.08, 0.07, 0.07))
	var top := c + Vector3.UP * h
	var apex := top + Vector3.UP * 5.0
	var corners := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
	for k in 4:
		var a: Vector3 = top + corners[k] * (half.x + 0.3)
		var b: Vector3 = top + corners[(k + 1) % 4] * (half.x + 0.3)
		_tri_st(roofs, a, b, apex, Color(1, 1, 1), (a + b) * 0.5 - c + Vector3.UP)


## A castle beside the highest point of the circuit: a keep and a square curtain wall with
## crenellations and corner towers.
func _build_castle(walls: SurfaceTool, roofs: SurfaceTool, outer: float, placed: Array[Vector4]) -> void:
	var top_i := 0
	for i in samples.size():
		if samples[i].y > samples[top_i].y:
			top_i = i
	var centre := Vector3.INF
	for d in [45.0, 60.0, 80.0, 100.0]:
		for side in [1.0, -1.0]:
			var c: Vector3 = samples[top_i] + _flat_out(top_i, side) * d
			if centre == Vector3.INF and not _too_close(c, outer + 26.0):
				centre = c
	if centre == Vector3.INF:
		return
	centre.y = ground_height(centre.x, centre.z) - 0.5
	var r := 18.0
	var wall_h := 9.0
	for k in 4:
		var dir := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD][k] as Vector3
		var along := Vector3(dir.z, 0, -dir.x)
		_box_st(walls, centre + dir * r + Vector3.UP * (wall_h * 0.5 - 1.0), (along.abs() * r + dir.abs() * 0.9) + Vector3.UP * (wall_h * 0.5 + 1.0), Basis(), TOWN_STONE)
		for m in range(-8, 9, 2):
			_box_st(walls, centre + dir * r + along * m * 2.0 + Vector3.UP * (wall_h + 0.6), along.abs() * 1.0 + dir.abs() * 0.9 + Vector3.UP * 0.6, Basis(), TOWN_STONE)
		var corner := centre + (dir + along) * r
		_box_st(walls, corner + Vector3.UP * (wall_h * 0.75), Vector3(3.2, wall_h * 0.75 + 1.0, 3.2), Basis(), TOWN_STONE.darkened(0.06))
		var t0 := corner + Vector3.UP * (wall_h * 1.5 + 1.0)
		var cs := [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]
		for q in 4:
			_tri_st(roofs, t0 + cs[q] * 3.5, t0 + cs[(q + 1) % 4] * 3.5, t0 + Vector3.UP * 5.0, Color(1, 1, 1), cs[q] + cs[(q + 1) % 4] + Vector3.UP)
	_box_st(walls, centre + Vector3.UP * 11.0, Vector3(6.0, 12.0, 6.0), Basis(), TOWN_STONE.darkened(0.03))
	for m in range(-2, 3, 2):
		for dir in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
			var along := Vector3(dir.z, 0, -dir.x)
			_box_st(walls, centre + dir * 6.0 + along * m * 2.0 + Vector3.UP * 23.6, Vector3(0.9, 0.6, 0.9), Basis(), TOWN_STONE)
	placed.append(Vector4(centre.x, centre.z, r + 4.0, 0))
