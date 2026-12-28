class_name AutoDriver
extends Node
## Computer driver: follows the track's racing line at grip-limited speeds, plans braking for the
## corners ahead, avoids and overtakes other cars, and recovers when stuck. Drives AI opponents in
## races (M5) and is also the automated play-test driver used by the test suite (D-012).

## Difficulty presets: fraction of the theoretical cornering speed each level aims for.
const DIFFICULTY_PACE := [0.8, 0.87, 0.94]

var vehicle: Vehicle
var track: Track
## Other cars to avoid (may include `vehicle` itself; it is skipped).
var opponents: Array[Vehicle] = []
## When false the driver leaves the controls alone (e.g. during the start countdown).
var enabled: bool = true
## Follow the racing line (true) or the centre line (false).
var use_racing_line: bool = true
## Fraction of the theoretical cornering speed to aim for (lower = more cautious).
var pace: float = 0.85
## Assumed braking deceleration (m/s²) when planning for upcoming corners.
var brake_decel: float = 7.0
## Seconds to wait after being enabled before driving off (reaction time at the start).
var start_delay: float = 0.0
## Rubber banding from the race: scales target speeds (below 1 = ease off, above 1 = push).
var rubber: float = 1.0

signal respawned

var target_speed: float = 0.0
var respawns: int = 0
var _index: int = -1
var _stuck_time: float = 0.0
var _avoid: float = 0.0
var _pass_target: Vehicle
var _pass_left: bool = false
var _profile: PackedFloat32Array = PackedFloat32Array()
var _profile_key: String = ""


func set_difficulty(level: int, variation: float = 0.0) -> void:
	pace = DIFFICULTY_PACE[clampi(level, 0, DIFFICULTY_PACE.size() - 1)] + variation


func _physics_process(delta: float) -> void:
	if vehicle == null or track == null:
		return
	if not enabled:
		_stuck_time = 0.0
		return
	if start_delay > 0.0:
		start_delay -= delta
		vehicle.throttle_input = 0.0
		vehicle.brake_input = 0.0
		return
	var key := "%d_%.3f_%.3f_%s_%.2f" % [vehicle.mode, vehicle.tuning.grip, pace, use_racing_line, Vehicle.weather_grip]
	if key != _profile_key:
		_build_profile()
		_profile_key = key

	var n := track.sample_count()
	_index = track.nearest_index(vehicle.global_position, _index)
	var speed := vehicle.linear_velocity.length()

	# Recovery: if stuck (crashed into a wall, upside down), respawn on the track like the reset key.
	var upside_down := vehicle.global_transform.basis.y.y < 0.2
	_stuck_time = _stuck_time + delta if (speed < 1.5 or upside_down) else 0.0
	if _stuck_time > 2.5:
		_respawn()
		return

	var road_limit := track.definition.road_width * 0.5 * track.width_scale_at(_index) - 1.2
	# Steering: aim at a point ahead on the line, shifted sideways to avoid traffic.
	var ahead_m := 8.0 + speed * 0.45
	var j := (_index + int(ahead_m / Track.SPACING)) % n
	var follow_speed := _traffic(speed, delta, _line_offset(j))
	var offset := clampf(_line_offset(j) + _avoid, -road_limit, road_limit)
	var aim := track.samples[j] + track.rights[j] * offset
	var local := vehicle.global_transform.affine_inverse() * aim
	var angle := atan2(local.x, -local.z)
	vehicle.steer_input = clampf(angle * 3.0, -1.0, 1.0)

	target_speed = minf(_profile[(_index + 1) % n] * rubber, follow_speed)
	if speed < target_speed - 0.5:
		vehicle.throttle_input = 1.0
		vehicle.brake_input = 0.0
	elif speed > target_speed + 1.5:
		vehicle.throttle_input = 0.0
		vehicle.brake_input = 1.0 if speed > target_speed + 4.0 else clampf((speed - target_speed) / 4.0, 0.3, 1.0)
	else:
		vehicle.throttle_input = 0.3
		vehicle.brake_input = 0.0
	vehicle.handbrake_input = 0.0


func _line_offset(i: int) -> float:
	return track.racing_line().offsets[i] if use_racing_line else 0.0


## Target speed at every sample: cornering limit, then a backward pass so braking starts in time.
func _build_profile() -> void:
	var n := track.sample_count()
	var line := track.racing_line()
	var realistic := vehicle.mode == Vehicle.Mode.REALISTIC
	var road_grip := Surface.grip(track.definition.road_surface)
	var grip := vehicle.tuning.grip * Vehicle.GRAVITY * (0.82 if realistic else 1.0) * pace * Vehicle.weather_grip * road_grip
	var decel := brake_decel * (0.7 if realistic else 1.0) * road_grip
	_profile.resize(n)
	for i in n:
		var kappa := maxf(line.curvature[i] if use_racing_line else track.curvature[i], 0.0005)
		_profile[i] = minf(sqrt(grip / kappa), 95.0)
	for _round in 2:
		for k in range(n - 1, -1, -1):
			var nxt := _profile[(k + 1) % n]
			var ds := line.step[k] if use_racing_line else Track.SPACING
			_profile[k] = minf(_profile[k], sqrt(nxt * nxt + 2.0 * decel * ds))


