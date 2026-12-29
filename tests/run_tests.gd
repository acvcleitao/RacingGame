extends SceneTree
## Headless automated tests for the vehicle simulation.
## Run (after a one-time import):
##   godot --headless --path . --import
##   godot --headless --fixed-fps 120 --path . -s res://tests/run_tests.gd
## Exit code 0 = all passed.

const CAR := "res://data/cars/placeholder_coupe.tres"
const TICK := 120

var _failures: int = 0
var _test_failed: bool = false
var _passed: int = 0
var _world: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	print("=== RacingGame headless tests ===")
	GameSettings.settings_path = "user://test_settings.cfg"
	_begin("car data is valid"); _test_car_data(); _end()
	_begin("car settles on its suspension"); await _test_settles(); _end()
	_begin("realistic: accelerates straight, shifts up, weight moves rearward"); await _test_accelerates(); _end()
	_begin("realistic: brakes to a stop, weight moves forward"); await _test_brakes(); _end()
	_begin("realistic: steering right turns right"); await _test_turns_right(); _end()
	_begin("reverse engages from standstill"); await _test_reverse(); _end()
	_begin("manual gearbox shifts on request"); await _test_manual_shift(); _end()
	_begin("both modes stable at top speed"); await _test_high_speed_stable(); _end()
	_begin("arcade accelerates harder than realistic"); await _test_arcade_faster(); _end()
	_begin("arcade drift lasts while the button is held and ends on release"); await _test_arcade_drift(); _end()
	_begin("automatic gearbox shifts down while drifting"); await _test_drift_downshift(); _end()
	_begin("quick drift taps and direction switches never count as a crash"); await _test_drift_taps(); _end()
	_begin("tyre marks: none when cruising, laid by drifting and hard braking"); await _test_skid_marks(); _end()
	_begin("big crashes throw the car (both modes)"); await _test_crash_launch(); _end()
	_begin("car damage: components, dents, lost parts, scrapes, weaker car, light bumps harmless, switch off"); await _test_damage(); _end()
	_begin("weather: looks, grip, lightning, wind"); await _test_weather(); _end()
	_begin("hazards: earthquake jolts and boulders, volcano and lava bombs"); await _test_hazards(); _end()
	_begin("wonky cars: rocket, hop and glide, kaboom blast, spikes, Arcade only"); await _test_wonky(); _end()
	_begin("realistic never uses drift assist"); await _test_realistic_no_drift(); _end()
	_begin("mode switch swaps handling model"); await _test_mode_switch(); _end()
	_begin("keyboard steering taps never spin the car (both modes, 40-130 km/h)"); await _test_keyboard_taps(); _end()
	_begin("tracks build; banking raises the outside of corners"); await _test_track_build(); _end()
	_begin("grass slows the car (realistic)"); await _test_grass_slower(); _end()
	_begin("lap timer counts laps and rejects shortcuts"); await _test_lap_timer(); _end()
	_begin("slipstream cuts drag"); await _test_slipstream(); _end()
	_begin("car settles straight with the wheel centred; wet roads have less grip"); await _test_straight_and_wet(); _end()
	_begin("tyre stacks get knocked over"); await _test_tyre_physics(); _end()
	_begin("wrong-way warning after driving against the track direction"); await _test_wrong_way(); _end()
	_begin("realistic driving line: blue when slow, red where the car is too fast"); await _test_driving_line(); _end()
	_begin("pause menu freezes the car and resumes; volume settings apply"); await _test_pause(); _end()
	_begin("driving assists: ABS and traction control settings for the player's car"); await _test_assists(); _end()
	_begin("controls can be remapped in Settings; swaps, refusals and reset"); await _test_rebinding(); _end()
	_begin("careers: starter car, prizes and bonuses, saving, damaged-file recovery, separate modes"); await _test_career(); _end()
	_begin("car shop: prices, makers, buying, test drive"); await _test_shop(); _end()
	_begin("setup menu: track, car and race tabs, summary, fits a 720p screen"); await _test_setup_menu(); _end()
	_begin("missions: catalogue, medals, rewards, saving, menu start and return"); await _test_missions(); _end()
	_begin("story mode: chapters, unlocks, prizes, separate save, menu flow, rival"); await _test_story(); _end()
	_begin("auto driver laps: Hillcrest (realistic + arcade), Canyon (arcade)"); await _test_auto_laps(); _end()
	_begin("new tracks: build, no self-crossing, AI lap (all themed and real-circuit tracks)"); await _test_new_tracks(); _end()
	_begin("racing line stays on the road and is smoother than the centre line"); await _test_racing_line(); _end()
	_begin("faster AI overtakes a slower car without crashing into it"); await _test_overtake(); _end()
	_begin("full races finish: Hillcrest (realistic), Canyon (arcade)"); await _test_races(); _end()
	_begin("every car in the roster drives, stays stable and laps"); await _test_roster(); _end()
	_begin("controller: stick response, split-screen actions, any pad in single player"); _test_controller(); _end()
	_begin("career races roll conditions that fit the track and pay a bonus"); _test_career_conditions(); _end()
	_begin("split screen: two players, two views and HUDs, both race the AI"); await _test_split_screen(); _end()
	_begin("quick race in steps: race, then car (player 2's own car and controls), then go"); await _test_quick_steps(); _end()
	_begin("braking guide: chevrons before the corners that need braking, setting on/off"); await _test_braking_guide(); _end()
	_begin("controller remapping: rebind, swap, refuse fixed inputs, reset, player 2 on the arrow keys"); await _test_pad_remap(); _end()
	_begin("licence tests: catalogue, medals and licence bonus, a timed run, failures, menu"); await _test_licences(); _end()
	_begin("garage: upgrades, paint, finishes, decals, saved, on the car, menus"); await _test_garage(); _end()
	_begin("crates: catalogue, drops, opening, inventory, extras on the car, menu"); await _test_crates(); _end()
	_begin("joke parts: worse car, bigger prizes, saved, square tyres thump"); await _test_joke_parts(); _end()
	_begin("film-car signatures: KITT voice and scanner, light bar, time trails, smoke, horns; electric sound"); await _test_signatures(); _end()
	_begin("performance ratings rank the roster sensibly"); _test_performance_rating(); _end()
	_begin("championship: four different tracks, points and standings, next round"); await _test_championship(); _end()
	_begin("reverse layouts: every track builds and the AI laps it the other way"); await _test_reverse_tracks(); _end()
	print("=== %d passed, %d failed ===" % [_passed, _failures])
	quit(1 if _failures > 0 else 0)


# --- helpers ---------------------------------------------------------------------------------

func _begin(test_name: String) -> void:
	_test_failed = false
	print("- " + test_name)


func _end() -> void:
	if _world:
		_world.queue_free()
		_world = null
	if _test_failed:
		_failures += 1
		print("  FAIL")
	else:
		_passed += 1
		print("  ok")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_test_failed = true
		print("  assertion failed: " + msg)


func _spawn(mode: Vehicle.Mode, car: String = CAR) -> Vehicle:
	_world = Node3D.new()
	root.add_child(_world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 2, 4000)
	shape.shape = box
	shape.position = Vector3(0, -1, 0)
	ground.add_child(shape)
	_world.add_child(ground)
	var v := Vehicle.new()
	v.spec = load(car)
	v.mode = mode
	v.position = Vector3(0, 0.6, 0)
	_world.add_child(v)
	return v


func _steps(n: int) -> void:
	for i in n:
		await physics_frame


func _drive(v: Vehicle, seconds: float, throttle: float, brake: float = 0.0, steer: float = 0.0, handbrake: float = 0.0) -> void:
	v.throttle_input = throttle
	v.brake_input = brake
	v.steer_input = steer
	v.handbrake_input = handbrake
	await _steps(int(seconds * TICK))


func _loads(v: Vehicle) -> Vector2:
	return Vector2(v.wheels[0].load + v.wheels[1].load, v.wheels[2].load + v.wheels[3].load)


func _finite(v: Vehicle) -> bool:
	return v.global_position.is_finite() and v.linear_velocity.is_finite()


# --- tests -------------------------------------------------------------------------------------

func _test_car_data() -> void:
	var spec: CarSpec = load(CAR)
	_check(spec != null, "car spec loads")
	if spec == null:
		return
	_check(spec.realistic != null and spec.arcade != null, "both handling tunings present")
	_check(is_equal_approx(spec.torque_at(5000.0), 280.0), "torque curve lookup")
	for i in range(1, spec.gear_ratios.size()):
		_check(spec.gear_ratios[i] < spec.gear_ratios[i - 1], "gear ratios descend")


func _test_settles() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(3 * TICK)
	_check(v.grounded_count == 4, "all wheels grounded (got %d)" % v.grounded_count)
	_check(v.linear_velocity.length() < 0.05, "at rest (speed %.3f)" % v.linear_velocity.length())
	var l := _loads(v)
	var weight := v.spec.mass * Vehicle.GRAVITY
	_check(absf(l.x + l.y - weight) / weight < 0.05, "wheel loads carry the weight (%.0f vs %.0f)" % [l.x + l.y, weight])
	var front := l.x / (l.x + l.y)
	_check(absf(front - v.spec.weight_front) < 0.04, "front weight share %.2f ~ %.2f" % [front, v.spec.weight_front])
	_check(v.global_transform.basis.y.y > 0.99, "body level")


func _test_accelerates() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	await _drive(v, 1.0, 1.0)
	var l := _loads(v)
	_check(l.y > l.x, "rear loaded under acceleration (front %.0f, rear %.0f)" % [l.x, l.y])
	await _drive(v, 5.0, 1.0)
	print("    speed after 6 s: %.1f km/h, gear %d" % [v.speed_kmh(), v.gear])
	_check(v.speed_forward > 22.0, "reached > 80 km/h in 6 s")
	_check(v.speed_forward < 45.0, "not unrealistically fast in 6 s")
	_check(absf(v.global_position.x) < 1.5, "drove straight (x drift %.2f)" % v.global_position.x)
	_check(v.gear >= 2, "automatic upshifted (gear %d)" % v.gear)


func _test_brakes() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	await _drive(v, 6.0, 1.0)
	var start_speed := v.speed_forward
	var start := v.global_position
	await _drive(v, 0.3, 0.0, 1.0)
	var l := _loads(v)
	_check(l.x > l.y, "front loaded under braking (front %.0f, rear %.0f)" % [l.x, l.y])
	var stopped := false
	for i in 6 * TICK:
		await physics_frame
		if v.speed_forward < 0.3:
			stopped = true
			break
	var dist := v.global_position.distance_to(start)
	print("    stopped from %.1f km/h in %.1f m" % [start_speed * 3.6, dist])
	_check(start_speed > 20.0, "reached braking test speed")
	_check(stopped, "came to a stop")
	_check(absf(v.global_position.x) < 1.5, "braked in a straight line")
	_check(dist < start_speed * start_speed / (2.0 * 0.7 * Vehicle.GRAVITY) + 5.0, "stopping distance plausible")


func _test_turns_right() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	await _drive(v, 3.0, 0.6)
	var x0 := v.global_position.x
	await _drive(v, 2.0, 0.3, 0.0, 1.0)
	var fwd := -v.global_transform.basis.z
	_check(v.global_position.x - x0 > 5.0, "moved right (dx %.1f)" % (v.global_position.x - x0))
	_check(fwd.x > 0.3, "heading turned right (fwd.x %.2f)" % fwd.x)
	_check(v.global_transform.basis.y.y > 0.9, "stayed upright")


func _test_reverse() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	await _drive(v, 2.0, 0.0, 1.0)
	_check(v.gear == -1, "reverse gear selected")
	_check(v.speed_forward < -1.0, "moving backwards (%.2f m/s)" % v.speed_forward)


func _test_manual_shift() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	v.automatic = false
	await _drive(v, 2.0, 1.0)
	_check(v.gear == 1, "manual stays in 1st without input")
	v.shift_up()
	await _drive(v, 0.5, 1.0)
	_check(v.gear == 2, "shift up to 2nd")
	v.shift_down()
	_check(v.gear == 1, "shift down to 1st")


func _test_high_speed_stable() -> void:
	for mode in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var v := _spawn(mode)
		await _steps(TICK)
		await _drive(v, 20.0, 1.0)
		var name := v.handling.mode_name()
		print("    %s top speed after 20 s: %.0f km/h" % [name, v.speed_kmh()])
		_check(_finite(v), name + ": physics values finite")
		_check(v.global_transform.basis.y.y > 0.97, name + ": upright and level")
		_check(absf(v.global_position.x) < 4.0, name + ": straight line (x %.2f)" % v.global_position.x)
		_check(v.grounded_count == 4, name + ": all wheels on ground")
		_world.queue_free()
		_world = null
		await _steps(2)


func _test_arcade_faster() -> void:
	var speeds := {}
	for mode in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var v := _spawn(mode)
		await _steps(TICK)
		await _drive(v, 6.0, 1.0)
		speeds[mode] = v.speed_forward
		_world.queue_free()
		_world = null
		await _steps(2)
	print("    6 s: realistic %.0f km/h, arcade %.0f km/h" % [speeds[Vehicle.Mode.REALISTIC] * 3.6, speeds[Vehicle.Mode.ARCADE] * 3.6])
	_check(speeds[Vehicle.Mode.ARCADE] > speeds[Vehicle.Mode.REALISTIC] * 1.1, "arcade at least 10% faster")


func _test_arcade_drift() -> void:
	var v := _spawn(Vehicle.Mode.ARCADE)
	await _steps(TICK)
	await _drive(v, 3.0, 1.0)
	var entry_speed := v.speed_forward
	var prev_fwd := -v.global_transform.basis.z
	var turned := 0.0
	var drifted := false
	var dropped_out := false
	var max_beta := 0.0
	# Hold the drift button while steering right for 2.5 s: the drift must last the whole time.
	v.steer_input = 1.0
	v.handbrake_input = 1.0
	v.throttle_input = 0.8
	for i in int(2.5 * TICK):
		await physics_frame
		if i > 10:
			if v.handling.is_drifting:
				drifted = true
			elif drifted:
				dropped_out = true
		max_beta = maxf(max_beta, absf(v.body_slip_angle()))
		var fwd_now := -v.global_transform.basis.z
		turned += rad_to_deg(prev_fwd.signed_angle_to(fwd_now, Vector3.UP))
		prev_fwd = fwd_now
	var mid_speed := v.linear_velocity.length()
	var right_turn := turned < -45.0
	# Release: drift ends immediately and the car straightens.
	v.handbrake_input = 0.0
	await _steps(3)
	var ended := not v.handling.is_drifting
	await _drive(v, 3.0, 0.7, 0.0, 0.0)
	print("    entry %.0f km/h, drift angle max %.0f°, speed after 2.5 s drift %.0f km/h, turned %.0f°, final angle %.0f°" % [
		entry_speed * 3.6, rad_to_deg(max_beta), mid_speed * 3.6, turned, rad_to_deg(v.body_slip_angle())])
	_check(drifted, "drift state engaged")
	_check(not dropped_out, "drift lasted while the button was held")
	_check(right_turn, "drifted around to the right (turned %.0f°)" % turned)
	_check(max_beta > deg_to_rad(15.0), "car slid sideways (> 15°)")
	_check(max_beta < deg_to_rad(70.0), "did not spin out")
	_check(mid_speed > entry_speed * 0.6, "kept speed while drifting")
	_check(ended, "drift ended when the button was released")
	_check(absf(v.body_slip_angle()) < deg_to_rad(8.0), "recovered to straight line")
	_check(v.global_transform.basis.y.y > 0.9, "stayed upright")


func _test_drift_downshift() -> void:
	var v := _spawn(Vehicle.Mode.ARCADE)
	await _steps(TICK)
	await _drive(v, 6.0, 1.0)
	var top_gear := v.gear
	await _drive(v, 3.0, 0.0, 0.6, 1.0, 1.0)
	var speed := v.linear_velocity.length() * 3.6
	print("    gear %d at full speed -> gear %d after drifting and braking down to %.0f km/h" % [top_gear, v.gear, speed])
	_check(top_gear >= 3, "reached a high gear first")
	_check(v.gear < top_gear, "automatic gearbox shifted down during the drift")
	_check(v.gear <= 3 or speed > 120.0, "gear suits the speed")


func _test_drift_taps() -> void:
	for steer in [0.6, 1.0]:
		for hold in [8, 30, 45, 70]:
			var v := _spawn(Vehicle.Mode.ARCADE)
			await _steps(TICK)
			await _drive(v, 4.0, 1.0)
			var base_y := v.global_position.y
			var rise := 0.0
			for s in [[1.0, hold, steer], [0.0, 6, steer], [1.0, hold, -steer], [0.0, 2 * TICK, 0.0]]:
				v.handbrake_input = s[0]
				v.steer_input = s[2]
				for i in s[1]:
					await physics_frame
					rise = maxf(rise, v.global_position.y - base_y)
			_check(v.crashes == 0 and rise < 0.05, "steer %.1f, %d-tick taps: no crash launch (crashes %d, rise %.2f m)" % [steer, hold, v.crashes, rise])
			_world.queue_free()
			_world = null
			await _steps(1)


