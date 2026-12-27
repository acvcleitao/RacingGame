class_name PlayerController
extends Node
## Feeds player input into a vehicle and handles prototype hotkeys.

var vehicle: Vehicle
var camera: ChaseCamera
var hud: Hud
var tuning_panel: TuningPanel
var track: Node3D
var lap_timer: LapTimer
var race: RaceManager


func _physics_process(_delta: float) -> void:
	if vehicle == null:
		return
	if race and race.player and race.player.finished:
		return
	vehicle.throttle_input = Input.get_action_strength("accelerate")
	vehicle.brake_input = Input.get_action_strength("brake")
	vehicle.steer_input = Input.get_axis("steer_left", "steer_right")
	vehicle.handbrake_input = Input.get_action_strength("handbrake")
	vehicle.ability_input = Input.is_action_pressed("ability")


func _unhandled_input(event: InputEvent) -> void:
	if vehicle == null:
		return
	if race and race.state == RaceManager.State.FINISHED and _is_race_again(event):
		get_tree().reload_current_scene()
		return
	if event.is_action_pressed("shift_up"):
		vehicle.automatic = false
		vehicle.shift_up()
	elif event.is_action_pressed("shift_down"):
		vehicle.automatic = false
		vehicle.shift_down()
	elif event.is_action_pressed("toggle_transmission"):
		vehicle.automatic = not vehicle.automatic
	elif event.is_action_pressed("toggle_mode"):
		if vehicle.spec.wonky:
			if hud:
				hud.flash("Wonky cars are Arcade only")
		elif race or GameSettings.career_mode >= 0:
			if hud:
				hud.flash("Mode is fixed during a race" if race else "Mode is fixed in a career")
		else:
			vehicle.toggle_mode()
	elif event.is_action_pressed("reset_car"):
		if race and race.state == RaceManager.State.COUNTDOWN:
			return
		vehicle.reset_to(track.reset_transform_near(vehicle.global_position, vehicle.global_transform.basis))
		if camera:
			camera.snap()
		if lap_timer:
			lap_timer.reset_progress()
	elif event.is_action_pressed("change_camera") and camera:
		camera.cycle_view()
	elif event.is_action_pressed("toggle_telemetry") and hud:
		hud.toggle_telemetry()
	elif event.is_action_pressed("toggle_tuning") and tuning_panel:
		tuning_panel.toggle()
	elif event.is_action_pressed("toggle_help") and hud:
		hud.toggle_help()


## Enter (or Start on a gamepad) — not the generic "accept" action, which includes Space (handbrake).
func _is_race_again(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_START
	return false
