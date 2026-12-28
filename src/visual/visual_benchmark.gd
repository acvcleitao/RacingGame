class_name VisualBenchmark
extends Node3D
## Visual benchmark (M16, D-056; docs/VISUAL_STYLE_GUIDE.md): one representative circuit (Hillcrest)
## with one car driven by the AI, the game's chase camera, the sky, fog and the picture options.
## It switches between the v0.1 look and the GT look being built, and between fixed photo
## viewpoints, so the two can be compared before the look reaches the rest of the game.
##
## Keys: F1 look (v0.1 / iteration 1 / iteration 2 / PS1 render / HD console) · F2 picture preset · F3 3D resolution · F4 dithering · F5 colours ·
## F6 vertex wobble · F7 texture swim · F8 CRT · F9 weather (clear / rain) · V viewpoint ·
## P pause · F12 screenshot · Esc back to the menu.
##
## Command line (screenshots): -- bench <out.png> <look 0-4> <view> [preset] [weather 0|1] [crt 0|1]
## Command line (live): -- look <0-4> [preset]

const TRACK := "res://data/tracks/hillcrest_circuit.tres"
const CAR := "res://data/cars/nissun_skyrider.tres"
## Photo viewpoints: fraction of the lap, sideways offset (m), height (m), look-ahead (m).
const VIEWS := [
	[0.0, 0.0, 0.0, 0.0],
	[0.035, -9.0, 3.2, 38.0],
	[0.22, 11.0, 4.5, 45.0],
	[0.5, -7.0, 1.6, 30.0],
	[0.74, 14.0, 9.0, 70.0],
]
const VIEW_NAMES := ["Chase camera (live)", "Main straight", "First corner", "Back section", "High view"]

static var view := 0
const LOOK_NAMES := ["v0.1", "Iteration 1", "Iteration 2", "PS1 render (iteration 3)", "HD console (iteration 4, new)"]
static var rain := false

var track: Track
var car: Vehicle
var chase: ChaseCamera
var photo: Camera3D
var _label: Label
var _shot_path := ""
var _frames := 0
var _t0 := 0


func _ready() -> void:
	InputSetup.setup()
	var args := OS.get_cmdline_user_args()
	if args.size() >= 4 and args[0] == "bench":
		_shot_path = args[1]
		_set_look(int(args[2]))
		view = int(args[3])
		if args.size() > 4:
			var filter := get_node_or_null("/root/CrtFilter")
			GameSettings.apply_picture_preset(int(args[4]))
			if filter:
				filter.apply()
		rain = args.size() > 5 and args[5] == "1"
		var crt := get_node_or_null("/root/CrtFilter")
		if crt:
			crt.set_enabled(args.size() > 6 and args[6] == "1")
	elif args.size() >= 2 and args[0] == "look":
		_set_look(int(args[1]))
		var filter := get_node_or_null("/root/CrtFilter")
		GameSettings.apply_picture_preset(int(args[2]) if args.size() > 2 else GameSettings.picture_preset)
		if filter:
			filter.apply()
	var look: TrackDefinition = load(OS.get_environment("BENCH_TRACK") if OS.get_environment("BENCH_TRACK") != "" else TRACK)
	var kind := Weather.Kind.RAIN if rain else Weather.Kind.CLEAR
	look = Weather.apply(look, kind)
	EnvironmentBuilder.build(self, look, kind)
	Vehicle.headlights_on = rain
	Vehicle.weather_grip = Weather.grip(look, kind)
	track = Track.new()
	track.name = "Track"
	track.definition = look
	add_child(track)
	if GameSettings.gt_style:
		GtLook.apply(track)
	if PsxLook.active():
		PsxLook.apply(track)
	car = Vehicle.new()
	car.name = "BenchCar"
	car.spec = load(CAR)
	car.mode = Vehicle.Mode.REALISTIC
	car.transform = track.grid_transform(0)
	add_child(car)
	var ai := AutoDriver.new()
	ai.vehicle = car
	ai.track = track
	ai.pace = 0.8
	add_child(ai)
	chase = ChaseCamera.new()
	chase.target = car
	add_child(chase)
	photo = Camera3D.new()
	photo.fov = 62.0
	photo.far = 2000.0
	add_child(photo)
	for n: Node in [track, car, ai, chase]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_overlay()
	_apply_view()


