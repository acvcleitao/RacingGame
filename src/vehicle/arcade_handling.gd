class_name ArcadeHandling
extends HandlingModel
## Exaggerated, forgiving handling: hold-to-drift, stability assist, extra grip/downforce, air control.
##
## Drifting works like kart racers: hold the drift button (handbrake) while steering above a minimum
## speed and the car slides in that direction for as long as the button is held. Steering into the
## drift tightens the arc, steering away widens it. Releasing the button straightens the car and
## gives a small speed boost that grows with the length of the drift.

## Drift direction: +1 right, -1 left.
var drift_dir: float = 0.0
## Seconds the current drift has lasted (or the last one, right after it ended).
var drift_time: float = 0.0
var _boost_left: float = 0.0
var _prev_beta: float = 0.0
var _air_time: float = 0.0


func mode_name() -> String:
	return "Arcade"


func lateral_grip_mult(wheel: Wheel) -> float:
	var m := super.lateral_grip_mult(wheel)
	if is_drifting:
		m *= tuning.drift_rear_grip
	return m


## In Arcade the handbrake button is the drift button, so above drift speed it does not brake.
func handbrake_mult(v: Vehicle) -> float:
	if tuning.drift_enabled and v.linear_velocity.length() > tuning.drift_min_speed:
		return 0.0
	return 1.0


## 0..1: how far into the drift the stick is pushed (0 = away from it, 1 = into it).
func drift_tighten(v: Vehicle) -> float:
	return clampf((v.steer_input * drift_dir + 1.0) * 0.5, 0.0, 1.0)


func pre_step(v: Vehicle, delta: float) -> void:
	if not tuning.drift_enabled:
		is_drifting = false
		return
	var speed := v.linear_velocity.length()
	var held := v.handbrake_input > 0.5
	if not is_drifting:
		if held and absf(v.steer_input) > 0.2 and speed > tuning.drift_min_speed and v.grounded_count >= 2 \
				and v.crash_timer <= 0.0:
			is_drifting = true
			drift_dir = signf(v.steer_input)
			drift_time = 0.0
	else:
		drift_time += delta
		if not held or speed < tuning.drift_min_speed * 0.6 or v.crash_timer > 0.0:
			_end_drift(v, held)
		elif v.grounded_count == 0 and drift_time > 0.2:
			_end_drift(v, true)


func _end_drift(v: Vehicle, cancelled: bool) -> void:
	is_drifting = false
	if cancelled:
		return
	# Straighten the path towards where the car points (the kart-style "slingshot") and boost.
	var up := v.global_transform.basis.y
	var beta := v.body_slip_angle()
	var vel := v.linear_velocity
	v.set_assist_velocity(vel.rotated(up, beta * 0.5))
	var av := v.angular_velocity
	v.angular_velocity = av - up * av.dot(up) * 0.7
	var charge := clampf((drift_time - 0.6) / 1.9, 0.0, 1.0)
	_boost_left = tuning.drift_boost * charge


func post_step(v: Vehicle, delta: float) -> void:
	var basis := v.global_transform.basis
	var up := basis.y
	var inertia := v.yaw_inertia
	if v.grounded_count == 0:
		if tuning.extra_gravity > 0.0:
			v.apply_central_force(Vector3.DOWN * tuning.extra_gravity * v.mass)
		_air_time += delta
		if v.crash_timer <= 0.0:
			_air_control(v, basis)
		return
	if _air_time > 0.3 and tuning.landing_assist > 0.0 and v.crash_timer <= 0.0:
		var vel_up := v.linear_velocity.dot(up)
		var limit := -tuning.landing_assist
		if vel_up < limit:
			v.set_assist_velocity(v.linear_velocity - up * (vel_up - limit))
		v.angular_velocity -= basis.x * v.angular_velocity.dot(basis.x) * 0.5
	_air_time = 0.0

	if _boost_left > 0.0:
		var dv := minf(_boost_left, 10.0 * delta)
		_boost_left -= dv
		v.set_assist_velocity(v.linear_velocity - basis.z * dv)

	var beta := v.body_slip_angle()
	var beta_rate := (beta - _prev_beta) / delta
	_prev_beta = beta
	if is_drifting:
		_drift_step(v, delta, up, beta)
	elif tuning.stability_assist > 0.0 and v.crash_timer <= 0.0:
		var limit := deg_to_rad(8.0)
		if absf(beta) > limit and v.linear_velocity.length() > 5.0:
			var corr := -signf(beta) * (absf(beta) - limit) * tuning.stability_assist - beta_rate * 0.5
			v.apply_torque(up * corr * inertia)


## Carves the drift arc directly: the travel direction turns at the chosen radius and the body is
## held at the drift angle relative to it.
func _drift_step(v: Vehicle, delta: float, up: Vector3, beta: float) -> void:
	var k := drift_tighten(v)
	var vel := v.linear_velocity
	var vert := up * vel.dot(up)
	var flat := vel - vert
	var spd := flat.length()
	if spd < 1.0:
		return
	var radius := lerpf(tuning.drift_wide_radius, tuning.drift_tight_radius, k)
	var max_lat := Vehicle.GRAVITY * 1.9
	var ramp := smoothstep(0.0, 0.45, drift_time)
	var turn_rate := minf(spd / radius, max_lat / spd) * lerpf(0.35, 1.0, ramp)
	var yaw := -drift_dir * turn_rate
	flat = flat.rotated(up, yaw * delta)
	# Sliding scrubs a little speed; throttle pushes back (drift_speed_retention).
	var push := tuning.drift_speed_retention * Vehicle.GRAVITY * 0.35 * v.eff_throttle
	var scrub := Vehicle.GRAVITY * 0.15 * sin(absf(beta))
	flat = flat.normalized() * maxf(spd + (push - scrub) * delta, 0.0)
	v.set_assist_velocity(flat + vert)

	var angle := deg_to_rad(lerpf(tuning.drift_min_angle_deg, tuning.drift_max_angle_deg, k))
	var target := -drift_dir * angle
	var want_rate := yaw + (target - beta) * tuning.drift_yaw_assist * 2.8
	var av := v.angular_velocity
	var cur := av.dot(up)
	v.angular_velocity = av + up * (want_rate - cur) * (1.0 - exp(-delta * 11.0))


func _air_control(v: Vehicle, basis: Basis) -> void:
	if tuning.air_control <= 0.0:
		return
	var inertia := v.yaw_inertia
	var torque := basis.y * -v.steer_input * tuning.air_control
	# Line the car up with the ground below so it lands on its wheels.
	var target_up := Vector3.UP
	var space := v.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(v.global_position, v.global_position + Vector3.DOWN * 40.0)
	query.exclude = [v.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		target_up = hit.normal
	var level_axis := basis.y.cross(target_up)
	torque += level_axis * 4.0 - v.angular_velocity * 1.5
	v.apply_torque(torque * inertia)


func steer_limit(v: Vehicle, speed: float) -> float:
	if is_drifting:
		return deg_to_rad(tuning.max_steer_deg) * 0.5
	return super.steer_limit(v, speed)
