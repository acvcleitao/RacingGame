class_name CarDamage
extends Node
## Car damage (M11, D-044; reworked by D-046 and D-048). The car is made of components, each from 0
## (as new) to 1 (broken): engine, radiator, gearbox, the four wheels (with their suspension) and the
## four sides of the bodywork. Real impacts (light racing contacts stay below the threshold) damage
## the bodywork where the car was hit and the components close to the hit, more once the bodywork in
## front of them is already crushed. What each component does when damaged:
##   engine    less power, and much less near the top of the rev range (lower top speed)
##   radiator  the engine overheats under load and loses power; steam
##   gearbox   slower shifts, missed shifts, lost top gears
##   wheels    much less grip, drag, a strong pull to that side, shaking steering; a broken wheel
##             comes off and the car grinds along on the hub
##   bodywork  drag (lower top speed); bits fall off
## What it looks like: the body dents and bends where it was hit (CarDeform); the hood and trunk lid
## spring open and flap, then tear off in a big crash, showing the engine bay; mirrors dangle, then
## fall off; wing, scoop and bumpers hang off and fall away; windows crack and shatter and lamps smash
## (car_scrape.gdshader); any contact leaves scrape marks; the engine steams, smokes and burns.

signal damaged(part: int, amount: float)
signal condition_changed(part: int, level: int)
signal piece_lost(piece_name: String)
signal lamp_broken(index: int)
signal wheel_lost(index: int)

enum Part { ENGINE, RADIATOR, GEARBOX, WHEEL_FL, WHEEL_FR, WHEEL_RL, WHEEL_RR, BODY_FRONT, BODY_REAR, BODY_LEFT, BODY_RIGHT }
const PART_COUNT := 11
const PART_NAMES := ["Engine", "Radiator", "Gearbox", "Front-left wheel", "Front-right wheel",
	"Rear-left wheel", "Rear-right wheel", "Front bodywork", "Rear bodywork", "Left bodywork", "Right bodywork"]
## Share of each component in the car's overall health.
const WEIGHTS := [0.22, 0.08, 0.14, 0.06, 0.06, 0.06, 0.06, 0.08, 0.08, 0.08, 0.08]
## How easily each inner component is damaged by a hit close to it.
const FRAGILITY := [1.3, 2.2, 0.8, 1.3, 1.3, 1.3, 1.3]
const LEVEL_NAMES := ["OK", "Damaged", "Badly damaged", "Failing", "Broken"]
const GLASS_NAMES := ["windscreen", "rear window", "left windows", "right windows"]

## Speed change in one impact (m/s, horizontal, over ~1/30 s) below which nothing is damaged.
const THRESHOLD := 3.5
## Damage per m/s of speed change above the threshold.
const RATE := 0.034
## Reach of a hit into the car (m): inner components further away than this are untouched.
const REACH := 1.7
const PART_LAYER := 1 << 5
const PART_LIFETIME := 14.0
const MAX_SCRAPES := 24
const MAX_SCRAPE_LEN := 1.6
## Grip left at a corner whose wheel came off (the hub grinding on the road).
const HUB_GRIP := 0.2

static var enabled: bool = true

var comp := PackedFloat32Array()
## Engine heat from driving with a broken radiator (0..1).
var overheat := 0.0
var vehicle: Vehicle
var deform: CarDeform
## Wheels that came off (FL, FR, RL, RR).
var wheel_off: Array[bool] = [false, false, false, false]
## Crack level of each window (GLASS_NAMES order; 1 = shattered) and of each lamp (FL, FR, RL, RR).
var glass := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var lamps := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _body_mesh: MeshInstance3D
var _paint := Color.WHITE
var _pieces: Array = []
var _bays: Array[CarDeform] = []
var _positions: Array[Vector3] = []
var _levels := PackedInt32Array()
var _wheel_bend: Array[Vector2] = []
var _glass_info: Array = []
var _lamp_pos: Array[Vector3] = []
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _fire: CPUParticles3D
var _sparks: CPUParticles3D
var _hub_sparks: Array = [null, null, null, null]
var _spark_time := 0.0
var _overlay: ShaderMaterial
var _scrapes: Array = []
var _scrapes_dirty := false
var _glass_dirty := false
var _contact_point := Vector3.INF
var _contact_imp := 0.0
var _contact_age := 9.0
var _slip_timer := 5.0
var _time := 0.0
var _prev_vel := Vector3.ZERO
## Widest a loose door swings open (radians), and how hard it must slam to click shut again.
const DOOR_MAX := 1.3
const DOOR_LATCH_SPEED := 2.5
## A loose, bent door never quite closes.
const DOOR_AJAR := 0.06
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	comp.resize(PART_COUNT)
	comp.fill(0.0)
	_levels.resize(PART_COUNT)
	_levels.fill(0)
	for i in 4:
		_wheel_bend.append(Vector2.ZERO)


func setup(v: Vehicle, body_mesh: MeshInstance3D, paint_color: Color) -> void:
	vehicle = v
	_body_mesh = body_mesh
	_paint = paint_color
	_rng.seed = hash(v.name) ^ int(Time.get_ticks_usec())
	deform = CarDeform.new()
	deform.setup(body_mesh)
	_overlay = ShaderMaterial.new()
	_overlay.shader = load("res://src/vehicle/car_scrape.gdshader")
	var base := body_mesh.material_override as ShaderMaterial
	if base:
		_overlay.set_shader_parameter("atlas", base.get_shader_parameter("atlas"))
	body_mesh.material_overlay = _overlay
	_place_components()
	_build_pieces()
	_build_bays()
	_build_glass()
	_build_fx()


# --- Condition ------------------------------------------------------------------------------------

## 0..100: what is left of the car overall.
func health() -> float:
	var s := 0.0
	for i in PART_COUNT:
		s += comp[i] * WEIGHTS[i]
	return 100.0 * (1.0 - clampf(s / 0.7, 0.0, 1.0))


