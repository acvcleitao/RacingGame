class_name WonkyAbility
extends Node
## Special abilities of the wonky cars (M12, D-045), on the "Wonky ability" key:
##   ROCKET  hold for a rocket boost far beyond what the tyres could give (3 s of fuel, refills);
##   HOP     press to jump; hold in the air to glide down slowly;
##   KABOOM  press to explode: cars nearby are blasted away (and take damage), you bounce up.

enum Kind { NONE, ROCKET, HOP, KABOOM }

const ROCKET_ACCEL := 26.0
const ROCKET_FUEL_TIME := 3.0
const ROCKET_REFILL_TIME := 6.0
const HOP_SPEED := 9.0
const GLIDE_LIFT := 0.8
const BLAST_RADIUS := 15.0
const BLAST_SPEED := 22.0
const NAMES := ["", "ROCKET", "HOP", "KABOOM"]

var vehicle: Vehicle
var kind: int = Kind.NONE
var cooldown: float = 0.0
var fuel: float = 1.0
var blasts: int = 0
var _held_before := false
var _flame: CPUParticles3D


func setup(v: Vehicle) -> void:
	vehicle = v
	kind = v.spec.ability
	if kind == Kind.ROCKET:
		_flame = _particles(Color(1.0, 0.6, 0.15), Color(0.9, 0.2, 0.05, 0.0), 40, 0.35)
		var p := v.spec.shape().profile
		_flame.position = Vector3(0.0, p[9].y - 0.1, p[9].x + 0.2)
		_flame.direction = Vector3(0, 0, 1)
		_flame.spread = 8.0
		_flame.initial_velocity_min = 8.0
		_flame.initial_velocity_max = 12.0
		_flame.gravity = Vector3.ZERO
		_flame.scale_amount_min = 0.25
		_flame.scale_amount_max = 0.5
		_flame.lifetime = 0.22
		v.add_child(_flame)


func display_name() -> String:
	return NAMES[kind]


## 0..1: how ready the ability is (rocket: fuel left).
func readiness() -> float:
	if kind == Kind.ROCKET:
		return fuel
	var cd := maxf(vehicle.spec.ability_cooldown, 0.01)
	return 1.0 - clampf(cooldown / cd, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if vehicle == null:
		return
	var held := vehicle.ability_input and not vehicle.controls_locked
	var pressed := held and not _held_before
	_held_before = held
	cooldown = maxf(cooldown - delta, 0.0)
	match kind:
		Kind.ROCKET:
			var burning := held and fuel > 0.0
			if burning:
				vehicle.apply_central_force(-vehicle.global_transform.basis.z * vehicle.mass * ROCKET_ACCEL)
				fuel = maxf(fuel - delta / ROCKET_FUEL_TIME, 0.0)
			elif not held:
				fuel = minf(fuel + delta / ROCKET_REFILL_TIME, 1.0)
			_flame.emitting = burning
		Kind.HOP:
			if pressed and cooldown <= 0.0 and vehicle.grounded_count > 0:
				vehicle.linear_velocity += vehicle.global_transform.basis.y * HOP_SPEED
				cooldown = vehicle.spec.ability_cooldown
			elif held and vehicle.grounded_count == 0 and vehicle.linear_velocity.y < 0.0:
				vehicle.apply_central_force(Vector3.UP * vehicle.mass * Vehicle.GRAVITY * GLIDE_LIFT)
		Kind.KABOOM:
			if pressed and cooldown <= 0.0:
				explode()
				cooldown = vehicle.spec.ability_cooldown


## Blast every other car within BLAST_RADIUS away (harder the closer it is); bounce this car up.
func explode() -> void:
	blasts += 1
	var c := vehicle.global_position
	for n in vehicle.get_tree().get_nodes_in_group("vehicles"):
		var other := n as Vehicle
		if other == null or other == vehicle:
			continue
		var d := other.global_position - c
		var dist := d.length()
		if dist > BLAST_RADIUS:
			continue
		var flat := Vector3(d.x, 0.0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else -vehicle.global_transform.basis.z
		var k := 1.0 - dist / BLAST_RADIUS
		other.linear_velocity += flat * BLAST_SPEED * k + Vector3.UP * 8.0 * k
		other.angular_velocity += Vector3(randf_range(-3, 3), randf_range(-4, 4), randf_range(-3, 3)) * k
	vehicle.linear_velocity += Vector3.UP * 7.0
	vehicle.angular_velocity += Vector3(0, randf_range(-2, 2), 0)
	_boom_effect(c)


func _boom_effect(at: Vector3) -> void:
	var world := vehicle.get_parent()
	if world == null:
		return
	var holder := Node3D.new()
	world.add_child(holder)
	holder.global_position = at + Vector3.UP * 0.8
	var fire := _particles(Color(1.0, 0.75, 0.2), Color(0.3, 0.1, 0.05, 0.0), 70, 0.9)
	fire.one_shot = true
	fire.explosiveness = 0.95
	fire.spread = 180.0
	fire.initial_velocity_min = 6.0
	fire.initial_velocity_max = 14.0
	fire.gravity = Vector3(0, -4, 0)
	holder.add_child(fire)
	fire.emitting = true
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.7, 0.3)
	flash.light_energy = 12.0
	flash.omni_range = 25.0
	holder.add_child(flash)
	var tw := holder.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.6)
	vehicle.get_tree().create_timer(2.0).timeout.connect(holder.queue_free)


func _particles(start: Color, end: Color, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.9
	var grad := Gradient.new()
	grad.set_color(0, start)
	grad.set_color(1, end)
	p.color_ramp = grad
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = mat
	p.mesh = quad
	return p