func _test_skid_marks() -> void:
	var v := _spawn(Vehicle.Mode.ARCADE)
	var marks := SkidMarks.new()
	_world.add_child(marks)
	await _steps(TICK)
	await _drive(v, 4.0, 0.7)
	var cruise := marks.laid
	await _drive(v, 2.0, 1.0, 0.0, 0.8, 1.0)
	var drift := marks.laid - cruise
	await _drive(v, 1.5, 0.0, 0.0, 0.0, 0.0)
	await _drive(v, 2.0, 1.0)
	var before_brake := marks.laid
	await _drive(v, 1.5, 0.0, 1.0)
	var brake := marks.laid - before_brake
	print("    marks: cruising %d, drifting %d, hard braking %d" % [cruise, drift, brake])
	_check(cruise == 0, "no marks while cruising")
	_check(drift > 10, "drifting lays marks")
	_check(brake > 4, "hard braking lays marks")
	_world.queue_free()
	_world = null
	await _steps(1)
	_check(SkidMarks.current == null, "marks layer unregisters when the scene ends")


func _test_crash_launch() -> void:
	for mode in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		var v := _spawn(mode)
		var wall := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(30, 1.2, 1)
		shape.shape = box
		wall.add_child(shape)
		wall.position = Vector3(0, 0.6, -60)
		_world.add_child(wall)
		await _steps(TICK)
		v.linear_velocity = Vector3(0, 0, -45)
		var max_h := 0.0
		var crashed := false
		for i in 2 * TICK:
			v.throttle_input = 1.0
			await physics_frame
			max_h = maxf(max_h, v.global_position.y)
			crashed = crashed or v.crash_timer > 0.0
		print("    %s: hit wall at 162 km/h, flew up to %.1f m" % ["Realistic" if mode == Vehicle.Mode.REALISTIC else "Arcade", max_h])
		_check(crashed, "big impact detected")
		_check(max_h > 2.0, "car was thrown into the air")
		_check(_finite(v), "physics values finite")
		_world.queue_free()
		_world = null
		await _steps(2)
	# Gentle bump: no launch.
	var g := _spawn(Vehicle.Mode.ARCADE)
	var wall2 := StaticBody3D.new()
	var shape2 := CollisionShape3D.new()
	var box2 := BoxShape3D.new()
	box2.size = Vector3(30, 1.2, 1)
	shape2.shape = box2
	wall2.add_child(shape2)
	wall2.position = Vector3(0, 0.6, -20)
	_world.add_child(wall2)
	await _steps(TICK)
	g.linear_velocity = Vector3(0, 0, -4)
	await _steps(2 * TICK)
	_check(g.crashes == 0, "slow bump does not launch the car")


func _damage_wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	wall.position = at
	_world.add_child(wall)


func _test_damage() -> void:
	# Head-on into a wall at about 80 km/h.
	var v := _spawn(Vehicle.Mode.REALISTIC)
	_damage_wall(Vector3(0, 0.6, -40), Vector3(30, 1.2, 1))
	await _steps(TICK)
	var first := []
	v.damage.damaged.connect(func(part: int, _amount: float) -> void: first.append(part))
	var pieces := v.damage.pieces_left()
	v.linear_velocity = Vector3(0, 0, -22)
	v._vel_history.clear()
	await _steps(2 * TICK)
	var d := v.damage
	print("    front hit: %s, health %.0f%%, pieces %d of %d, body verts %d, deformation %.1f" % [d.comp, d.health(), d.pieces_left(), pieces, d.deform.vertex_count(), d.deform.deformation()])
	_check(d.comp[CarDamage.Part.BODY_FRONT] > 0.3, "front bodywork damaged")
	_check(d.comp[CarDamage.Part.RADIATOR] > 0.1 and d.comp[CarDamage.Part.RADIATOR] > d.comp[CarDamage.Part.WHEEL_RL], "the radiator behind the nose is hit, the rear wheels are not")
	_check(d.comp[CarDamage.Part.BODY_REAR] == 0.0, "the rear is untouched")
	_check(not first.is_empty() and first[0] == CarDamage.Part.BODY_FRONT, "the first hit lands on the front")
	_check(d.health() < 95.0 and d.power_factor(0.9) < 1.0, "health and power drop")
	_check(d.deform.deformation() > 1.0, "the body mesh is dented")
	_check(d.pieces_left() < pieces, "the front bumper came off")
	print("    hood open %.2f, windscreen %.2f, lamps %s" % [d.piece_open("hood"), d.glass[0], d.lamps])
	_check(d.piece_open("hood") > 0.0 or not d.has_piece("hood"), "the hood springs open or tears off")
	_check(d.glass[0] > 0.0 and d.glass[1] == 0.0, "the windscreen cracks, the rear window does not")
	_check(d.lamps[0] + d.lamps[1] >= 1.0 and d.lamps[2] + d.lamps[3] == 0.0, "the headlights smash, the tail lights do not")
	_check(d.scrape_count() >= 1, "the hit left scrape marks (%d)" % d.scrape_count())
	var loose := 0
	for n in _world.get_children():
		if n is RigidBody3D and not n is Vehicle and (n as RigidBody3D).collision_layer == CarDamage.PART_LAYER:
			loose += 1
	_check(loose >= 1, "the lost part lies in the world (%d)" % loose)
	_check(_finite(v), "physics values finite")
	_world.queue_free()
	_world = null
	await _steps(2)
	# A big crash tears the hood off.
	var bv := _spawn(Vehicle.Mode.REALISTIC)
	_damage_wall(Vector3(0, 0.6, -40), Vector3(30, 1.2, 1))
	await _steps(TICK)
	bv.linear_velocity = Vector3(0, 0, -36)
	bv._vel_history.clear()
	await _steps(2 * TICK)
	print("    big crash: health %.0f%%, hood %s, windscreen %.2f" % [bv.damage.health(), "on" if bv.damage.has_piece("hood") else "off", bv.damage.glass[0]])
	_check(not bv.damage.has_piece("hood"), "a big crash tears the hood off")
	_world.queue_free()
	_world = null
	await _steps(2)
	# Side swipe into a wall on the right.
	var sv := _spawn(Vehicle.Mode.ARCADE)
	_damage_wall(Vector3(2.5, 0.6, 0), Vector3(1, 1.2, 30))
	await _steps(TICK)
	sv.linear_velocity = Vector3(10.0, 0, 0)
	sv._vel_history.clear()
	await _steps(2 * TICK)
	var sd := sv.damage
	print("    side hit: %s" % [sd.comp])
	_check(sd.comp[CarDamage.Part.BODY_RIGHT] > 0.05 and sd.comp[CarDamage.Part.BODY_RIGHT] > sd.comp[CarDamage.Part.BODY_LEFT], "right side damaged")
	_check(sd.comp[CarDamage.Part.WHEEL_FR] + sd.comp[CarDamage.Part.WHEEL_RR] >= sd.comp[CarDamage.Part.WHEEL_FL] + sd.comp[CarDamage.Part.WHEEL_RL], "right wheels take more than left")
	_world.queue_free()
	_world = null
	await _steps(2)
	# A hard hit on the right: that door swings open or comes off, the left one stays shut.
	var dv := _spawn(Vehicle.Mode.REALISTIC)
	_damage_wall(Vector3(2.5, 0.6, 0), Vector3(1, 1.2, 30))
	await _steps(TICK)
	dv.linear_velocity = Vector3(20.0, 0, 0)
	dv._vel_history.clear()
	await _steps(2 * TICK)
	print("    hard side hit: right door %.2f, left door %.2f, right side %.2f" % [dv.damage.piece_open("right door"), dv.damage.piece_open("left door"), dv.damage.comp[CarDamage.Part.BODY_RIGHT]])
	_check((dv.damage.piece_loose("right door") or not dv.damage.has_piece("right door")) and not dv.damage.piece_loose("left door") and dv.damage.has_piece("left door"), "the hit door's latch gives or it comes off, the other stays shut")
	_world.queue_free()
	_world = null
	await _steps(2)
	# A loose door swings: open when stopped after the latch gives, shut by the wind at speed, thrown
	# open by hard braking, and knocked off after enough further hits.
	var lv := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	var ld := lv.damage
	ld.comp[CarDamage.Part.BODY_RIGHT] = 0.4
	ld._place_pieces()
	await _steps(TICK / 2)
	var opened := ld.piece_open("right door")
	# Then fed steady driving (no test-rig forces): cruising at 108 km/h, then braking at 1 g from 54.
	ld.set_physics_process(false)
	for i in 3 * TICK:
		ld._swing(1.0 / TICK, Vector3.ZERO, 30.0)
	var at_speed := ld.piece_open("right door")
	for piece: Dictionary in ld._pieces:
		if piece["name"] == "right door":
			piece["latched"] = false
			piece["ang"] = CarDamage.DOOR_AJAR
	var braked := 0.0
	for i in 2 * TICK:
		ld._swing(1.0 / TICK, Vector3(0, 0, -10.0), maxf(15.0 - 10.0 * float(i) / TICK, 0.0))
		braked = maxf(braked, ld.piece_open("right door"))
	ld.set_physics_process(true)
	var hinge := 0.0
	for piece: Dictionary in ld._pieces:
		if piece["name"] == "right door":
			hinge = piece["hinge"]
	var knocks := 0
	while ld.has_piece("right door") and knocks < 12:
		ld.impact(Vector3(-6.0, 0, 0))
		knocks += 1
	print("    loose door: open %.2f stopped, %.2f at 108 km/h, %.2f braking from 54 km/h (hinges %.2f); off after %d knocks" % [opened, at_speed, braked, hinge, knocks])
	_check(opened > 0.15, "a loose door swings open")
	_check(at_speed < 0.12, "the wind shuts it at speed")
	_check(braked > 0.25, "hard braking throws it open")
	_check(knocks >= 2 and not ld.has_piece("right door") and ld.has_piece("left door"), "more knocks tear it off")
	_world.queue_free()
	_world = null
	await _steps(2)
	# Scraping along a wall at speed: long scrape marks, no damage.
	var sc := _spawn(Vehicle.Mode.ARCADE)
	_damage_wall(Vector3(1.05, 0.6, -30), Vector3(0.2, 1.2, 60))
	await _steps(TICK)
	for i in TICK:
		sc.linear_velocity = Vector3(0.6, sc.linear_velocity.y, -18.0)
		sc._vel_history.clear()
		await physics_frame
	var longest := 0.0
	for s: Dictionary in sc.damage._scrapes:
		longest = maxf(longest, (s["a"] as Vector3).distance_to(s["b"]))
	print("    wall scrape: %d marks, longest %.2f m, health %.1f%%" % [sc.damage.scrape_count(), longest, sc.damage.health()])
	_check(sc.damage.scrape_count() >= 1 and longest > 0.3, "sliding along a wall draws a long scrape")
	_check(sc.damage.health() > 97.0, "scraping alone does almost no damage")
	_world.queue_free()
	_world = null
	await _steps(2)
	# A light bump does no damage but scuffs the paint.
	var g := _spawn(Vehicle.Mode.REALISTIC)
	_damage_wall(Vector3(0, 0.6, -15), Vector3(30, 1.2, 1))
	await _steps(TICK)
	g.linear_velocity = Vector3(0, 0, -2.8)
	g._vel_history.clear()
	await _steps(2 * TICK)
	_check(g.damage.health() == 100.0 and g.damage.deform.deformation() == 0.0, "light bump: no damage, no dent (health %.1f)" % g.damage.health())
	_world.queue_free()
	_world = null
	await _steps(2)
	# Components change the car: a broken engine costs speed, a broken gearbox its top gears,
	# a bent front wheel pulls the car to its side.
	var speeds := []
	for wrecked in [false, true]:
		var c := _spawn(Vehicle.Mode.REALISTIC)
		await _steps(TICK)
		if wrecked:
			c.damage.comp[CarDamage.Part.ENGINE] = 1.0
		for i in 6 * TICK:
			c.throttle_input = 1.0
			await physics_frame
		speeds.append(c.speed_kmh())
		if wrecked:
			c.damage.comp[CarDamage.Part.GEARBOX] = 1.0
			var n := c.spec.gear_ratios.size()
			_check(c._top_gear() == n - 2 and c._shift_time() > c.spec.shift_time * 2.0, "a broken gearbox loses two gears and shifts slowly")
			c.damage.comp[CarDamage.Part.WHEEL_FR] = 1.0
			_check(c.damage.steer_pull(0.0) < -0.03 and c.damage.wheel_grip(1) < 0.75, "a broken front-right wheel pulls right and grips less")
			c.damage.comp[CarDamage.Part.BODY_FRONT] = 1.0
			_check(c.damage.drag_mult() > 1.05, "smashed bodywork adds drag")
		_world.queue_free()
		_world = null
		await _steps(2)
	print("    speed after 6 s: %.0f km/h as new, %.0f km/h with a broken engine" % speeds)
	_check(speeds[1] < speeds[0] * 0.9, "a broken engine makes the car slower")
	# A broken wheel comes off: much slower, and the car drags to that side.
	var runs := []
	for lost in [false, true]:
		var c := _spawn(Vehicle.Mode.REALISTIC)
		await _steps(TICK)
		if lost:
			c.damage.lose_wheel(1)
		for i in 5 * TICK:
			c.throttle_input = 1.0
			await physics_frame
		runs.append([c.speed_kmh(), c.global_position.x])
		if lost:
			var rolling := 0
			for n in _world.get_children():
				if n is RigidBody3D and (n as RigidBody3D).collision_layer == CarDamage.PART_LAYER:
					rolling += 1
			_check(rolling == 1 and c.damage.wheel_grip(1) < 0.3, "the wheel rolls away and the corner has almost no grip")
			_check(_finite(c), "physics values finite with a wheel off")
		_world.queue_free()
		_world = null
		await _steps(2)
	print("    after 5 s: %.0f km/h, drift %.1f m with four wheels; %.0f km/h, drift %.1f m with the front-right wheel off" % [runs[0][0], runs[0][1], runs[1][0], runs[1][1]])
	_check(runs[1][0] < runs[0][0] * 0.85 and runs[1][1] > runs[0][1] + 1.0, "a lost wheel slows the car and pulls it to that side")
	# Switched off: no damage.
	CarDamage.enabled = false
	var o := _spawn(Vehicle.Mode.REALISTIC)
	_damage_wall(Vector3(0, 0.6, -40), Vector3(30, 1.2, 1))
	await _steps(TICK)
	var opieces := o.damage.pieces_left()
	o.linear_velocity = Vector3(0, 0, -22)
	o._vel_history.clear()
	await _steps(2 * TICK)
	_check(o.damage.health() == 100.0 and o.damage.pieces_left() == opieces and o.damage.scrape_count() == 0 and o.damage.deform.deformation() == 0.0, "damage off: the car stays as new")
	CarDamage.enabled = true
	_world.queue_free()
	_world = null
	await _steps(2)


func _test_weather() -> void:
	var dry: TrackDefinition = load("res://data/tracks/hillcrest_circuit.tres")
	var wet: TrackDefinition = load("res://data/tracks/corkscrew_hills.tres")
	_check(Weather.default_for(dry) == Weather.Kind.CLEAR and Weather.default_for(wet) == Weather.Kind.RAIN, "each track keeps its own weather by default")
	# Time of day (D-048): each track keeps its own; night adds street lamps and stars, on a copy.
	var neon: TrackDefinition = load("res://data/tracks/neon_boulevard.tres")
	var coast: TrackDefinition = load("res://data/tracks/seaside_highway.tres")
	_check(TimeOfDay.default_for(dry) == TimeOfDay.Kind.DAY and TimeOfDay.default_for(neon) == TimeOfDay.Kind.NIGHT and TimeOfDay.default_for(coast) == TimeOfDay.Kind.DUSK, "each track keeps its own time of day")
	var night := TimeOfDay.apply(dry, TimeOfDay.Kind.NIGHT)
	_check(night != dry and night.street_lights and night.stars and night.sun_energy < 0.5 and not dry.street_lights, "night: street lamps, stars and moonlight (on a copy)")
	var day := TimeOfDay.apply(neon, TimeOfDay.Kind.DAY)
	_check(not day.street_lights and day.sun_energy > 1.0 and TimeOfDay.apply(dry, TimeOfDay.Kind.DAY) == dry, "day on a night track; the track's own time leaves it as it is")
	_check(TimeOfDay.needs_lights(TimeOfDay.Kind.DUSK) and not TimeOfDay.needs_lights(TimeOfDay.Kind.DAY), "lights on at dusk")
	var snow := Weather.apply(dry, Weather.Kind.SNOW)
	_check(snow.ground_color.v > 0.8 and snow != dry and dry.ground_color.v < 0.7, "snow whitens the ground (on a copy)")
	_check(Weather.apply(dry, Weather.Kind.STORM).rain and not Weather.apply(wet, Weather.Kind.CLEAR).rain, "storms are wet, clear skies are dry")
	_check(Weather.apply(dry, Weather.Kind.SAND).fog_density > dry.fog_density * 3.0, "sandstorms cut visibility")
	var grips := []
	for k in [Weather.Kind.CLEAR, Weather.Kind.RAIN, Weather.Kind.STORM, Weather.Kind.SNOW, Weather.Kind.SAND]:
		grips.append(Weather.grip(dry, k))
	print("    grip: clear %.2f rain %.2f storm %.2f snow %.2f sand %.2f" % grips)
	_check(grips[0] == 1.0 and grips[3] < grips[2] and grips[2] < grips[1] and grips[1] < 1.0 and grips[4] < 1.0, "grip: snow < storm < rain < clear")
	# Every kind builds without errors; the storm flashes.
	_world = Node3D.new()
	root.add_child(_world)
	var env := Environment.new()
	var sun := DirectionalLight3D.new()
	_world.add_child(sun)
	var storm: Weather
	for k in [Weather.Kind.RAIN, Weather.Kind.SNOW, Weather.Kind.SAND, Weather.Kind.STORM]:
		var w := Weather.new()
		w.kind = k
		w.env = env
		w.sun = sun
		_world.add_child(w)
		storm = w
	storm._next_flash = 0.1
	var peak := 0.0
	for i in 60:
		await process_frame
		peak = maxf(peak, sun.light_energy)
	_check(storm.flashes >= 1 and peak > 2.0, "lightning flashes the scene (%d, peak %.1f)" % [storm.flashes, peak])
	_world.queue_free()
	_world = null
	await _steps(2)
	# Side wind pushes a car off a straight line.
	var drift := []
	for strength in [0.0, 1.4]:
		Vehicle.wind_strength = strength
		Vehicle.wind_dir = Vector3.RIGHT
		var v := _spawn(Vehicle.Mode.REALISTIC)
		await _steps(TICK)
		for i in 4 * TICK:
			v.throttle_input = 0.6
			await physics_frame
		drift.append(v.global_position.x)
		_world.queue_free()
		_world = null
		await _steps(2)
	Vehicle.wind_strength = 0.0
	print("    sideways after 4 s: %.2f m calm, %.2f m in wind" % drift)
	_check(drift[1] > drift[0] + 0.08, "wind pushes the car sideways")


