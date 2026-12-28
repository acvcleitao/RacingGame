class_name BrakingGuide
extends Node3D
## On-track braking guide (D-068): before each corner that needs real braking, chevrons painted on
## the racing line mark where to brake: two yellow ones counting down and a red one at the braking
## point. The points come from the same plan the AI uses: corner speeds from the car's grip, a
## braking pass back from each corner and an acceleration pass out of it; a braking point is where
## the planned speed stops rising and starts falling. Shown in both modes when the option is on
## (GameSettings.braking_guide). Rebuilt when the car's grip changes (mode switch).

const PACE := 0.92
const BRAKE_DECEL := 6.5
## Speed lost in the braking zone below which no marker is placed (m/s, ~30 km/h).
const MIN_DROP := 8.0
## Distance of the yellow countdown chevrons before the braking point (m).
const COUNTDOWN := [40.0, 20.0]
const RED := Color(0.95, 0.08, 0.05)
const YELLOW := Color(1.0, 0.8, 0.1)

var track: Track
var vehicle: Vehicle
## Track samples of the braking points (read by the tests).
var brake_points: PackedInt32Array = PackedInt32Array()
## Planned speed at every sample (m/s).
var planned: PackedFloat32Array = PackedFloat32Array()
var _mmi: MultiMeshInstance3D
var _key := ""


func _process(_delta: float) -> void:
	if track == null or vehicle == null:
		return
	visible = GameSettings.braking_guide
	if not visible:
		return
	var key := "%.3f_%d" % [vehicle.tuning.grip, vehicle.mode]
	if key != _key:
		_key = key
		rebuild()


## Recomputes the braking points for the car's grip and power and places the chevrons.
func rebuild() -> void:
	var n := track.sample_count()
	var line := track.racing_line()
	var grip := vehicle.tuning.grip * Vehicle.GRAVITY * 0.82 * PACE
	var accel := clampf(vehicle.spec.peak_power_hp() * 745.7 / maxf(vehicle.spec.mass, 500.0) / 25.0, 2.0, 7.0)
	var corner := PackedFloat32Array()
	corner.resize(n)
	for i in n:
		corner[i] = minf(sqrt(grip / maxf(line.curvature[i], 0.0005)), 90.0)
	var brake := corner.duplicate()
	for _r in 2:
		for k in range(n - 1, -1, -1):
			var nxt := brake[(k + 1) % n]
			brake[k] = minf(brake[k], sqrt(nxt * nxt + 2.0 * BRAKE_DECEL * line.step[k]))
	var plan := brake.duplicate()
	var power := vehicle.spec.peak_power_hp() * 745.7 * 0.75
	var mass := maxf(vehicle.spec.mass, 500.0)
	for _r in 2:
		for k in n:
			var prv := plan[(k - 1 + n) % n]
			# Power-limited acceleration: strong off the corner, fading with speed (a = P / (m v)).
			var a := clampf(power / (mass * maxf(prv, 8.0)), 0.3, accel)
			plan[k] = minf(plan[k], sqrt(prv * prv + 2.0 * a * line.step[(k - 1 + n) % n]))
	planned = plan
	brake_points = PackedInt32Array()
	var k := 0
	while k < n:
		var prev := plan[(k - 1 + n) % n]
		var nxt := plan[(k + 1) % n]
		# A local top speed: the braking for the next corner starts here.
		if plan[k] >= prev and nxt <= plan[k]:
			var low := plan[k]
			var j := k
			var steps := 0
			while steps < n and plan[(j + 1) % n] <= plan[j % n] + 0.01:
				j += 1
				steps += 1
				low = minf(low, plan[j % n])
			if plan[k] - low >= MIN_DROP:
				brake_points.append(k)
			k += maxi(steps, 1)
		else:
			k += 1
	_place(line)


func _place(line: RacingLine) -> void:
	if _mmi:
		_mmi.queue_free()
	var n := track.sample_count()
	var marks: Array = []
	for bp in brake_points:
		marks.append([bp, RED, 1.0])
		# Walk back along the line and drop the countdown chevrons (nearest first).
		var targets: Array = COUNTDOWN.duplicate()
		targets.sort()
		var back := 0.0
		var i := bp
		var c := 0
		while c < targets.size() and back < 200.0:
			i = (i - 1 + n) % n
			back += line.step[i]
			if back >= float(targets[c]):
				marks.append([i, YELLOW, 0.8])
				c += 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _chevron()
	mm.instance_count = marks.size()
	for m in marks.size():
		var i: int = marks[m][0]
		var up := track.ups[i]
		var fwd := (line.points[(i + 1) % n] - line.points[i]).normalized()
		fwd = (fwd - up * fwd.dot(up)).normalized()
		var right := fwd.cross(up).normalized()
		var s: float = marks[m][2]
		var pos := line.points[i] + up * (Track.LIFT + 0.06)
		mm.set_instance_transform(m, Transform3D(Basis(right * s, up, -fwd * s), pos))
		mm.set_instance_color(m, marks[m][1])
		mm.set_instance_custom_data(m, Color(0, 0, 0, 0))
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Chevrons"
	_mmi.multimesh = mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mmi)


## A flat chevron pointing along -Z (the driving direction), 4.8 m wide and 3.2 m long so it reads
## from the chase camera well before the braking point.
static func _chevron() -> ArrayMesh:
	var w := 2.4
	var d := 3.2
	var t := 1.1
	var tip := Vector3(0, 0, -d * 0.5)
	var tip_in := Vector3(0, 0, -d * 0.5 + t)
	var lo := Vector3(-w, 0, d * 0.5)
	var lo_in := Vector3(-w + t * 0.9, 0, d * 0.5)
	var ro := Vector3(w, 0, d * 0.5)
	var ro_in := Vector3(w - t * 0.9, 0, d * 0.5)
	var v := PackedVector3Array([tip, lo, lo_in, tip, lo_in, tip_in, tip, ro_in, ro, tip, tip_in, ro_in])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	var normals := PackedVector3Array()
	for _i in v.size():
		normals.append(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var cols := PackedColorArray()
	for _i in v.size():
		cols.append(Color(1, 1, 1, 1))
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Same unshaded instance-colour shader as the driving line's dashes.
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/race/driving_line.gdshader")
	mesh.surface_set_material(0, mat)
	return mesh
