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


## Gamepad defaults for the same actions (D-068 remapping): [0, button] or [1, axis, direction].
const DEFAULT_PAD := {
	"accelerate": [1, JOY_AXIS_TRIGGER_RIGHT, 1.0], "brake": [1, JOY_AXIS_TRIGGER_LEFT, 1.0],
	"steer_left": [1, JOY_AXIS_LEFT_X, -1.0], "steer_right": [1, JOY_AXIS_LEFT_X, 1.0],
	"handbrake": [0, JOY_BUTTON_A], "shift_up": [0, JOY_BUTTON_RIGHT_SHOULDER], "shift_down": [0, JOY_BUTTON_LEFT_SHOULDER],
	"reset_car": [0, JOY_BUTTON_Y], "change_camera": [0, JOY_BUTTON_X], "ability": [0, JOY_BUTTON_B],
}
## Pad inputs kept for fixed actions (pause, mode switch, auto/manual).
const RESERVED_PAD := [[0, JOY_BUTTON_START], [0, JOY_BUTTON_BACK], [0, JOY_BUTTON_LEFT_STICK]]
const BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start", JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}
## Player 2's keys on a shared keyboard (D-068): arrows, keys next to them, numpad as alternates.
const P2_KEYS := [[KEY_UP], [KEY_DOWN], [KEY_LEFT], [KEY_RIGHT], [KEY_SLASH, KEY_KP_0], [KEY_SEMICOLON, KEY_KP_ADD],
	[KEY_PERIOD, KEY_KP_SUBTRACT], [KEY_BACKSPACE], [KEY_L, KEY_KP_PERIOD], [KEY_K, KEY_KP_1]]
const P2_KEYS_TEXT := "Player 2: arrow keys, / handbrake, ; and . gears, L camera, K ability, Backspace reset"


static func pad_for(action_name: String) -> Array:
	var b = GameSettings.pad_bindings.get(action_name, DEFAULT_PAD[action_name])
	return (b as Array).duplicate()


static func pad_name(desc: Array) -> String:
	if desc.is_empty():
		return "-"
	if int(desc[0]) == 0:
		return BUTTON_NAMES.get(int(desc[1]), "Button %d" % int(desc[1]))
	var axis := int(desc[1])
	var pos := float(desc[2]) > 0.0
	match axis:
		JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		JOY_AXIS_LEFT_X:
			return "Left stick right" if pos else "Left stick left"
		JOY_AXIS_LEFT_Y:
			return "Left stick down" if pos else "Left stick up"
		JOY_AXIS_RIGHT_X:
			return "Right stick right" if pos else "Right stick left"
		JOY_AXIS_RIGHT_Y:
			return "Right stick down" if pos else "Right stick up"
	return "Axis %d%s" % [axis, "+" if pos else "-"]


## The pad input an event stands for, or [] if it is not a clear press (for the remap prompt).
static func pad_desc_from_event(event: InputEvent) -> Array:
	if event is InputEventJoypadButton and event.is_pressed():
		return [0, (event as InputEventJoypadButton).button_index]
	if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.6:
		var m := event as InputEventJoypadMotion
		return [1, m.axis, 1.0 if m.axis_value > 0.0 else -1.0]
	return []


static func _same_pad(a: Array, b: Array) -> bool:
	if a.size() < 2 or b.size() < 2 or int(a[0]) != int(b[0]) or int(a[1]) != int(b[1]):
		return false
	return int(a[0]) == 0 or signf(float(a[2])) == signf(float(b[2]))


## Gives `action_name` the pad input `desc`; one another driving action uses is swapped over.
## Pause, mode switch and auto/manual inputs are refused. Applies and saves at once.
static func rebind_pad(action_name: String, desc: Array) -> bool:
	if desc.is_empty():
		return false
	for r in RESERVED_PAD:
		if _same_pad(r, desc):
			return false
	var old := pad_for(action_name)
	for pair in REBINDABLE:
		var other: String = pair[0]
		if other != action_name and _same_pad(pad_for(other), desc):
			GameSettings.pad_bindings[other] = old
	GameSettings.pad_bindings[action_name] = desc
	setup()
	GameSettings.save_settings()
	return true