func _test_hazards() -> void:
	seed(20261228)
	# Earthquake on open ground: the camera shakes, cars are jolted but take no damage.
	var v := _spawn(Vehicle.Mode.REALISTIC)
	var hz := Hazards.new()
	hz.player = v
	_world.add_child(hz)
	hz._rng.seed = 20261228
	await _steps(TICK)
	var warned := []
	hz.warning.connect(func(t: String) -> void: warned.append(t))
	hz.trigger(Hazards.Kind.EARTHQUAKE)
	var max_up := 0.0
	var max_shake := 0.0
	for i in 5 * TICK:
		await physics_frame
		max_up = maxf(max_up, v.linear_velocity.y)
		max_shake = maxf(max_shake, Hazards.shake)
	print("    quake: shake %.2f, jolt up to %.2f m/s, health %.0f%%, crashes %d" % [max_shake, max_up, v.damage.health(), v.crashes])
	_check(warned == ["EARTHQUAKE!"] and max_shake > 0.8, "warning and camera shake")
	_check(max_up > 0.4 and v.damage.health() == 100.0 and v.crashes == 0, "cars are jolted, the quake itself does no damage")
	# A boulder on the road: driving into it hurts.
	await _steps(2 * TICK)
	v.global_transform = Transform3D(Basis.IDENTITY, Vector3(v.global_position.x, 0.6, v.global_position.z))
	v.angular_velocity = Vector3.ZERO
	v.linear_velocity = Vector3.ZERO
	hz._rng.seed = 77
	var rock := hz.spawn_boulder(Vector3(v.global_position.x, 1.3, v.global_position.z - 14), Vector3.ZERO, 1.3)
	rock.angular_velocity = Vector3.ZERO
	await _steps(TICK)
	rock.linear_velocity = Vector3.ZERO
	rock.angular_velocity = Vector3.ZERO
	rock.global_position = Vector3(v.global_position.x, rock.global_position.y, v.global_position.z - 14)
	_check(v.damage.health() == 100.0, "no damage before the boulder hit")
	v.linear_velocity = Vector3(0, 0, -20)
	v._vel_history.clear()
	await _steps(2 * TICK)
	print("    boulder hit: health %.0f%%" % v.damage.health())
	_check(v.damage.health() < 97.0, "hitting a boulder damages the car")
	_world.queue_free()
	_world = null
	await _steps(2)
	# Volcano track: the volcano stands clear of the track, erupts, and a lava bomb throws a car.
	var tr := _make_track("res://data/tracks/sunset_canyon_rush.tres")
	var car := Vehicle.new()
	car.spec = load(CAR)
	car.transform = tr.spawn_transform
	_world.add_child(car)
	var vz := Hazards.new()
	vz.track = tr
	vz.player = car
	_world.add_child(vz)
	await _steps(TICK)
	var near := INF
	for sp in tr.samples:
		near = minf(near, Vector2(sp.x, sp.z).distance_to(Vector2(vz.volcano_top.x, vz.volcano_top.z)))
	_check(vz.kinds.has(Hazards.Kind.VOLCANO) and near > 400.0, "the volcano stands well clear of the track (%.0f m)" % near)
	vz.trigger(Hazards.Kind.VOLCANO)
	await _steps(3 * TICK)
	_check(vz.bombs >= 2, "lava bombs fall during the eruption (%d)" % vz.bombs)
	vz._active = -1
	vz._next = 999.0
	var start := car.global_position
	vz.drop_bomb(start + car.global_transform.basis.x * 2.5)
	await _steps(3 * TICK)
	print("    lava bomb: thrown %.1f m, health %.0f%%" % [car.global_position.distance_to(start), car.damage.health()])
	_check(car.global_position.distance_to(start) > 2.0 and car.damage.health() < 100.0, "a lava bomb throws the car and damages it")
	_check(_finite(car), "physics values finite")
	Hazards.shake = 0.0


func _test_wonky() -> void:
	for path in GameSettings.WONKY_CARS:
		var spec: CarSpec = load(path)
		_check(spec.wonky and spec.ability != WonkyAbility.Kind.NONE, "%s: wonky with an ability" % spec.display_name)
		_check(not path in GameSettings.CARS, "%s: kept out of the normal roster" % spec.display_name)
	# Rocket: 0-100 km/h far quicker than any normal car, and stays sane.
	var r := _spawn(Vehicle.Mode.REALISTIC, GameSettings.WONKY_CARS[0])
	await _steps(TICK)
	_check(r.mode == Vehicle.Mode.ARCADE, "wonky cars always drive in Arcade")
	var t := 0.0
	while r.speed_kmh() < 100.0 and t < 6.0:
		r.throttle_input = 1.0
		r.ability_input = true
		await physics_frame
		t += 1.0 / TICK
	r.ability_input = false
	print("    Bullet with rocket: 0-100 km/h in %.2f s" % t)
	_check(t < 2.0, "rocket: 0-100 km/h in under 2 s")
	_check(r.wonky.fuel < 1.0, "rocket burns fuel")
	_check(_finite(r), "physics values finite")
	_world.queue_free()
	_world = null
	await _steps(2)
	# Hop: jumps, glides.
	var h := _spawn(Vehicle.Mode.ARCADE, GameSettings.WONKY_CARS[1])
	await _steps(TICK)
	var y0 := h.global_position.y
	var top := y0
	var air := 0
	h.ability_input = true
	for i in 3 * TICK:
		await physics_frame
		top = maxf(top, h.global_position.y)
		if h.grounded_count == 0:
			air += 1
	h.ability_input = false
	print("    Hopper: jumped %.1f m, %.1f s in the air" % [top - y0, float(air) / TICK])
	_check(top - y0 > 2.5, "hop: jumps over 2.5 m")
	_check(float(air) / TICK > 1.5, "hold to glide: over 1.5 s airborne")
	_world.queue_free()
	_world = null
	await _steps(2)
	# Kaboom: blasts a car parked next to it away, spikes on the wheels.
	var k := _spawn(Vehicle.Mode.ARCADE, GameSettings.WONKY_CARS[2])
	var victim := Vehicle.new()
	victim.spec = load(CAR)
	victim.mode = Vehicle.Mode.ARCADE
	victim.position = Vector3(4, 0.6, 0)
	_world.add_child(victim)
	await _steps(TICK)
	var spikes := 0
	for n in k.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).mesh is CylinderMesh and ((n as MeshInstance3D).mesh as CylinderMesh).top_radius == 0.0:
			spikes += 1
	_check(spikes >= 8, "wheel spikes fitted (%d)" % spikes)
	k.ability_input = true
	await _steps(2)
	k.ability_input = false
	await _steps(TICK)
	var pushed := victim.global_position.x - 4.0
	print("    Kaboom: victim blown %.1f m away, damage %.0f%%" % [pushed, 100.0 - victim.damage.health()])
	_check(k.wonky.blasts == 1 and pushed > 3.0, "kaboom blasts nearby cars away")
	_check(_finite(k) and _finite(victim), "physics values finite")


func _test_realistic_no_drift() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(TICK)
	await _drive(v, 3.0, 1.0)
	var drifted := false
	v.steer_input = 1.0
	v.handbrake_input = 1.0
	for i in TICK:
		await physics_frame
		drifted = drifted or v.handling.is_drifting
	_check(not drifted, "realistic mode has no drift assist")
	_check(_finite(v), "physics values finite")


func _test_mode_switch() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(2)
	_check(v.handling is RealisticHandling, "starts realistic")
	v.toggle_mode()
	_check(v.handling is ArcadeHandling and v.tuning == v.spec.arcade, "switched to arcade")
	v.toggle_mode()
	_check(v.handling is RealisticHandling and v.tuning == v.spec.realistic, "back to realistic")


## Regression for director report "car goes out of control above 40 km/h": full digital steering
## (keyboard) with and without throttle must not make the car spin or keep sliding.
func _test_keyboard_taps() -> void:
	for mode in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
		for kmh in [40.0, 70.0, 100.0, 130.0]:
			for throttle in [0.0, 1.0]:
				for hold in [0.3, 1.0]:
					var v := _spawn(mode)
					await _steps(TICK / 2)
					v.throttle_input = 1.0
					var n := 0
					while v.speed_kmh() < kmh and n < 30 * TICK:
						await physics_frame
						n += 1
					v.throttle_input = throttle
					v.steer_input = 1.0
					var max_beta := 0.0
					for i in int(hold * TICK):
						await physics_frame
						max_beta = maxf(max_beta, absf(v.body_slip_angle()))
					v.steer_input = 0.0
					for i in 2 * TICK:
						await physics_frame
						max_beta = maxf(max_beta, absf(v.body_slip_angle()))
					var label := "%s %d km/h throttle %.0f hold %.1fs" % [v.handling.mode_name(), kmh, throttle, hold]
					_check(max_beta < deg_to_rad(15.0), label + ": max slide %.1f° (< 15°)" % rad_to_deg(max_beta))
					_check(absf(v.body_slip_angle()) < deg_to_rad(3.0), label + ": straightened out (final %.1f°, yaw rate %.2f, speed %.0f)" % [rad_to_deg(v.body_slip_angle()), v.angular_velocity.y, v.speed_kmh()])
					_world.queue_free()
					_world = null
					await _steps(1)


const TRACK_PATHS := ["res://data/tracks/hillcrest_circuit.tres", "res://data/tracks/sunset_canyon_rush.tres"]


func _make_track(path: String) -> Track:
	_world = Node3D.new()
	root.add_child(_world)
	var tr := Track.new()
	tr.definition = load(path)
	_world.add_child(tr)
	return tr


func _test_track_build() -> void:
	for path in TRACK_PATHS:
		var tr := _make_track(path)
		var name := tr.definition.display_name
		_check(tr.sample_count() > 100, name + ": has samples")
		_check(tr.length > 1000.0 and tr.length < 5000.0, name + ": length plausible (%.0f m)" % tr.length)
		_check(tr.checkpoint_indices.size() == tr.definition.checkpoints, name + ": checkpoints created")
		var bi := 0
		for i in tr.sample_count():
			if absf(tr.bank_signed[i]) > absf(tr.bank_signed[bi]):
				bi = i
		var right_rise := tr.rights[bi].y
		var a := tr.samples[(bi - 4 + tr.sample_count()) % tr.sample_count()]
		var b := tr.samples[bi]
		var c := tr.samples[(bi + 4) % tr.sample_count()]
		var cross := (b.x - a.x) * (c.z - b.z) - (b.z - a.z) * (c.x - b.x)
		var left_turn := cross < 0.0
		_check((right_rise > 0.0) == left_turn, name + ": outside edge raised at most-banked corner")
		var sp := tr.spawn_transform.origin
		_check(absf(tr.lateral_offset(sp, tr.nearest_index(sp))) < tr.definition.road_width * 0.5, name + ": spawn on the road")
		var boards := 0
		for child in tr.get_children():
			for l in child.get_children():
				if l is Label3D and l.text in ["150", "100", "50"]:
					boards += 1
					var off := absf(tr.lateral_offset(child.global_position, tr.nearest_index(child.global_position)))
					_check(off > tr.definition.road_width * 0.5 + 1.0, name + ": braking board %s stands off the road (%.1f m)" % [l.text, off])
		var stacks: TyreStacks = tr.get_node_or_null("TyreStacks")
		_check(boards >= 4, name + ": braking boards before the big corners (%d)" % boards)
		_check(stacks != null and stacks.tyre_count() > 40, name + ": tyre stacks on corner outsides")
		var lights: StartLights = tr.get_node_or_null("StartLine/StartLights")
		_check(lights != null, name + ": start lights on the gantry")
		if lights:
			_check(lights.column_color(0, 0) == StartLights.OFF and lights.column_color(2, 1) == StartLights.RED and lights.column_color(2, 2) == StartLights.OFF and lights.column_color(4, 0) == StartLights.GREEN, name + ": start lights count down red then go green")
		if tr.definition.tunnel:
			_check(tr.tunnel_length > 0 and tr.get_node_or_null("Tunnel") != null, name + ": rock tunnel built")
			var steepest := 0.0
			for k in tr.tunnel_length + 1:
				var i := (tr.tunnel_start + k) % tr.sample_count()
				steepest = maxf(steepest, tr.curvature[i])
			_check(steepest < 0.012, name + ": tunnel sits on a gentle stretch (max curvature %.4f)" % steepest)
			var mid := (tr.tunnel_start + tr.tunnel_length / 2) % tr.sample_count()
			var before := (tr.tunnel_start - 12 + tr.sample_count()) % tr.sample_count()
			if tr.definition.tunnel_windows:
				var lows := 0
				var highs := 0
				for k in range(6, tr.tunnel_length - 6):
					var sh := tr.tunnel_shade((tr.tunnel_start + k) % tr.sample_count())
					lows += 1 if sh < 0.6 else 0
					highs += 1 if sh > 0.8 else 0
				_check(lows > 3 and highs > 3 and tr.tunnel_shade(before) == 1.0, name + ": gallery throws light stripes through its windows (%d dark, %d bright)" % [lows, highs])
				_check(tr.get_node_or_null("Tunnel/GalleryConcrete") != null, name + ": gallery has its pillared valley wall")
			else:
				_check(absf(tr.tunnel_shade(mid) - Track.TUNNEL_SHADE) < 0.01 and tr.tunnel_shade(before) == 1.0, name + ": cars are darkened inside the tunnel only")
			_check(tr.get_node_or_null("BackdropRing") != null, name + ": cliff backdrop closes the horizon")
		_world.queue_free()
		_world = null
		await _steps(1)


func _test_grass_slower() -> void:
	var speeds := []
	for surface in [Surface.TARMAC, Surface.GRASS]:
		var v := _spawn(Vehicle.Mode.REALISTIC)
		_world.get_child(0).set_meta("surface", surface)
		await _steps(TICK)
		await _drive(v, 6.0, 1.0)
		speeds.append(v.speed_forward)
		_world.queue_free()
		_world = null
		await _steps(1)
	print("    6 s full throttle: tarmac %.0f km/h, grass %.0f km/h" % [speeds[0] * 3.6, speeds[1] * 3.6])
	_check(speeds[1] < speeds[0] * 0.75, "grass at least 25% slower")


func _test_lap_timer() -> void:
	var tr := _make_track(TRACK_PATHS[0])
	var v := Vehicle.new()
	v.spec = load(CAR)
	v.freeze = true
	_world.add_child(v)
	var lt := LapTimer.new()
	lt.track = tr
	lt.vehicle = v
	_world.add_child(lt)
	var n := tr.sample_count()
	var completed := []
	var rejected := []
	lt.lap_completed.connect(func(lap: int, t: float, valid: bool) -> void: completed.append(t))
	lt.lap_rejected.connect(func(reason: String) -> void: rejected.append(reason))
	# Drive the full lap by moving the car along the centre line (start a little before the line).
	for k in range(n - 5, n + n + 3, 2):
		v.global_position = tr.samples[k % n] + Vector3.UP
		await physics_frame
	_check(lt.running, "timer started at the line")
	_check(completed.size() == 1, "full lap counted (%d)" % completed.size())
	_check(lt.best_splits.size() == tr.sector_checkpoints.size() + 1 and lt.best_splits.size() in [2, 3], "split time at each of 2-3 sectors (%d)" % lt.best_splits.size())
	_check(lt.split_label.begins_with("LAP") and not lt.split_has_delta, "first lap split has no comparison yet")
	v.global_position = tr.samples[0] + Vector3.UP
	for k in range(2, int(n * 0.7), 2):
		v.global_position = tr.samples[k] + Vector3.UP
		await physics_frame
	_check(lt.split_label.begins_with("SECTOR") and lt.split_has_delta, "later split compared with the best lap: " + lt.split_text())
	for k in range(int(n * 0.7), n + 3, 2):
		v.global_position = tr.samples[k % n] + Vector3.UP
		await physics_frame
	_check(completed.size() == 2, "second lap counted")
	# Shortcut: jump from 20% of the lap straight to 95%, then cross the line.
	for k in range(2, int(n * 0.2), 2):
		v.global_position = tr.samples[k] + Vector3.UP
		await physics_frame
	for k in range(int(n * 0.95), n + 3, 2):
		v.global_position = tr.samples[k % n] + Vector3.UP
		await physics_frame
	_check(completed.size() == 2, "shortcut lap not counted")
	_check(rejected.size() == 1, "shortcut reported as missed checkpoint")


