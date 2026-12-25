class_name PlayerController
extends Node
## Feeds player input into a vehicle and handles prototype hotkeys.

var vehicle: Vehicle
var camera: ChaseCamera
var hud: Hud
var tuning_panel: TuningPanel
var track: Node3D
var lap_timer: LapTimer


func _physics_process(_delta: float) -> void:
	if vehicle == null:
		return
	vehicle.throttle_input = Input.get_action_strength("accelerate")
	vehicle.brake_input = Input.get_action_strength("brake")
	vehicle.steer_input = Input.get_axis("steer_left", "steer_right")
	vehicle.handbrake_input = Input.get_action_strength("handbrake")


func _unhandled_input(event: InputEvent) -> void:
	if vehicle == null:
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
		vehicle.toggle_mode()
	elif event.is_action_pressed("reset_car"):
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
	elif event.is_action_pressed("quit"):
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
