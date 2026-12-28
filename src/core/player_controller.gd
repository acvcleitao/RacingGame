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
## Split screen (D-064): "p1_" / "p2_" driving actions and this player's race entry; "" = single player.
var prefix := ""
var entry: RaceManager.Entry
## Gamepad to rumble: the one this player last used (single player) or their own (split screen).
var pad := -1
var _rumble_t := 0.0


func _ready() -> void:
	if vehicle:
		vehicle.impacted.connect(_on_impact)
	if prefix != "p2_":
		Input.joy_connection_changed.connect(_on_pad_changed)


func _on_pad_changed(device: int, connected: bool) -> void:
	if hud:
		hud.flash(("Controller %d connected" if connected else "Controller %d disconnected") % (device + 1))


func _physics_process(delta: float) -> void:
	if vehicle == null:
		return
	var me := entry if entry else (race.player if race else null)
	if me and me.finished:
		return
	vehicle.throttle_input = Input.get_action_strength(prefix + "accelerate")
	vehicle.brake_input = Input.get_action_strength(prefix + "brake")
	vehicle.steer_input = stick_curve(Input.get_axis(prefix + "steer_left", prefix + "steer_right"))
	vehicle.handbrake_input = Input.get_action_strength(prefix + "handbrake")
	vehicle.ability_input = Input.is_action_pressed(prefix + "ability")
	_offroad_rumble(delta)


## Analog stick steering response (D-064): small stick movements steer gently, full lock stays full
## lock; keyboard input (always 0 or 1) is unchanged.
static func stick_curve(x: float) -> float:
	var power: float = [1.0, 1.5, 2.0][clampi(GameSettings.stick_response, 0, 2)]
	return signf(x) * pow(absf(x), power)


func _input(event: InputEvent) -> void:
	if prefix == "" and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		pad = event.device


func _on_impact(strength: float) -> void:
	if not GameSettings.vibration or pad < 0:
		return
	var k := clampf((strength - 3.0) / 15.0, 0.15, 1.0)
	Input.start_joy_vibration(pad, k * 0.6, k, 0.12 + k * 0.25)


func _offroad_rumble(delta: float) -> void:
	_rumble_t -= delta
	if not GameSettings.vibration or pad < 0 or _rumble_t > 0.0:
		return
	_rumble_t = 0.1
	if absf(vehicle.speed_forward) < 4.0:
		return
	var rough := 0
	for w in vehicle.wheels:
		if w.grounded and Surface.is_offroad(w.surface):
			rough += 1
	if rough > 0:
		Input.start_joy_vibration(pad, 0.08 + 0.04 * rough, 0.0, 0.12)


func _unhandled_input(event: InputEvent) -> void:
	if vehicle == null:
		return
	if prefix != "p2_" and race and race.state == RaceManager.State.FINISHED and _is_race_again(event):
		get_tree().reload_current_scene()
		return
	if event.is_action_pressed(prefix + "shift_up"):
		vehicle.automatic = false
		vehicle.shift_up()
	elif event.is_action_pressed(prefix + "shift_down"):
		vehicle.automatic = false
		vehicle.shift_down()
	elif event.is_action_pressed(prefix + "toggle_transmission"):
		vehicle.automatic = not vehicle.automatic
	elif prefix == "" and event.is_action_pressed("toggle_mode"):
		if vehicle.spec.wonky:
			if hud:
				hud.flash("Wonky cars are Arcade only")
		elif race or GameSettings.career_mode >= 0:
			if hud:
				hud.flash("Mode is fixed during a race" if race else "Mode is fixed in a career")
		else:
			vehicle.toggle_mode()
	elif event.is_action_pressed(prefix + "reset_car"):
		if race and race.state == RaceManager.State.COUNTDOWN:
			return
		vehicle.reset_to(track.reset_transform_near(vehicle.global_position, vehicle.global_transform.basis))
		if camera:
			camera.snap()
		if lap_timer:
			lap_timer.reset_progress()
	elif event.is_action_pressed(prefix + "change_camera") and camera:
		camera.cycle_view()
	elif prefix != "p2_" and event.is_action_pressed("toggle_telemetry") and hud:
		hud.toggle_telemetry()
	elif prefix == "" and event.is_action_pressed("toggle_tuning") and tuning_panel:
		tuning_panel.toggle()
	elif prefix != "p2_" and event.is_action_pressed("toggle_help") and hud:
		hud.toggle_help()


## Enter (or Start on a gamepad) — not the generic "accept" action, which includes Space (handbrake).
func _is_race_again(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_START
	return false
