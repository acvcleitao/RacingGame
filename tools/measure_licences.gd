extends SceneTree
## Measures licence test times (D-068): the AI drives each test in both modes (braking tests: it
## brakes hard for the box at the last moment) and the tool prints suggested medal targets
## (gold +2%, silver +10%, bronze +20% over the AI) for src/core/licences.gd.
## Run: godot --headless --fixed-fps 120 -s res://tools/measure_licences.gd [-- test_id]

var _results: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for t: Dictionary in Licences.LIST:
		if not only.is_empty() and not t["id"] in only:
			continue
		var line := "%s:" % t["id"]
		for mode in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
			var r: Array = await _drive(t, mode)
			var time: float = r[0]
			if time <= 0.0:
				line += "  %s FAILED (%s)" % ["R" if mode == Vehicle.Mode.REALISTIC else "A", r[1]]
			else:
				line += "  %s %.2f -> [%.1f, %.1f, %.1f]" % ["R" if mode == Vehicle.Mode.REALISTIC else "A", time, time * 1.2, time * 1.1, time * 1.02]
		print(line)
		_results.append(line)
	quit()


func _drive(t: Dictionary, mode: int) -> Array:
	var world := Node3D.new()
	root.add_child(world)
	var tr := Track.new()
	tr.definition = load(GameSettings.TRACKS[t["track"]]["path"])
	world.add_child(tr)
	var v := Vehicle.new()
	v.spec = load(t["car"])
	v.mode = mode
	v.transform = LicenceRun.start_transform(tr, t)
	world.add_child(v)
	var run := LicenceRun.new()
	run.track = tr
	run.vehicle = v
	run.test = t
	run.mode = mode
	world.add_child(run)
	var ai := AutoDriver.new()
	ai.vehicle = v
	ai.track = tr
	ai.pace = 0.92
	world.add_child(ai)
	var brake := int(t["kind"]) == Licences.Kind.BRAKE
	var frames := 0
	while run.state != LicenceRun.State.DONE and frames < 120 * 400:
		await physics_frame
		frames += 1
		if brake and run.state == LicenceRun.State.RUNNING:
			var speed := v.linear_velocity.length()
			var left := maxf(run.length - run.distance, 0.5)
			var need := speed * speed / (2.0 * left)
			if need > 7.0 or not ai.enabled:
				ai.enabled = false
				v.throttle_input = 0.0
				v.brake_input = clampf(need / 9.0, 0.0, 1.0)
				v.steer_input = 0.0
	var out := [run.time if run.fail_reason == "" and run.state == LicenceRun.State.DONE else 0.0, run.fail_reason if run.fail_reason != "" else "timeout"]
	world.queue_free()
	await process_frame
	return out
