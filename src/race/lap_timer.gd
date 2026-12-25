class_name LapTimer
extends Node
## Time trial lap timing for one vehicle on a Track. A lap counts only if every checkpoint was
## passed in order. With track limits enforced, putting all four wheels off-road invalidates the
## lap (it is timed, but can't become the best lap).

signal lap_completed(lap_number: int, time: float, valid: bool)
signal lap_rejected(reason: String)

var track: Track
var vehicle: Vehicle
var enforce_track_limits: bool = true

var running: bool = false
var laps_completed: int = 0
var current_time: float = 0.0
var last_lap: float = -1.0
var best_lap: float = -1.0
var lap_valid: bool = true
var next_checkpoint: int = 1
var track_index: int = 0
var message: String = ""
var message_time: float = 0.0
## Race start: the car begins on the grid behind the line, so its first crossing starts lap 1's
## checkpoints rather than completing a lap.
var awaiting_start_cross: bool = false

var _prev_index: int = -1


func _physics_process(delta: float) -> void:
	if track == null or vehicle == null:
		return
	var n := track.sample_count()
	var idx := track.nearest_index(vehicle.global_position, track_index)
	track_index = idx
	if running:
		current_time += delta
	message_time = maxf(message_time - delta, 0.0)

	if _prev_index >= 0:
		var crossed := _prev_index > n * 0.9 and idx < n * 0.1
		if crossed:
			_on_cross_line()

	var cps := track.checkpoint_indices
	if running and next_checkpoint < cps.size():
		var cp := cps[next_checkpoint]
		var window := int(n * 0.06)
		var near_line := absf(track.lateral_offset(vehicle.global_position, idx)) < track.half_width_total() + 3.0
		if idx >= cp and idx < cp + window and near_line:
			next_checkpoint += 1

	if running and enforce_track_limits and lap_valid and vehicle.grounded_count == 4:
		var all_off := true
		for w in vehicle.wheels:
			if not Surface.is_offroad(w.surface):
				all_off = false
				break
		if all_off:
			lap_valid = false
			_say("Lap invalid: track limits")
	_prev_index = idx


## Starts timing at the green light for a car on the starting grid.
func begin_race() -> void:
	running = true
	laps_completed = 0
	awaiting_start_cross = true
	_start_lap()


## Distance covered since the start of the race (negative while still behind the start line).
func race_distance() -> float:
	var d := track.distances[track_index]
	if awaiting_start_cross:
		d -= track.length if track_index > track.sample_count() / 2 else 0.0
	return laps_completed * track.length + d


func reset_progress() -> void:
	_prev_index = -1
	track_index = track.nearest_index(vehicle.global_position)


func _on_cross_line() -> void:
	if awaiting_start_cross:
		awaiting_start_cross = false
		next_checkpoint = 1
		return
	if not running:
		running = true
		_start_lap()
		return
	if next_checkpoint >= track.checkpoint_indices.size():
		laps_completed += 1
		last_lap = current_time
		if lap_valid and (best_lap < 0.0 or current_time < best_lap):
			best_lap = current_time
		lap_completed.emit(laps_completed, current_time, lap_valid)
		_say("Lap %d: %s%s" % [laps_completed, format_time(current_time), "" if lap_valid else " (invalid)"])
	else:
		lap_rejected.emit("missed checkpoint")
		_say("Lap not counted: missed a checkpoint")
	_start_lap()


func _start_lap() -> void:
	current_time = 0.0
	lap_valid = true
	next_checkpoint = 1


func _say(text: String) -> void:
	message = text
	message_time = 3.0


static func format_time(t: float) -> String:
	if t < 0.0:
		return "--:--.---"
	var m := int(t / 60.0)
	var s := t - m * 60.0
	return "%d:%06.3f" % [m, s]