func _test_tyre_physics() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	var xf: Array[Transform3D] = []
	var col := PackedColorArray()
	for level in 4:
		xf.append(Transform3D(Basis(), Vector3(0, 0.15 + level * 0.29, -40)))
		col.append(Color.WHITE)
	var stacks := TyreStacks.new()
	_world.add_child(stacks)
	stacks.setup(xf, col)
	await _steps(TICK)
	_check(stacks.moved_count() == 0, "tyres rest in place before contact")
	await _drive(v, 5.0, 0.7)
	print("    tyres moved by the car: %d / 4, car speed %.0f km/h" % [stacks.moved_count(), v.speed_forward * 3.6])
	_check(stacks.moved_count() >= 2, "car knocks the stack over")
	_check(_finite(v) and v.speed_forward > 5.0, "car drives on through the tyres")


func _test_straight_and_wet() -> void:
	var drift := []
	for assist in [0.0, -1.0]:
		var v := _spawn(Vehicle.Mode.REALISTIC)
		var saved := v.tuning.straight_assist
		if assist == 0.0:
			v.tuning.straight_assist = 0.0
		await _steps(TICK)
		await _drive(v, 5.0, 1.0)
		var h0 := v.global_transform.basis.z
		v.angular_velocity = Vector3.UP * 0.35
		await _drive(v, 1.5, 1.0)
		drift.append(rad_to_deg(h0.signed_angle_to(v.global_transform.basis.z, Vector3.UP)))
		if assist == 0.0:
			v.tuning.straight_assist = saved
		else:
			var dry := v._max_grip(v.wheels[0])
			Vehicle.weather_grip = 0.85
			var wet := v._max_grip(v.wheels[0])
			Vehicle.weather_grip = 1.0
			_check(dry > 0.0 and absf(wet / dry - 0.85) < 0.01, "wet road: 85%% grip (%.0f N -> %.0f N)" % [dry, wet])
		_world.queue_free()
		_world = null
		await _steps(1)
	print("    heading change after a yaw nudge: assist off %.1f deg, on %.1f deg" % [drift[0], drift[1]])
	_check(absf(drift[1]) < absf(drift[0]) * 0.7, "straight-line assist stops the car wandering")


func _test_slipstream() -> void:
	var speeds := []
	for slip in [0.0, 1.0]:
		var v := _spawn(Vehicle.Mode.REALISTIC)
		await _steps(TICK)
		v.slipstream = slip
		await _drive(v, 16.0, 1.0)
		speeds.append(v.speed_forward)
		_world.queue_free()
		_world = null
		await _steps(1)
	print("    16 s full throttle: clean air %.0f km/h, slipstream %.0f km/h" % [speeds[0] * 3.6, speeds[1] * 3.6])
	_check(speeds[1] > speeds[0] + 1.5, "faster in the slipstream")


func _test_wrong_way() -> void:
	var tr := _make_track(TRACK_PATHS[0])
	var results := {}
	for backwards in [true, false]:
		var v := Vehicle.new()
		v.spec = load(CAR)
		var xf := tr.spawn_transform
		if backwards:
			xf.basis = xf.basis.rotated(xf.basis.y, PI)
		v.transform = xf
		_world.add_child(v)
		var lt := LapTimer.new()
		lt.track = tr
		lt.vehicle = v
		_world.add_child(lt)
		await _steps(30)
		v.throttle_input = 0.6
		var early := false
		for i in int(1.5 * TICK):
			await physics_frame
			early = early or lt.wrong_way
		await _drive(v, 2.0, 0.6)
		results[backwards] = lt.wrong_way
		if backwards:
			_check(not early, "no warning in the first 1.5 s")
		lt.queue_free()
		v.queue_free()
		await physics_frame
	print("    driving backwards: warning %s · driving forwards: warning %s" % [results[true], results[false]])
	_check(results[true], "warning shown after driving the wrong way")
	_check(not results[false], "no warning when driving the right way")


## Deliberately slow cars (classic bug, utility 4x4s, the tow truck...): they only need to reach
## SLOW_TOP_KMH in the roster's top-speed check instead of 150 km/h.
const SLOW_CARS := [
	"res://data/cars/folks_beedle.tres",
	"res://data/cars/folks_beedle53.tres",
	"res://data/cars/umn_altar.tres",
	"res://data/cars/rovar_ranger.tres",
	"res://data/cars/jeap_wrangle.tres",
	"res://data/cars/jeap_cherroky.tres",
	"res://data/cars/deloreon_dm82.tres",
	"res://data/cars/tow_matter.tres",
	"res://data/cars/mino_cupper.tres",
	"res://data/cars/fiad_cinquino.tres",
]
const SLOW_TOP_KMH := 95.0


## Every car in the menu: drives straight and stable at top speed, survives a steering tap at
## 100 km/h, and the AI can lap Hillcrest cleanly with it (both modes).
func _test_roster() -> void:
	for path in GameSettings.CARS:
		var spec: CarSpec = load(path)
		for mode in [Vehicle.Mode.REALISTIC, Vehicle.Mode.ARCADE]:
			var v := _spawn(mode, path)
			await _steps(TICK)
			await _drive(v, 6.0, 1.0)
			var accel := v.speed_kmh()
			await _drive(v, 14.0, 1.0)
			var label := "%s / %s" % [spec.display_name, v.handling.mode_name()]
			print("    %s: %s · 6 s %.0f km/h · top %.0f km/h" % [label, spec.summary(), accel, v.speed_kmh()])
			_check(_finite(v) and v.global_transform.basis.y.y > 0.97, label + ": upright at top speed")
			_check(absf(v.global_position.x) < 4.0, label + ": straight line")
			var need := SLOW_TOP_KMH if path in SLOW_CARS else 150.0
			_check(v.speed_kmh() > need, label + ": reaches %.0f km/h" % need)
			_world.queue_free()
			_world = null
			await _steps(2)
			for throttle in [0.0, 1.0]:
				v = _spawn(mode, path)
				await _steps(TICK / 2)
				v.throttle_input = 1.0
				var n := 0
				while v.speed_kmh() < 100.0 and n < 30 * TICK:
					await physics_frame
					n += 1
				v.throttle_input = throttle
				v.steer_input = 1.0
				var max_beta := 0.0
				for i in TICK:
					await physics_frame
					max_beta = maxf(max_beta, absf(v.body_slip_angle()))
				v.steer_input = 0.0
				await _steps(2 * TICK)
				_check(max_beta < deg_to_rad(15.0), label + " tap at 100 km/h, throttle %.0f: max slide %.1f°" % [throttle, rad_to_deg(max_beta)])
				_check(absf(v.body_slip_angle()) < deg_to_rad(3.0), label + " tap, throttle %.0f: straightened out" % throttle)
				_world.queue_free()
				_world = null
				await _steps(1)
			var tr := _make_track(TRACK_PATHS[0])
			var car := Vehicle.new()
			car.spec = spec
			car.mode = mode
			car.transform = tr.spawn_transform
			_world.add_child(car)
			var lt := LapTimer.new()
			lt.track = tr
			lt.vehicle = car
			_world.add_child(lt)
			var ad := AutoDriver.new()
			ad.vehicle = car
			ad.track = tr
			_world.add_child(ad)
			var respawns := [0]
			ad.respawned.connect(func() -> void:
				respawns[0] += 1
				lt.reset_progress())
			var valid := []
			lt.lap_completed.connect(func(_lap: int, _t: float, ok: bool) -> void: valid.append(ok))
			var steps := 0
			while lt.laps_completed < 1 and steps < 200 * TICK:
				await physics_frame
				steps += 1
			print("      Hillcrest lap %s, respawns %d" % [LapTimer.format_time(lt.last_lap), respawns[0]])
			_check(lt.laps_completed >= 1 and valid.size() > 0 and valid[0], label + ": valid AI lap of Hillcrest")
			_check(respawns[0] == 0, label + ": no respawns")
			_world.queue_free()
			_world = null
			await _steps(2)


func _test_driving_line() -> void:
	GameSettings.driving_line = true
	var tr := _make_track(TRACK_PATHS[0])
	var v := Vehicle.new()
	v.spec = load(CAR)
	v.mode = Vehicle.Mode.REALISTIC
	v.transform = tr.spawn_transform

	_world.add_child(v)
	var dl := DrivingLine.new()
	dl.track = tr
	dl.vehicle = v
	_world.add_child(dl)
	await _steps(2)
	var counts := []
	var glows := []
	for kmh in [40.0, 200.0]:
		v.linear_velocity = -v.global_transform.basis.z * kmh / 3.6
		_check(absf(v.linear_velocity.length() * 3.6 - kmh) < 1.0, "test speed applied")
		dl._process(0.0)
		var red := 0

		for c in dl.colors:
			if c.r > 0.6:
				red += 1
		counts.append(red)
		glows.append(Array(dl.glow).max())
	var total := dl.colors.size()
	print("    %d dashes; red at 40 km/h: %d, at 200 km/h: %d" % [total, counts[0], counts[1]])
	_check(counts[0] == 0, "all blue at 40 km/h")
	_check(glows[0] == 0.0 and glows[1] > 0.5, "red glows brighter the harder the car must brake (max glow %.2f)" % glows[1])
	_check(counts[1] > 10 and counts[1] < total, "red before corners at 200 km/h, blue on straights")
	v.mode = Vehicle.Mode.ARCADE
	dl._process(0.0)
	_check(not dl.visible, "hidden in Arcade mode")


func _test_pause() -> void:
	var v := _spawn(Vehicle.Mode.REALISTIC)
	var pm := PauseMenu.new()
	_world.add_child(pm)
	await _steps(TICK)
	await _drive(v, 2.0, 1.0)
	pm.open()
	var p0 := v.global_position
	await _steps(TICK)
	var moved := v.global_position.distance_to(p0)
	_check(paused and pm.is_open(), "game paused")
	# The menu must fit a 720-pixel-high screen: its settings scroll, so the column's minimum height
	# stays small however many settings there are.
	var scroll := pm.find_child("SettingsScroll", true, false) as ScrollContainer
	var column := scroll.get_parent() as Control
	var need := column.get_combined_minimum_size().y
	_check(scroll != null and need <= 720.0 - 48.0, "pause menu fits a 720-pixel screen (needs %d px)" % need)
	_check(moved < 0.01, "car frozen while paused (moved %.3f m)" % moved)
	pm.resume()
	await _steps(TICK / 2)
	_check(not paused and v.global_position.distance_to(p0) > 1.0, "car moves again after resume")
	var old := GameSettings.sfx_volume
	GameSettings.sfx_volume = 0.5
	GameSettings.apply_audio()
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	_check(absf(db - linear_to_db(0.5)) < 0.1, "effects volume setting drives the effects bus (%.1f dB)" % db)
	GameSettings.sfx_volume = old
	GameSettings.apply_audio()


func _test_career() -> void:
	var real_path := SaveGame.path
	SaveGame.path = "user://test_career.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var starter: String = Economy.STARTER_CARS[0]
	var rc := SaveGame.career(Vehicle.Mode.REALISTIC)
	_check(not rc.started and not SaveGame.career(Vehicle.Mode.ARCADE).started, "no careers before starting one")
	rc.begin(starter)
	_check(rc.money == Economy.STARTING_MONEY and rc.owns(starter) and rc.active_car == starter, "new career: starter car and starting money")
	_check(rc.record_lap("hillcrest_circuit", starter, 70.0) == Economy.FIRST_LAP_BONUS, "first lap pays the first-lap bonus")
	_check(rc.record_lap("hillcrest_circuit", starter, 71.0) == 0, "a slower lap pays nothing")
	_check(rc.record_lap("hillcrest_circuit", starter, 69.0) == Economy.BEST_LAP_BONUS, "a new best lap pays the best-lap bonus")
	var prize := rc.record_race(1, 6, 3, 1)
	_check(prize == 1000 and rc.wins == 1 and rc.podiums == 1 and rc.money == Economy.STARTING_MONEY + 1000, "winning a 6-car, 3-lap Medium race pays 1000")
	var p := []
	for pos in range(1, 9):
		p.append(Economy.race_prize(pos, 8, 3, 1))
	var falling := true
	for k in range(1, p.size()):
		falling = falling and p[k] < p[k - 1]
	_check(falling and p[7] > 0, "prizes fall with position and every finisher earns something %s" % str(p))
	_check(Economy.race_prize(1, 6, 3, 2) > Economy.race_prize(1, 6, 3, 1) and Economy.race_prize(1, 6, 3, 1) > Economy.race_prize(1, 6, 3, 0), "harder races pay more")
	_check(Economy.race_prize(1, 6, 5, 1) > Economy.race_prize(1, 6, 1, 1) and Economy.race_prize(1, 8, 3, 1) > Economy.race_prize(1, 4, 3, 1), "longer races and bigger fields pay more")
	_check(Economy.format_money(12650) == "$12,650" and Economy.format_money(900) == "$900", "money is shown as $12,650")
	_check(SaveGame.save_game(), "career saved")
	SaveGame.reset_cache()
	var back := SaveGame.career(Vehicle.Mode.REALISTIC)
	_check(back.started and back.money == rc.money and back.owns(starter) and absf(back.best_lap("hillcrest_circuit", starter) - 69.0) < 0.001, "career survives a reload")
	_check(not SaveGame.career(Vehicle.Mode.ARCADE).started, "the Arcade career stays separate")
	back.earn(500)
	SaveGame.save_game()
	var f := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	f.store_string("{ this is not a save")
	f.close()
	SaveGame.reset_cache()
	var restored := SaveGame.career(Vehicle.Mode.REALISTIC)
	_check(SaveGame.recovered and restored.started and restored.money == rc.money, "a damaged save falls back to the backup (%d)" % restored.money)
	for g in [SaveGame.path, SaveGame.path + ".bak"]:
		var h := FileAccess.open(g, FileAccess.WRITE)
		h.store_string("garbage")
		h.close()
	SaveGame.reset_cache()
	_check(not SaveGame.career(Vehicle.Mode.REALISTIC).started, "with save and backup both damaged the game starts fresh instead of crashing")
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.start_career(Vehicle.Mode.ARCADE, Economy.STARTER_CARS[1])
	await process_frame
	var ac := SaveGame.career(Vehicle.Mode.ARCADE)
	_check(ac.started and ac.active_car == Economy.STARTER_CARS[1] and GameSettings.menu_screen == "setup", "menu starts an Arcade career with the chosen starter car")
	menu.queue_free()
	await process_frame
	GameSettings.career_mode = -1
	GameSettings.menu_screen = "title"
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _test_setup_menu() -> void:
	var saved := [GameSettings.career_mode, GameSettings.track_id, GameSettings.car_path, GameSettings.race_type, GameSettings.mode, GameSettings.weather, GameSettings.quick_step]
	var real_path := SaveGame.path
	SaveGame.path = "user://test_setup_menu.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var c := SaveGame.career(Vehicle.Mode.REALISTIC)
	c.begin(Economy.STARTER_CARS[0])
	GameSettings.career_mode = Vehicle.Mode.REALISTIC
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._show_setup()
	await process_frame
	_check(menu._tab_buttons.size() == 3, "careers keep the three tabs")
	menu._show_tab(0)
	await process_frame
	_check(menu._track_buttons.size() == GameSettings.TRACKS.size() - 1, "career lists every track but the test area (%d)" % menu._track_buttons.size())
	menu._select_track("azores")
	_check(menu._outline.length_m > 5000.0 and "Azores" in menu._summary.text, "track map, lap length and summary follow the track (%.0f m)" % menu._outline.length_m)
	menu._show_tab(2)
	await process_frame
	_check(menu._event_buttons.size() == 2, "race tab: event")
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	menu._refresh_race_options()
	_check(menu._race_options.modulate.a < 1.0, "race-only options are greyed out for a time trial")
	var tallest := 0.0
	for t in 3:
		menu._show_tab(t)
		await process_frame
		await process_frame
		var panel: Control = menu._center.get_child(0)
		tallest = maxf(tallest, panel.get_combined_minimum_size().y)
	_check(tallest <= 720.0 - 34.0, "the career setup screen fits above the footer at 720p (%.0f px)" % tallest)
	menu.queue_free()
	await process_frame
	SaveGame.path = real_path
	SaveGame.reset_cache()
	GameSettings.career_mode = saved[0]
	GameSettings.track_id = saved[1]
	GameSettings.car_path = saved[2]
	GameSettings.race_type = saved[3]
	GameSettings.mode = saved[4]
	GameSettings.weather = saved[5]
	GameSettings.quick_step = saved[6]
	GameSettings.menu_screen = "title"