static func level_of(v: float) -> int:
	if v < 0.2:
		return 0
	if v < 0.45:
		return 1
	if v < 0.7:
		return 2
	if v < 0.95:
		return 3
	return 4


## The worst-off component right now (for the HUD), or -1 when everything is fine.
func worst_part() -> int:
	var best := -1
	for i in PART_COUNT:
		if comp[i] >= 0.2 and (best < 0 or comp[i] > comp[best]):
			best = i
	return best


## Engine output left at this point of the rev range (0..1 of the redline).
func power_factor(rev_frac: float = 0.5) -> float:
	if not enabled:
		return 1.0
	var e := comp[Part.ENGINE]
	var f := (1.0 - 0.45 * e) * (1.0 - 0.5 * e * rev_frac * rev_frac) * (1.0 - 0.35 * overheat)
	return clampf(f, 0.25, 1.0)


## Tyre grip left at one wheel (wheels in Vehicle order: FL, FR, RL, RR).
func wheel_grip(i: int) -> float:
	if not enabled:
		return 1.0
	if wheel_off[i]:
		return HUB_GRIP
	return 1.0 - 0.55 * pow(comp[Part.WHEEL_FL + i], 1.1)


## Extra rolling drag at one wheel (share of its load): a bent wheel scrubs, a lost one grinds.
func wheel_drag(i: int) -> float:
	if not enabled:
		return 0.0
	if wheel_off[i]:
		return 0.45
	return 0.12 * pow(comp[Part.WHEEL_FL + i], 1.5)


## Average grip left over the four wheels.
func grip_factor() -> float:
	var s := 0.0
	for i in 4:
		s += wheel_grip(i)
	return s * 0.25


func drag_mult() -> float:
	if not enabled:
		return 1.0
	var body := (comp[Part.BODY_FRONT] + comp[Part.BODY_REAR] + comp[Part.BODY_LEFT] + comp[Part.BODY_RIGHT]) * 0.25
	var lids := 0.0
	for piece: Dictionary in _pieces:
		if piece["kind"] == "hood" or piece["kind"] == "trunk" or piece["kind"] == "door":
			lids += float(piece.get("k", 0.0)) * (0.12 if piece["kind"] == "door" else 0.08)
	return 1.0 + 0.35 * body + lids


func shift_mult() -> float:
	return 1.0 + 2.5 * comp[Part.GEARBOX] if enabled else 1.0


## Highest gear the gearbox still finds.
func max_gear(n: int) -> int:
	var g := comp[Part.GEARBOX]
	if not enabled or g < 0.6:
		return n
	return maxi(n - (2 if g >= 0.9 else 1), 2)


## Steering offset in radians: bent wheels pull the car hard towards their side, a bent front wheel
## shakes the steering at speed.
func steer_pull(speed: float = 30.0) -> float:
	if not enabled:
		return 0.0
	var w := PackedFloat32Array()
	for i in 4:
		w.append(1.0 if wheel_off[i] else comp[Part.WHEEL_FL + i])
	var pull := (w[0] - w[1]) * 0.13 + (w[2] - w[3]) * 0.065
	var front := maxf(w[0], w[1])
	var wobble := front * front * 0.07 * sin(_time * 11.0) * clampf(speed / 30.0, 0.0, 1.0)
	return pull + wobble


## Visual toe (y) and camber (z) of a bent wheel, in radians.
func wheel_tilt(i: int) -> Vector2:
	var d := comp[Part.WHEEL_FL + i]
	return _wheel_bend[i] * pow(d, 1.1) * 1.4


# --- Impacts --------------------------------------------------------------------------------------

## Called by the vehicle with the horizontal speed change of a hit, in the car's own frame.
func impact(dv_local: Vector3) -> void:
	if not enabled:
		return
	var flat := Vector2(dv_local.x, dv_local.z)
	var excess := flat.length() - THRESHOLD
	if excess <= 0.0:
		return
	var amount := excess * RATE
	# the hit came from the side opposite to the speed change
	var from := -flat.normalized()
	var point := _contact_point if _contact_age < 0.25 and _contact_point != Vector3.INF else _edge_point(from)
	var weights := [maxf(-from.y, 0.0), maxf(from.y, 0.0), maxf(-from.x, 0.0), maxf(from.x, 0.0)]
	var armour := 0.0
	var wsum := 0.0
	for z in 4:
		armour += comp[Part.BODY_FRONT + z] * weights[z]
		wsum += weights[z]
	armour = 0.6 + 0.4 * armour / maxf(wsum, 0.001)
	var before := comp.duplicate()
	for z in 4:
		_add(Part.BODY_FRONT + z, amount * weights[z])
	for i in 7:
		var f := clampf(1.0 - point.distance_to(_positions[i]) / REACH, 0.0, 1.0)
		_add(i, amount * FRAGILITY[i] * f * f * armour)
	for i in 4:
		if comp[Part.WHEEL_FL + i] > before[Part.WHEEL_FL + i] and _wheel_bend[i] == Vector2.ZERO:
			_wheel_bend[i] = Vector2(_rng.randf_range(-0.09, 0.09), _rng.randf_range(0.08, 0.16) * (-1.0 if i % 2 == 0 else 1.0))
	var best := 0
	for i in PART_COUNT:
		if comp[i] - before[i] > comp[best] - before[best]:
			best = i
	var dir := Vector3(dv_local.x, 0.0, dv_local.z).normalized()
	_dent_all(point, dir, clampf(amount * 0.35, 0.03, 0.28), clampf(0.35 + amount * 0.5, 0.35, 0.8))
	_contact_age = 9.0
	_hit_glass(point, amount, -dir, weights)
	damaged.emit(best, amount)
	_check_levels()
	_check_pieces(amount, weights)
	_check_wheels()
	_place_pieces()
	_set_wear()
	if vehicle.is_inside_tree():
		CarDamageFx.debris_burst(vehicle.get_parent(), vehicle.to_global(point), vehicle.global_basis * Vector3(-dv_local.x, 0.0, -dv_local.z), _paint, amount)


