class_name HandlingModel
extends RefCounted
## Base handling strategy. The vehicle core asks the active model for grip and steering decisions
## and lets it add mode-specific forces (assists, drifting) each physics step.

var tuning: HandlingTuning
var is_drifting: bool = false


func _init(t: HandlingTuning) -> void:
	tuning = t


func mode_name() -> String:
	return "Base"


## Steering lock for the current speed. With steer_grip_limit > 0 the lock is capped near the
## angle that gives maximum cornering grip, so a full keyboard press doesn't overwhelm the tyres.
func steer_limit(v: Vehicle, speed: float) -> float:
	var t := clampf(speed / 55.0, 0.0, 1.0)
	var lock := deg_to_rad(tuning.max_steer_deg) * lerpf(1.0, tuning.high_speed_steer_factor, t)
	if tuning.steer_grip_limit > 0.0 and speed > 3.0:
		var lat_acc := Vehicle.GRAVITY * tuning.grip
		var geometric := atan(v.spec.wheelbase * lat_acc / (speed * speed))
		var useful := (geometric + deg_to_rad(tuning.peak_slip_angle_deg)) * tuning.steer_grip_limit
		lock = minf(lock, useful)
	return lock


func lateral_grip_mult(wheel: Wheel) -> float:
	return 1.0 if wheel.is_front else tuning.rear_grip_mult


## Share of the handbrake force actually applied (Arcade uses the button for drifting instead).
func handbrake_mult(_vehicle: Vehicle) -> float:
	return 1.0


func pre_step(_vehicle: Vehicle, _delta: float) -> void:
	pass


func post_step(_vehicle: Vehicle, _delta: float) -> void:
	pass
