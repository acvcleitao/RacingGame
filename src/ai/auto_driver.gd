class_name AutoDriver
extends Node
## Simple automatic driver that follows a Track's centre line at grip-limited speeds.
## Used for automated play-testing now and as the starting point for AI opponents (M5).

var vehicle: Vehicle
var track: Track
## Fraction of the theoretical cornering speed to aim for (lower = more cautious).
var pace: float = 0.85
## Assumed braking deceleration (m/s²) when planning for upcoming corners.
var brake_decel: float = 7.0
var lookahead_samples: int = 120

signal respawned

var target_speed: float = 0.0
var respawns: int = 0
var _index: int = -1
var _stuck_time: float = 0.0


func _physics_process(delta: float) -> void:
	if vehicle == null or track == null:
		return
	var n := track.sample_count()
	_index = track.nearest_index(vehicle.global_position, _index)
	var speed := vehicle.linear_velocity.length()

	# Recovery: if stuck (crashed into a wall, upside down), respawn on the track like the reset key.
	var upside_down := vehicle.global_transform.basis.y.y < 0.2
	_stuck_time = _stuck_time + delta if (speed < 1.5 or upside_down) else 0.0
	if _stuck_time > 2.5:
		_stuck_time = 0.0
		respawns += 1
		vehicle.reset_to(track.reset_transform_near(vehicle.global_position, vehicle.global_transform.basis))
		respawned.emit()
		return

	# Steering: aim at a point ahead on the centre line.
	var ahead_m := 8.0 + speed * 0.45
	var steps := int(ahead_m / Track.SPACING)
	var aim := track.samples[(_index + steps) % n]
	var local := vehicle.global_transform.affine_inverse() * aim
	var angle := atan2(local.x, -local.z)
	vehicle.steer_input = clampf(angle * 3.0, -1.0, 1.0)

	# Speed: the slowest corner ahead, adjusted for the distance available to brake.
	var grip := vehicle.tuning.grip * Vehicle.GRAVITY * (0.82 if vehicle.mode == Vehicle.Mode.REALISTIC else 1.0)
	var decel := brake_decel * (0.7 if vehicle.mode == Vehicle.Mode.REALISTIC else 1.0)
	var limit := INF
	for k in range(0, lookahead_samples, 2):
		var i := (_index + k) % n
		var kappa := maxf(track.curvature[i], 0.0005)
		var corner := sqrt(grip * pace / kappa)
		var dist := k * Track.SPACING
		limit = minf(limit, sqrt(corner * corner + 2.0 * decel * dist))
	target_speed = limit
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