func _add(part: int, amount: float) -> void:
	comp[part] = minf(comp[part] + amount, 1.0)


## A dent in the body and in everything bolted to it (lids, engine bay).
func _dent_all(point: Vector3, dir: Vector3, depth: float, radius: float) -> void:
	deform.dent(point, dir, depth, radius)
	for piece: Dictionary in _pieces:
		if piece["deform"] != null:
			(piece["deform"] as CarDeform).dent(point, dir, depth, radius)
	for b in _bays:
		b.dent(point, dir, depth * 0.8, radius)


func _check_levels() -> void:
	for i in PART_COUNT:
		var lv := level_of(comp[i])
		if lv != _levels[i]:
			_levels[i] = lv
			condition_changed.emit(i, lv)


## A point on the outline of the body in the direction `from` (x, z), when no contact is known.
func _edge_point(from: Vector2) -> Vector3:
	var shape := vehicle.spec.shape()
	var hw := shape.half_width
	var hl := absf(shape.front_z() if from.y < 0.0 else shape.rear_z())
	var t := 1.0 / maxf(absf(from.x) / hw, absf(from.y) / hl)
	return Vector3(from.x * t, 0.45, from.y * t)


## Where each inner component sits in the car (car-local).
func _place_components() -> void:
	var spec := vehicle.spec
	var shape := spec.shape()
	var hx := spec.track_width * 0.5
	var hz := spec.wheelbase * 0.5
	var nose := shape.front_z()
	var engine := Vector3(0.0, 0.45, -hz + 0.15)
	var gearbox := Vector3(0.0, 0.3, 0.2)
	if spec.drivetrain == CarSpec.Drivetrain.MR:
		engine = Vector3(0.0, 0.45, hz - 0.55)
		gearbox = Vector3(0.0, 0.35, hz)
	elif spec.drivetrain == CarSpec.Drivetrain.FF:
		gearbox = Vector3(0.0, 0.35, -hz + 0.2)
	_positions = [engine, Vector3(0.0, 0.35, nose + 0.25), gearbox,
		Vector3(-hx, 0.3, -hz), Vector3(hx, 0.3, -hz), Vector3(-hx, 0.3, hz), Vector3(hx, 0.3, hz)]


func repair() -> void:
	comp.fill(0.0)
	overheat = 0.0
	for i in 4:
		_wheel_bend[i] = Vector2.ZERO
	deform.reset()
	for piece: Dictionary in _pieces:
		if piece["deform"] != null:
			(piece["deform"] as CarDeform).reset()
	for b in _bays:
		b.reset()
	glass.fill(0.0)
	lamps.fill(0.0)
	_glass_dirty = true
	_scrapes.clear()
	_scrapes_dirty = true
	_check_levels()
	_place_pieces()
	_set_wear()


func _set_wear() -> void:
	var w := 1.0 - health() / 100.0
	_body_mesh.set_instance_shader_parameter("wear", w)
	for m in piece_meshes():
		m.set_instance_shader_parameter("wear", w)


# --- Loose pieces ---------------------------------------------------------------------------------

## Body pieces that can open, hang and come off. Each hangs from a pivot at its hinge:
##   hood, trunk lid  spring open and flap from their hinge, torn off by a big crash (dent with the body)
##   doors            swing open from the front hinge and flap, then come off (with their mirror)
##   mirrors          dangle down the door, then fall off
##   rear wing        rides on the trunk lid; falls off when the rear is crushed
##   bumpers          sag and swing down from one end, then drop off
func _build_pieces() -> void:
	var shape := vehicle.spec.shape()
	var p := shape.profile
	var hw := shape.half_width
	var body: Node3D = _body_mesh.get_parent()
	var made: Dictionary = _body_mesh.get_meta("parts", {})
	var trunk_mesh: MeshInstance3D = null
	if made.has("hood"):
		_add_piece(made["hood"], body, Vector3(0.0, p[4].y, p[4].x), {"name": "hood", "kind": "hood",
			"part": Part.BODY_FRONT, "open": 0.28, "at": 0.62, "big": 0.55}, true)
	if made.has("trunk"):
		trunk_mesh = made["trunk"]
		_add_piece(trunk_mesh, body, Vector3(0.0, p[7].y, p[7].x), {"name": "trunk lid", "kind": "trunk",
			"part": Part.BODY_REAR, "open": 0.32, "at": 0.68, "big": 0.5}, true)
	var doors := {}
	for key: String in ["door_l", "door_r"]:
		if not made.has(key):
			continue
		var side := -1.0 if key == "door_l" else 1.0
		var dm: MeshInstance3D = made[key]
		var box := dm.mesh.get_aabb()
		var hinge := Vector3(box.end.x if side > 0.0 else box.position.x, box.get_center().y, box.position.z)
		_add_piece(dm, body, hinge, {"name": "left door" if side < 0.0 else "right door", "kind": "door", "side": side,
			"part": Part.BODY_LEFT if side < 0.0 else Part.BODY_RIGHT, "open": 0.3, "at": 0.64, "big": 0.5}, true)
		doors[side] = dm
	for key: String in ["mirror_l", "mirror_r"]:
		if not made.has(key):
			continue
		var side := -1.0 if key == "mirror_l" else 1.0
		var m: MeshInstance3D = made[key]
		var c := m.mesh.get_aabb().get_center()
		_add_piece(m, doors.get(side, body), Vector3(side * (hw - 0.03), c.y, c.z), {"name": "left mirror" if side < 0.0 else "right mirror",
			"kind": "mirror", "side": side, "part": Part.BODY_LEFT if side < 0.0 else Part.BODY_RIGHT,
			"open": 0.12, "at": 0.34, "big": 0.3}, false)
	if made.has("wing"):
		var wm: MeshInstance3D = made["wing"]
		var c := wm.mesh.get_aabb().get_center()
		_add_piece(wm, trunk_mesh if trunk_mesh else body, c, {"name": "rear wing", "kind": "wing",
			"part": Part.BODY_REAR, "open": -1.0, "at": 0.5, "big": 0.6}, false)
	var dark := LowPoly.material(Color(0.12, 0.12, 0.13))
	for end in [0, 1]:
		var k := 1 if end == 0 else 10
		var size := Vector3(hw * shape.width_factor[k] * 1.9, 0.13, 0.16)
		var center := Vector3(0.0, p[k].y + 0.06, p[k].x + (-0.04 if end == 0 else 0.04))
		if shape.loft:
			# Lofted bodies paint their own bumpers: only a slim black lip hangs off.
			size = Vector3(hw * shape.width_factor[k] * 1.8, 0.07, 0.1)
			center = Vector3(0.0, p[k].y - 0.01, p[k].x + (-0.01 if end == 0 else 0.01))
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		m.mesh = bm
		m.material_override = dark
		m.position = center
		body.add_child(m)
		_add_piece(m, body, center + Vector3(side * size.x * 0.5, 0.0, 0.0), {"name": "front bumper" if end == 0 else "rear bumper",
			"kind": "bumper", "side": side, "part": Part.BODY_FRONT if end == 0 else Part.BODY_REAR,
			"open": 0.3, "at": 0.55, "big": 0.6, "paint": false}, false)