func _test_quick_steps() -> void:
	var saved := [GameSettings.track_id, GameSettings.car_path, GameSettings.race_type, GameSettings.mode, GameSettings.players, GameSettings.car2_path, GameSettings.p2_input]
	GameSettings.career_mode = -1
	GameSettings.mission_id = ""
	GameSettings.story_event = ""
	GameSettings.quick_step = 0
	GameSettings.players = 1
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu._show_setup()
	await process_frame
	_check(menu._step_labels.size() == 3 and menu._next_button.text.begins_with("NEXT"), "step 1 (Race) opens first, with Next")
	_check(menu._track_buttons.size() == GameSettings.TRACKS.size(), "every track is listed (%d)" % menu._track_buttons.size())
	_check(menu._cycles.size() >= 10, "race settings on step 1 (%d)" % menu._cycles.size())
	menu._select_track("azores")
	_check(menu._outline.length_m > 5000.0 and "Azores" in menu._summary.text, "track map and summary follow the track")
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	menu._refresh_cycles()
	var disabled := 0
	for e in menu._cycles:
		if (e["button"] as Button).disabled:
			disabled += 1
	_check(disabled == 4, "race-only settings are greyed out for a time trial (%d)" % disabled)
	var panel: Control = menu._center.get_child(0)
	await process_frame
	var h1: float = panel.get_combined_minimum_size().y
	menu._quick_next()
	await process_frame
	_check(GameSettings.quick_step == 1 and menu._next_button.text == "RACE!", "Next goes to step 2 (Car), with Race!")
	_check(menu._car_buttons.size() == GameSettings.CARS.size() + GameSettings.WONKY_CARS.size(), "every car is listed")
	menu._select_car(GameSettings.WONKY_CARS[0])
	_check(GameSettings.mode == Vehicle.Mode.ARCADE and "Arcade" in menu._summary.text, "a wonky car switches to Arcade")
	menu._select_car(GameSettings.CARS[0])
	GameSettings.players = 2
	menu._show_step(1)
	await process_frame
	_check(menu._cycles.size() == 3, "two players: who is choosing and player 2's controls")
	menu._choosing_p2 = true
	menu._select_car(GameSettings.CARS[1])
	_check(GameSettings.car2_path == GameSettings.CARS[1] and GameSettings.car_path == GameSettings.CARS[0], "player 2 picks their own car")
	_check("Player 2:" in menu._summary.text, "the summary names player 2's car")
	menu._select_car(GameSettings.CARS[0])
	_check(GameSettings.car2_path == "", "the same car as player 1 means the yellow copy")
	menu._choosing_p2 = false
	panel = menu._center.get_child(0)
	await process_frame
	var h2: float = panel.get_combined_minimum_size().y
	_check(maxf(h1, h2) <= 720.0 - 34.0, "both steps fit above the footer at 720p (%.0f / %.0f px)" % [h1, h2])
	menu._quick_back()
	_check(GameSettings.quick_step == 0, "Back returns to step 1")
	menu.queue_free()
	await process_frame
	# Player 2 in their own car in the race, on the keyboard arrows.
	GameSettings.players = 2
	GameSettings.p2_input = 1
	GameSettings.track_id = "hillcrest_circuit"
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.mode = Vehicle.Mode.REALISTIC
	GameSettings.car_path = CAR
	GameSettings.car2_path = "res://data/cars/hondo_civvy.tres"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(main.car2 != null and main.car2.spec.resource_path == GameSettings.car2_path, "player 2 drives their own car")
	_check(main.car2.paint_color != main.P2_PAINT, "player 2's own car keeps its colours")
	_check(_has_key("p2_accelerate", KEY_UP) and not _has_key("p1_accelerate", KEY_UP), "player 2 on the arrow keys, player 1 not")
	main.queue_free()
	await process_frame
	await process_frame
	GameSettings.track_id = saved[0]
	GameSettings.car_path = saved[1]
	GameSettings.race_type = saved[2]
	GameSettings.mode = saved[3]
	GameSettings.players = saved[4]
	GameSettings.car2_path = saved[5]
	GameSettings.p2_input = saved[6]
	GameSettings.quick_step = 0
	GameSettings.menu_screen = "title"
	InputSetup.setup()


func _test_braking_guide() -> void:
	var tr := _make_track(TRACK_PATHS[0])
	var v := Vehicle.new()
	v.spec = load(CAR)
	v.mode = Vehicle.Mode.REALISTIC
	v.transform = tr.spawn_transform
	_world.add_child(v)
	var g := BrakingGuide.new()
	g.track = tr
	g.vehicle = v
	_world.add_child(g)
	GameSettings.braking_guide = false
	await _steps(2)
	_check(not g.visible, "off by default")
	GameSettings.braking_guide = true
	await _steps(2)
	var n := g.brake_points.size()
	print("    braking points on Hillcrest: %d" % n)
	_check(g.visible and n >= 3 and n <= 20, "a braking point before each real corner (%d)" % n)
	var line := tr.racing_line()
	var all_before := true
	for bp in g.brake_points:
		var tighter := false
		for k in range(1, 60):
			if line.curvature[(bp + k) % tr.sample_count()] > line.curvature[bp] * 1.5 + 0.002:
				tighter = true
				break
		all_before = all_before and tighter
	_check(all_before, "every braking point comes before a tighter section")
	var mmi := g.get_node_or_null("Chevrons") as MultiMeshInstance3D
	_check(mmi != null and mmi.multimesh.instance_count == n * 3, "one red and two yellow chevrons per braking point")
	v.mode = Vehicle.Mode.ARCADE
	await _steps(2)
	_check(g.brake_points.size() <= n, "Arcade's extra grip needs no more braking points (%d)" % g.brake_points.size())
	GameSettings.braking_guide = false
	_world.queue_free()
	_world = null
	await _steps(2)


func _test_pad_remap() -> void:
	var saved := GameSettings.pad_bindings.duplicate()
	InputSetup.reset_pad_bindings()
	_check(_has_pad_button("handbrake", JOY_BUTTON_A), "handbrake on A by default")
	_check(InputSetup.rebind_pad("handbrake", [0, JOY_BUTTON_RIGHT_STICK]) and _has_pad_button("handbrake", JOY_BUTTON_RIGHT_STICK) and not _has_pad_button("handbrake", JOY_BUTTON_A), "handbrake moved to R3")
	InputSetup.rebind_pad("ability", [0, JOY_BUTTON_RIGHT_STICK])
	_check(int(InputSetup.pad_for("ability")[1]) == JOY_BUTTON_RIGHT_STICK and int(InputSetup.pad_for("handbrake")[1]) == JOY_BUTTON_B, "taking a used button swaps the two controls")
	_check(not InputSetup.rebind_pad("shift_up", [0, JOY_BUTTON_START]), "Start (pause) is refused")
	_check(InputSetup.rebind_pad("accelerate", [1, JOY_AXIS_RIGHT_Y, -1.0]) and InputSetup.pad_name(InputSetup.pad_for("accelerate")) == "Right stick up", "a stick direction can accelerate")
	var ev := InputEventJoypadMotion.new()
	ev.axis = JOY_AXIS_TRIGGER_RIGHT
	ev.axis_value = 0.9
	_check(InputSetup.pad_desc_from_event(ev) == [1, JOY_AXIS_TRIGGER_RIGHT, 1.0], "a pulled trigger is read for remapping")
	_world = Node3D.new()
	root.add_child(_world)
	var panel := SettingsPanel.new()
	_world.add_child(panel)
	panel.show_controls()
	panel._listen_pad("shift_down")
	_check(panel.is_listening(), "settings panel waits for a controller input")
	panel.capture_pad([0, JOY_BUTTON_DPAD_DOWN])
	_check(int(InputSetup.pad_for("shift_down")[1]) == JOY_BUTTON_DPAD_DOWN and not panel.is_listening(), "settings panel binds the pressed button")
	InputSetup.reset_pad_bindings()
	_check(_has_pad_button("handbrake", JOY_BUTTON_A) and int(InputSetup.pad_for("accelerate")[1]) == JOY_AXIS_TRIGGER_RIGHT, "reset restores the controller defaults")
	panel.queue_free()
	_world.queue_free()
	_world = null
	# Shared keyboard: player 2 on the arrows even with no controller choice.
	GameSettings.p2_input = 1
	var info := InputSetup.setup_split()
	_check(_has_key("p2_steer_left", KEY_LEFT) and _has_key("p2_handbrake", KEY_SLASH) and _has_key("p1_steer_left", KEY_A), "shared keyboard: WASD for player 1, arrows for player 2 (%s)" % info)
	GameSettings.p2_input = 0
	GameSettings.pad_bindings = saved
	InputSetup.setup()
	GameSettings.save_settings()


func _test_licences() -> void:
	_check(Licences.LIST.size() == 9, "nine licence tests")
	var tracks_ok := true
	for lic: String in Licences.ORDER:
		_check(Licences.tests_for(lic).size() == 3, "%s has three tests" % lic)
	for t: Dictionary in Licences.LIST:
		tracks_ok = tracks_ok and GameSettings.TRACKS.has(t["track"]) and ResourceLoader.exists(t["car"])
		var r: Array = t["targets_r"]
		var a: Array = t["targets_a"]
		tracks_ok = tracks_ok and r[0] > r[1] and r[1] > r[2] and a[0] > a[1] and a[1] > a[2]
	_check(tracks_ok, "every test has a real track and car and ordered targets")
	var real_path := SaveGame.path
	SaveGame.path = "user://test_licences.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var c := SaveGame.career(Vehicle.Mode.REALISTIC)
	c.begin(Economy.STARTER_CARS[0])
	var money := c.money
	var tests := Licences.tests_for("C")
	var gold: float = Licences.targets(tests[0], c.mode)[2]
	var res := Licences.record(c, tests[0], gold - 0.1)
	_check(int(res[0]) == Licences.REWARDS[Missions.GOLD] and not res[1] and c.money == money + Licences.REWARDS[Missions.GOLD], "gold pays the gold reward")
	_check(int(Licences.record(c, tests[0], gold - 0.5)[0]) == 0, "a medal pays only once")
	Licences.record(c, tests[1], Licences.targets(tests[1], c.mode)[0] - 0.1)
	_check(not Licences.has_licence(c, "C"), "two tests passed: no licence yet")
	res = Licences.record(c, tests[2], Licences.targets(tests[2], c.mode)[0] - 0.1)
	_check(res[1] and int(res[0]) == Licences.REWARDS[Missions.BRONZE] + Licences.LICENCE_BONUS["C"] and Licences.has_licence(c, "C"), "the third pass earns the C licence and its bonus")
	_check(int(Licences.record(c, tests[2], 999.0)[0]) == 0, "a slow run pays nothing")
	# A timed run: the AI drives the C2 test and earns a medal.
	var t: Dictionary = Licences.find("lic_c2")
	_world = Node3D.new()
	root.add_child(_world)
	var tr := Track.new()
	tr.definition = load(GameSettings.TRACKS[t["track"]]["path"])
	_world.add_child(tr)
	var v := Vehicle.new()
	v.spec = load(t["car"])
	v.mode = Vehicle.Mode.REALISTIC
	_world.add_child(v)
	var run := LicenceRun.new()
	run.track = tr
	run.vehicle = v
	run.test = t
	_world.add_child(run)
	var ai := AutoDriver.new()
	ai.vehicle = v
	ai.track = tr
	ai.pace = 0.92
	_world.add_child(ai)
	await _steps(2)
	var start_pos := v.global_position
	await _steps(int(1.5 * TICK))
	_check(v.global_position.distance_to(start_pos) < 1.0 and run.state == LicenceRun.State.COUNTDOWN, "the car is held during the countdown")
	var frames := 0
	while run.state != LicenceRun.State.DONE and frames < 60 * TICK:
		await physics_frame
		frames += 1
	print("    C2 by the AI: %.2f s %s" % [run.time, run.result_text])
	_check(run.fail_reason == "" and Licences.medal_for(t, Vehicle.Mode.REALISTIC, run.time) >= Missions.BRONZE, "the AI passes the test with a medal")
	_world.queue_free()
	_world = null
	await _steps(2)
	# A wall hit fails a run.
	_world = Node3D.new()
	root.add_child(_world)
	tr = Track.new()
	tr.definition = load(GameSettings.TRACKS[t["track"]]["path"])
	_world.add_child(tr)
	v = Vehicle.new()
	v.spec = load(t["car"])
	_world.add_child(v)
	run = LicenceRun.new()
	run.track = tr
	run.vehicle = v
	run.test = t
	_world.add_child(run)
	await _steps(int(3.2 * TICK))
	run.time = 2.0
	run._on_impact(8.0)
	_check(run.state == LicenceRun.State.DONE and run.fail_reason == "hit the wall", "hitting a wall fails the test")
	_world.queue_free()
	_world = null
	await _steps(2)
	# Menu: the licence screen lists every test.
	GameSettings.career_mode = Vehicle.Mode.REALISTIC
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_licences()
	await process_frame
	_check(menu._licence_buttons.size() == 9 and "C Licence" in menu._center.get_child(0).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text).reduce(func(acc: String, x: String) -> String: return acc + x, ""), "licence screen lists the tests and shows the C licence held")
	menu.queue_free()
	await process_frame
	GameSettings.career_mode = -1
	GameSettings.menu_screen = "title"
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _has_pad_button(action_name: String, button: int) -> bool:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == button:
			return true
	return false


func _test_assists() -> void:
	var saved := [GameSettings.abs_assist, GameSettings.tcs_assist]
	var v := _spawn(Vehicle.Mode.REALISTIC)
	await _steps(2)
	GameSettings.abs_assist = 0
	GameSettings.tcs_assist = 1
	_check(v.abs_on() == v.tuning.abs_enabled, "AI cars keep the car's own ABS")
	_check(v.tcs_on() == v.tuning.tcs_enabled, "AI cars keep the car's own traction control")
	v.uses_player_assists = true
	_check(not v.abs_on(), "ABS off from the settings")
	_check(v.tcs_on(), "traction control on from the settings")
	GameSettings.abs_assist = 1
	GameSettings.tcs_assist = 0
	_check(v.abs_on() and not v.tcs_on(), "settings flip both assists")
	GameSettings.abs_assist = -1
	GameSettings.tcs_assist = -1
	_check(v.abs_on() == v.tuning.abs_enabled and v.tcs_on() == v.tuning.tcs_enabled, "car default restores the car's own setting")
	GameSettings.tcs_assist = 0
	for i in 2 * TICK:
		v.throttle_input = 1.0
		await physics_frame
	_check(v.linear_velocity.length() > 5.0, "car still drives with traction control off")
	_world.queue_free()
	_world = null
	await _steps(2)
	GameSettings.abs_assist = saved[0]
	GameSettings.tcs_assist = saved[1]


