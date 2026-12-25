class_name DrivingLine
extends Node3D
## Realistic-mode driving guide: a dashed line painted along the racing line. Each dash compares the
## car's current speed with the highest speed at which it could still brake in time for that point
## (corner limits plus a braking pass, like the AI's speed plan). Dashes are blue where the car's
## speed is fine and blend to red where it is too fast, glowing brighter the harder the car would
## need to brake, and turn back to blue as the car slows.
## Shown only in Realistic mode and only when the option is on (GameSettings.driving_line).

const DASH_LENGTH := 1.8
const DASH_WIDTH := 0.42
## Every n-th track sample gets a dash (samples are Track.SPACING apart).
const DASH_EVERY := 2
## Planning assumptions for the player's car: share of the grip limit and braking deceleration.
const PACE := 0.92
const BRAKE_DECEL := 6.5
## Speed ratio (current / allowed) where the dash starts turning red, and where it is fully red.
const WARN_FROM := 0.97
const WARN_FULL := 1.15
const BLUE := Color(0.0, 0.25, 1.0)
const RED := Color(1.0, 0.04, 0.02)
## Speed ratio where the red reaches full glow (the dash brightens from WARN_FROM up to here).
const WARN_HOT := 1.6


var track: Track
var vehicle: Vehicle

## Current colour of every dash (also read by the tests).
var colors: PackedColorArray = PackedColorArray()
## Current glow of every dash, 0..1 (how hard the car would need to brake).
var glow: PackedFloat32Array = PackedFloat32Array()
var _mm: MultiMesh
var _dash_index: PackedInt32Array = PackedInt32Array()
var _allowed: PackedFloat32Array = PackedFloat32Array()
var _profile_key: String = ""


func _ready() -> void:
	var line := track.racing_line()
	var n := track.sample_count()
	var quad := PlaneMesh.new()
	quad.size = Vector2(DASH_WIDTH, DASH_LENGTH)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/race/driving_line.gdshader")
	quad.material = mat
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = quad
	for i in range(0, n, DASH_EVERY):
		_dash_index.append(i)
	_mm.instance_count = _dash_index.size()
	colors.resize(_dash_index.size())
	glow.resize(_dash_index.size())
	for d in _dash_index.size():
		var i := _dash_index[d]
		var up := track.ups[i]
		var fwd := (line.points[(i + 1) % n] - line.points[i]).normalized()
		fwd = (fwd - up * fwd.dot(up)).normalized()
		var right := fwd.cross(up).normalized()
		var pos := line.points[i] + up * (Track.LIFT + 0.05)
		_mm.set_instance_transform(d, Transform3D(Basis(right, up, -fwd), pos))
		_mm.set_instance_color(d, BLUE)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Dashes"
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _process(_delta: float) -> void:
	if track == null or vehicle == null:
		return
	visible = GameSettings.driving_line and vehicle.mode == Vehicle.Mode.REALISTIC
	if not visible:
		return
	var key := "%.3f_%d" % [vehicle.tuning.grip, vehicle.mode]
	if key != _profile_key:
		_build_allowed()
		_profile_key = key
	var speed := vehicle.linear_velocity.length()
	for d in _dash_index.size():
		var allowed := _allowed[_dash_index[d]]
		var ratio := speed / allowed
		var k := clampf((ratio - WARN_FROM) / (WARN_FULL - WARN_FROM), 0.0, 1.0)
		var hot := clampf((ratio - WARN_FROM) / (WARN_HOT - WARN_FROM), 0.0, 1.0)
		var c := BLUE.lerp(RED, k)
		c.a = 1.0
		colors[d] = c
		_mm.set_instance_color(d, c)
		_mm.set_instance_custom_data(d, Color(hot, 0.0, 0.0, 0.0))
		glow[d] = hot


## Highest speed at each sample from which the car can still slow down for every corner ahead.
func _build_allowed() -> void:
	var n := track.sample_count()
	var line := track.racing_line()
	var grip := vehicle.tuning.grip * Vehicle.GRAVITY * 0.82 * PACE
	_allowed.resize(n)
	for i in n:
		_allowed[i] = minf(sqrt(grip / maxf(line.curvature[i], 0.0005)), 95.0)
	for _round in 2:
		for k in range(n - 1, -1, -1):
			var nxt := _allowed[(k + 1) % n]
			_allowed[k] = minf(_allowed[k], sqrt(nxt * nxt + 2.0 * BRAKE_DECEL * line.step[k]))