## Hangs mesh `m` (car-local vertices, a child of the body) from a pivot at `hinge` under `parent`
## (the body or a body-space mesh such as the trunk lid).
func _add_piece(m: MeshInstance3D, parent: Node3D, hinge: Vector3, info: Dictionary, deformable: bool) -> void:
	var pivot := Node3D.new()
	pivot.name = String(info["name"]).replace(" ", "_")
	parent.add_child(pivot)
	pivot.position = hinge
	var mesh_pos := m.position
	m.get_parent().remove_child(m)
	pivot.add_child(m)
	m.position = mesh_pos - hinge
	var piece := info.duplicate()
	piece["node"] = pivot
	piece["mesh"] = m
	piece["base"] = hinge
	piece["center"] = m.mesh.get_aabb().get_center() + mesh_pos
	piece["size"] = m.mesh.get_aabb().size
	piece["k"] = 0.0
	piece["phase"] = _rng.randf() * TAU
	if not piece.has("side"):
		piece["side"] = 1.0
	if not piece.has("paint"):
		piece["paint"] = true
	piece["deform"] = null
	if piece["kind"] == "door":
		piece["latched"] = true
		piece["latch_at"] = 0.0
		piece["ang"] = 0.0
		piece["vel"] = 0.0
		piece["hinge"] = 1.0
	if deformable:
		var d := CarDeform.new()
		d.setup(m)
		piece["deform"] = d
		m.material_overlay = _overlay
	_pieces.append(piece)


func pieces_left() -> int:
	return _pieces.size()


func has_piece(piece_name: String) -> bool:
	for piece: Dictionary in _pieces:
		if piece["name"] == piece_name:
			return true
	return false


## Whether a door's latch has given (it swings), false when shut or gone.
func piece_loose(piece_name: String) -> bool:
	for piece: Dictionary in _pieces:
		if piece["name"] == piece_name:
			return piece["kind"] == "door" and not piece["latched"]
	return false


## How far a lid or mirror has sprung open or dropped (0..1), -1 when it is gone.
func piece_open(piece_name: String) -> float:
	for piece: Dictionary in _pieces:
		if piece["name"] == piece_name:
			return piece["k"]
	return -1.0


## Meshes still on the car that take the car's paint and light.
func piece_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for piece: Dictionary in _pieces:
		if piece["paint"]:
			out.append(piece["mesh"])
	return out


## Pieces come off when their side of the body is crushed enough, or at once in a big enough hit
## on that side (a hood torn off by one heavy crash).
func _check_pieces(amount: float = 0.0, weights: Array = [0.0, 0.0, 0.0, 0.0]) -> void:
	for piece: Dictionary in _pieces.duplicate():
		if not _pieces.has(piece):
			continue
		var part: int = piece["part"]
		var hit := amount * float(weights[part - Part.BODY_FRONT]) if part >= Part.BODY_FRONT else 0.0
		var big := hit >= float(piece["big"]) and comp[part] >= maxf(float(piece["open"]), 0.0)
		if piece["kind"] == "door" and not big and hit > 0.02:
			# A loose door knocked again: its hinges give a little more.
			if not piece["latched"]:
				piece["hinge"] -= hit * 1.6
			if piece["hinge"] <= 0.0:
				_detach(piece, hit)
			continue
		if comp[part] >= piece["at"] or big:
			_detach(piece, hit)


## Lids and mirrors spring open as their side is damaged; pieces follow the dented body.
func _place_pieces() -> void:
	for piece: Dictionary in _pieces:
		var node: Node3D = piece["node"]
		var open: float = piece["open"]
		var k := 0.0
		if piece["kind"] == "door":
			# The latch gives once its side is damaged enough, and again after any new hit there.
			var c: float = comp[piece["part"]]
			if piece["latched"] and c >= open and c > float(piece["latch_at"]) + 0.02:
				piece["latched"] = false
				piece["ang"] = maxf(float(piece["ang"]), DOOR_AJAR)
				piece["vel"] = float(piece["vel"]) + _rng.randf_range(2.5, 5.0)
			piece["k"] = float(piece["ang"]) / DOOR_MAX
			if piece["deform"] == null:
				node.position = piece["base"] + deform.offset_at(piece["center"])
			_pose_piece(piece, 0.0)
			continue
		if open > 0.0:
			k = clampf((comp[piece["part"]] - open) / (float(piece["at"]) - open), 0.0, 1.0)
			if comp[piece["part"]] >= open:
				k = maxf(k, 0.25)
		piece["k"] = k
		if piece["deform"] == null:
			node.position = piece["base"] + deform.offset_at(piece["center"])
		_pose_piece(piece, 0.0)


