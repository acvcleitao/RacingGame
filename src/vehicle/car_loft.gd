class_name CarLoft
extends Resource
## A car body lofted through cross-sections (M16 car pass), the way late-90s console racing cars
## were modelled: a modest number of polygons spent on the silhouette, tumblehome, fender bulges,
## crowned bonnet and roof and proper wheel arches, with lights, grilles, glass and panel lines
## painted into the texture (tools/generate_car_texture.gd paints the loft layout).
##
## The shape is described by curves along the car (z, car faces -Z), each a list of (z, value)
## points, linearly interpolated:
##   top        centreline height: bumper top, bonnet, windscreen, roof, rear screen, boot, tail
##   bottom     underside height
##   belt       top of the body side (fender tops, waistline under the side glass)
##   shoulder   height of the widest point of the side (character line)
##   half_width widest half-width of the body (bulges over the wheels)
##   top_half   half-width of the top surface edge (bonnet / roof / boot edge; roof narrower)
##   crown      how much the centre of bonnet / roof / boot rises above its edge
## Each station's half cross-section has 7 points from the bottom centre round to the top centre:
##   0 bottom centre · 1 sill underside · 2 rocker · 3 shoulder · 4 belt · 5 top edge · 6 top centre
## Faces are textured by projection (side, top, front or rear view, chosen by the face's facing),
## so the painted atlas is four drawings of the car plus the wheel and colour swatches.

@export var top: PackedVector2Array
@export var bottom: PackedVector2Array
@export var belt: PackedVector2Array
@export var shoulder: PackedVector2Array
@export var half_width: PackedVector2Array
@export var top_half: PackedVector2Array
@export var crown: PackedVector2Array
## Side glass from the windscreen base to the base of the rear screen (z range).
@export var glass_z: Vector2 = Vector2(-0.75, 1.45)
## Station positions along the car, front to back (include the part boundaries of BodyShape).
@export var stations: PackedFloat32Array
## Wheel arch centre height and radius (z comes from the wheelbase).
@export var arch_y: float = 0.15
@export var arch_radius: float = 0.4
## Wheel centres along the car (half the wheelbase).
@export var wheel_z: float = 1.33
## Rear edge of the doors (z); 0 places it 62% of the way along the glasshouse.
@export var door_z: float = 0.0
## Rounder body sides (0 = the usual slab sides): pulls the belt line in toward the top edge and
## tucks the sill under, for soft-bodied cars such as the small mid-engined roadster.
@export var round_side: float = 0.0
## Opt-in rounder cross-sections (0 = the usual flat facets): each of the section's six segments is
## split into smooth + 1 pieces along a curve through the 7 points. Only the mesh changes.
@export var smooth: int = 0
## Opt-in squared wheel arches: flat-topped openings instead of round ones.
@export var square_arches: bool = false

## Atlas layout for lofted cars (wheel and swatch rects are CarModel's).
const SIDE_RECT := Rect2(0, 0, 512, 160)
const TOP_RECT := Rect2(0, 160, 512, 160)
const FRONT_RECT := Rect2(256, 352, 256, 80)
const REAR_RECT := Rect2(256, 432, 256, 80)
## World ranges of the four views.
const VIEW_Z := Vector2(-2.2, 2.2)
const VIEW_Y := Vector2(1.12, -0.26)
const VIEW_X := Vector2(-0.95, 0.95)
const END_Y := Vector2(0.86, -0.1)

const N := 7


static func value(curve: PackedVector2Array, z: float) -> float:
	if curve.is_empty():
		return 0.0
	if z <= curve[0].x:
		return curve[0].y
	for k in range(1, curve.size()):
		if z <= curve[k].x:
			var a := curve[k - 1]
			var b := curve[k]
			return lerpf(a.y, b.y, (z - a.x) / maxf(b.x - a.x, 0.0001))
	return curve[curve.size() - 1].y


func in_glass(z: float) -> bool:
	return z > glass_z.x + 0.001 and z < glass_z.y - 0.001


