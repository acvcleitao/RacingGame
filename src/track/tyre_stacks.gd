class_name TyreStacks
extends Node3D
## Stacks of old tyres at the corners. Every tyre is a light physics body; a stack stays frozen in
## place until a car (or a loose tyre) enters the small zone around it, then its tyres fly free.
## All tyres are drawn as one coloured MultiMesh that follows the bodies that are moving.

const RADIUS := 0.42
const HEIGHT := 0.28
const MASS := 12.0

var _bodies: Array[RigidBody3D] = []
var _start: PackedVector3Array = PackedVector3Array()
var _mm: MultiMesh
var _live: Array[int] = []


## `per_stack` consecutive transforms form one stack that is released together.
func setup(xforms: Array[Transform3D], colors: PackedColorArray, per_stack: int = 4) -> void:
	var tyre := CylinderMesh.new()
	tyre.top_radius = RADIUS
	tyre.bottom_radius = RADIUS
	tyre.height = HEIGHT
	tyre.radial_segments = 8
	tyre.rings = 1
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	tyre.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = tyre
	_mm.instance_count = xforms.size()
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var zone_shape := BoxShape3D.new()
	zone_shape.size = Vector3(RADIUS * 2.0 + 0.5, HEIGHT * per_stack + 0.6, RADIUS * 2.0 + 0.5)
	var phys := PhysicsMaterial.new()
	phys.friction = 0.9
	phys.bounce = 0.25
	for k in xforms.size():
		_mm.set_instance_transform(k, xforms[k])
		_mm.set_instance_color(k, colors[k])
		_start.append(xforms[k].origin)
		var b := RigidBody3D.new()
		b.mass = MASS
		b.physics_material_override = phys
		b.transform = xforms[k]
		b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		b.freeze = true
		b.linear_damp = 0.3
		b.angular_damp = 0.8
		var cs := CollisionShape3D.new()
		cs.shape = shape
		b.add_child(cs)
		add_child(b)
		_bodies.append(b)
		if k % per_stack == 0:
			var zone := Area3D.new()
			zone.monitorable = false
			zone.position = xforms[k].origin + Vector3.UP * (HEIGHT * per_stack * 0.5 - HEIGHT * 0.5)
			var zs := CollisionShape3D.new()
			zs.shape = zone_shape
			zone.add_child(zs)
			add_child(zone)
			var first := k
			var count := mini(per_stack, xforms.size() - k)
			zone.body_entered.connect(func(body: Node3D) -> void: _on_zone(body, first, count, zone))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "TyreMeshes"
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.top_level = true
	add_child(mmi)


func tyre_count() -> int:
	return _bodies.size()


## How many tyres have been knocked from where they started (for tests).
func moved_count(threshold: float = 0.3) -> int:
	var moved := 0
	for k in _bodies.size():
		if _bodies[k].global_position.distance_to(_start[k]) > threshold:
			moved += 1
	return moved


func _on_zone(body: Node3D, first: int, count: int, zone: Area3D) -> void:
	var rb := body as RigidBody3D
	if rb == null or rb.freeze:
		return
	for k in range(first, first + count):
		_bodies[k].freeze = false
		_live.append(k)
	zone.queue_free()


func _process(_delta: float) -> void:
	for k in _live:
		var b := _bodies[k]
		if not b.sleeping:
			_mm.set_instance_transform(k, b.get_global_transform_interpolated())
