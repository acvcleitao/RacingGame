class_name CarDamage
extends Node
## Car damage (M11, D-044; reworked by D-046). The car is made of components, each from 0 (as new)
## to 1 (broken): engine, radiator, gearbox, the four wheels (with their suspension) and the four
## sides of the bodywork. Real impacts (light racing contacts stay below the threshold) damage the
## bodywork where the car was hit and the components close to the hit, more once the bodywork in
## front of them is already crushed. What each component does when damaged:
##   engine    less power, and much less near the top of the rev range (lower top speed)
##   radiator  the engine overheats under load and loses power; steam
##   gearbox   slower shifts, missed shifts, lost top gears
##   wheels    less grip, the car pulls to that side, a bent front wheel shakes the steering
##   bodywork  drag (lower top speed); bits fall off
## The body physically dents and bends where it was hit (CarDeform), mirrors, wing, scoop and
## bumpers hang off and fall away, any contact leaves scrape marks (cosmetic, car_scrape.gdshader),
## and the engine steams, smokes and finally burns (CarDamageFx).

signal damaged(part: int, amount: float)
signal condition_changed(part: int, level: int)
signal piece_lost(piece_name: String)

enum Part { ENGINE, RADIATOR, GEARBOX, WHEEL_FL, WHEEL_FR, WHEEL_RL, WHEEL_RR, BODY_FRONT, BODY_REAR, BODY_LEFT, BODY_RIGHT }
const PART_COUNT := 11
const PART_NAMES := ["Engine", "Radiator", "Gearbox", "Front-left wheel", "Front-right wheel",
	"Rear-left wheel", "Rear-right wheel", "Front bodywork", "Rear bodywork", "Left bodywork", "Right bodywork"]
## Share of each component in the car's overall health.
const WEIGHTS := [0.22, 0.08, 0.14, 0.06, 0.06, 0.06, 0.06, 0.08, 0.08, 0.08, 0.08]
## How easily each inner component is damaged by a hit close to it.
const FRAGILITY := [1.3, 2.2, 0.8, 1.3, 1.3, 1.3, 1.3]
const LEVEL_NAMES := ["OK", "Damaged", "Badly damaged", "Failing", "Broken"]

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

static var enabled: bool = true

var comp := PackedFloat32Array()
## Engine heat from driving with a broken radiator (0..1).
var overheat := 0.0
var vehicle: Vehicle
var deform: CarDeform
var _body_mesh: MeshInstance3D
var _paint := Color.WHITE
var _pieces: Array = []
var _positions: Array[Vector3] = []
var _levels := PackedInt32Array()
var _wheel_bend: Array[Vector2] = []
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _fire: CPUParticles3D
var _sparks: CPUParticles3D
var _spark_time := 0.0
var _overlay: ShaderMaterial
var _scrapes: Array = []
var _scrapes_dirty := false
var _contact_point := Vector3.INF
var _contact_imp := 0.0
var _contact_age := 9.0
var _slip_timer := 5.0
var _time := 0.0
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
	_place_components()
	_build_pieces()
	_build_fx()
	_overlay = ShaderMaterial.new()
	_overlay.shader = load("res://src/vehicle/car_scrape.gdshader")
	var base := body_mesh.material_override as ShaderMaterial
	if base:
		_overlay.set_shader_parameter("atlas", base.get_shader_parameter("atlas"))
	body_mesh.material_overlay = _overlay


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
	return 1.0 - 0.32 * pow(comp[Part.WHEEL_FL + i], 1.5)


## Average grip left over the four wheels.
func grip_factor() -> float:
	var s := 0.0
	for i in 4:
		s += wheel_grip(i)
	return s * 0.25


func drag_mult() -> float:
	if not enabled:
		return 1.0
	return 1.0 + 0.35 * (comp[Part.BODY_FRONT] + comp[Part.BODY_REAR] + comp[Part.BODY_LEFT] + comp[Part.BODY_RIGHT]) * 0.25


func shift_mult() -> float:
	return 1.0 + 2.5 * comp[Part.GEARBOX] if enabled else 1.0


## Highest gear the gearbox still finds.
func max_gear(n: int) -> int:
	var g := comp[Part.GEARBOX]
	if not enabled or g < 0.6:
		return n
	return maxi(n - (2 if g >= 0.9 else 1), 2)


## Steering offset in radians: bent wheels pull the car towards their side, a bent front wheel
## shakes the steering at speed.
func steer_pull(speed: float = 30.0) -> float:
	if not enabled:
		return 0.0
	var pull := (comp[Part.WHEEL_FL] - comp[Part.WHEEL_FR]) * 0.05 + (comp[Part.WHEEL_RL] - comp[Part.WHEEL_RR]) * 0.025
	var front := maxf(comp[Part.WHEEL_FL], comp[Part.WHEEL_FR])
	var wobble := front * front * 0.035 * sin(_time * 11.0) * clampf(speed / 30.0, 0.0, 1.0)
	return pull + wobble


## Visual toe (y) and camber (z) of a bent wheel, in radians.
func wheel_tilt(i: int) -> Vector2:
	var d := comp[Part.WHEEL_FL + i]
	return _wheel_bend[i] * pow(d, 1.3)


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
	deform.dent(point, Vector3(dv_local.x, 0.0, dv_local.z).normalized(), clampf(amount * 0.35, 0.03, 0.28), clampf(0.35 + amount * 0.5, 0.35, 0.8))
	_contact_age = 9.0
	damaged.emit(best, amount)
	_check_levels()
	_check_pieces()
	_place_pieces()
	_body_mesh.set_instance_shader_parameter("wear", 1.0 - health() / 100.0)
	if vehicle.is_inside_tree():
		CarDamageFx.debris_burst(vehicle.get_parent(), vehicle.to_global(point), vehicle.global_basis * Vector3(-dv_local.x, 0.0, -dv_local.z), _paint, amount)