static func reset_pad_bindings() -> void:
	GameSettings.pad_bindings = {}
	setup()
	GameSettings.save_settings()


static func _pad_lists(action_name: String) -> Array:
	var d := pad_for(action_name)
	if int(d[0]) == 0:
		return [[int(d[1])], []]
	return [[], [[int(d[1]), float(d[2])]]]


static func key_for(action_name: String) -> int:
	return int(GameSettings.key_bindings.get(action_name, DEFAULT_KEYS[action_name]))


static func key_name(code: int) -> String:
	return OS.get_keycode_string(code) if code != KEY_NONE else "-"


static func setup() -> void:
	var arrows := {"accelerate": KEY_UP, "brake": KEY_DOWN, "steer_left": KEY_LEFT, "steer_right": KEY_RIGHT}
	for pair in REBINDABLE:
		var n: String = pair[0]
		var keys: Array = [key_for(n)]
		if arrows.has(n):
			keys.append(arrows[n])
		var pl := _pad_lists(n)
		_action(n, keys, pl[0], pl[1])
	_action("toggle_transmission", [KEY_T], [JOY_BUTTON_LEFT_STICK], [])
	_action("toggle_mode", [KEY_TAB], [JOY_BUTTON_BACK], [])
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
## `p2_input` (GameSettings.p2_input, D-068): 0 auto (a controller if one is plugged in, else the
## keyboard), 1 keyboard (arrow keys), 2 controller (falls back to the keyboard without one).
static func setup_split() -> String:
	var pads := Input.get_connected_joypads()
	var mode := GameSettings.p2_input
	var p2_keyboard := mode == 1 or pads.is_empty()
	if p2_keyboard:
		# Player 1: main keys plus every controller; Player 2: the arrow-key cluster.
		split_pad = [-1, -1]
		_split_set("p1_", _main_keys(), -1)
		_split_set("p2_", P2_KEYS, -2)
		var note := "  (no controller found)" if mode == 2 else ""
		return "Player 1: WASD keys%s   ·   %s%s" % [" or controller" if not pads.is_empty() else "", P2_KEYS_TEXT, note]
	var p1_pad := pads[0] if pads.size() >= 2 else -2
	var p2_pad: int = pads[1] if pads.size() >= 2 else pads[0]
	split_pad = [p1_pad if p1_pad >= 0 else -1, p2_pad]
	_split_set("p1_", _main_keys(true), p1_pad)
	_split_set("p2_", [[], [], [], [], [], [], [], [], [], []], p2_pad)
	if pads.size() >= 2:
		return "Player 1: keyboard or first controller   ·   Player 2: second controller"
	return "Player 1: keyboard   ·   Player 2: controller"


## Player 1's keys in split screen; the arrow keys too when player 2 is not on the keyboard.
static func _main_keys(with_arrows := false) -> Array:
	var out: Array = []
	var arrows := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
	for i in REBINDABLE.size():
		var keys: Array = [key_for(REBINDABLE[i][0])]
		if with_arrows and i < 4:
			keys.append(arrows[i])
		out.append(keys)
	return out


static func _split_set(prefix: String, keys: Array, pad: int) -> void:
	for i in REBINDABLE.size():
		var n: String = REBINDABLE[i][0]
		var pl := _pad_lists(n)
		_action(prefix + n, keys[i], pl[0], pl[1], pad)
	_action(prefix + "toggle_transmission", [], [JOY_BUTTON_LEFT_STICK], [], pad)


## Gamepad layout for the controls page and help.
static func pad_layout() -> String:
	var parts: Array[String] = []
	for pair in REBINDABLE:
		parts.append("%s %s" % [pad_name(pad_for(pair[0])), (pair[1] as String).to_lower()])
	return "Controller: " + " · ".join(parts) + " · L3 auto/manual · Back mode · Start pause\nMenus: D-pad/stick move · A select · B back · LB/RB steps"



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