## Looks at nearby cars: steers around slower cars ahead (choosing the side with more room), keeps
## clear of cars alongside, and returns a speed cap that prevents running into the car in front.
## Avoidance picks an absolute position across the road, converted to a shift from the racing line
## at the steering point (`aim_line_off`), where the line may be somewhere else entirely.
func _traffic(speed: float, delta: float, aim_line_off: float) -> float:
	var follow := INF
	var abs_target := NAN
	var push := 0.0
	var pos := vehicle.global_position
	var fwd := -vehicle.global_transform.basis.z
	var right := track.rights[_index]
	var my_lat := track.lateral_offset(pos, _index)
	var my_lat_v := vehicle.linear_velocity.dot(right)
	var road_limit := track.definition.road_width * 0.5 * track.width_scale_at(_index) - 1.2
	var line_off := _line_offset(_index)
	var nearest_ahead := INF
	# Cars alongside fence off part of the road: stay a car width plus air away from them.
	var lat_min := -INF
	var lat_max := INF
	for o in opponents:
		if o == vehicle or not is_instance_valid(o):
			continue
		var rel := o.global_position - pos
		if rel.length_squared() > 50.0 * 50.0:
			continue
		var along := rel.dot(fwd)
		var o_lat := track.lateral_offset(o.global_position, _index)
		var side := o_lat - my_lat
		# Where the other car will be relative to us shortly, so cars drifting across are seen early.
		var side_soon := side + (o.linear_velocity.dot(right) - my_lat_v) * 0.6
		var crossing := signf(side) != signf(side_soon) and absf(side) < 5.0
		var in_path := minf(absf(side), absf(side_soon)) < 2.3 or crossing
		var o_speed := o.linear_velocity.dot(fwd)
		if along > 0.0 and along < 32.0 and in_path:
			if along < nearest_ahead and (speed > o_speed - 0.5 or along < 10.0):
				nearest_ahead = along
				var pass_left := o_lat - 3.8
				var pass_right := o_lat + 3.8
				var left_ok := pass_left >= -road_limit
				var right_ok := pass_right <= road_limit
				if left_ok or right_ok:
					# Keep the side chosen for this car while it stays possible (no flip-flopping).
					var go_left := left_ok and (not right_ok or absf(pass_left - line_off) < absf(pass_right - line_off))
					if _pass_target == o and ((_pass_left and left_ok) or (not _pass_left and right_ok)):
						go_left = _pass_left
					_pass_target = o
					_pass_left = go_left
					abs_target = pass_left if go_left else pass_right
			# Only when the cars really overlap: never arrive closer than ~6 m (centre to centre) faster
			# than the car in front — allow only the closing speed gentle braking could still cancel.
			if minf(absf(side), absf(side_soon)) < 2.6 or crossing:
				var gap := along - 6.0
				var ahead_speed := maxf(o_speed, 0.0)
				var safe := sqrt(ahead_speed * ahead_speed + 2.0 * 4.0 * maxf(gap, 0.0))
				if gap <= 0.0:
					safe = maxf(ahead_speed - 2.0, 0.0)
				follow = minf(follow, safe)
		if absf(along) < 7.5 and absf(side) < 4.6:
			if side > 0.0:
				lat_max = minf(lat_max, o_lat - 3.6)
			else:
				lat_min = maxf(lat_min, o_lat + 3.6)
		# Overlapping lengthwise (alongside, slightly ahead or behind): keep a car's width of air.
		if absf(along) < 6.5 and absf(side) < 3.6:
			push += -signf(side) * (3.6 - absf(side)) * 1.5
			if along > -1.0 and absf(side) < 2.2:
				follow = minf(follow, maxf(o_speed - 1.5, 0.0))
	var want := 0.0
	var fenced := lat_min > -INF or lat_max < INF
	if not is_nan(abs_target) or push != 0.0 or fenced:
		var base := aim_line_off
		if not is_nan(abs_target):
			base = abs_target
		elif push != 0.0:
			base = my_lat
		if lat_min <= lat_max:
			base = clampf(base, lat_min, lat_max)
		want = clampf(base + push, -road_limit, road_limit) - aim_line_off
	_avoid = move_toward(_avoid, clampf(want, -2.0 * road_limit, 2.0 * road_limit), 4.0 * delta)
	return follow


func _respawn() -> void:
	_stuck_time = 0.0
	respawns += 1
	var xf := track.reset_transform_near(vehicle.global_position, vehicle.global_transform.basis)
	var idx := track.nearest_index(xf.origin)
	for o in opponents:
		if o != vehicle and is_instance_valid(o) and o.global_position.distance_to(xf.origin) < 5.0:
			var o_lat := track.lateral_offset(o.global_position, idx)
			xf.origin += track.rights[idx] * (3.5 if o_lat < 0.0 else -3.5)
			break
	vehicle.reset_to(xf)
	_avoid = 0.0
	respawned.emit()
