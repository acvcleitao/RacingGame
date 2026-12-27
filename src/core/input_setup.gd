class_name InputSetup
extends RefCounted
## Defines all input actions (keyboard + gamepad) in code so bindings live in one readable place.

const DEADZONE := 0.15

## Driving actions whose main key the player can change in Settings, with their display names.
## The arrow keys stay as fixed second keys for the first four.
const REBINDABLE := [
	["accelerate", "Accelerate"], ["brake", "Brake"], ["steer_left", "Steer left"],
	["steer_right", "Steer right"], ["handbrake", "Handbrake / drift"], ["shift_up", "Shift up"],
	["shift_down", "Shift down"], ["reset_car", "Reset car"], ["change_camera", "Change camera"],
	["ability", "Wonky ability"],
]
const DEFAULT_KEYS := {
	"accelerate": KEY_W, "brake": KEY_S, "steer_left": KEY_A, "steer_right": KEY_D,
	"handbrake": KEY_SPACE, "shift_up": KEY_E, "shift_down": KEY_Q, "reset_car": KEY_R,
	"change_camera": KEY_C, "ability": KEY_F,
}
## Keys that belong to fixed actions or alternates and cannot be taken by a rebind.
const RESERVED_KEYS := [
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ESCAPE, KEY_ENTER, KEY_TAB, KEY_T, KEY_H, KEY_F1, KEY_F2,
]


static func key_for(action_name: String) -> int:
	return int(GameSettings.key_bindings.get(action_name, DEFAULT_KEYS[action_name]))


static func key_name(code: int) -> String:
	return OS.get_keycode_string(code) if code != KEY_NONE else "-"


static func setup() -> void:
	_action("accelerate", [key_for("accelerate"), KEY_UP], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_action("brake", [key_for("brake"), KEY_DOWN], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_action("steer_left", [key_for("steer_left"), KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("steer_right", [key_for("steer_right"), KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("handbrake", [key_for("handbrake")], [JOY_BUTTON_A], [])
	_action("shift_up", [key_for("shift_up")], [JOY_BUTTON_RIGHT_SHOULDER], [])
	_action("shift_down", [key_for("shift_down")], [JOY_BUTTON_LEFT_SHOULDER], [])
	_action("toggle_transmission", [KEY_T], [JOY_BUTTON_LEFT_STICK], [])
	_action("toggle_mode", [KEY_TAB], [JOY_BUTTON_BACK], [])
	_action("reset_car", [key_for("reset_car")], [JOY_BUTTON_Y], [])
	_action("change_camera", [key_for("change_camera")], [JOY_BUTTON_X], [])
	_action("ability", [key_for("ability")], [JOY_BUTTON_B], [])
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


## Gives `action_name` the key `code`. A key another driving action uses is swapped over to it;
## fixed keys are refused. Returns false if refused. Applies and saves at once.
static func rebind(action_name: String, code: int) -> bool:
	if code in RESERVED_KEYS:
		return false
	var old := key_for(action_name)
	for pair in REBINDABLE:
		var other: String = pair[0]
		if other != action_name and key_for(other) == code:
			GameSettings.key_bindings[other] = old
	GameSettings.key_bindings[action_name] = code
	setup()
	GameSettings.save_settings()
	return true


static func reset_bindings() -> void:
	GameSettings.key_bindings = {}
	setup()
	GameSettings.save_settings()
