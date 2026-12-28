class_name Hud
extends CanvasLayer
## Driving HUD (speed, gear, RPM, mode), telemetry overlay (F1) and controls help (H).

const HELP_TEXT := """CONTROLS            Keyboard / Gamepad
Accelerate          {accelerate} / Up  ·  RT
Brake / Reverse     {brake} / Down  ·  LT
Steer               {steer_left} {steer_right} / Left Right  ·  Left stick
Handbrake / Drift   {handbrake}  ·  A   (Arcade: hold while steering to drift)
Shift up / down     {shift_up} / {shift_down}  ·  RB / LB  (switches to manual)
Auto / Manual       T  ·  L3
Realistic / Arcade  Tab  ·  Back  (not during races)
Reset car           {reset_car}  ·  Y
Camera              {change_camera}  ·  X
Wonky ability       {ability}  ·  B   (wonky cars)
Telemetry           F1
Tuning panel        F2
Hide this help      H
Race again          Enter (after a race)
Pause menu          Esc  ·  Start  (change keys in Settings)"""


## The controls help with the player's current keys filled in.
static func help_text() -> String:
	var keys := {}
	for pair in InputSetup.REBINDABLE:
		keys[pair[0]] = InputSetup.key_name(InputSetup.key_for(pair[0]))
	return HELP_TEXT.format(keys)

var vehicle: Vehicle
var camera: ChaseCamera
var lap_timer: LapTimer
var race: RaceManager
## Split screen (D-064): this screen's race entry (null = the race's player).
var entry: RaceManager.Entry
## The career being played (null in Quick Race) and the prize line shown with the results.
var career: Career
var reward_text: String = ""
## Mission targets shown under the lap times (M9).
var mission_text: String = ""

var _gauge: RevGauge
var _map: TrackMap
var _info: Label
var _drift: Label
var _telemetry: Label
var _help: Label
var _laps: Label
var _ability: ProgressBar
var _ability_label: Label
var _message: Label
var _split: Label
var _split_delta: Label
var _countdown: Label
var _results: Label
var _wrong_way: WrongWayIndicator
var _flash_text: String = ""
var _flash_time: float = 0.0
var _go_time: float = 0.0
## D-067 clean screen: the controls list shows once per session for a few seconds (H brings it back);
## the car/mode line is small and fades out, coming back briefly when it changes.
static var _help_seen := false
const HELP_TIME := 8.0
const INFO_TIME := 5.0
var _help_time: float = 0.0
var _info_time: float = INFO_TIME
var _info_last: String = ""


func _me() -> RaceManager.Entry:
	return entry if entry else (race.player if race else null)


func _ready() -> void:
	_gauge = RevGauge.new()
	_gauge.vehicle = vehicle
	add_child(_gauge)
	_map = TrackMap.new()
	add_child(_map)
	var tr: Track = race.track if race else (lap_timer.track if lap_timer else null)
	if tr:
		_map.setup(tr)
		_map.cars = race.cars() if race else [vehicle]
		_map.player = vehicle
	else:
		_map.visible = false
	_info = _label(15, Vector2(20, 14), Control.PRESET_TOP_LEFT)
	_drift = _label(36, Vector2(-80, 60), Control.PRESET_CENTER_TOP)
	_drift.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	_telemetry = _label(15, Vector2(-430, 16), Control.PRESET_TOP_RIGHT)
	_telemetry.visible = false
	_help = _label(14, Vector2(20, -310), Control.PRESET_BOTTOM_LEFT)
	_help.text = help_text()
	# Split screen (D-064): no room for the controls list in a half-height view (H shows it).
	_help.visible = entry == null and not _help_seen
	if _help.visible:
		_help_seen = true
		_help_time = HELP_TIME
	_laps = _label(22, Vector2(20, 60), Control.PRESET_TOP_LEFT)
	_message = _label(30, Vector2(-250, 110), Control.PRESET_CENTER_TOP)
	_message.size = Vector2(500, 40)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_split = _label(26, Vector2(-260, 156), Control.PRESET_CENTER_TOP)
	_split.size = Vector2(340, 40)
	_split.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.1, 0.72)
	sb.set_content_margin_all(6)
	_split.add_theme_stylebox_override("normal", sb)
	_split_delta = _label(26, Vector2(84, 156), Control.PRESET_CENTER_TOP)
	_split_delta.size = Vector2(150, 40)
	_split_delta.add_theme_stylebox_override("normal", sb)
	_countdown = _label(110, Vector2(-200, -120), Control.PRESET_CENTER)
	_countdown.size = Vector2(400, 160)
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results = _label(22, Vector2(-300, -190), Control.PRESET_CENTER)
	_results.size = Vector2(600, 380)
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
	var dmg := DamageIndicator.new()
	dmg.vehicle = vehicle
	add_child(dmg)
	if vehicle and vehicle.wonky:
		_ability = ProgressBar.new()
		_ability.anchor_left = 1.0
		_ability.anchor_right = 1.0
		_ability.anchor_top = 1.0
		_ability.anchor_bottom = 1.0
		_ability.offset_left = -RevGauge.SIZE.x - 250.0
		_ability.offset_right = -RevGauge.SIZE.x - 125.0
		_ability.offset_top = -46.0
		_ability.offset_bottom = -26.0
		_ability.max_value = 1.0
		_ability.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(1.0, 0.55, 0.1)
		_ability.add_theme_stylebox_override("fill", fill)
		add_child(_ability)
		_ability_label = _label(16, Vector2(-RevGauge.SIZE.x - 250.0, -70.0), Control.PRESET_BOTTOM_RIGHT)
		_ability_label.text = "%s  [%s]" % [vehicle.wonky.display_name(), InputSetup.key_name(InputSetup.key_for("ability"))]


