class_name CarDamage
extends Node
## Car damage (M11, D-044): four zones (front, rear, left, right) from 0 (as new) to 1 (wrecked),
## filled by real impacts only (light racing contacts stay below the threshold). Damage shows on the
## body as dents and scratches (car_paint.gdshader), knocks off mirrors and bumpers, makes the engine
## smoke, and costs power, grip and straight-line stability. Health is 100% minus the damage.

signal damaged(zone: int, amount: float)
signal part_lost(part_name: String)

enum Zone { FRONT, REAR, LEFT, RIGHT }

## Speed change in one impact (m/s, horizontal, over ~1/30 s) below which nothing happens.
const THRESHOLD := 3.5
## Damage per m/s of speed change above the threshold.
const RATE := 0.034
## Health lost when all four zones are wrecked is reached at this zone sum.
const WRECK_SUM := 2.5
const PART_LAYER := 1 << 5
const PART_LIFETIME := 14.0

static var enabled: bool = true

var zones := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var vehicle: Vehicle
var _parts: Array = []
var _smoke: CPUParticles3D
var _body_mesh: MeshInstance3D


func setup(v: Vehicle, body_mesh: MeshInstance3D, paint_color: Color) -> void:
	vehicle = v
	_body_mesh = body_mesh
	_build_parts(paint_color)
	_build_smoke()
	_apply_visuals()


## 0..100: what is left of the car.
func health() -> float:
	var s := 0.0
	for z in zones:
		s += z
	return 100.0 * (1.0 - clampf(s / WRECK_SUM, 0.0, 1.0))


## Engine output left: the front takes the engine with it; a wreck limps home at 40%.
func power_factor() -> float:
	return clampf(1.0 - zones[Zone.FRONT] * 0.35 - (100.0 - health()) * 0.0025, 0.4, 1.0)


## Tyre grip left (bent suspension and wheels).
func grip_factor() -> float:
	return 1.0 - (100.0 - health()) * 0.0012


## Steering pull in radians: a car bent on one side drifts that way.
func steer_pull() -> float:
	return (zones[Zone.RIGHT] - zones[Zone.LEFT]) * 0.035


## Called by the vehicle with the horizontal speed change of a hit, in the car's own frame.
func impact(dv_local: Vector3) -> void:
	if not enabled:
		return
	var excess := Vector2(dv_local.x, dv_local.z).length() - THRESHOLD
	if excess <= 0.0:
		return
	var amount := excess * RATE
	# the hit came from the side opposite to the speed change
	var from := -Vector2(dv_local.x, dv_local.z).normalized()
	var weights := PackedFloat32Array([maxf(-from.y, 0.0), maxf(from.y, 0.0), maxf(-from.x, 0.0), maxf(from.x, 0.0)])
	var best := 0
	for z in 4:
		if weights[z] > 0.0:
			zones[z] = minf(zones[z] + amount * weights[z], 1.0)
		if weights[z] > weights[best]:
			best = z
	damaged.emit(best, amount)
	_check_parts()
	_apply_visuals()


func repair() -> void:
	for z in 4:
		zones[z] = 0.0
	_apply_visuals()


## Mirrors and bumpers: separate pieces on the body that come off when their zone is hit hard enough.
func _build_parts(paint_color: Color) -> void:
	var shape := vehicle.spec.shape()
	var p := shape.profile
	var hw := shape.half_width
	var dark := LowPoly.material(Color(0.12, 0.12, 0.13))
	var body: Node3D = _body_mesh.get_parent()
	for side in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.2, 0.11, 0.13)
		m.mesh = bm
		m.material_override = LowPoly.material(paint_color)
		m.position = Vector3(side * (shape.half_width_at(4) + 0.08), p[4].y + 0.1, p[4].x + 0.25)
		body.add_child(m)
		_parts.append({"name": "left mirror" if side < 0.0 else "right mirror", "node": m, "zone": Zone.LEFT if side < 0.0 else Zone.RIGHT, "at": 0.3, "size": bm.size})
	for end in [0, 1]:
		var k := 1 if end == 0 else 10
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(hw * shape.width_factor[k] * 1.9, 0.13, 0.16)
		m.mesh = bm
		m.material_override = dark
		m.position = Vector3(0.0, p[k].y + 0.06, p[k].x + (-0.04 if end == 0 else 0.04))
		body.add_child(m)
		_parts.append({"name": "front bumper" if end == 0 else "rear bumper", "node": m, "zone": Zone.FRONT if end == 0 else Zone.REAR, "at": 0.45, "size": bm.size})


func parts_left() -> int:
	return _parts.size()


func _check_parts() -> void:
	for part in _parts.duplicate():
		if zones[part["zone"]] >= part["at"]:
			_detach(part)


## The piece flies off as a loose physics body that bounces down the road, then disappears.
func _detach(part: Dictionary) -> void:
	_parts.erase(part)
	var m: MeshInstance3D = part["node"]
	var world := vehicle.get_parent()
	if world == null:
		m.queue_free()
		return
	var xf := m.global_transform
	var rb := RigidBody3D.new()
	rb.mass = 6.0
	rb.collision_layer = PART_LAYER
	rb.collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = part["size"]
	cs.shape = box
	rb.add_child(cs)
	m.get_parent().remove_child(m)
	m.transform = Transform3D.IDENTITY
	rb.add_child(m)
	world.add_child(rb)
	rb.global_transform = xf
	var out := (xf.origin - vehicle.global_position)
	out.y = 0.0
	rb.linear_velocity = vehicle.linear_velocity * 0.7 + out.normalized() * 3.0 + Vector3.UP * 3.5
	rb.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	world.get_tree().create_timer(PART_LIFETIME).timeout.connect(rb.queue_free)
	part_lost.emit(String(part["name"]))


func _build_smoke() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.amount = 24
	_smoke.lifetime = 1.6
	_smoke.local_coords = false
	_smoke.emitting = false
	_smoke.direction = Vector3.UP
	_smoke.spread = 25.0
	_smoke.initial_velocity_min = 1.0
	_smoke.initial_velocity_max = 2.2
	_smoke.gravity = Vector3(0, 0.6, 0)
	_smoke.scale_amount_min = 0.6
	_smoke.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 2.2))
	_smoke.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.25, 0.25, 0.25, 0.55))
	grad.set_color(1, Color(0.5, 0.5, 0.5, 0.0))
	_smoke.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	_smoke.mesh = quad
	var p := vehicle.spec.shape().profile
	_smoke.position = Vector3(0.0, p[3].y + 0.1, p[3].x + 0.5)
	vehicle.add_child(_smoke)


func _apply_visuals() -> void:
	if _body_mesh:
		_body_mesh.set_instance_shader_parameter("damage", Vector4(zones[0], zones[1], zones[2], zones[3]))
	if _smoke:
		_smoke.emitting = zones[Zone.FRONT] > 0.5 or health() < 35.0
