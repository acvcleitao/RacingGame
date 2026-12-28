class_name InputSetup
extends RefCounted
## Defines all input actions (keyboard + gamepad) in code so bindings live in one readable place.

const DEADZONE := 0.15
## Split screen: the gamepad of player 1 and player 2 (-1 = none), set by setup_split().
static var split_pad: Array[int] = [-1, -1]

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


## One action: keyboard keys plus gamepad buttons and axes. `pad` = -1 accepts every connected
## gamepad (single player, D-064); split screen gives each player one pad.
static func _action(action_name: String, keys: Array, buttons: Array, axes: Array, pad: int = -1) -> void:
	if InputMap.has_action(action_name):
		InputMap.erase_action(action_name)
	InputMap.add_action(action_name, DEADZONE)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.device = -1
		InputMap.action_add_event(action_name, ev)
	if pad < -1:
		return
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		jb.device = pad
		InputMap.action_add_event(action_name, jb)
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[0]
		jm.axis_value = a[1]
		jm.device = pad
		InputMap.action_add_event(action_name, jm)


## Split screen (D-064): driving actions "p1_*" and "p2_*". With two gamepads each player has one
## (player 1 also keeps the keyboard); with one gamepad player 1 drives on the keyboard and player 2
## on the pad; with none, player 1 uses the main keys and player 2 the arrow keys and numpad.
## Returns a description of who drives with what, for the race screen.
static func setup_split() -> String:
	var pads := Input.get_connected_joypads()
	var p1_pad := -2
	var p2_pad := -2
	if pads.size() >= 2:
		p1_pad = pads[0]
		p2_pad = pads[1]
	elif pads.size() == 1:
		p2_pad = pads[0]
	split_pad = [p1_pad if p1_pad >= 0 else -1, p2_pad if p2_pad >= 0 else -1]
	var arrows := pads.is_empty()
	_split_set("p1_", [[key_for("accelerate")] + ([] if arrows else [KEY_UP]), [key_for("brake")] + ([] if arrows else [KEY_DOWN]),
		[key_for("steer_left")] + ([] if arrows else [KEY_LEFT]), [key_for("steer_right")] + ([] if arrows else [KEY_RIGHT]),
		[key_for("handbrake")], [key_for("shift_up")], [key_for("shift_down")], [key_for("reset_car")], [key_for("change_camera")],
		[key_for("ability")]], p1_pad)
	if arrows:
		_split_set("p2_", [[KEY_UP], [KEY_DOWN], [KEY_LEFT], [KEY_RIGHT], [KEY_KP_0], [KEY_KP_ADD], [KEY_KP_SUBTRACT],
			[KEY_BACKSPACE], [KEY_KP_PERIOD], [KEY_KP_1]], -2)
		return "Player 1: keyboard (main keys)   ·   Player 2: arrow keys, Numpad 0 handbrake, Numpad +/- gears"
	_split_set("p2_", [[], [], [], [], [], [], [], [], [], []], p2_pad)
	if pads.size() >= 2:
		return "Player 1: keyboard or first controller   ·   Player 2: second controller"
	return "Player 1: keyboard   ·   Player 2: controller"


static func _split_set(prefix: String, keys: Array, pad: int) -> void:
	_action(prefix + "accelerate", keys[0], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]], pad)
	_action(prefix + "brake", keys[1], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]], pad)
	_action(prefix + "steer_left", keys[2], [], [[JOY_AXIS_LEFT_X, -1.0]], pad)
	_action(prefix + "steer_right", keys[3], [], [[JOY_AXIS_LEFT_X, 1.0]], pad)
	_action(prefix + "handbrake", keys[4], [JOY_BUTTON_A], [], pad)
	_action(prefix + "shift_up", keys[5], [JOY_BUTTON_RIGHT_SHOULDER], [], pad)
	_action(prefix + "shift_down", keys[6], [JOY_BUTTON_LEFT_SHOULDER], [], pad)
	_action(prefix + "reset_car", keys[7], [JOY_BUTTON_Y], [], pad)
	_action(prefix + "change_camera", keys[8], [JOY_BUTTON_X], [], pad)
	_action(prefix + "ability", keys[9], [JOY_BUTTON_B], [], pad)
	_action(prefix + "toggle_transmission", [], [JOY_BUTTON_LEFT_STICK], [], pad)


## Gamepad layout for the controls page and help.
const PAD_LAYOUT := "Controller: RT accelerate · LT brake · left stick steer · A handbrake/drift · LB/RB gears · X camera · Y reset · B wonky ability · L3 auto/manual · Back mode · Start pause\nMenus: D-pad/stick move · A select · B back · LB/RB tabs"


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