func _add(part: int, amount: float) -> void:
	comp[part] = minf(comp[part] + amount, 1.0)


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
	_scrapes.clear()
	_scrapes_dirty = true
	_check_levels()
	_place_pieces()
	_body_mesh.set_instance_shader_parameter("wear", 0.0)


# --- Loose pieces ---------------------------------------------------------------------------------

## Mirrors, hood scoop and rear wing (separate meshes of the body) and the two bumpers: they bend,
## hang off, then come away when the part of the body they sit on is hit hard enough.
func _build_pieces() -> void:
	var shape := vehicle.spec.shape()
	var p := shape.profile
	var hw := shape.half_width
	var body: Node3D = _body_mesh.get_parent()
	var made: Dictionary = _body_mesh.get_meta("parts", {})
	var specs := {"mirror_l": [Part.BODY_LEFT, 0.3, "left mirror"], "mirror_r": [Part.BODY_RIGHT, 0.3, "right mirror"],
		"scoop": [Part.BODY_FRONT, 0.65, "hood scoop"], "wing": [Part.BODY_REAR, 0.5, "rear wing"]}
	for key: String in made:
		var m: MeshInstance3D = made[key]
		var aabb := m.mesh.get_aabb()
		_pieces.append({"name": specs[key][2], "node": m, "part": specs[key][0], "at": specs[key][1],
			"size": aabb.size, "center": aabb.get_center(), "base": m.position, "hang": -1.0})
	var dark := LowPoly.material(Color(0.12, 0.12, 0.13))
	for end in [0, 1]:
		var k := 1 if end == 0 else 10
		var size := Vector3(hw * shape.width_factor[k] * 1.9, 0.13, 0.16)
		var pivot := Node3D.new()
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var center := Vector3(0.0, p[k].y + 0.06, p[k].x + (-0.04 if end == 0 else 0.04))
		pivot.position = center + Vector3(side * size.x * 0.5, 0.0, 0.0)
		body.add_child(pivot)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		m.mesh = bm
		m.material_override = dark
		m.position = Vector3(-side * size.x * 0.5, 0.0, 0.0)
		pivot.add_child(m)
		_pieces.append({"name": "front bumper" if end == 0 else "rear bumper", "node": pivot, "mesh": m,
			"part": Part.BODY_FRONT if end == 0 else Part.BODY_REAR, "at": 0.55, "size": size,
			"center": center, "base": pivot.position, "hang": 0.3, "side": side})


func pieces_left() -> int:
	return _pieces.size()


## Meshes still on the car that take the car's paint and light.
func piece_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for piece: Dictionary in _pieces:
		if piece.has("mesh"):
			continue
		out.append(piece["node"])
	return out


func _check_pieces() -> void:
	for piece: Dictionary in _pieces.duplicate():
		if comp[piece["part"]] >= piece["at"]:
			_detach(piece)


## Pieces follow the dented body; bumpers sag and swing down from one end before they drop off.
func _place_pieces() -> void:
	for piece: Dictionary in _pieces:
		var node: Node3D = piece["node"]
		node.position = piece["base"] + deform.offset_at(piece["center"])
		var hang: float = piece["hang"]
		if hang > 0.0:
			var k := clampf((comp[piece["part"]] - hang) / (float(piece["at"]) - hang), 0.0, 1.0)
			node.rotation = Vector3(-0.25 * k, 0.12 * k * float(piece["side"]), -0.55 * k * float(piece["side"]))


## The piece flies off as a loose physics body that bounces down the road, then disappears.
func _detach(piece: Dictionary) -> void:
	_pieces.erase(piece)
	var node: Node3D = piece["node"]
	var m: MeshInstance3D = piece.get("mesh", node)
	var world := vehicle.get_parent()
	if world == null:
		node.queue_free()
		return
	var center: Vector3 = piece["center"]
	var xf := m.global_transform
	var rb := RigidBody3D.new()
	rb.mass = 6.0
	rb.collision_layer = PART_LAYER
	rb.collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = (piece["size"] as Vector3).max(Vector3(0.05, 0.05, 0.05))
	cs.shape = box
	rb.add_child(cs)
	var local_center := Vector3.ZERO if piece.has("mesh") else center
	m.get_parent().remove_child(m)
	m.transform = Transform3D(Basis.IDENTITY, -local_center)
	rb.add_child(m)
	world.add_child(rb)
	rb.global_transform = Transform3D(xf.basis, xf * local_center)
	if piece.has("mesh"):
		node.queue_free()
	var out := rb.global_position - vehicle.global_position
	out.y = 0.0
	rb.linear_velocity = vehicle.linear_velocity * 0.7 + out.normalized() * 3.0 + Vector3.UP * 3.5
	rb.angular_velocity = Vector3(_rng.randf_range(-8, 8), _rng.randf_range(-8, 8), _rng.randf_range(-8, 8))
	world.get_tree().create_timer(PART_LIFETIME).timeout.connect(rb.queue_free)
	piece_lost.emit(String(piece["name"]))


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
			deform.dent(p, -n, clampf(imp * 0.02, 0.02, 0.12), 0.45)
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