## The 7-point half section (x >= 0) at z, with the wheel arches cut in.
func section(z: float, wheel_z: float) -> PackedVector2Array:
	var t := value(top, z)
	var b := value(bottom, z)
	var hw := value(half_width, z)
	var th := minf(value(top_half, z), hw - 0.02)
	var cr := value(crown, z)
	var be := minf(value(belt, z), t - cr - 0.015)
	var sh := minf(value(shoulder, z), be - 0.04)
	var edge_y := t - cr
	if in_glass(z):
		edge_y = maxf(edge_y, be + 0.02)
	var sill := b + 0.03
	var rocker := lerpf(b, sh, 0.3)
	for wz in [-wheel_z, wheel_z]:
		var dz := absf(z - wz)
		if dz < arch_radius:
			var ay := arch_y + (arch_radius if square_arches else sqrt(arch_radius * arch_radius - dz * dz))
			sill = maxf(sill, ay)
			rocker = maxf(rocker, ay + 0.02)
	sh = maxf(sh, rocker + 0.02)
	be = maxf(be, sh + 0.02)
	edge_y = maxf(edge_y, be - 0.06) if not in_glass(z) else maxf(edge_y, be + 0.02)
	var rs := round_side
	var belt_x := lerpf(hw, th, 0.2) if in_glass(z) else hw * 0.985 - (hw * 0.985 - th) * rs
	return PackedVector2Array([
		Vector2(0.0, b), Vector2(hw * (0.9 - 0.1 * rs), sill), Vector2(hw * (0.97 - 0.06 * rs), rocker), Vector2(hw, sh),
		Vector2(belt_x, be), Vector2(th, edge_y), Vector2(0.0, t)])


## Rear edge of the doors (the door panels end here; the painter draws the shut line on it).
func door_end(shape: BodyShape) -> float:
	if door_z != 0.0:
		return door_z
	return lerpf(shape.profile[4].x, shape.profile[7].x, 0.62)


# --- texture projections ----------------------------------------------------------------------------

static func _uv(r: Rect2, u: float, v: float) -> Vector2:
	return (r.position + Vector2(clampf(u, 0.0, 1.0), clampf(v, 0.0, 1.0)) * r.size) / CarModel.ATLAS_SIZE


static func side_uv(p: Vector3) -> Vector2:
	return _uv(SIDE_RECT, (p.z - VIEW_Z.x) / (VIEW_Z.y - VIEW_Z.x), (p.y - VIEW_Y.x) / (VIEW_Y.y - VIEW_Y.x))


static func top_uv(p: Vector3) -> Vector2:
	return _uv(TOP_RECT, (p.z - VIEW_Z.x) / (VIEW_Z.y - VIEW_Z.x), (p.x - VIEW_X.x) / (VIEW_X.y - VIEW_X.x))


static func front_uv(p: Vector3) -> Vector2:
	return _uv(FRONT_RECT, (p.x - VIEW_X.x) / (VIEW_X.y - VIEW_X.x), (p.y - END_Y.x) / (END_Y.y - END_Y.x))


static func rear_uv(p: Vector3) -> Vector2:
	# Seen from behind: the car's left is on the right of the drawing.
	return _uv(REAR_RECT, (VIEW_X.y - p.x) / (VIEW_X.y - VIEW_X.x), (p.y - END_Y.x) / (END_Y.y - END_Y.x))


