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


func steer_limit(speed: float) -> float:
	var t := clampf(speed / 55.0, 0.0, 1.0)
	return deg_to_rad(tuning.max_steer_deg) * lerpf(1.0, tuning.high_speed_steer_factor, t)


func lateral_grip_mult(wheel: Wheel) -> float:
	return 1.0 if wheel.is_front else tuning.rear_grip_mult


func pre_step(_vehicle: Vehicle, _delta: float) -> void:
	pass


func post_step(_vehicle: Vehicle, _delta: float) -> void:
	pass