func _test_garage() -> void:
	var real_path := SaveGame.path
	SaveGame.path = "user://test_garage.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var path := "res://data/cars/nissun_sylva.tres"
	var spec: CarSpec = load(path)
	var hp := spec.peak_power_hp()
	var mass := spec.mass
	var grip := spec.realistic.grip
	var mods := CarMods.defaults()
	_check(CarMods.apply(spec, mods) == spec, "stock car is not copied")
	mods["engine"] = 3
	mods["weight"] = 2
	mods["tyres"] = 2
	mods["brakes"] = 1
	var tuned := CarMods.apply(spec, mods)
	_check(absf(tuned.peak_power_hp() - hp * 1.3) < 1.0 and absf(tuned.mass - mass * 0.9) < 0.5
		and absf(tuned.realistic.grip - grip * 1.12) < 0.001 and tuned.performance_rating() > spec.performance_rating(),
		"parts change power, weight and grip (PR %d -> %d)" % [spec.performance_rating(), tuned.performance_rating()])
	_check(spec.peak_power_hp() == hp and spec.mass == mass and spec.realistic.grip == grip, "the car's own data is untouched")
	var bad := CarMods.normalized({"engine": 9, "finish": -3, "paint": "nonsense", "number": 400})
	_check(bad["engine"] == 3 and bad["finish"] == 0 and bad["paint"] == "" and bad["number"] == 99, "old or broken mods are cleaned up")
	# Career: buying parts and looks, saved.
	var c := SaveGame.career(Vehicle.Mode.REALISTIC)
	c.begin(path)
	var cost := CarMods.part_cost(spec, "engine", 1)
	c.money = cost - 1
	_check(not c.buy_part(path, "engine") and c.car_mods(path)["engine"] == 0, "cannot fit a part without the money")
	c.money = cost + 5000
	_check(c.buy_part(path, "engine") and c.car_mods(path)["engine"] == 1 and c.money == 5000, "fitting a part costs its price (%d)" % cost)
	_check(c.set_look(path, "finish", 2, 1500) and c.money == 3500 and c.car_mods(path)["finish"] == 2, "a pearl finish is bought")
	_check(c.set_look(path, "decal", 3, 300) and c.set_look(path, "paint", CarMods.PALETTE[3].to_html(false), 400), "decal and paint are bought")
	SaveGame.save_game()
	SaveGame.reset_cache()
	var saved := SaveGame.career(Vehicle.Mode.REALISTIC).car_mods(path)
	_check(saved["engine"] == 1 and saved["finish"] == 2 and saved["decal"] == 3 and saved["paint"] == CarMods.PALETTE[3].to_html(false), "mods are saved with the career")
	# The car wears its look.
	var v := Vehicle.new()
	v.spec = spec
	CarMods.apply_look(v, saved)
	root.add_child(v)
	await process_frame
	var body: MeshInstance3D = v._visual_meshes[0]
	_check(int(body.get_instance_shader_parameter("decal")) == 3 and int(body.get_instance_shader_parameter("finish")) == 2
		and v.paint_color.is_equal_approx(Color.html(CarMods.PALETTE[3].to_html(false))), "the car shows its paint, finish and decal")
	var hi: Vector4 = body.get_instance_shader_parameter("body_hi")
	_check(hi.y > 0.8 and hi.z > 1.5, "decals know the body's size %s" % str(hi))
	v.queue_free()
	# Garage screen.
	GameSettings.career_mode = Vehicle.Mode.REALISTIC
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_garage()
	await process_frame
	_check(GameSettings.menu_screen == "garage" and menu._garage_tab_buttons.size() == 5, "career garage has parts, jokes, paint, decals and extras")
	var money := SaveGame.career(Vehicle.Mode.REALISTIC).money
	menu._show_garage_tab(0)
	await process_frame
	menu._buy_part("tyres")
	var cc := SaveGame.career(Vehicle.Mode.REALISTIC)
	_check(cc.car_mods(path)["tyres"] == 1 and cc.money == money - CarMods.part_cost(spec, "tyres", 1), "garage fits tyres")
	menu._show_garage_tab(3)
	menu._set_look("number", 42, 0)
	_check(cc.car_mods(path)["number"] == 42, "garage sets the racing number")
	menu._back_from_garage()
	await process_frame
	_check(GameSettings.menu_screen == "setup", "back returns to the setup screen")
	menu.queue_free()
	await process_frame
	# Quick Race: free looks, no parts.
	GameSettings.career_mode = -1
	GameSettings.car_path = path
	var menu2: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu2)
	await process_frame
	menu2._garage_car = path
	menu2.show_garage()
	await process_frame
	_check(menu2._garage_tab_buttons.size() == 3, "Quick Race garage has paint, decals and extras only")
	menu2._show_garage_tab(0)
	menu2._set_look("finish", 4, 999)
	_check(int(CarMods.normalized(GameSettings.quick_looks.get(path, {}))["finish"]) == 4, "Quick Race chrome is free")
	menu2.queue_free()
	await process_frame
	GameSettings.quick_looks = {}
	GameSettings.menu_screen = "title"
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _test_crates() -> void:
	var real_path := SaveGame.path
	SaveGame.path = "user://test_crates.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	# Catalogue and rolls.
	var ids := {}
	var decal_values := {}
	for it: Dictionary in Loot.ITEMS:
		ids[it["id"]] = true
		if it["kind"] == "decal":
			decal_values[it["value"]] = true
	_check(ids.size() == Loot.ITEMS.size() and Loot.ITEMS.size() >= 30, "%d crate items with unique ids" % Loot.ITEMS.size())
	_check(decal_values.size() == CarMods.DECALS.size() - CarMods.SHOP_DECALS, "every crate decal has its own design")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var owned: Array = []
	var dup := false
	for i in Loot.ITEMS.size():
		var it := Loot.roll("street", owned, rng)
		dup = dup or it.is_empty() or it["id"] in owned
		owned.append(it.get("id", ""))
	_check(not dup and Loot.roll("street", owned, rng).is_empty(), "crates never repeat an item until the collection is complete")
	var counts := [0, 0, 0, 0, 0]
	for i in 2000:
		counts[Loot.roll("story", [], rng)["rarity"]] += 1
	_check(counts[0] > counts[2] and counts[2] > counts[4] and counts[4] > 0, "rarer items drop less often %s" % str(counts))
	_check(Loot.quick_drop_chance(1) > Loot.quick_drop_chance(2) and Loot.quick_drop_chance(2) > Loot.quick_drop_chance(3)
		and Loot.quick_drop_chance(3) > Loot.quick_drop_chance(8) and Loot.quick_drop_chance(0) == 0.0, "better places drop crates more often")
	# Inventory, saved with the careers.
	_check(Inventory.open_crate("street").is_empty(), "no crate, nothing to open")
	Inventory.add_crate("street")
	Inventory.add_crate("story")
	var got := Inventory.open_crate("story")
	_check(not got.is_empty() and Inventory.owns(got["id"]) and Inventory.crate_count("story") == 0 and Inventory.crate_count("street") == 1, "opening a crate gives an item (%s)" % got.get("name", "?"))
	SaveGame.reset_cache()
	_check(Inventory.owns(got["id"]) and Inventory.crate_count("street") == 1, "crates and items are saved")
	# Crate decals and finishes become available once found.
	_check(not CarMods.decal_available(15) or Inventory.owns("decal_galaxy"), "crate decals need the item")
	Inventory.items.append("decal_galaxy")
	Inventory.items.append("topper_duck")
	_check(CarMods.decal_available(15) and CarMods.decal_available(3), "found decals can be used")
	var v := Vehicle.new()
	v.spec = load("res://data/cars/hondo_civvy.tres")
	CarMods.apply_look(v, {"decal": 15, "topper": "topper_duck", "trail": "trail_rainbow", "underglow": "glow_rainbow", "wheels": "wheels_gold"})
	root.add_child(v)
	await process_frame
	var ex := v._body_visual.get_node_or_null("Extras")
	_check(ex != null and ex.get_node_or_null("Topper") != null and ex.get_node_or_null("Trail") != null and ex.get_node_or_null("Underglow") != null, "the car wears its topper, trail and underglow")
	_check(v.trim_color.is_equal_approx(Loot.item("wheels_gold")["value"]), "gold wheels")
	v.queue_free()
	# Menu: title button, crate screen and reveal.
	GameSettings.career_mode = -1
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_crates()
	await process_frame
	_check(GameSettings.menu_screen == "crates", "crate screen opens")
	var before := Inventory.items.size()
	var item: Dictionary = menu._open_crate("street")
	_check(not item.is_empty() and Inventory.items.size() == before + 1 and menu._crate_overlay != null, "the menu opens a crate and shows the reveal")
	await create_timer(1.5).timeout
	_check(_find_preview(menu._crate_overlay), "the reveal shows the item on a car")
	menu._close_reveal()
	await process_frame
	_check(menu._crate_overlay == null and GameSettings.menu_screen == "crates", "closing the reveal returns to the crates")
	menu.queue_free()
	await process_frame
	GameSettings.menu_screen = "title"
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _find_preview(n: Node) -> bool:
	if n == null:
		return false
	if n is CarPreview:
		return true
	for c in n.get_children():
		if _find_preview(c):
			return true
	return false


func _test_joke_parts() -> void:
	var real_path := SaveGame.path
	SaveGame.path = "user://test_jokes.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var path := "res://data/cars/hondo_civvy.tres"
	var spec: CarSpec = load(path)
	var mods := CarMods.defaults()
	mods["jokes"] = ["lawnmower", "piano", "square_tyres", "soap_brakes"]
	var bad := CarMods.apply(spec, mods)
	_check(bad.peak_power_hp() < spec.peak_power_hp() * 0.6 and absf(bad.mass - spec.mass - 350.0) < 0.5
		and bad.brake_force < spec.brake_force * 0.5 and bad.realistic.grip < spec.realistic.grip, "joke parts make the car worse")
	_check(absf(CarMods.prize_multiplier(mods) - 2.75) < 0.001, "and pay more (x%.2f)" % CarMods.prize_multiplier(mods))
	var c := SaveGame.career(Vehicle.Mode.REALISTIC)
	c.begin(path)
	c.money = 1000
	_check(c.toggle_joke(path, "square_tyres") and c.money == 750 and CarMods.has_joke(c.car_mods(path), "square_tyres"), "square tyres are fitted for their price")
	_check(c.toggle_joke(path, "square_tyres") and c.money == 750 and not CarMods.has_joke(c.car_mods(path), "square_tyres"), "removing a joke part is free")
	c.toggle_joke(path, "square_tyres")
	c.toggle_joke(path, "trolley")
	SaveGame.save_game()
	SaveGame.reset_cache()
	var saved := SaveGame.career(Vehicle.Mode.REALISTIC).car_mods(path)
	_check(saved["jokes"] == ["square_tyres", "trolley"], "joke parts are saved %s" % str(saved["jokes"]))
	# Square tyres thump: the car still drives, bouncing.
	var area := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 2, 4000)
	shape.shape = box
	shape.position = Vector3(0, -1, 0)
	area.add_child(shape)
	root.add_child(area)
	var v := Vehicle.new()
	v.spec = CarMods.apply(spec, saved)
	CarMods.apply_look(v, saved)
	v.mode = Vehicle.Mode.REALISTIC
	v.position = Vector3(0, 0.7, 0)
	root.add_child(v)
	await physics_frame
	_check(v.wheels[0].square and v.wobbly_steering, "square tyres and trolley steering on the car")
	var lo := 99.0
	var hi := -99.0
	for i in 600:
		v.throttle_input = 1.0
		await physics_frame
		if i > 240:
			lo = minf(lo, v.global_position.y)
			hi = maxf(hi, v.global_position.y)
	var kmh := v.linear_velocity.length() * 3.6
	_check(kmh > 25.0 and hi - lo > 0.02 and v.global_position.y < 3.0, "the car thumps along on square tyres (%d km/h, bounce %.2f m)" % [kmh, hi - lo])
	v.queue_free()
	area.queue_free()
	await process_frame
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _test_signatures() -> void:
	var area := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4000, 2, 4000)
	shape.shape = box
	shape.position = Vector3(0, -1, 0)
	area.add_child(shape)
	root.add_child(area)
	var base: CarSpec = load("res://data/cars/hondo_civvy.tres")
	var kinds := ["kitt", "ecto", "timemachine", "batmobile", "interceptor", "bumblebee", "racer95", "towtruck", "beetle53", "agent"]
	for k in kinds:
		var spec: CarSpec = base.duplicate(true)
		spec.signature = k
		if k == "kitt":
			spec.ability = WonkyAbility.Kind.HOP
		var v := Vehicle.new()
		v.spec = spec
		v.mode = Vehicle.Mode.ARCADE
		v.position = Vector3(0, 0.7, 0)
		v.controls_locked = true
		root.add_child(v)
		var audio := CarAudio.new()
		audio.vehicle = v
		audio.is_player = true
		v.add_child(audio)
		CarSignature.set_voice(v, true)
		await physics_frame
		var sig := v.find_child("Signature", true, false) as CarSignature
		_check(sig != null and sig.kind == k, "%s: signature built" % k)
		if sig == null:
			v.queue_free()
			continue
		await process_frame
		v.controls_locked = false
		match k:
			"kitt":
				var before := sig._scan_mats.map(func(m: StandardMaterial3D) -> float: return m.albedo_color.r)
				for i in 20:
					await process_frame
				var after := sig._scan_mats.map(func(m: StandardMaterial3D) -> float: return m.albedo_color.r)
				_check(sig._scan_mats.size() == 8 and before != after, "KITT's scanner sweeps")
				_check(sig.lines_said() >= 1 and sig._voice != null and sig._voice.playing, "KITT speaks at the start (%d line)" % sig.lines_said())
				sig._voice_cool = 0.0
				sig._on_impact(9.0)
				_check(sig.lines_said() >= 2, "and after a crash")
				sig.say_finish()
				_check(sig.lines_said() >= 3, "and at the finish")
			"ecto":
				v.ability_input = true
				await process_frame
				v.ability_input = false
				await process_frame
				_check(sig._siren_on and sig._loop.volume_db > -10.0, "Ecto: the ability key starts the siren and lights")
			"timemachine":
				v.linear_velocity = -v.global_transform.basis.z * 40.0
				await process_frame
				_check(sig._trail_t > 0.0 and sig._trails[0].emitting and sig._shot.playing, "time machine: fire trails and a boom at 88 mph")
			"batmobile":
				v.throttle_input = 1.0
				for i in 30:
					await physics_frame
				_check(sig._flame.emitting, "Batmobile: afterburner under throttle")
			"interceptor":
				_check(sig._loop != null and sig._loop.playing, "Interceptor: supercharger whine")
			"agent":
				v.ability_input = true
				await process_frame
				_check(sig._smoke.emitting and sig._cool > 0.0, "agent car: smoke screen")
			_:
				v.ability_input = true
				await process_frame
				_check(sig._shot.playing, "%s: its own horn" % k)
				if k == "towtruck":
					v.ability_input = false
					v.throttle_input = 1.0
					var most := 0.0
					for i in 90:
						await physics_frame
						most = maxf(most, sig.hook_swing())
					_check(sig._hook_pivot != null and most > 0.05, "tow truck: the hook swings (%.2f rad)" % most)
		v.queue_free()
		await process_frame
	var ev: CarSpec = base.duplicate(true)
	ev.electric = true
	var e := Vehicle.new()
	e.spec = ev
	e.position = Vector3(0, 0.7, 0)
	root.add_child(e)
	var ea := CarAudio.new()
	ea.vehicle = e
	e.add_child(ea)
	await process_frame
	_check(ea._engine.size() == 4 and CarAudio._engine_cache.has(-1), "electric car: motor-whine loops")
	e.queue_free()
	area.queue_free()
	await process_frame