## Pose of a piece: open angle from its damage plus flapping in the wind at speed.
func _pose_piece(piece: Dictionary, speed: float) -> void:
	var node: Node3D = piece["node"]
	var k: float = piece["k"]
	var side: float = piece["side"]
	var flap := 0.0
	if k > 0.0:
		flap = sin(_time * (13.0 + k * 6.0) + float(piece["phase"])) * clampf(speed / 40.0, 0.0, 1.0) * 0.5
	match piece["kind"]:
		"hood":
			node.rotation = Vector3((0.12 + 0.55 * k) * signf(k) + flap * 0.12 * k, 0.0, 0.0)
		"trunk":
			node.rotation = Vector3(-(0.15 + 0.75 * k) * signf(k) - flap * 0.15 * k, 0.0, 0.0)
		"door":
			node.rotation = Vector3(0.0, side * float(piece["ang"]), 0.0)
		"mirror":
			node.rotation = Vector3(flap * 0.4 * k, 0.0, -side * (0.25 + 1.1 * k) * signf(k) + flap * 0.3 * k)
		"bumper":
			node.rotation = Vector3(-0.25 * k, 0.12 * k * side, -0.55 * k * side + flap * 0.08 * k)


## The piece flies off as a loose physics body that bounces down the road, then disappears; anything
## riding on it (the wing on the trunk lid) goes with it.
func _detach(piece: Dictionary, hit: float = 0.0) -> void:
	_pieces.erase(piece)
	var node: Node3D = piece["node"]
	var m: MeshInstance3D = piece["mesh"]
	for other: Dictionary in _pieces.duplicate():
		if m.is_ancestor_of(other["node"]):
			_pieces.erase(other)
	var world := vehicle.get_parent()
	if world == null:
		node.queue_free()
		return
	var local_center := m.mesh.get_aabb().get_center()
	var xf := m.global_transform
	var rb := RigidBody3D.new()
	rb.mass = 14.0 if piece["kind"] in ["hood", "trunk", "door"] else 6.0
	rb.collision_layer = PART_LAYER
	rb.collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = (piece["size"] as Vector3).max(Vector3(0.05, 0.05, 0.05))
	cs.shape = box
	rb.add_child(cs)
	node.remove_child(m)
	m.transform = Transform3D(Basis.IDENTITY, -local_center)
	rb.add_child(m)
	world.add_child(rb)
	rb.global_transform = Transform3D(xf.basis, xf * local_center)
	node.queue_free()
	var out := rb.global_position - vehicle.global_position
	out.y = 0.0
	var up := 3.5 + hit * 6.0 if piece["kind"] == "hood" or piece["kind"] == "trunk" else 3.5
	rb.linear_velocity = vehicle.linear_velocity * 0.7 + out.normalized() * 3.0 + Vector3.UP * up
	rb.angular_velocity = Vector3(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8), _rng.randf_range(-8, 8))
	world.get_tree().create_timer(PART_LIFETIME).timeout.connect(rb.queue_free)
	piece_lost.emit(String(piece["name"]))


## The engine bay under the hood, the boot under the trunk lid and the cabin behind the doors
## (seen once a lid or door opens or is gone): dark wells with the engine block in the one that holds
## the engine, and seats in the cabin. They dent with the body.
func _build_bays() -> void:
	var shape := vehicle.spec.shape()
	var p := shape.profile
	var body: Node3D = _body_mesh.get_parent()
	var front_engine := _positions[Part.ENGINE].z < 0.0
	var black := CarModel.rect_center_uv(CarModel.BLACK_RECT)
	var cab := SurfaceTool.new()
	cab.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cz0: float = p[4].x + 0.08
	var cz1: float = shape.loft.door_end(shape) if shape.loft else lerpf(p[4].x, p[7].x, 0.62)
	var belt := minf(p[4].y, p[7].y) - 0.04
	var floor_y: float = p[0].y + 0.12
	var chw := shape.half_width - 0.1
	var czc := (cz0 + cz1) * 0.5
	CarModel._box(cab, Vector3(0.0, floor_y, czc), Vector3(chw * 2.0, 0.04, cz1 - cz0), black)
	CarModel._box(cab, Vector3(0.0, (floor_y + belt) * 0.5, cz0), Vector3(chw * 2.0, belt - floor_y, 0.04), black)
	CarModel._box(cab, Vector3(0.0, (floor_y + belt) * 0.5, cz1), Vector3(chw * 2.0, belt - floor_y, 0.04), black)
	for side in [-1.0, 1.0]:
		CarModel._box(cab, Vector3(side * chw * 0.45, floor_y + 0.14, czc + 0.12), Vector3(0.45, 0.22, 0.45), black)
		CarModel._box(cab, Vector3(side * chw * 0.45, floor_y + 0.38, czc + 0.36), Vector3(0.45, 0.5, 0.1), black)
	var cm := MeshInstance3D.new()
	cm.name = "Cabin"
	cm.mesh = cab.commit()
	cm.material_override = _body_mesh.material_override
	body.add_child(cm)
	var dcab := CarDeform.new()
	dcab.setup(cm)
	_bays.append(dcab)
	var metal := LowPoly.material(Color(0.42, 0.43, 0.46))
	for end in [0, 1]:
		var a: Vector2 = p[3] if end == 0 else p[7]
		var b: Vector2 = p[4] if end == 0 else p[8]
		var z0 := minf(a.x, b.x) + 0.12
		var z1 := maxf(a.x, b.x) - 0.06
		if z1 - z0 < 0.2:
			continue
		var hwb := shape.half_width_at(3 if end == 0 else 7) - 0.22
		var top := minf(a.y, b.y) - 0.07
		var well := SurfaceTool.new()
		well.begin(Mesh.PRIMITIVE_TRIANGLES)
		var zc := (z0 + z1) * 0.5
		CarModel._box(well, Vector3(0.0, top - 0.17, zc), Vector3(hwb * 2.0, 0.06, z1 - z0), black)
		for side in [-1.0, 1.0]:
			CarModel._box(well, Vector3(side * hwb, top - 0.09, zc), Vector3(0.04, 0.16, z1 - z0), black)
		var engine_here: bool = (end == 0) == front_engine
		if engine_here:
			CarModel._box(well, Vector3(0.0, top - 0.02, zc + 0.05), Vector3(0.3, 0.05, 0.2), black)
		var wm := MeshInstance3D.new()
		wm.name = "Bay%d" % end
		wm.mesh = well.commit()
		wm.material_override = _body_mesh.material_override
		body.add_child(wm)
		var d := CarDeform.new()
		d.setup(wm)
		_bays.append(d)
		if engine_here:
			var est := SurfaceTool.new()
			est.begin(Mesh.PRIMITIVE_TRIANGLES)
			var len := minf(z1 - z0 - 0.1, 0.55)
			CarModel._box(est, Vector3(0.0, top - 0.09, zc), Vector3(minf(hwb * 1.4, 0.6), 0.13, len), black)
			for k in 3:
				CarModel._box(est, Vector3(-0.15 + k * 0.15, top - 0.04, zc - len * 0.25), Vector3(0.06, 0.03, 0.06), black)
			var em := MeshInstance3D.new()
			em.name = "Engine%d" % end
			em.mesh = est.commit()
			em.material_override = metal
			body.add_child(em)
			var de := CarDeform.new()
			de.setup(em)
			_bays.append(de)


