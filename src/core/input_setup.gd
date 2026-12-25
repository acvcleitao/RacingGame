class_name InputSetup
extends RefCounted
## Defines all input actions (keyboard + gamepad) in code so bindings live in one readable place.

const DEADZONE := 0.15


static func setup() -> void:
	_action("accelerate", [KEY_W, KEY_UP], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_action("brake", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_action("steer_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("steer_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("handbrake", [KEY_SPACE], [JOY_BUTTON_A], [])
	_action("shift_up", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER], [])
	_action("shift_down", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER], [])
	_action("toggle_transmission", [KEY_T], [JOY_BUTTON_LEFT_STICK], [])
	_action("toggle_mode", [KEY_TAB], [JOY_BUTTON_BACK], [])
	_action("reset_car", [KEY_R], [JOY_BUTTON_Y], [])
	_action("change_camera", [KEY_C], [JOY_BUTTON_X], [])
	_action("toggle_telemetry", [KEY_F1], [], [])
	_action("toggle_tuning", [KEY_F2], [], [])
	_action("toggle_help", [KEY_H], [], [])
	_action("quit", [KEY_ESCAPE], [JOY_BUTTON_START], [])


static func _action(action_name: String, keys: Array, buttons: Array, axes: Array) -> void:
	if InputMap.has_action(action_name):
		InputMap.erase_action(action_name)
	InputMap.add_action(action_name, DEADZONE)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action_name, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action_name, jb)
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[0]
		jm.axis_value = a[1]
		InputMap.action_add_event(action_name, jm)
