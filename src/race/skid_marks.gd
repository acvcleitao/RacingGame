class_name SkidMarks
extends MultiMeshInstance3D
## Tyre marks left on the ground by every car: each wheel that slides, spins, drifts or brakes hard
## lays dark quads behind it. All marks are one batch of flat quads (a fixed-size ring buffer, so the
## oldest are reused only after a very long race), and they stay for the whole race.

const CAPACITY := 20000
const MIN_SEGMENT := 0.7
const MAX_SEGMENT := 3.0
const WIDTH := 0.24
## Below this intensity a wheel leaves no mark.
const THRESHOLD := 0.15

## The marks layer of the running scene (vehicles report to it if it exists).
static var current: SkidMarks

## Mark count laid so far (also read by the tests).
var laid: int = 0
var _next: int = 0
## Per wheel: last mark point (Vector3), or absent when the wheel is not marking.
var _last: Dictionary = {}


func _ready() -> void:
	current = self
	var quad := PlaneMesh.new()
	quad.size = Vector2(1, 1)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = CAPACITY
	mm.visible_instance_count = 0
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-3000, -200, -3000), Vector3(6000, 800, 6000))


func _exit_tree() -> void:
	if current == self:
		current = null


## Called by a vehicle every physics step for each wheel, with how hard it is marking (0..1).
func report(wheel: Wheel, intensity: float) -> void:
	if not wheel.grounded or intensity < THRESHOLD:
		_last.erase(wheel)
		return
	var p := wheel.contact_point
	if not _last.has(wheel):
		_last[wheel] = p
		return
	var from: Vector3 = _last[wheel]
	var seg := p - from
	var length := seg.length()
	if length < MIN_SEGMENT:
		return
	_last[wheel] = p
	if length > MAX_SEGMENT:
		return
	var n := wheel.contact_normal
	var dir := (seg - n * seg.dot(n)).normalized()
	var right := dir.cross(n).normalized()
	var xf := Transform3D(Basis(right * WIDTH, n, -dir * (length + 0.05)), (from + p) * 0.5 + n * 0.035)
	multimesh.set_instance_transform(_next, xf)
	multimesh.set_instance_color(_next, Color(0.04, 0.04, 0.045, clampf(intensity, 0.0, 1.0) * 0.55))
	_next = (_next + 1) % CAPACITY
	laid += 1
	multimesh.visible_instance_count = mini(laid, CAPACITY)
