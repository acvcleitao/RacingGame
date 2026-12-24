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
Hide this help      H
Quit                Esc"""

var vehicle: Vehicle
var camera: ChaseCamera

var _speed: Label
var _gear: Label
var _info: Label
var _rpm_bar: ProgressBar
var _drift: Label
var _telemetry: Label
var _help: Label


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
	_help = _label(14, Vector2(20, -270), Control.PRESET_BOTTOM_LEFT)
	_help.text = HELP_TEXT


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