func _test_shop() -> void:
	var real_path := SaveGame.path
	SaveGame.path = "user://test_shop.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var all_priced := true
	for path in Economy.catalogue():
		all_priced = all_priced and (load(path) as CarSpec).price > 0
	_check(all_priced and Economy.catalogue().size() == GameSettings.CARS.size(), "every roster car is on sale with a price")
	var sorted_makers := Economy.makers().duplicate()
	sorted_makers.sort()
	_check(Economy.makers() == sorted_makers and Economy.makers().size() >= 7 and "Nissun" in Economy.makers(), "shop lists makers alphabetically %s" % str(Economy.makers()))
	var starter: String = Economy.STARTER_CARS[0]
	var lancet := "res://data/cars/mitsubashi_lancet.tres"
	var price: int = (load(lancet) as CarSpec).price
	var c := SaveGame.career(Vehicle.Mode.REALISTIC)
	c.begin(starter)
	_check(not c.buy(lancet, price) and not c.owns(lancet) and c.money == Economy.STARTING_MONEY, "cannot buy a car without enough money")
	c.earn(price)
	_check(not c.buy(starter, 1) and c.money == Economy.STARTING_MONEY + price, "cannot buy a car already owned")
	GameSettings.career_mode = Vehicle.Mode.REALISTIC
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_shop()
	await process_frame
	_check(GameSettings.menu_screen == "shop" and menu._car_buttons.size() == Economy.catalogue().size(), "shop screen lists every car on sale")
	_check(menu.buy_car(lancet), "menu buys the car")
	_check(c.owns(lancet) and c.active_car == lancet and c.money == Economy.STARTING_MONEY, "bought car is in the garage, active, and paid for")
	SaveGame.reset_cache()
	_check(SaveGame.career(Vehicle.Mode.REALISTIC).owns(lancet), "purchase is saved")
	var before := GameSettings.race_type
	GameSettings.race_type = GameSettings.RaceType.RACE
	GameSettings._race_type_before_test = GameSettings.RaceType.RACE
	GameSettings.test_drive = true
	GameSettings.car_path = "res://data/cars/fjord_mustanger.tres"
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	GameSettings.menu_screen = "shop"
	menu.queue_free()
	await process_frame
	var menu2: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu2)
	await process_frame
	_check(not GameSettings.test_drive and GameSettings.menu_screen == "shop" and GameSettings.race_type == GameSettings.RaceType.RACE, "leaving a test drive returns to the shop and restores the event")
	_check(GameSettings.car_path == lancet and not SaveGame.career(Vehicle.Mode.REALISTIC).owns("res://data/cars/fjord_mustanger.tres"), "test drive does not give the car away")
	menu2.queue_free()
	await process_frame
	GameSettings.race_type = before
	GameSettings.career_mode = -1
	GameSettings.menu_screen = "title"
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _test_missions() -> void:
	var ok := true
	for m in Missions.LIST:
		var t: Array = m["targets"]
		var good: bool = GameSettings.TRACKS.has(m["track"]) and ResourceLoader.exists(m["car"]) and t.size() == 3
		good = good and t[0] > t[1] and t[1] > t[2] and t[2] > 0.0
		if m["kind"] == Missions.Kind.RACE:
			good = good and t == [3, 2, 1] and m["opponents"] >= 3
		if not good:
			print("    bad mission: ", m["id"])
		ok = ok and good
	_check(ok, "every mission has a real track and car and sensible targets")
	_check(Missions.for_mode(Vehicle.Mode.REALISTIC).size() >= 4 and Missions.for_mode(Vehicle.Mode.ARCADE).size() >= 4, "each career has its own missions")
	var ta: Dictionary = Missions.for_mode(Vehicle.Mode.REALISTIC)[0]
	var tt: Array = ta["targets"]
	_check(Missions.medal_for(ta, tt[2] - 0.1) == Missions.GOLD and Missions.medal_for(ta, tt[1]) == Missions.SILVER and Missions.medal_for(ta, tt[0] - 0.01) == Missions.BRONZE and Missions.medal_for(ta, tt[0] + 1.0) == Missions.NONE, "lap times give the right medal")
	var rm := Missions.find("r_from_the_back")
	_check(Missions.medal_for(rm, 1) == Missions.GOLD and Missions.medal_for(rm, 3) == Missions.BRONZE and Missions.medal_for(rm, 4) == Missions.NONE, "finishing places give the right medal")
	var real_path := SaveGame.path
	SaveGame.path = "user://test_missions.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var c := SaveGame.career(Vehicle.Mode.REALISTIC)
	c.begin(Economy.STARTER_CARS[0])
	var start := c.money
	var r: Array = Missions.rewards(ta)
	_check(c.record_mission(ta, tt[0] + 2.0) == 0 and c.medal(ta["id"]) == Missions.NONE, "a slow lap earns nothing")
	_check(c.record_mission(ta, tt[1] - 0.05) == r[2] and c.medal(ta["id"]) == Missions.SILVER, "silver straight away pays the silver reward")
	_check(c.record_mission(ta, tt[0] - 0.05) == 0 and c.medal(ta["id"]) == Missions.SILVER, "a worse medal later pays nothing and keeps silver")
	_check(c.record_mission(ta, tt[2] - 0.05) == r[3] - r[2] and c.money == start + r[3], "upgrading to gold pays only the difference")
	_check(absf(c.mission_best[ta["id"]] - (tt[2] - 0.05)) < 0.001, "best result kept")
	SaveGame.save_game()
	SaveGame.reset_cache()
	var back := SaveGame.career(Vehicle.Mode.REALISTIC)
	_check(back.medal(ta["id"]) == Missions.GOLD and back.medal_count() == 1, "medals survive a reload")
	_check(SaveGame.career(Vehicle.Mode.ARCADE).medal_count() == 0, "Arcade medals are separate")
	GameSettings.career_mode = Vehicle.Mode.REALISTIC
	GameSettings.track_id = "sunset_canyon_rush"
	GameSettings.laps = 5
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	var mine := back.active_car
	GameSettings.car_path = mine
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_missions()
	await process_frame
	_check(GameSettings.menu_screen == "missions" and menu._mission_buttons.size() == Missions.for_mode(Vehicle.Mode.REALISTIC).size(), "missions screen lists this career's missions")
	GameSettings.stash_event()
	GameSettings.mission_id = "r_from_the_back"
	GameSettings.track_id = rm["track"]
	GameSettings.car_path = rm["car"]
	GameSettings.race_type = GameSettings.RaceType.RACE
	GameSettings.laps = rm["laps"]
	GameSettings.menu_screen = "missions"
	menu.queue_free()
	await process_frame
	var menu2: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu2)
	await process_frame
	_check(GameSettings.mission_id == "" and GameSettings.menu_screen == "missions" and menu2._mission_id == "r_from_the_back", "leaving a mission returns to the missions screen on that mission")
	_check(GameSettings.track_id == "sunset_canyon_rush" and GameSettings.laps == 5 and GameSettings.car_path == mine and GameSettings.race_type == GameSettings.RaceType.TIME_TRIAL, "your own event settings and car are restored")
	_check(not SaveGame.career(Vehicle.Mode.REALISTIC).owns(rm["car"]) or rm["car"] == mine, "the lent car is not added to the garage")
	menu2.queue_free()
	await process_frame
	GameSettings.career_mode = -1
	GameSettings.menu_screen = "title"
	GameSettings.laps = 3
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _test_story() -> void:
	var ok := true
	var ids := {}
	for ch in Story.CHAPTERS:
		ok = ok and ch["events"].size() == 3 and ch["events"][2].get("rival", false)
		for ev in ch["events"]:
			ok = ok and GameSettings.TRACKS.has(ev["track"]) and not ids.has(ev["id"]) and ev["prize"] > 0
			ok = ok and (ev["kind"] == "time" or (ev["laps"] >= 1 and ev["opponents"] >= 3 and ev["goal"] >= 1))
			ids[ev["id"]] = true
	_check(ok and Story.CHAPTERS.size() == 10, "ten chapters (two seasons) of three events, each ending with the rival")
	var modes := {}
	for ch in Story.CHAPTERS:
		for ev in ch["events"]:
			modes[ev["mode"]] = true
	_check(modes.size() == 2, "story mixes Realistic and Arcade events")
	var real_path := SaveGame.path
	SaveGame.path = "user://test_story.json"
	for f in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	SaveGame.reset_cache()
	var c := SaveGame.career(Story.MODE)
	c.begin(Economy.STARTER_CARS[0])
	_check(Story.event_unlocked(c, 0, 0) and not Story.event_unlocked(c, 0, 1) and not Story.chapter_unlocked(c, 1), "only the first event is open at the start")
	var e0: Dictionary = Story.CHAPTERS[0]["events"][0]
	var start := c.money
	_check(Story.record(c, e0, float(e0["goal"]) + 1.0) == 0 and not Story.passed(c, e0["id"]), "missing the goal pays nothing")
	_check(Story.record(c, e0, 1.0) == e0["prize"] and c.money == start + e0["prize"], "meeting the goal pays the prize")
	_check(Story.event_unlocked(c, 0, 1), "passing an event opens the next")
	var again := Story.record(c, e0, 1.0)
	_check(again > 0 and again < e0["prize"], "replaying a won event pays a smaller share (%d)" % again)
	var e1: Dictionary = Story.CHAPTERS[0]["events"][1]
	_check(Story.record(c, e1, float(e1["goal"]) - 1.0) == e1["prize"], "time events pay for a lap under the goal")
	var e2: Dictionary = Story.CHAPTERS[0]["events"][2]
	Story.record(c, e2, 1.0)
	_check(Story.chapter_done(c, 0) and Story.chapter_unlocked(c, 1) and Story.current_chapter(c) == 1, "winning the chapter opens the next one")
	_check(c.races == 4 and c.wins == 3 and SaveGame.career(Vehicle.Mode.REALISTIC).races == 0, "story races count in the story record only")
	SaveGame.save_game()
	SaveGame.reset_cache()
	_check(Story.chapter_done(SaveGame.career(Story.MODE), 0) and not SaveGame.career(Vehicle.Mode.REALISTIC).started, "story progress is saved separately from the careers")
	var menu: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_story()
	await process_frame
	_check(GameSettings.menu_screen == "story" and menu._story_chapter == 1 and menu._story_event == Story.CHAPTERS[1]["events"][0]["id"], "story screen opens on the current chapter's first open event")
	GameSettings.track_id = "hillcrest_circuit"
	GameSettings.laps = 5
	var ev: Dictionary = Story.CHAPTERS[1]["events"][2]
	GameSettings.stash_event()
	GameSettings.story_event = ev["id"]
	GameSettings.rival = true
	GameSettings.track_id = ev["track"]
	GameSettings.laps = ev["laps"]
	menu.queue_free()
	await process_frame
	var menu2: Control = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu2)
	await process_frame
	_check(GameSettings.story_event == "" and not GameSettings.rival and GameSettings.menu_screen == "story" and GameSettings.track_id == "hillcrest_circuit" and GameSettings.laps == 5, "leaving an event returns to the story screen and restores your settings")
	menu2.queue_free()
	await process_frame
	GameSettings.career_mode = Story.MODE
	GameSettings.story_event = "home_rival"
	GameSettings.rival = true
	GameSettings.track_id = "hillcrest_circuit"
	GameSettings.race_type = GameSettings.RaceType.RACE
	GameSettings.opponents = 3
	GameSettings.laps = 1
	GameSettings.mode = Vehicle.Mode.REALISTIC
	GameSettings.car_path = CAR
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var rival_found := false
	for e in main.race.entries:
		if e.driver_name == Story.RIVAL and e.vehicle.spec.resource_path == Story.RIVAL_CAR:
			rival_found = true
	_check(rival_found, "the rival lines up in rival events")
	main.queue_free()
	await process_frame
	await process_frame
	GameSettings.story_event = ""
	GameSettings.rival = false
	GameSettings.career_mode = -1
	GameSettings.menu_screen = "title"
	GameSettings.laps = 3
	GameSettings.opponents = 5
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	for g in [SaveGame.path, SaveGame.path + ".bak", SaveGame.path + ".tmp"]:
		if FileAccess.file_exists(g):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(g))
	SaveGame.path = real_path
	SaveGame.reset_cache()


func _test_rebinding() -> void:
	var saved := GameSettings.key_bindings.duplicate()
	_world = Node3D.new()
	root.add_child(_world)
	InputSetup.reset_bindings()
	_check(InputSetup.rebind("accelerate", KEY_I), "accelerate rebound to I")
	_check(_has_key("accelerate", KEY_I) and not _has_key("accelerate", KEY_W), "accelerate uses I instead of W")
	_check(_has_key("accelerate", KEY_UP), "arrow key still accelerates")
	InputSetup.rebind("brake", KEY_I)
	_check(InputSetup.key_for("brake") == KEY_I and InputSetup.key_for("accelerate") == KEY_S, "taking a used key swaps the two controls")
	_check(not InputSetup.rebind("handbrake", KEY_UP) and InputSetup.key_for("handbrake") == KEY_SPACE, "fixed keys are refused")
	var panel := SettingsPanel.new()
	_world.add_child(panel)
	panel.show_controls()
	panel._listen("shift_up")
	_check(panel.is_listening(), "settings panel waits for a key")
	panel.capture_key(KEY_P)
	_check(InputSetup.key_for("shift_up") == KEY_P and not panel.is_listening(), "settings panel binds the pressed key")
	_check(Hud.help_text().contains("P / Q"), "controls help shows the new key")
	panel._listen("reset_car")
	panel.capture_key(KEY_ESCAPE)
	_check(InputSetup.key_for("reset_car") == KEY_R, "Esc cancels a rebind")
	InputSetup.reset_bindings()
	_check(InputSetup.key_for("accelerate") == KEY_W and _has_key("brake", KEY_S), "reset restores the default keys")
	panel.queue_free()
	GameSettings.key_bindings = saved
	InputSetup.setup()
	GameSettings.save_settings()


func _has_key(action_name: String, code: int) -> bool:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and ev.physical_keycode == code:
			return true
	return false


func _test_auto_laps() -> void:
	for c in [[TRACK_PATHS[0], Vehicle.Mode.REALISTIC], [TRACK_PATHS[0], Vehicle.Mode.ARCADE], [TRACK_PATHS[1], Vehicle.Mode.ARCADE]]:
		var tr := _make_track(c[0])
		var v := Vehicle.new()
		v.spec = load(CAR)
		v.mode = c[1]
		v.transform = tr.spawn_transform
		_world.add_child(v)
		var lt := LapTimer.new()
		lt.track = tr
		lt.vehicle = v
		_world.add_child(lt)
		var ad := AutoDriver.new()
		ad.vehicle = v
		ad.track = tr
		_world.add_child(ad)
		ad.respawned.connect(lt.reset_progress)
		var valid := []
		lt.lap_completed.connect(func(_lap: int, _t: float, ok: bool) -> void: valid.append(ok))
		var max_slip := 0.0
		var steps := 0
		while lt.laps_completed < 1 and steps < 200 * TICK:
			await physics_frame
			steps += 1
			if v.speed_kmh() > 30.0:
				max_slip = maxf(max_slip, absf(v.body_slip_angle()))
		var label := "%s / %s" % [tr.definition.display_name, v.handling.mode_name()]
		print("    %s: lap %s (%s), max slide %.0f°, respawns %d" % [label, LapTimer.format_time(lt.last_lap),
			"valid" if valid.size() > 0 and valid[0] else "invalid", rad_to_deg(max_slip), ad.respawns])
		_check(lt.laps_completed >= 1, label + ": completed a lap")
		_check(ad.respawns == 0, label + ": never got stuck")
		_check(valid.size() > 0 and valid[0], label + ": lap within track limits")
		_check(max_slip < deg_to_rad(25.0), label + ": no spins")
		_world.queue_free()
		_world = null
		await _steps(1)


## Themed and real-circuit tracks checked by _test_new_tracks (track id, mode for the AI lap).
var new_track_runs := [["seaside_highway", Vehicle.Mode.REALISTIC], ["alpine_pass", Vehicle.Mode.ARCADE], ["neon_boulevard", Vehicle.Mode.REALISTIC],
	["corkscrew_hills", Vehicle.Mode.REALISTIC], ["velocity_speedway", Vehicle.Mode.REALISTIC], ["pine_ridge", Vehicle.Mode.REALISTIC],
	["castello_old_town", Vehicle.Mode.ARCADE], ["royal_parkland", Vehicle.Mode.REALISTIC], ["ardennes_forest", Vehicle.Mode.REALISTIC],
	["castello_borgo", Vehicle.Mode.ARCADE], ["azores", Vehicle.Mode.REALISTIC],
	["palm_bay", Vehicle.Mode.REALISTIC], ["redrock_mesa", Vehicle.Mode.ARCADE], ["harbour_lights", Vehicle.Mode.REALISTIC],
	["greenvale_park", Vehicle.Mode.REALISTIC], ["vineyard_hills", Vehicle.Mode.ARCADE], ["frostpeak_ring", Vehicle.Mode.ARCADE],
	["dusty_ridge", Vehicle.Mode.ARCADE], ["nightwood", Vehicle.Mode.REALISTIC],
	["lakeshore_gp", Vehicle.Mode.REALISTIC], ["bayview_heights", Vehicle.Mode.ARCADE], ["sentinel_valley", Vehicle.Mode.REALISTIC],
	["via_notturna", Vehicle.Mode.ARCADE], ["midtown_grid", Vehicle.Mode.REALISTIC],
	["glowstone_caverns", Vehicle.Mode.ARCADE], ["rustline_junction", Vehicle.Mode.REALISTIC], ["sandpiper_bay", Vehicle.Mode.ARCADE],
	["cape_estuary", Vehicle.Mode.REALISTIC], ["metro_skyway", Vehicle.Mode.REALISTIC],
	["grauhorn_village", Vehicle.Mode.ARCADE], ["dockside_nocturne", Vehicle.Mode.REALISTIC], ["poggio_dorato", Vehicle.Mode.ARCADE], ["cascade_ridge", Vehicle.Mode.REALISTIC],
	["montevento", Vehicle.Mode.ARCADE], ["highfield_speedring", Vehicle.Mode.REALISTIC], ["alpweide", Vehicle.Mode.ARCADE],
	["darkpine_gorge", Vehicle.Mode.REALISTIC], ["ambermoor_ring", Vehicle.Mode.ARCADE], ["westmark_proving_ground", Vehicle.Mode.REALISTIC],
	["crimson_gulch", Vehicle.Mode.ARCADE], ["motu_ridge", Vehicle.Mode.ARCADE], ["kasumi_avenue", Vehicle.Mode.REALISTIC],
	["jade_harbour", Vehicle.Mode.ARCADE], ["costa_limonara", Vehicle.Mode.REALISTIC], ["avenida_castellar", Vehicle.Mode.ARCADE],
	["kanto_club", Vehicle.Mode.REALISTIC], ["snowcap_peak", Vehicle.Mode.ARCADE], ["riviera_harbour", Vehicle.Mode.ARCADE],
	["tablelands_mountain", Vehicle.Mode.REALISTIC], ["kentish_downs", Vehicle.Mode.ARCADE],
	["northants_airfield", Vehicle.Mode.REALISTIC], ["paulista_bowl", Vehicle.Mode.ARCADE], ["atlantic_speedway", Vehicle.Mode.ARCADE],
	["finger_lakes", Vehicle.Mode.REALISTIC], ["mojave_willow", Vehicle.Mode.ARCADE], ["styrian_ring", Vehicle.Mode.REALISTIC],
	["blackbark_hollow", Vehicle.Mode.ARCADE], ["gletscherpass", Vehicle.Mode.REALISTIC], ["boulevard_lumiere", Vehicle.Mode.ARCADE],
	["riverlight_central", Vehicle.Mode.REALISTIC], ["vermilion_rim", Vehicle.Mode.ARCADE], ["mont_givre", Vehicle.Mode.REALISTIC],
	["colle_cipressi", Vehicle.Mode.ARCADE], ["aozora_expressway", Vehicle.Mode.REALISTIC], ["sodium_loop", Vehicle.Mode.ARCADE],
	["kamena_bay", Vehicle.Mode.REALISTIC], ["momiji_hills", Vehicle.Mode.ARCADE], ["azure_point", Vehicle.Mode.REALISTIC],
	["lago_serena", Vehicle.Mode.ARCADE], ["rebstock_village", Vehicle.Mode.REALISTIC], ["capo_mirto", Vehicle.Mode.ARCADE]]


