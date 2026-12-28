class_name Wheel
extends Node3D
## One wheel: raycast suspension and tyre state. Positioned at the suspension mount point.

var is_front: bool = true
var is_left: bool = true
var radius: float = 0.32
var rest_length: float = 0.25
var spring: float = 30000.0
var damper: float = 2400.0

var steer_angle: float = 0.0
var grounded: bool = false
var compression: float = 0.0
var prev_compression: float = 0.0
var contact_point: Vector3 = Vector3.ZERO
var contact_normal: Vector3 = Vector3.UP
var susp_force: float = 0.0
var load: float = 0.0
var slip_angle: float = 0.0
var long_force: float = 0.0
var lat_force: float = 0.0
var spinning: bool = false
var spin_excess: float = 0.0
var surface: String = "tarmac"
var sliding: bool = false
var spin_angle: float = 0.0
## Joke part (D-072): a square tyre; its rolling radius changes as it turns, so the car thumps.
var square: bool = false
## How hard the tyre is marking the road this step (0..1), for skid marks.
var mark: float = 0.0
var visual: Node3D


func cast(space: PhysicsDirectSpaceState3D, up: Vector3, exclude: Array[RID]) -> void:
	var from := global_position
	var r := radius
	if square:
		var phi := fposmod(spin_angle, PI * 0.5) - PI * 0.25
		r = radius * 0.884 / cos(phi)
	var to := from - up * (rest_length + r)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	var was_grounded := grounded
	if hit.is_empty():
		grounded = false
		compression = 0.0
		prev_compression = 0.0
		return
	grounded = true
	contact_point = hit.position
	contact_normal = hit.normal
	surface = Surface.of_collider(hit.collider)
	compression = rest_length + r - from.distance_to(contact_point)
	if not was_grounded:
		prev_compression = compression


func spring_force(delta: float) -> float:
	if not grounded:
		return 0.0
	var velocity := (compression - prev_compression) / delta
	prev_compression = compression
	var f := spring * compression + damper * velocity
	var bump_start := rest_length * 0.9
	if compression > bump_start:
		f += (compression - bump_start) * spring * 10.0
	return maxf(f, 0.0)


func suspension_length() -> float:
	if not grounded:
		return rest_length
	return clampf(rest_length - compression, 0.0, rest_length)