# --- Wheels ---------------------------------------------------------------------------------------

## A broken wheel comes off: the car drops onto that corner and grinds along on the hub.
func _check_wheels() -> void:
	for i in 4:
		if not wheel_off[i] and comp[Part.WHEEL_FL + i] >= 0.95:
			lose_wheel(i)


func lose_wheel(i: int) -> void:
	if wheel_off[i]:
		return
	wheel_off[i] = true
	comp[Part.WHEEL_FL + i] = 1.0
	vehicle.drop_wheel(i)
	_hub_sparks[i] = CarDamageFx.sparks(vehicle)
	wheel_lost.emit(i)
	piece_lost.emit(PART_NAMES[Part.WHEEL_FL + i].to_lower())


# --- Glass and lamps ------------------------------------------------------------------------------

## Where the windows and lamps are (car-local), for cracking them where the car was hit.
func _build_glass() -> void:
	var shape := vehicle.spec.shape()
	var p := shape.profile
	var seg := func(i: int) -> Dictionary:
		var a: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		var d := b - a
		var n := Vector2(-d.y, d.x).normalized()
		return {"c": Vector3(0.0, (a.y + b.y) * 0.5, (a.x + b.x) * 0.5), "n": Vector3(0.0, n.y, n.x)}
	_glass_info = [seg.call(4), seg.call(6)]
	var gw := shape.half_width_at(5) - CarModel.BEVEL
	for side in [-1.0, 1.0]:
		var y := 0.0
		var z := 0.0
		for k in CarModel.GREENHOUSE:
			y += p[k].y * 0.25
			z += p[k].x * 0.25
		_glass_info.append({"c": Vector3(side * gw, y, z), "n": Vector3(side, 0.0, 0.0)})
	for g: Dictionary in _glass_info:
		g["crack"] = g["c"]
	var front := p[2]
	var low := p[1]
	var rear := p[9]
	var y_front := (front.y + low.y) * 0.5 + 0.06
	var hw := shape.half_width * 0.7
	_lamp_pos = [Vector3(-hw, y_front, front.x), Vector3(hw, y_front, front.x),
		Vector3(-hw, rear.y - 0.12, rear.x), Vector3(hw, rear.y - 0.12, rear.x)]
	_glass_dirty = true


## A hit near a window cracks it from the point closest to the hit (a big one shatters it), and the
## body flexing in a hit on its side cracks the window on that side too; a hit on a corner smashes
## that lamp.
func _hit_glass(point: Vector3, amount: float, push: Vector3, flex: Array = [0.0, 0.0, 0.0, 0.0]) -> void:
	for i in 4:
		var g: Dictionary = _glass_info[i]
		var c: Vector3 = g["c"]
		var prox := clampf(1.0 - point.distance_to(c) / 1.9, 0.0, 1.0)
		var add := amount * (prox * 2.6 + float(flex[i]) * 0.9)
		if add < 0.02:
			continue
		if glass[i] <= 0.0:
			var n: Vector3 = g["n"]
			var rel := point - c
			rel -= n * rel.dot(n)
			g["crack"] = c + rel.limit_length(0.32)
		var was := glass[i]
		glass[i] = minf(glass[i] + add, 1.0)
		_glass_dirty = true
		if was < 1.0 and glass[i] >= 1.0:
			_burst(c, push)
			piece_lost.emit(GLASS_NAMES[i])
	for i in 4:
		var prox := clampf(1.0 - point.distance_to(_lamp_pos[i]) / 0.9, 0.0, 1.0)
		var add := amount * prox * 4.0
		if add < 0.03:
			continue
		var was := lamps[i]
		lamps[i] = minf(lamps[i] + add, 1.0)
		_glass_dirty = true
		if was < 0.5 and lamps[i] >= 0.5:
			_burst(_lamp_pos[i], push, Color(1.0, 0.95, 0.8, 0.8) if i < 2 else Color(0.9, 0.15, 0.1, 0.8))
			lamp_broken.emit(i)


func _burst(local: Vector3, push: Vector3, tint := Color(0.8, 0.9, 0.95, 0.85)) -> void:
	if vehicle.is_inside_tree():
		CarDamageFx.glass_burst(vehicle.get_parent(), vehicle.to_global(local), vehicle.global_basis * push, tint)