func _apply_view() -> void:
	if view == 0:
		chase.make_current()
		return
	var v: Array = VIEWS[view]
	var n := track.sample_count()
	var i := int(v[0] * n) % n
	var ahead := (i + int(float(v[3]) / 3.0)) % n
	var pos: Vector3 = track.samples[i] + track.rights[i] * float(v[1]) + Vector3.UP * float(v[2])
	photo.global_position = pos
	photo.look_at(track.samples[ahead] + Vector3.UP * 1.0, Vector3.UP)
	photo.make_current()


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 15)
	panel.add_child(_label)
	if _shot_path != "":
		panel.visible = false


func _process(_delta: float) -> void:
	_frames += 1
	if _frames == 120:
		_t0 = Time.get_ticks_usec()
	if _shot_path != "" and _frames == 480:
		var avg := 360.0 / maxf((Time.get_ticks_usec() - _t0) / 1000000.0, 0.001)
		print("BENCH fps=%d tris=%d draws=%d" % [avg,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png(_shot_path)
		get_tree().quit()
	if _label and _frames % 10 == 0:
		var lines := GameSettings.render_lines
		_label.text = "VISUAL BENCHMARK  ·  Hillcrest Circuit  ·  %s\n" % VIEW_NAMES[view] \
			+ "F1 Look: %s\n" % LOOK_NAMES[_look()] \
			+ "F2 Picture: %s\n" % GameSettings.PICTURE_PRESET_NAMES[GameSettings.picture_preset] \
			+ "F3 3D resolution: %s   F4 Dither: %s   F5 Colours: %s\n" % [
				"Native" if lines == 0 else "%dp" % lines, _on(GameSettings.dither),
				"15-bit" if GameSettings.color_15bit else "True"] \
			+ "F6 Wobble: %s   F7 Swim: %s   F8 CRT: %s   F9 Weather: %s\n" % [
				_on(GameSettings.wobble), _on(GameSettings.swim), _on(GameSettings.crt_enabled), "Rain" if rain else "Clear"] \
			+ "V viewpoint · P pause · F12 screenshot · Esc menu\n" \
			+ "%d fps  ·  %d k triangles  ·  %d draw calls" % [
				Engine.get_frames_per_second(),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]


static func _on(b: bool) -> String:
	return "On" if b else "Off"


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var filter := get_node_or_null("/root/CrtFilter")
	match event.physical_keycode:
		KEY_F1:
			_set_look((_look() + 1) % LOOK_NAMES.size())
			# The PS1 render is shown in the PlayStation picture; other looks (HD console included) go back to Enhanced.
			if filter:
				if _look() == 3:
					filter.set_picture_preset(GameSettings.PicturePreset.PLAYSTATION)
				elif GameSettings.picture_preset == GameSettings.PicturePreset.PLAYSTATION:
					filter.set_picture_preset(GameSettings.PicturePreset.ENHANCED)
			get_tree().reload_current_scene()
		KEY_F2:
			var p := GameSettings.next_picture_preset(GameSettings.picture_preset)
			if filter:
				filter.set_picture_preset(p)
			get_tree().reload_current_scene()
		KEY_F3:
			var i := GameSettings.RENDER_LINES.find(GameSettings.render_lines)
			GameSettings.render_lines = GameSettings.RENDER_LINES[(i + 1) % GameSettings.RENDER_LINES.size()]
			_changed(filter)
		KEY_F4:
			GameSettings.dither = not GameSettings.dither
			_changed(filter)
		KEY_F5:
			GameSettings.color_15bit = not GameSettings.color_15bit
			_changed(filter)
		KEY_F6:
			GameSettings.wobble = not GameSettings.wobble
			_changed(filter)
		KEY_F7:
			GameSettings.swim = not GameSettings.swim
			_changed(filter)
		KEY_F8:
			if filter:
				filter.set_enabled(not GameSettings.crt_enabled)
		KEY_F9:
			rain = not rain
			get_tree().reload_current_scene()
		KEY_V:
			view = (view + 1) % VIEWS.size()
			_apply_view()
		KEY_P:
			get_tree().paused = not get_tree().paused
		KEY_F12:
			var dir := OS.get_user_data_dir()
			var path := "%s/benchmark_%s_%d.png" % [dir, ["v01", "it1", "it2", "it3", "it4"][_look()], Time.get_unix_time_from_system()]
			get_viewport().get_texture().get_image().save_png(path)
			print("Saved ", path)
		KEY_ESCAPE:
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/menu.tscn")


static func _look() -> int:
	return GameSettings.gt_iter if GameSettings.gt_style else 0


static func _set_look(k: int) -> void:
	GameSettings.gt_style = k > 0
	if k > 0:
		GameSettings.gt_iter = k


func _changed(filter: Node) -> void:
	if filter:
		filter.picture_changed()
