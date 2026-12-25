class_name Hud
extends CanvasLayer
## Driving HUD (speed, gear, RPM, mode), telemetry overlay (F1) and controls help (H).

const HELP_TEXT := """CONTROLS            Keyboard / Gamepad
Accelerate          W / Up  ·  RT
Brake / Reverse     S / Down  ·  LT
Steer               A D / Left Right  ·  Left stick
Handbrake / Drift   Space  ·  A   (Arcade: hold while steering to drift)
Shift up / down     E / Q  ·  RB / LB  (switches to manual)
Auto / Manual       T  ·  L3
Realistic / Arcade  Tab  ·  Back  (not during races)
Reset car           R  ·  Y
Camera              C  ·  X
Telemetry           F1
Tuning panel        F2
Hide this help      H
Race again          Enter (after a race)
Back to menu        Esc"""

var vehicle: Vehicle
var camera: ChaseCamera
var lap_timer: LapTimer
var race: RaceManager

var _speed: Label
var _gear: Label
var _info: Label
var _rpm_bar: ProgressBar
var _drift: Label
var _telemetry: Label
var _help: Label
var _laps: Label
var _message: Label
var _countdown: Label
var _results: Label
var _wrong_way: WrongWayIndicator
var _flash_text: String = ""
var _flash_time: float = 0.0
var _go_time: float = 0.0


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
	_help = _label(14, Vector2(20, -310), Control.PRESET_BOTTOM_LEFT)
	_help.text = HELP_TEXT
	_laps = _label(22, Vector2(20, 80), Control.PRESET_TOP_LEFT)
	_message = _label(30, Vector2(-250, 110), Control.PRESET_CENTER_TOP)
	_message.size = Vector2(500, 40)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown = _label(110, Vector2(-200, -120), Control.PRESET_CENTER)
	_countdown.size = Vector2(400, 160)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results = _label(22, Vector2(-300, -165), Control.PRESET_CENTER)
	_results.size = Vector2(600, 330)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.12, 0.85)
	bg.set_content_margin_all(18)
	_results.add_theme_stylebox_override("normal", bg)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "Liberation Mono", "monospace"])
	_results.add_theme_font_override("font", mono)
	_results.visible = false
	_wrong_way = WrongWayIndicator.new()
	add_child(_wrong_way)


## Shows a short message in the middle of the screen.
func flash(text: String) -> void:
	_flash_text = text
	_flash_time = 2.0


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


func _process(delta: float) -> void:
	if vehicle == null:
		return
	_flash_time = maxf(_flash_time - delta, 0.0)
	var v := vehicle
	_speed.text = "%3d km/h" % int(round(v.speed_kmh()))
	_gear.text = "R" if v.gear == -1 else ("N" if v.gear == 0 else str(v.gear))
	_rpm_bar.max_value = v.spec.redline_rpm
	_rpm_bar.value = v.rpm
	var cam := camera.view_name() if camera else "-"
	_info.text = "%s  ·  %s MODE\nTransmission: %s   Camera: %s" % [
		v.spec.display_name, v.handling.mode_name().to_upper(), "Auto" if v.automatic else "Manual", cam]
	_drift.text = ""
	var ah := v.handling as ArcadeHandling
	if ah and ah.is_drifting:
		var charge := clampf((ah.drift_time - 0.6) / 1.9, 0.0, 1.0)
		_drift.text = "DRIFT" + "!".repeat(1 + int(charge * 2.0))
		_drift.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1).lerp(Color(1.0, 0.35, 0.1), charge))
	var timer := race.player.timer if race and race.player else lap_timer
	var wrong := timer != null and timer.wrong_way
	if race and (race.state != RaceManager.State.RACING or (race.player and race.player.finished)):
		wrong = false
	_wrong_way.active = wrong
	if wrong:
		_wrong_way.side = timer.wrong_way_side
	_drift.visible = not wrong
	if race:
		_update_race(delta)
	else:
		_update_laps()
	if _flash_time > 0.0:
		_message.text = _flash_text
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


func _update_race(delta: float) -> void:
	var p := race.player
	var t := p.timer
	var n := race.entries.size()
	match race.state:
		RaceManager.State.COUNTDOWN:
			var l := race.lights()
			_countdown.text = "" if l == 0 else str(4 - l)
			_countdown.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))
			_go_time = 1.2
		_:
			if _go_time > 0.0:
				_go_time -= delta
				_countdown.text = "GO!"
				_countdown.add_theme_color_override("font_color", Color(0.3, 1.0, 0.4))
			else:
				_countdown.text = ""
	var lap := mini(t.laps_completed + 1, race.laps)
	var head := "FINISHED  P%d / %d" % [p.position, n] if p.finished else "POSITION  %d / %d" % [p.position if p.position > 0 else n, n]
	_laps.text = "%s\nLAP %d / %d   %s\nLast  %s\nBest  %s" % [head, lap, race.laps,
		LapTimer.format_time(race.race_time), LapTimer.format_time(t.last_lap), LapTimer.format_time(t.best_lap)]
	_message.text = t.message if t.message_time > 0.0 else ""
	_results.visible = p.finished
	if p.finished:
		_results.text = _results_text()


func _results_text() -> String:
	var final := race.state == RaceManager.State.FINISHED
	var s := "RACE RESULTS\n\n" if final else "RACE RESULTS (cars still finishing)\n\n"
	var leader_time := -1.0
	for r in race.results():
		var time_text := "running"
		if r["finished"]:
			if leader_time < 0.0:
				leader_time = r["time"]
				time_text = LapTimer.format_time(r["time"])
			else:
				time_text = "+%.3f" % (r["time"] - leader_time)
		elif final:
			time_text = "DNF (%d laps)" % r["laps"]
		s += "%s%d. %-14s %12s   best %s\n" % ["> " if r["player"] else "  ", r["position"], r["name"], time_text,
			LapTimer.format_time(r["best"])]
	s += "\nEnter: race again     Esc: menu" if final else "\nEsc: menu"
	return s