func _upload_glass() -> void:
	var gc := PackedVector4Array()
	var gn := PackedVector4Array()
	var lc := PackedVector4Array()
	for i in 4:
		var g: Dictionary = _glass_info[i]
		var c: Vector3 = g["crack"]
		var n: Vector3 = g["n"]
		gc.append(Vector4(c.x, c.y, c.z, glass[i]))
		gn.append(Vector4(n.x, n.y, n.z, 0.0))
		lc.append(Vector4(_lamp_pos[i].x, _lamp_pos[i].y, _lamp_pos[i].z, lamps[i]))
	_overlay.set_shader_parameter("glass_c", gc)
	_overlay.set_shader_parameter("glass_n", gn)
	_overlay.set_shader_parameter("lamp_c", lc)


# --- Effects --------------------------------------------------------------------------------------

func _build_fx() -> void:
	var shape := vehicle.spec.shape()
	var p := shape.profile
	var engine := _positions[Part.ENGINE]
	var top := p[3].y + 0.15 if engine.z < 0.0 else p[7].y + 0.1
	_steam = CarDamageFx.smoke(vehicle, Vector3(0.0, p[3].y + 0.1, p[2].x + 0.35), Color(1, 1, 1, 0.55))
	_smoke = CarDamageFx.smoke(vehicle, Vector3(0.0, top, engine.z), Color(1, 1, 1, 0.8))
	_fire = CarDamageFx.fire(vehicle, Vector3(0.0, top - 0.05, engine.z))
	_sparks = CarDamageFx.sparks(vehicle)


func _process(delta: float) -> void:
	if vehicle == null:
		return
	deform.update(delta)
	for piece: Dictionary in _pieces:
		if piece["deform"] != null:
			(piece["deform"] as CarDeform).update(delta)
		if piece["k"] > 0.0 or piece["kind"] == "door":
			_pose_piece(piece, absf(vehicle.speed_forward))
	for b in _bays:
		b.update(delta)
	var light := clampf(vehicle.shade, 0.25, 1.0)
	var r := maxf(comp[Part.RADIATOR], overheat)
	_steam.emitting = enabled and r > 0.35
	_steam.color = Color(0.95 * light, 0.95 * light, 0.95 * light, clampf((r - 0.25) * 1.2, 0.0, 0.8))
	var e := comp[Part.ENGINE]
	_smoke.emitting = enabled and e > 0.45
	var g := lerpf(0.55, 0.1, clampf((e - 0.45) / 0.5, 0.0, 1.0)) * light
	_smoke.color = Color(g, g, g, clampf((e - 0.35) * 1.6, 0.0, 0.9))
	_fire.emitting = enabled and e >= 0.95
	_spark_time -= delta
	_sparks.emitting = _spark_time > 0.0
	# A hub grinding on the road throws sparks.
	for i in 4:
		var hs: CPUParticles3D = _hub_sparks[i]
		if hs == null:
			continue
		var w: Wheel = vehicle.wheels[i]
		hs.emitting = w.grounded and absf(vehicle.speed_forward) > 3.0
		if hs.emitting:
			hs.global_position = w.contact_point + Vector3.UP * 0.05
			hs.direction = (vehicle.linear_velocity.normalized() * -1.0 + Vector3.UP * 0.5).normalized()
	# A bent suspension leaves the body sitting lower at that corner.
	var fl := comp[Part.WHEEL_FL]
	var fr := comp[Part.WHEEL_FR]
	var rl := comp[Part.WHEEL_RL]
	var rr := comp[Part.WHEEL_RR]
	var body: Node3D = _body_mesh.get_parent()
	body.rotation = Vector3(((fl + fr) - (rl + rr)) * -0.012, 0.0, ((fl + rl) - (fr + rr)) * 0.018)
	if _scrapes_dirty:
		_scrapes_dirty = false
		_upload_scrapes()
	if _glass_dirty:
		_glass_dirty = false
		_upload_glass()


func _physics_process(delta: float) -> void:
	if vehicle == null or not enabled:
		return
	_time += delta
	_contact_age += delta
	# Radiator: the engine heats up under load and cools when lifting off.
	var rad := comp[Part.RADIATOR]
	if rad > 0.3:
		overheat = clampf(overheat + delta * (vehicle.eff_throttle * (rad - 0.25) * 0.12 - 0.03 * (1.0 - rad)), 0.0, 1.0)
	else:
		overheat = maxf(overheat - delta * 0.05, 0.0)
	# A damaged gearbox now and then misses a shift.
	var gb := comp[Part.GEARBOX]
	if gb > 0.5 and vehicle.gear >= 1 and vehicle.eff_throttle > 0.3:
		_slip_timer -= delta
		if _slip_timer <= 0.0:
			_slip_timer = _rng.randf_range(2.0, 7.0) * (1.6 - gb)
			vehicle.shift_timer = 0.25 + 0.35 * gb
	_read_contacts(delta)
	_swing_doors(delta)


## A loose door swings on its hinge: braking, cornering and knocks throw it open, the wind shuts it
## at speed (a hard slam clicks it shut until the next hit), and every bang against its stops or
## the wind tearing at it wide open wears the hinges until the door comes off.
func _swing_doors(delta: float) -> void:
	var vel := vehicle.linear_velocity
	var acc := ((vel - _prev_vel) / maxf(delta, 0.001)).limit_length(150.0)
	_prev_vel = vel
	_swing(delta, vehicle.global_basis.inverse() * -acc, vehicle.speed_forward)


