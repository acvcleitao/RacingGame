class_name LicenceRun
extends Node
## Runs one licence test (D-068): places the car at the start gate (held for a 3-2-1 countdown,
## then released, with a rolling start if the test has one), times the run to the finish gate, or
## to a stop inside the braking box, and fails it if the car leaves the road or hits a wall. The
## status shows in the HUD's mission text; Enter tries again once it is over.

enum State { COUNTDOWN, RUNNING, DONE }

const COUNTDOWN := 3.0
## Three or more wheels off the road this long fails the test (s).
const OFF_ROAD_TIME := 0.4
const OFF_ROAD_WHEELS := 3
## Impacts in the first moments after the start are the car settling, not a wall (s).
const IMPACT_GRACE := 0.8
## An impact this strong (speed change, m/s) counts as hitting a wall.
const WALL_HIT := 3.5

signal finished(time: float, failed: String)

var track: Track
var vehicle: Vehicle
var hud: Hud
var test: Dictionary
var mode: int = Vehicle.Mode.REALISTIC
var state := State.COUNTDOWN
var time := 0.0
var fail_reason := ""
var result_text := ""
## Distance along the track from the start gate (m), and the course length to the finish (m).
var distance := 0.0
var length := 0.0
var _start := 0
var _idx := 0
var _clock := COUNTDOWN
var _off_road := 0.0
var _moved := false


func _ready() -> void:
	var n := track.sample_count()
	_start = int(float(test["start"]) * n) % n
	var fin := int(float(test["finish"]) * n) % n
	length = float(posmod(fin - _start, n)) * Track.SPACING
	_idx = _start
	vehicle.transform = start_transform(track, test)
	vehicle.impacted.connect(_on_impact)
	# Painted marks: the finish gate, or the two edges of the braking box.
	var per := Licences.BOX * 0.5 / Track.SPACING
	if int(test["kind"]) == Licences.Kind.BRAKE:
		var a := int(round(fin - per))
		var b := int(round(fin + per))
		_mark(a, a + 1, Color(1, 1, 1, 0.95))
		_mark(a, b, Color(1, 0.85, 0.1, 0.28))
		_mark(b - 1, b, Color(1, 0.15, 0.1, 0.95))
	else:
		_mark(fin, fin + 1, Color(1, 0.85, 0.1, 0.95))
	_update_text()


## A painted strip across the road from sample i0 to i1 (the road only, not the verges).
func _mark(i0: int, i1: int, color: Color) -> void:
	var n := track.sample_count()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(i0, i1):
		var p := posmod(k, n)
		var q := posmod(k + 1, n)
		var hp := track.definition.road_width * 0.5 * track.width_scale_at(p)
		var hq := track.definition.road_width * 0.5 * track.width_scale_at(q)
		var lift := Track.LIFT + 0.05
		var pl := track.samples[p] - track.rights[p] * hp + track.ups[p] * lift
		var pr := track.samples[p] + track.rights[p] * hp + track.ups[p] * lift
		var ql := track.samples[q] - track.rights[q] * hq + track.ups[q] * lift
		var qr := track.samples[q] + track.rights[q] * hq + track.ups[q] * lift
		for v in [pl, pr, qr, pl, qr, ql]:
			st.add_vertex(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(m)


## The car's place at the start gate of a test.
static func start_transform(tr: Track, t: Dictionary) -> Transform3D:
	var n := tr.sample_count()
	var i := int(float(t["start"]) * n) % n
	var fwd := (tr.samples[(i + 1) % n] - tr.samples[i]).normalized()
	var up := tr.ups[i]
	var right := fwd.cross(up).normalized()
	return Transform3D(Basis(right, up, -fwd), tr.samples[i] + up * 0.6)


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			_clock -= delta
			# Held in place (it settles on its suspension) until the start.
			var held := vehicle.linear_velocity
			vehicle.set_assist_velocity(Vector3(0.0, minf(held.y, 0.0), 0.0))
			vehicle.angular_velocity = Vector3.ZERO
			if _clock <= 0.0:
				state = State.RUNNING
				var v0 := float(test["speed"])
				if v0 > 0.0:
					vehicle.set_assist_velocity(-vehicle.global_transform.basis.z * v0)
		State.RUNNING:
			time += delta
			_track_progress()
			_check_off_road(delta)
			if state == State.RUNNING:
				_check_finish()
	_update_text()


func _track_progress() -> void:
	var n := track.sample_count()
	_idx = track.nearest_index(vehicle.global_position, _idx)
	var d := float(posmod(_idx - _start, n)) * Track.SPACING
	# Ignore a jump to the far end of the lap when the car rolls back behind the start gate.
	if d > length + 60.0 and distance < 60.0:
		d = 0.0
	distance = d
	if distance > 5.0:
		_moved = true


func _check_off_road(delta: float) -> void:
	var off := 0
	for w in vehicle.wheels:
		if w.grounded and Surface.is_offroad(w.surface):
			off += 1
	_off_road = _off_road + delta if off >= OFF_ROAD_WHEELS else 0.0
	if _off_road >= OFF_ROAD_TIME:
		_fail("off the road")


func _on_impact(strength: float) -> void:
	if state == State.RUNNING and time > IMPACT_GRACE and strength >= WALL_HIT:
		_fail("hit the wall")


func _check_finish() -> void:
	var speed := vehicle.linear_velocity.length()
	if int(test["kind"]) == Licences.Kind.SECTOR:
		if distance >= length:
			_succeed()
		return
	var box_start := length - Licences.BOX * 0.5
	var box_end := length + Licences.BOX * 0.5
	if distance > box_end + 1.0:
		_fail("overshot the box")
	elif speed < 0.3 and _moved and time > 1.0:
		if distance >= box_start:
			_succeed()
		else:
			_fail("stopped short of the box")


func _succeed() -> void:
	state = State.DONE
	var medal := Licences.medal_for(test, mode, time)
	result_text = "%s   %s" % [LapTimer.format_time(time), Missions.MEDAL_NAMES[medal].to_upper() if medal > Missions.NONE else "No medal"]
	finished.emit(time, "")


func _fail(reason: String) -> void:
	if state != State.RUNNING:
		return
	state = State.DONE
	fail_reason = reason
	result_text = "FAILED: " + reason
	finished.emit(0.0, reason)


func _update_text() -> void:
	if hud == null:
		return
	var tg := Licences.targets(test, mode)
	var head := "%s  ·  %s" % [Licences.LICENCE_NAMES[test["licence"]], test["title"]]
	var line := ""
	match state:
		State.COUNTDOWN:
			line = "Get ready... %d" % ceili(_clock)
		State.RUNNING:
			line = "Time %s   ·   %d m to go" % [LapTimer.format_time(time), maxi(int(length - distance), 0)]
		State.DONE:
			line = result_text + "\nEnter: try again   ·   Esc: menu"
	hud.mission_text = "%s\n%s\nGold %s   Silver %s   Bronze %s" % [head, line,
		LapTimer.format_time(tg[2]), LapTimer.format_time(tg[1]), LapTimer.format_time(tg[0])]


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DONE and (event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_ENTER)):
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