## Picks the view a face is painted in from its facing.
static func project(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return top_uv(p) if n.y > 0.0 else CarModel.rect_center_uv(CarModel.UNDER_RECT)
	if a.z > a.x:
		return front_uv(p) if n.z < 0.0 else rear_uv(p)
	return side_uv(p)


# --- mesh ---------------------------------------------------------------------------------------------

## Builds the lofted body into `body_st`, sending bonnet, boot lid and doors to their part tools
## through `part_st` (a Callable taking a part name, as in CarModel.build_body).
func build(body_st: SurfaceTool, part_st: Callable, shape: BodyShape) -> void:
	var prof := shape.profile
	var hood := Vector2(prof[3].x, prof[4].x)
	var trunk := Vector2(prof[7].x, prof[8].x)
	var door := Vector2(prof[4].x + 0.04, door_end(shape))
	var secs: Array[PackedVector2Array] = []
	for z in stations:
		secs.append(section(z, wheel_z))
	var kmap := PackedInt32Array()
	for k in N - 1:
		for j in smooth + 1:
			kmap.append(k)
	if smooth > 0:
		for s in secs.size():
			secs[s] = _smooth_section(secs[s])
	# Smooth groups: 1 lower side, 2 side glass / fender top, 3 top surfaces, 4 underside.
	for s in stations.size() - 1:
		var z0: float = stations[s]
		var z1: float = stations[s + 1]
		var zm := (z0 + z1) * 0.5
		var a: PackedVector2Array = secs[s]
		var b: PackedVector2Array = secs[s + 1]
		for side in [-1.0, 1.0]:
			for kk in kmap.size():
				var k := kk
				var p00 := Vector3(side * a[k].x, a[k].y, z0)
				var p01 := Vector3(side * a[k + 1].x, a[k + 1].y, z0)
				var p10 := Vector3(side * b[k].x, b[k].y, z1)
				var p11 := Vector3(side * b[k + 1].x, b[k + 1].y, z1)
				var target := body_st
				var group := 1
				k = kmap[kk]
				if k == 0:
					group = 4
				elif k == 4:
					group = 2
				elif k == 5:
					group = 3
				var lid := ""
				if k == 5 and zm > hood.x and zm < hood.y:
					lid = "hood"
				elif k == 5 and zm > trunk.x and zm < trunk.y:
					lid = "trunk"
				elif k >= 2 and k <= 4 and zm > door.x and zm < door.y:
					lid = "door_l" if side < 0.0 else "door_r"
				if lid != "":
					target = part_st.call(lid)
				# Winding: outward-facing for each side.
				# The walls where a wheel arch opening meets the sill face forwards or backwards; projected
				# from the end views they picked up lamps and bumper paint, so they are the dark well.
				var well := k == 1 and _arch_wall(p00, p01, p10, p11)
				if side > 0.0:
					_quad(target, [p00, p10, p11, p01], group, well)
				else:
					_quad(target, [p01, p11, p10, p00], group, well)
				if target != body_st:
					_inner(target, [p00, p10, p11, p01], side, lid)
	# Front and rear faces: the first and last sections filled.
	for end in [0, stations.size() - 1]:
		var sec: PackedVector2Array = secs[end]
		var z: float = stations[end]
		var poly := PackedVector2Array()
		for k in sec.size():
			poly.append(Vector2(sec[k].x, sec[k].y))
		for k in range(sec.size() - 2, 0, -1):
			poly.append(Vector2(-sec[k].x, sec[k].y))
		var tris := Geometry2D.triangulate_polygon(poly)
		var nz := -1.0 if end == 0 else 1.0
		for t in range(0, tris.size(), 3):
			var v := [Vector3(poly[tris[t]].x, poly[tris[t]].y, z), Vector3(poly[tris[t + 1]].x, poly[tris[t + 1]].y, z), Vector3(poly[tris[t + 2]].x, poly[tris[t + 2]].y, z)]
			var fn: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
			if fn.z * nz > 0.0:
				v = [v[0], v[2], v[1]]
			body_st.set_smooth_group(5 + end)
			for q: Vector3 in v:
				body_st.set_uv(project(q, Vector3(0, 0, nz)))
				body_st.add_vertex(q)


## The section's polyline with smooth extra points per segment (Catmull-Rom through the 7 points,
## mirrored across the centreline at both ends).
func _smooth_section(sec: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := smooth + 1
	for k in N - 1:
		var p0: Vector2 = sec[k - 1] if k > 0 else Vector2(-sec[1].x, sec[1].y)
		var p3: Vector2 = sec[k + 2] if k + 2 < N else Vector2(-sec[N - 2].x, sec[N - 2].y)
		out.append(sec[k])
		for j in range(1, m):
			var q := sec[k].cubic_interpolate(sec[k + 1], p0, p3, float(j) / m)
			out.append(Vector2(maxf(q.x, 0.0), q.y))
	out.append(sec[N - 1])
	return out


static func _quad(st: SurfaceTool, v: Array, group: int, well: bool = false) -> void:
	# Clockwise from outside (Godot's front faces): the outward normal is minus the cross product.
	var n: Vector3 = (v[1] - v[0]).cross(v[2] - v[0])
	if n.length_squared() < 1e-10:
		n = (v[2] - v[0]).cross(v[3] - v[0])
	n = -n.normalized()
	st.set_smooth_group(group)
	var blk := CarModel.rect_center_uv(CarModel.BLACK_RECT)
	for idx in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = v[idx]
		st.set_uv(blk if well else project(p, n))
		st.add_vertex(p)


## True for a lower-side quad at a wheel arch that faces mostly along the car (an arch end wall).
func _arch_wall(p00: Vector3, p01: Vector3, p10: Vector3, p11: Vector3) -> bool:
	var zm := (p00.z + p10.z) * 0.5
	var near := false
	for wz in [-wheel_z, wheel_z]:
		if absf(zm - wz) < arch_radius + 0.06:
			near = true
	if not near:
		return false
	var n := (p10 - p00).cross(p11 - p00) + (p11 - p00).cross(p01 - p00)
	var a := n.abs()
	return a.z > a.x and a.z > a.y


## The dark inner face of a lid or door, seen when it opens.
static func _inner(st: SurfaceTool, v: Array, side: float, lid: String) -> void:
	var off := Vector3(0, -0.02, 0) if lid == "hood" or lid == "trunk" else Vector3(-side * 0.03, 0, 0)
	var blk := CarModel.rect_center_uv(CarModel.BLACK_RECT)
	st.set_smooth_group(9)
	for idx in [0, 2, 1, 0, 3, 2]:
		st.set_uv(blk)
		st.add_vertex((v[idx] as Vector3) + off)