## One step of the loose doors, given the felt acceleration `a_in` (car-local) and forward speed.
func _swing(delta: float, a_in: Vector3, spd: float) -> void:
	for piece: Dictionary in _pieces.duplicate():
		if piece["kind"] != "door" or not _pieces.has(piece):
			continue
		if piece["latched"]:
			piece["ang"] = 0.0
			piece["vel"] = 0.0
			piece["k"] = 0.0
			continue
		var side: float = piece["side"]
		var th: float = piece["ang"]
		var w: float = piece["vel"]
		var t := Vector3(side * cos(th), 0.0, -sin(th))
		var alpha := a_in.dot(t) * 1.5
		alpha -= spd * absf(spd) * (sin(th) * 0.035 + 0.004)
		alpha += sin(_time * 17.0 + float(piece["phase"])) * absf(spd) * 0.12
		alpha -= w * 1.2
		w += alpha * delta
		th += w * delta
		if th < DOOR_AJAR and w < 0.0:
			var slam := -w
			th = DOOR_AJAR
			w = 0.0
			if slam > DOOR_LATCH_SPEED:
				piece["hinge"] -= slam * 0.012
				if _rng.randf() < 0.5:
					piece["latched"] = true
					piece["latch_at"] = comp[piece["part"]]
				else:
					w = slam * 0.3
		elif th > DOOR_MAX:
			piece["hinge"] -= maxf(w - 1.5, 0.0) * 0.06
			th = DOOR_MAX
			w = -w * 0.3
		piece["hinge"] -= delta * maxf(spd * spd * sin(th) - 250.0, 0.0) * 0.0003
		piece["ang"] = th
		piece["vel"] = w
		piece["k"] = th / DOOR_MAX
		if piece["hinge"] <= 0.0:
			_detach(piece)


# --- Scrapes --------------------------------------------------------------------------------------

## Every contact of the body with walls, cars or the ground: sliding contacts draw scrape bands
## that grow along the slide (with sparks when fast), bumps leave a scuff, and the strongest recent
## contact tells impact() where the car was hit.
func _read_contacts(delta: float) -> void:
	var state := PhysicsServer3D.body_get_direct_state(vehicle.get_rid())
	if state == null:
		return
	var inv := vehicle.global_transform.affine_inverse()
	for i in state.get_contact_count():
		var pos_g := state.get_contact_local_position(i)
		var p := inv * pos_g
		var n := (inv.basis * state.get_contact_local_normal(i)).normalized()
		if n.dot(p - Vector3(0.0, 0.5, 0.0)) < 0.0:
			n = -n
		var imp := state.get_contact_impulse(i).length() / vehicle.mass
		var rel := state.get_contact_local_velocity_at_position(i) - state.get_contact_collider_velocity_at_position(i)
		var rel_l := inv.basis * rel
		var tang := (rel_l - n * rel_l.dot(n)).length()
		if imp > _contact_imp * exp(-_contact_age * 8.0) or _contact_age > 0.25:
			_contact_point = p
			_contact_imp = imp
			_contact_age = 0.0
		if tang < 1.2 and imp < 0.35:
			continue
		var strength := clampf(tang / 22.0 + imp * 0.12, 0.1, 1.0)
		var tdir := rel_l - n * rel_l.dot(n)
		_scrape(p, n, tdir.normalized() if tang > 0.3 else Vector3.ZERO, tang * delta, strength)
		if tang > 5.0 and strength > 0.3:
			_spark_time = 0.08
			_sparks.global_position = pos_g
			var away := -rel.normalized()
			_sparks.direction = (away + Vector3.UP * 0.6).normalized()
		if imp > 2.5 and p.y > 0.8:
			# Landing on the roof: it caves in and the glass next to it cracks.
			_dent_all(p, -n, clampf(imp * 0.02, 0.02, 0.12), 0.45)
			_hit_glass(p, imp * 0.03, n)
	for s: Dictionary in _scrapes:
		s["idle"] = float(s["idle"]) + delta


## Adds a contact to the scrape it continues (same panel, close to its band), stretching the band
## along the slide, or starts a new scrape.
func _scrape(p: Vector3, n: Vector3, tdir: Vector3, slide: float, strength: float) -> void:
	for s: Dictionary in _scrapes:
		if float(s["idle"]) > 0.15 or (s["n"] as Vector3).dot(n) < 0.7:
			continue
		var a: Vector3 = s["a"]
		var b: Vector3 = s["b"]
		var ab := b - a
		var len := ab.length()
		var dir: Vector3 = ab / len if len > 0.01 else tdir
		var t := clampf((p - a).dot(dir), 0.0, len) if dir != Vector3.ZERO else 0.0
		if p.distance_to(a + dir * t) > 0.45:
			continue
		if dir != Vector3.ZERO:
			var tp := (p - a).dot(dir)
			if tp < 0.0:
				a += dir * tp
			elif tp > len:
				b = a + dir * tp
			var grow := minf(slide, maxf(MAX_SCRAPE_LEN - a.distance_to(b), 0.0)) * 0.5
			s["a"] = a - dir * grow
			s["b"] = b + dir * grow
		s["s"] = maxf(s["s"], strength)
		s["idle"] = 0.0
		_scrapes_dirty = true
		return
	_scrapes.append({"a": p, "b": p, "n": n, "w": 0.07 + strength * 0.13, "s": strength, "seed": _rng.randf() * 10.0, "idle": 0.0})
	if tdir != Vector3.ZERO:
		_scrapes[-1]["b"] = p + tdir * 0.02
	if _scrapes.size() > MAX_SCRAPES:
		_scrapes.pop_front()
	_scrapes_dirty = true


func scrape_count() -> int:
	return _scrapes.size()


func _upload_scrapes() -> void:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var nn := PackedVector4Array()
	for s: Dictionary in _scrapes:
		var pa: Vector3 = s["a"]
		var pb: Vector3 = s["b"]
		var n: Vector3 = s["n"]
		a.append(Vector4(pa.x, pa.y, pa.z, s["w"]))
		b.append(Vector4(pb.x, pb.y, pb.z, s["s"]))
		nn.append(Vector4(n.x, n.y, n.z, s["seed"]))
	_overlay.set_shader_parameter("scrape_count", _scrapes.size())
	if not _scrapes.is_empty():
		_overlay.set_shader_parameter("scr_a", a)
		_overlay.set_shader_parameter("scr_b", b)
		_overlay.set_shader_parameter("scr_n", nn)
