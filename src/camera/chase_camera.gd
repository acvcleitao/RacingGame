class_name ChaseCamera
extends Camera3D
## Follows a vehicle. Views: far chase, near chase, bumper.

enum View { CHASE_FAR, CHASE_NEAR, BUMPER }

const VIEW_NAMES := ["Chase (far)", "Chase (near)", "Bumper"]

var target: Vehicle
var view: View = View.CHASE_FAR
var _cam_fwd: Vector3 = Vector3.FORWARD


func cycle_view() -> void:
	view = ((view + 1) % View.size()) as View


func view_name() -> String:
	return VIEW_NAMES[view]


func snap() -> void:
	if target:
		_cam_fwd = _flat_forward(target.global_transform)


func _ready() -> void:
	near = 0.1
	far = 2000.0
	snap()


func _process(delta: float) -> void:
	if target == null:
		return
	var xf := target.get_global_transform_interpolated()
	var speed := target.linear_velocity.length()
	fov = lerpf(70.0, 85.0, clampf(speed / 70.0, 0.0, 1.0))
	if view == View.BUMPER:
		global_transform = xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.85, -0.6))
		_shake()
		return
	var dist := 7.0 if view == View.CHASE_FAR else 4.8
	var height := 2.3 if view == View.CHASE_FAR else 1.6
	var fwd := _flat_forward(xf)
	_cam_fwd = _cam_fwd.slerp(fwd, 1.0 - exp(-delta * 4.0)).normalized()
	var pos := xf.origin - _cam_fwd * dist + Vector3.UP * height
	global_position = pos
	look_at(xf.origin + Vector3.UP * 0.9 + _cam_fwd * 2.0, Vector3.UP)
	_shake()


## Earthquakes and eruptions shake the camera (Hazards.shake).
func _shake() -> void:
	var k := Hazards.shake
	if k <= 0.001:
		return
	global_position += Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 0.12 * k
	rotate_object_local(Vector3.FORWARD, randf_range(-1.0, 1.0) * 0.012 * k)


static func _flat_forward(xf: Transform3D) -> Vector3:
	var f := -xf.basis.z
	f.y = 0.0
	if f.length() < 0.05:
		return Vector3.FORWARD
	return f.normalized()
