class_name RaceManager
extends Node
## Runs one race: starting grid, countdown lights, laps, live positions, finishing order and results.
## Each car has its own LapTimer, so shortcuts don't count in races either.

enum State { COUNTDOWN, RACING, FINISHED }

const COUNTDOWN_TIME := 4.0
## After the player finishes, cars still running get this long to finish before results are final.
const FINISH_GRACE := 40.0

signal started
signal car_finished(entry: Entry)
signal race_over


class Entry:
	var vehicle: Vehicle
	var driver_name: String = ""
	var is_player: bool = false
	var timer: LapTimer
	var ai: AutoDriver
	var finished: bool = false
	var finish_time: float = -1.0
	var position: int = 0


var track: Track
var laps: int = 3
var entries: Array[Entry] = []
var state: State = State.COUNTDOWN
var countdown: float = COUNTDOWN_TIME
var race_time: float = 0.0
var finish_order: Array[Entry] = []
var player: Entry

var _grace: float = -1.0
## Difficulty 0..2: rubber banding helps the player less on harder settings.
var difficulty: int = 1
var rubber_banding: bool = true
## Rubber band strength: how much an AI ahead of the player eases off, and how much one behind
## pushes, at full effect (RUBBER_RANGE metres or more of gap), by difficulty.
const RUBBER_HELP := [0.1, 0.06, 0.02]
const RUBBER_CATCH := [0.03, 0.04, 0.05]
const RUBBER_RANGE := 150.0
const SLIP_MIN := 3.0
const SLIP_MAX := 30.0
const SLIP_WIDTH := 2.4


func add_car(vehicle: Vehicle, driver_name: String, ai: AutoDriver = null) -> Entry:
	var e := Entry.new()
	e.vehicle = vehicle
	e.driver_name = driver_name
	e.ai = ai
	e.is_player = ai == null
	e.timer = LapTimer.new()
	e.timer.track = track
	e.timer.vehicle = vehicle
	add_child(e.timer)
	entries.append(e)
	if e.is_player and player == null:
		player = e
	vehicle.controls_locked = true
	if ai:
		ai.enabled = false
	return e


## True when every human driver (one, or two on a split screen, D-064) has finished.
func humans_finished() -> bool:
	for e in entries:
		if e.is_player and not e.finished:
			return false
	return true


func cars() -> Array[Vehicle]:
	var list: Array[Vehicle] = []
	for e in entries:
		list.append(e.vehicle)
	return list


## Countdown lights: 0 before the lights, then 1..3 lit, 4 = green (GO).
func lights() -> int:
	if state != State.COUNTDOWN:
		return 4
	return clampi(int(COUNTDOWN_TIME - countdown), 0, 3)


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			countdown -= delta
			if countdown <= 0.0:
				_go()
		State.RACING:
			race_time += delta
			for e in entries:
				if not e.finished and e.timer.laps_completed >= laps:
					_finish(e)
			_update_positions()
			_update_slipstream(delta)
			_update_rubber_band()
			if _grace >= 0.0:
				_grace -= delta
			if finish_order.size() == entries.size() or (_grace < 0.0 and player and humans_finished()):
				_end()


func _go() -> void:
	state = State.RACING
	for e in entries:
		e.vehicle.controls_locked = false
		e.timer.begin_race()
		if e.ai:
			e.ai.enabled = true
	started.emit()


func _finish(e: Entry) -> void:
	e.finished = true
	e.finish_time = race_time
	finish_order.append(e)
	if e.is_player and humans_finished():
		_grace = FINISH_GRACE
	car_finished.emit(e)


## Each car gets a slipstream value from the closest car straight ahead of it (within SLIP_MAX
## metres and roughly in line), easing in and out.
func _update_slipstream(delta: float) -> void:
	for e in entries:
		var v := e.vehicle
		var target := 0.0
		var fwd := -v.global_transform.basis.z
		if v.linear_velocity.length() > 15.0:
			for o in entries:
				if o == e:
					continue
				var rel := o.vehicle.global_position - v.global_position
				var along := rel.dot(fwd)
				if along < SLIP_MIN or along > SLIP_MAX:
					continue
				if (rel - fwd * along).length() > SLIP_WIDTH:
					continue
				target = maxf(target, 1.0 - (along - SLIP_MIN) / (SLIP_MAX - SLIP_MIN))
		v.slipstream = move_toward(v.slipstream, target, delta * 2.0)


## AI cars ahead of the player ease off and cars behind push, scaled by the gap; the help to the
## player shrinks with difficulty.
func _update_rubber_band() -> void:
	if not rubber_banding or player == null or player.finished:
		for e in entries:
			if e.ai:
				e.ai.rubber = 1.0
				e.vehicle.power_scale = 1.0
		return
	var d := clampi(difficulty, 0, 2)
	var pd := player.timer.race_distance()
	for e in entries:
		if e.ai == null:
			continue
		var gap := e.timer.race_distance() - pd
		var f := clampf(absf(gap) / RUBBER_RANGE, 0.0, 1.0)
		var k: float = -RUBBER_HELP[d] * f if gap > 0.0 else RUBBER_CATCH[d] * f
		e.ai.rubber = 1.0 + k
		e.vehicle.power_scale = 1.0 + k * 2.0


func _update_positions() -> void:
	var running: Array[Entry] = []
	for e in entries:
		if not e.finished:
			running.append(e)
	running.sort_custom(func(a: Entry, b: Entry) -> bool: return a.timer.race_distance() > b.timer.race_distance())
	var pos := 1
	for e in finish_order:
		e.position = pos
		pos += 1
	for e in running:
		e.position = pos
		pos += 1


func _end() -> void:
	_update_positions()
	state = State.FINISHED
	race_over.emit()


## Final classification, best first: [{name, player, time, best, laps, finished}].
func results() -> Array[Dictionary]:
	var ordered := entries.duplicate()
	ordered.sort_custom(func(a: Entry, b: Entry) -> bool: return a.position < b.position)
	var out: Array[Dictionary] = []
	for e in ordered:
		out.append({"name": e.driver_name, "player": e.is_player, "time": e.finish_time,
			"best": e.timer.best_lap, "laps": e.timer.laps_completed, "finished": e.finished,
			"position": e.position})
	return out