func _test_new_tracks() -> void:
	for c in new_track_runs:
		var tr := _make_track(GameSettings.TRACKS[c[0]]["path"])
		var name := tr.definition.display_name
		var max_len := 15000.0 if c[0] == "aozora_expressway" else 11000.0
		_check(tr.length > 1200.0 and tr.length < max_len, name + ": length plausible (%.0f m)" % tr.length)
		if tr.definition.medieval:
			_check(tr.arch_samples.size() > 0, name + ": street arches span the old-town road (%d)" % tr.arch_samples.size())
		if tr.definition.width_scale.size() > 0:
			var wmin := INF
			var wmax := 0.0
			for i in tr.sample_count():
				wmin = minf(wmin, tr.width_scale_at(i))
				wmax = maxf(wmax, tr.width_scale_at(i))
			_check(wmax - wmin > 0.3 and wmin > 0.6, name + ": road width changes over the lap (%.2f..%.2f)" % [wmin, wmax])
		if tr.definition.bridge_half_length > 0.0:
			_check(tr.find_child("StoneBridge", true, false) != null, name + ": stone bridge built")
		if tr.definition.walls:
			var ban := tr.find_child("TracksideBanners", true, false) as MeshInstance3D
			_check(ban != null and ban.mesh.get_faces().size() > 100, name + ": sponsor banners line the walls")
		var n := tr.sample_count()
		var closest := INF
		var stacked := INF
		for i in range(0, n, 2):
			for j in range(i + 40, n - (40 - i if i < 40 else 0), 2):
				var a: Vector3 = tr.samples[i]
				var b: Vector3 = tr.samples[j]
				var cx := tr.definition.crossover
				if cx != Vector3.ZERO and Vector2(a.x - cx.x, a.z - cx.z).length() < 60.0 and Vector2(b.x - cx.x, b.z - cx.z).length() < 60.0:
					continue
				var flat := Vector2(a.x - b.x, a.z - b.z).length()
				stacked = minf(stacked, flat - absf(a.y - b.y))
				if absf(a.y - b.y) < 7.0:
					closest = minf(closest, flat)
		_check(stacked > 20.0, name + ": no road leg runs tight under a higher one (margin %.0f m)" % stacked)
		_check(closest > tr.definition.road_width + 10.0, name + ": never crosses or touches itself (closest %.0f m)" % closest)
		if tr.definition.tunnel_windows:
			var lows := 0
			var highs := 0
			for k in range(6, tr.tunnel_length - 6):
				var sh := tr.tunnel_shade((tr.tunnel_start + k) % n)
				lows += 1 if sh < 0.6 else 0
				highs += 1 if sh > 0.8 else 0
			_check(lows > 3 and highs > 3, name + ": gallery throws light stripes through its windows (%d dark, %d bright)" % [lows, highs])
			_check(tr.get_node_or_null("Tunnel/GalleryConcrete") != null, name + ": gallery has its pillared valley wall")
		if tr.definition.scenery == "town":
			var town := tr.find_child("Town", true, false) as MeshInstance3D
			_check(town != null and town.mesh != null and town.mesh.get_faces().size() > 3000, name + ": old town houses built")
		if tr.definition.mountain_radius > 0.0:
			var mid := tr.samples[n / 2]
			var away := mid - tr.definition.mountain_peak
			away.y = 0.0
			away = away.normalized()
			var valley := tr.ground_height(mid.x + away.x * 250.0, mid.z + away.z * 250.0)
			var slope := tr.ground_height(mid.x - away.x * 150.0, mid.z - away.z * 150.0)
			_check(valley < mid.y - 60.0 and slope > mid.y + 40.0, name + ": road sits on a mountainside (valley %.0f m, road %.0f m, slope above %.0f m)" % [valley, mid.y, slope])
		Vehicle.weather_grip = tr.definition.wet_grip if tr.definition.rain else 1.0
		var v := Vehicle.new()
		v.spec = load(CAR)
		v.mode = c[1]
		v.transform = tr.spawn_transform
		_world.add_child(v)
		var lt := LapTimer.new()
		lt.track = tr
		lt.vehicle = v
		_world.add_child(lt)
		var ad := AutoDriver.new()
		ad.vehicle = v
		ad.track = tr
		_world.add_child(ad)
		ad.respawned.connect(lt.reset_progress)
		var valid := []
		lt.lap_completed.connect(func(_lap: int, _t: float, ok: bool) -> void: valid.append(ok))
		var steps := 0
		while lt.laps_completed < 1 and steps < 420 * TICK:
			await physics_frame
			steps += 1
		print("    %s: lap %s, respawns %d" % [name, LapTimer.format_time(lt.last_lap), ad.respawns])
		_check(lt.laps_completed >= 1, name + ": AI completed a lap")
		_check(ad.respawns == 0, name + ": AI never got stuck")
		_check(valid.size() > 0 and valid[0], name + ": lap within track limits")
		Vehicle.weather_grip = 1.0
		_world.queue_free()
		_world = null
		await _steps(1)


func _test_racing_line() -> void:
	for path in TRACK_PATHS:
		var tr := _make_track(path)
		var line := tr.racing_line()
		var name := tr.definition.display_name
		var worst := 0.0
		for o in line.offsets:
			worst = maxf(worst, absf(o))
		_check(worst <= tr.definition.road_width * 0.5 - 1.0, name + ": line within the road (max offset %.1f m)" % worst)
		var line_max := 0.0
		var centre_max := 0.0
		var line_sum := 0.0
		var centre_sum := 0.0
		for i in tr.sample_count():
			line_max = maxf(line_max, line.curvature[i])
			centre_max = maxf(centre_max, tr.curvature[i])
			line_sum += line.curvature[i]
			centre_sum += tr.curvature[i]
		print("    %s: tightest radius centre %.0f m -> line %.0f m" % [name, 1.0 / centre_max, 1.0 / line_max])
		_check(line_max < centre_max, name + ": tightest corner opened up")
		_check(line_sum < centre_sum, name + ": less total curvature")
		_world.queue_free()
		_world = null
		await _steps(1)


func _add_ai_car(tr: Track, xf: Transform3D, mode: Vehicle.Mode, pace: float, car := CAR) -> AutoDriver:
	var v := Vehicle.new()
	v.spec = load(car)
	v.mode = mode
	v.transform = xf
	_world.add_child(v)
	var ad := AutoDriver.new()
	ad.vehicle = v
	ad.track = tr
	ad.pace = pace
	_world.add_child(ad)
	return ad


func _test_overtake() -> void:
	var tr := _make_track(TRACK_PATHS[0])
	var slow := _add_ai_car(tr, tr.grid_transform(0), Vehicle.Mode.REALISTIC, 0.5)
	var fast := _add_ai_car(tr, tr.grid_transform(3), Vehicle.Mode.REALISTIC, 0.9)
	var cars: Array[Vehicle] = [slow.vehicle, fast.vehicle]
	slow.opponents = cars
	fast.opponents = cars
	var timers: Array[LapTimer] = []
	for ad in [slow, fast]:
		var lt := LapTimer.new()
		lt.track = tr
		lt.vehicle = ad.vehicle
		_world.add_child(lt)
		lt.begin_race()
		timers.append(lt)
	var passed_at := -1.0
	for step in 90 * TICK:
		await physics_frame
		if passed_at < 0.0 and timers[1].race_distance() > timers[0].race_distance() + 10.0:
			passed_at = step / float(TICK)
			break
	var contacts := fast.vehicle.car_contacts
	print("    passed after %.1f s, car contacts %d, respawns %d/%d" % [passed_at, contacts, slow.respawns, fast.respawns])
	_check(passed_at > 0.0, "fast car got past within 90 s")
	_check(contacts <= 2, "at most light contact while passing")
	_check(slow.respawns == 0 and fast.respawns == 0, "neither car got stuck")


func _test_races() -> void:
	for c in [[TRACK_PATHS[0], Vehicle.Mode.REALISTIC, 1], [TRACK_PATHS[1], Vehicle.Mode.ARCADE, 2]]:
		var tr := _make_track(c[0])
		var race := RaceManager.new()
		race.track = tr
		race.laps = c[2]
		_world.add_child(race)
		var drivers: Array[AutoDriver] = []
		for i in 5:
			var ad := _add_ai_car(tr, tr.grid_transform(i), c[1], AutoDriver.DIFFICULTY_PACE[i % 3], GameSettings.CARS[i % GameSettings.CARS.size()])
			ad.start_delay = 0.1 + 0.07 * i
			race.add_car(ad.vehicle, "AI %d" % (i + 1), ad)
			drivers.append(ad)
		# The "player" is also driven by an AutoDriver, enabled at the green light.
		var bot := _add_ai_car(tr, tr.grid_transform(5), c[1], 0.9)
		bot.enabled = false
		race.add_car(bot.vehicle, "Player bot")
		race.started.connect(func() -> void: bot.enabled = true)
		drivers.append(bot)
		var beeps := CountdownSound.new()
		beeps.race = race
		_world.add_child(beeps)
		var all := race.cars()
		for ad in drivers:
			ad.opponents = all
		# Cars must stay put on the grid during the countdown.
		await _steps(TICK)
		var grid_pos: Array[Vector3] = []
		for v in all:
			grid_pos.append(v.global_position)
		var max_creep := [0.0]
		race.started.connect(func() -> void:
			for k in all.size():
				max_creep[0] = maxf(max_creep[0], all[k].global_position.distance_to(grid_pos[k])))
		var steps := 0
		while race.state != RaceManager.State.FINISHED and steps < (100 * c[2] + 120) * TICK:
			await physics_frame
			steps += 1
		var label := "%s / %s, %d lap(s)" % [tr.definition.display_name, "Realistic" if c[1] == Vehicle.Mode.REALISTIC else "Arcade", c[2]]
		_check(beeps.ready_beeps == 3 and beeps.go_played, label + ": countdown beeps 3, 2, 1 then a GO tone (%d ready beeps)" % beeps.ready_beeps)
		var respawns := 0
		var contacts := 0
		for ad in drivers:
			respawns += ad.respawns
			contacts += ad.vehicle.car_contacts
		var positions := {}
		var line := ""
		for r in race.results():
			positions[r["position"]] = true
			line += "%d.%s %s  " % [r["position"], r["name"], LapTimer.format_time(r["time"])]
		print("    %s: %s" % [label, line])
		print("    respawns %d, car contacts %d" % [respawns, contacts])
		print("    cars moved %.2f m on the grid during the countdown" % max_creep[0])
		_check(max_creep[0] < 0.3, label + ": cars held still during the countdown")
		_check(race.state == RaceManager.State.FINISHED, label + ": race ended")
		_check(race.finish_order.size() == all.size(), label + ": every car finished")
		_check(positions.size() == all.size(), label + ": positions are unique")
		_check(respawns <= 2, label + ": at most 2 respawns in the whole field")
		_world.queue_free()
		_world = null
		await _steps(1)


func _test_controller() -> void:
	GameSettings.stick_response = 0
	_check(is_equal_approx(PlayerController.stick_curve(0.5), 0.5), "linear stick response")
	GameSettings.stick_response = 1
	_check(PlayerController.stick_curve(0.5) < 0.5 and PlayerController.stick_curve(-0.5) > -0.5, "smooth stick response softens small movements")
	_check(is_equal_approx(PlayerController.stick_curve(1.0), 1.0) and is_equal_approx(PlayerController.stick_curve(-1.0), -1.0), "full lock stays full lock")
	InputSetup.setup()
	var pad_any := false
	for ev in InputMap.action_get_events("handbrake"):
		if ev is InputEventJoypadButton and ev.device == -1:
			pad_any = true
	_check(pad_any, "single player accepts every gamepad")
	var info := InputSetup.setup_split()
	_check(info != "", "split setup describes who drives with what")
	for a in ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "shift_up", "shift_down", "reset_car", "change_camera", "ability"]:
		_check(InputMap.has_action("p1_" + a) and InputMap.has_action("p2_" + a), "split action %s exists for both players" % a)
	if Input.get_connected_joypads().is_empty():
		var up := InputEventKey.new()
		up.physical_keycode = KEY_UP
		_check(InputMap.action_has_event("p2_accelerate", up) and not InputMap.action_has_event("p1_accelerate", up), "without pads player 2 drives on the arrow keys")


func _test_career_conditions() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var alpine: TrackDefinition = load("res://data/tracks/alpine_pass.tres")
	var neon: TrackDefinition = load("res://data/tracks/neon_boulevard.tres")
	var kinds := {}
	for i in 300:
		var c := Weather.roll_career(alpine, rng)
		kinds[c["weather"]] = true
		_check(c["weather"] != Weather.Kind.SAND, "no sandstorms on an alpine track")
		var n := Weather.roll_career(neon, rng)
		_check(not n.has("time"), "night tracks stay at night")
	_check(kinds.has(Weather.Kind.CLEAR) and kinds.has(Weather.Kind.SNOW), "alpine races see clear skies and snow")
	_check(Weather.career_bonus({}) == 0.0, "no bonus in fine conditions")
	_check(Weather.career_bonus({"weather": Weather.Kind.STORM, "time": TimeOfDay.Kind.NIGHT, "hazards": true}) > 0.5, "storm at night with hazards pays well")


func _test_split_screen() -> void:
	GameSettings.career_mode = -1
	GameSettings.mission_id = ""
	GameSettings.story_event = ""
	GameSettings.players = 2
	GameSettings.track_id = "hillcrest_circuit"
	GameSettings.race_type = GameSettings.RaceType.RACE
	GameSettings.opponents = 3
	GameSettings.mode = Vehicle.Mode.REALISTIC
	GameSettings.car_path = CAR
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(main.car2 != null, "player 2 has a car")
	var humans := 0
	for e in main.race.entries:
		if e.is_player:
			humans += 1
	_check(humans == 2 and main.race.entries.size() == 5, "two players and three AI cars race")
	_check(main.race.player.vehicle == main.car, "player 1 is the race's main player")
	var views := main.find_children("Player*View", "SubViewport", true, false)
	_check(views.size() == 2, "two views")
	var huds := 0
	for v in views:
		_check(v.get_camera_3d() != null, "each view has its own camera")
		for c in v.get_children():
			if c is Hud:
				huds += 1
	_check(huds == 2, "each view has its own HUD")
	_check(main.get_node_or_null("Player2Controller") != null, "player 2 has controls")
	main.queue_free()
	await process_frame
	await process_frame
	GameSettings.players = 1
	GameSettings.opponents = 5
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL
	InputSetup.setup()


func _test_performance_rating() -> void:
	var civic: CarSpec = load("res://data/cars/hondo_civvy.tres")
	var viper: CarSpec = load("res://data/cars/dodgy_viperion.tres")
	_check(civic.performance_rating() < viper.performance_rating(), "a hot hatch rates below a supercar")
	for path: String in GameSettings.CARS:
		var pr := (load(path) as CarSpec).performance_rating()
		_check(pr > 150 and pr < 2000, "%s has a sensible rating (%d)" % [path.get_file(), pr])
	var road_best := 0
	for path: String in GameSettings.CARS.slice(0, 54):
		road_best = maxi(road_best, (load(path) as CarSpec).performance_rating())
	var race_worst := 100000
	for car: String in ["mazdo_787r", "toyoda_gtuno", "nissun_r390", "mercedez_clk_gtr"]:
		race_worst = mini(race_worst, (load("res://data/cars/%s.tres" % car) as CarSpec).performance_rating())
	_check(race_worst > road_best, "slowest race car (%d) rates above the fastest original road car (%d)" % [race_worst, road_best])
	_check("PR " in civic.summary(), "the rating shows in the car summary")


func _test_championship() -> void:
	GameSettings.career_mode = -1
	GameSettings.mission_id = ""
	GameSettings.story_event = ""
	GameSettings.players = 1
	GameSettings.mode = Vehicle.Mode.REALISTIC
	GameSettings.track_id = "hillcrest_circuit"
	GameSettings.start_championship()
	var tracks: Array = GameSettings.championship["tracks"]
	_check(tracks.size() == GameSettings.CHAMPIONSHIP_ROUNDS and tracks[0] == "hillcrest_circuit", "four rounds starting on the chosen track")
	var unique := {}
	for t in tracks:
		unique[t] = true
	_check(unique.size() == tracks.size(), "every round is on a different track")
	GameSettings.race_type = GameSettings.RaceType.RACE
	GameSettings.opponents = 3
	GameSettings.car_path = CAR
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	for e in main.race.entries:
		e.position = main.race.entries.find(e) + 1
		e.finished = true
	main._championship_round_over()
	var pts: Dictionary = GameSettings.championship.get("points", {})
	_check(pts.size() == 4 and pts.values().max() == GameSettings.CHAMPIONSHIP_POINTS[0], "points awarded by finishing position")
	_check(GameSettings.track_id == tracks[1] and GameSettings.championship["round"] == 1, "the next race goes to round two's track")
	var hud: Hud = main.find_children("*", "Hud", true, false)[0]
	_check("CHAMPIONSHIP" in hud.reward_text, "standings shown with the results")
	main.queue_free()
	await process_frame
	await process_frame
	GameSettings.championship = {}
	GameSettings.track_id = "hillcrest_circuit"
	GameSettings.opponents = 5
	GameSettings.race_type = GameSettings.RaceType.TIME_TRIAL


func _test_reverse_tracks() -> void:
	var world := Node3D.new()
	root.add_child(world)
	for id: String in GameSettings.TRACKS:
		var path: String = GameSettings.TRACKS[id]["path"]
		if path == "":
			continue
		var def: TrackDefinition = (load(path) as TrackDefinition).reversed_copy()
		_check(def.reversed and def.points[0] == (load(path) as TrackDefinition).points[0], "%s: reversed copy starts at the same place" % id)
		var track := Track.new()
		track.definition = def
		world.add_child(track)
		await process_frame
		_check(track.length > 100.0 and track.samples.size() > 10, "%s reversed builds" % id)
		var v := Vehicle.new()
		v.spec = load(CAR)
		v.mode = Vehicle.Mode.ARCADE
		v.transform = track.grid_transform(0)
		world.add_child(v)
		var ai := AutoDriver.new()
		ai.vehicle = v
		ai.track = track
		world.add_child(ai)
		var timer := LapTimer.new()
		timer.track = track
		timer.vehicle = v
		world.add_child(timer)
		await physics_frame
		timer.begin_race()
		var t := 0.0
		var stuck := 0.0
		while t < 30.0:
			await physics_frame
			t += 1.0 / 120.0
			stuck = stuck + 1.0 / 120.0 if v.linear_velocity.length() < 2.0 else 0.0
			if stuck > 6.0:
				break
		_check(timer.race_distance() > 250.0, "%s reversed: the AI drives on (%.0f m in 30 s)" % [id, timer.race_distance()])
		for n: Node in [timer, ai, v, track]:
			n.queue_free()
		await process_frame
	world.queue_free()
	await process_frame
