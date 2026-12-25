class_name Hud
extends CanvasLayer
## Driving HUD (speed, gear, RPM, mode), telemetry overlay (F1) and controls help (H).

const HELP_TEXT := """CONTROLS            Keyboard / Gamepad
Accelerate          W / Up  ·  RT
Brake / Reverse     S / Down  ·  LT
Steer               A D / Left Right  ·  Left stick
Handbrake           Space  ·  A
Shift up / down     E / Q  ·  RB / LB  (switches to manual)
Auto / Manual       T  ·  L3
Realistic / Arcade  Tab  ·  Back
Reset car           R  ·  Y
Camera              C  ·  X
Telemetry           F1
Tuning panel        F2
Hide this help      H
Back to menu        Esc"""

var vehicle: Vehicle
var camera: ChaseCamera
var lap_timer: LapTimer

var _speed: Label
var _gear: Label
var _info: Label
var _rpm_bar: ProgressBar
var _drift: Label
var _telemetry: Label
var _help: Label
var _laps: Label
var _message: Label


func _ready() -> void:
	_speed = _label(60, Vector2(-440, -140), Control.PRESET_BOTTOM_RIGHT)
	_speed.size = Vector2(320, 80)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gear = _label(60, Vector2(-110, -140), Control.PRESET_BOTTOM_RIGHT)
	_gear.size = Vector2(80, 80)
	_gear.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gear.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	_rpm_bar = ProgressBar.new()
	_rpm_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_rpm_bar.position = Vector2(-440, -50)
	_rpm_bar.size = Vector2(410, 18)
	_rpm_bar.show_percentage = false
	add_child(_rpm_bar)
	_info = _label(20, Vector2(20, 16), Control.PRESET_TOP_LEFT)
	_drift = _label(36, Vector2(-80, 60), Control.PRESET_CENTER_TOP)
	_drift.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	_telemetry = _label(15, Vector2(-430, 16), Control.PRESET_TOP_RIGHT)
	_telemetry.visible = false
	_help = _label(14, Vector2(20, -290), Control.PRESET_BOTTOM_LEFT)
	_help.text = HELP_TEXT
	_laps = _label(22, Vector2(20, 80), Control.PRESET_TOP_LEFT)
	_message = _label(30, Vector2(-250, 110), Control.PRESET_CENTER_TOP)
	_message.size = Vector2(500, 40)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func toggle_telemetry() -> void:
	_telemetry.visible = not _telemetry.visible


func toggle_help() -> void:
	_help.visible = not _help.visible


func _label(font_size: int, pos: Vector2, preset: Control.LayoutPreset) -> Label:
	var l := Label.new()
	l.set_anchors_preset(preset)
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func _process(_delta: float) -> void:
	if vehicle == null:
		return
	var v := vehicle
	_speed.text = "%3d km/h" % int(round(v.speed_kmh()))
	_gear.text = "R" if v.gear == -1 else ("N" if v.gear == 0 else str(v.gear))
	_rpm_bar.max_value = v.spec.redline_rpm
	_rpm_bar.value = v.rpm
	var cam := camera.view_name() if camera else "-"
	_info.text = "%s  ·  %s MODE\nTransmission: %s   Camera: %s" % [
		v.spec.display_name, v.handling.mode_name().to_upper(), "Auto" if v.automatic else "Manual", cam]
	_drift.text = "DRIFT!" if v.handling.is_drifting else ""
	_update_laps()
	if _telemetry.visible:
		_telemetry.text = _telemetry_text(v)


func _telemetry_text(v: Vehicle) -> String:
	var s := "TELEMETRY\nRPM %5d   Forward speed %5.1f m/s   Drift angle %5.1f°\n" % [
		int(v.rpm), v.speed_forward, rad_to_deg(v.body_slip_angle())]
	s += "Wheel   Load(N)  Slip°   Long(N)  Lat(N)  State\n"
	for w in v.wheels:
		var state := "air"
		if w.grounded:
			state = "SPIN" if w.spinning else ("slide" if w.sliding else "grip")
		s += "%-5s  %7d  %6.1f  %7d  %7d  %s\n" % [
			w.name, int(w.load), rad_to_deg(w.slip_angle), int(w.long_force), int(w.lat_force), state]
	return s


func _update_laps() -> void:
	if lap_timer == null:
		_laps.text = ""
		_message.text = ""
		return
	var t := lap_timer
	if not t.running:
		_laps.text = "TIME TRIAL\nCross the start line to begin"
	else:
		_laps.text = "LAP %d   %s%s\nLast  %s\nBest  %s\nCheckpoint %d/%d" % [
			t.laps_completed + 1, LapTimer.format_time(t.current_time), "" if t.lap_valid else "  INVALID",
			LapTimer.format_time(t.last_lap), LapTimer.format_time(t.best_lap),
			t.next_checkpoint, t.track.checkpoint_indices.size()]
	_message.text = t.message if t.message_time > 0.0 else ""