## Shows a short message in the middle of the screen.
func flash(text: String) -> void:
	_flash_text = text
	_flash_time = 2.0


func toggle_telemetry() -> void:
	_telemetry.visible = not _telemetry.visible
	_map.visible = not _telemetry.visible and _map.track != null


func toggle_help() -> void:
	_help.text = help_text()
	_help_time = 0.0
	_help.modulate.a = 1.0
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
	if _ability and vehicle.wonky:
		_ability.value = vehicle.wonky.readiness()
	var v := vehicle
	var cam := camera.view_name() if camera else "-"
	var info := "%s  ·  %s MODE\nTransmission: %s   Camera: %s" % [
		v.spec.display_name, v.handling.mode_name().to_upper(), "Auto" if v.automatic else "Manual", cam]
	if info != _info_last:
		if _info_last != "":
			_info_time = maxf(_info_time, 2.5)
		_info_last = info
	_info.text = info
	_info_time = maxf(_info_time - delta, 0.0)
	_info.modulate.a = clampf(_info_time / 0.8, 0.0, 1.0)
	if _help_time > 0.0:
		_help_time = maxf(_help_time - delta, 0.0)
		_help.modulate.a = clampf(_help_time / 1.2, 0.0, 1.0)
		if _help_time == 0.0:
			_help.visible = false
			_help.modulate.a = 1.0
	_drift.text = ""
	var ah := v.handling as ArcadeHandling
	if ah and ah.is_drifting:
		var charge := clampf((ah.drift_time - 0.6) / 1.9, 0.0, 1.0)
		_drift.text = "DRIFT" + "!".repeat(1 + int(charge * 2.0))
		_drift.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1).lerp(Color(1.0, 0.35, 0.1), charge))
	var timer := _me().timer if race and _me() else lap_timer
	var wrong := timer != null and timer.wrong_way
	if race and (race.state != RaceManager.State.RACING or (_me() and _me().finished)):
		wrong = false
	_wrong_way.active = wrong
	if wrong:
		_wrong_way.side = timer.wrong_way_side
	if _drift.text == "" and race and v.slipstream > 0.35:
		_drift.text = "SLIPSTREAM"
		_drift.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
	_drift.visible = not wrong
	if race:
		_update_race(delta)
	else:
		_update_laps()
	_update_split(timer)
	if mission_text != "":
		_laps.text += "\n\n" + mission_text
	if _flash_time > 0.0:
		_message.text = _flash_text
	if _telemetry.visible:
		_telemetry.text = _telemetry_text(v)


## GT-style split panel: time at the section marker and the gap to the best lap's split
## (green when faster, red when slower).
func _update_split(timer: LapTimer) -> void:
	var show := timer != null and timer.split_show_time > 0.0
	if race and _me() and _me().finished:
		show = false
	_split.visible = show
	_split_delta.visible = show and timer.split_has_delta
	if not show:
		return
	_split.text = "%s   %s" % [timer.split_label, LapTimer.format_time(timer.split_value)]
	if timer.split_has_delta:
		var d := timer.split_delta
		_split_delta.text = "%s%.3f" % ["+" if d >= 0.0 else "-", absf(d)]
		_split_delta.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if d > 0.0 else Color(0.35, 1.0, 0.45))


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
	var p := _me()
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
		s += "%s%d. %-14s %12s   best %s\n" % ["> " if (r["player"] if entry == null else r["name"] == entry.driver_name) else "  ", r["position"], r["name"], time_text,
			LapTimer.format_time(r["best"])]
	if reward_text != "":
		s += "\n" + reward_text + "\n"
	s += "\nEnter: race again     Esc: pause menu" if final else "\nEsc: pause menu"
	return s
