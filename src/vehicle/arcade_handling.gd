class_name ArcadeHandling
extends HandlingModel
## Exaggerated, forgiving handling: drift system, stability assist, extra grip/downforce, air control.

var _exit_timer: float = 0.0
var _prev_beta: float = 0.0
var _drift_intensity: float = 0.0


func mode_name() -> String:
	return "Arcade"


func lateral_grip_mult(wheel: Wheel) -> float:
	var m := super.lateral_grip_mult(wheel)
	if is_drifting and not wheel.is_front:
		m *= lerpf(1.0, tuning.drift_rear_grip, _drift_intensity)
	return m


func pre_step(v: Vehicle, delta: float) -> void:
	_drift_intensity = clampf(absf(v.steer_input) * 1.5 + v.handbrake_input, 0.0, 1.0)
	if not tuning.drift_enabled:
		is_drifting = false
		return
	var speed := v.linear_velocity.length()
	var beta := absf(v.body_slip_angle())
	if not is_drifting:
		_exit_timer = 0.0
		if speed > tuning.drift_min_speed and v.grounded_count >= 2:
			var flick := v.handbrake_input > 0.5 and absf(v.steer_input) > 0.2
			var power_slide := beta > deg_to_rad(20.0) and v.eff_throttle > 0.5 and absf(v.steer_input) > 0.3
			if flick or power_slide:
				is_drifting = true
	else:
		if speed < tuning.drift_min_speed * 0.6 or v.grounded_count == 0:
			is_drifting = false
		elif beta < deg_to_rad(tuning.drift_exit_angle_deg) and v.handbrake_input < 0.1:
			_exit_timer += delta
			if _exit_timer > 0.25:
				is_drifting = false
		else:
			_exit_timer = 0.0


func post_step(v: Vehicle, delta: float) -> void:
	var basis := v.global_transform.basis
	var up := basis.y
	var inertia := v.yaw_inertia
	if tuning.extra_gravity > 0.0:
		v.apply_central_force(Vector3.DOWN * tuning.extra_gravity * v.mass)

	if v.grounded_count == 0:
		_air_control(v, basis)
		return

	var beta := v.body_slip_angle()
	var beta_rate := (beta - _prev_beta) / delta
	_prev_beta = beta
	if is_drifting:
		var max_beta := deg_to_rad(tuning.drift_max_angle_deg)
		var target := -v.steer_input * max_beta
		var accel := (target - beta) * tuning.drift_yaw_assist * 8.0 - beta_rate * tuning.drift_yaw_assist * 2.0
		v.apply_torque(up * accel * inertia)
		var vel := v.linear_velocity
		var flat := vel - up * vel.dot(up)
		if flat.length() > 1.0:
			var push := v.mass * 9.81 * tuning.drift_speed_retention * sin(absf(beta)) * v.eff_throttle
			v.apply_central_force(flat.normalized() * push)
	elif tuning.stability_assist > 0.0:
		var limit := deg_to_rad(8.0)
		if absf(beta) > limit and v.linear_velocity.length() > 5.0:
			var corr := -signf(beta) * (absf(beta) - limit) * tuning.stability_assist
			v.apply_torque(up * corr * inertia)


func _air_control(v: Vehicle, basis: Basis) -> void:
	if tuning.air_control <= 0.0:
		return
	var inertia := v.yaw_inertia
	var pitch_in := v.throttle_input - v.brake_input
	var torque := basis.y * -v.steer_input * tuning.air_control
	torque += basis.x * -pitch_in * tuning.air_control * 0.6
	var level_axis := basis.y.cross(Vector3.UP)
	torque += level_axis * 4.0 - v.angular_velocity * 1.5
	v.apply_torque(torque * inertia)


func steer_limit(v: Vehicle, speed: float) -> float:
	if is_drifting:
		var t := clampf(speed / 55.0, 0.0, 1.0)
		return deg_to_rad(tuning.max_steer_deg) * lerpf(1.0, tuning.high_speed_steer_factor, t)
	return super.steer_limit(v, speed)
