class_name Vehicle
extends RigidBody3D
## Shared vehicle simulation core. Controls in (throttle, brake, steer, handbrake, shifts),
## telemetry out. Handling differences between modes are delegated to a HandlingModel.

enum Mode { REALISTIC, ARCADE }

const GRAVITY := 9.81

signal mode_changed(mode: Mode)
## A knock or crash (speed change in m/s), damage on or off (D-064: controller rumble).
signal impacted(strength: float)

@export var spec: CarSpec

var mode: Mode = Mode.REALISTIC
## Paint and trim (rim) colours; transparent means "use the car's default colours".
var paint_color: Color = Color(0, 0, 0, 0)
var trim_color: Color = Color(0, 0, 0, 0)
## Paint finish and decal (D-071, CarMods): finish 0 gloss · 1 metallic · 2 pearl · 3 matte · 4 chrome;
## decal index into CarMods.DECALS, its colour and racing number.
var finish: int = 0
var decal: int = 0
var decal_color: Color = Color(0.95, 0.95, 0.95)
var decal_number: int = 7
## Crate extras (D-072, Loot item ids, "" = none) and joke parts that change the car itself.
var topper: String = ""
var trail: String = ""
var underglow: String = ""
var square_tyres: bool = false
var wobbly_steering: bool = false
var _wobble_t: float = 0.0
## Current light level on the car (see set_shade).
var shade: float = 1.0
var handling: HandlingModel
var tuning: HandlingTuning
## The player's car follows the ABS / traction control choices of the settings (M3-07).
var uses_player_assists := false

# Controls (set by player or AI controller)
var throttle_input: float = 0.0
var brake_input: float = 0.0
var steer_input: float = 0.0
var handbrake_input: float = 0.0
## Wonky ability key held (M12).
var ability_input: bool = false
## The wonky car's special ability, if it has one.
var wonky: WonkyAbility
## While true the car is held on the brakes whatever its controller does (race countdown).
var controls_locked: bool = false
## Number of times this car has made contact with another car.
var car_contacts: int = 0
## Seconds left of "crash mode" after a big impact (assists that keep the car upright are off).
var crash_timer: float = 0.0
## Number of big impacts that threw the car.
var crashes: int = 0

# Drivetrain state
var automatic: bool = true
var gear: int = 1
var rpm: float = 900.0
var shift_timer: float = 0.0
var eff_throttle: float = 0.0
var eff_brake: float = 0.0

# Telemetry
var speed_forward: float = 0.0
var grounded_count: int = 0
var yaw_inertia: float = 2000.0
## Set by the race each frame: 0..1, how deep this car sits in another car's slipstream.
var slipstream: float = 0.0
## Set by the race for AI rubber banding: multiplies engine torque.
var power_scale: float = 1.0
## Share of aerodynamic drag removed when fully in a slipstream.
const SLIPSTREAM_DRAG_CUT := 0.55
## Night tracks switch this on before cars are built: glowing head and tail lamps and a headlight beam.
static var headlights_on: bool = false
## Tyre grip multiplier for the weather (wet tracks set it below 1 before the race).
static var weather_grip: float = 1.0
## Side wind in storms and sandstorms (M13, D-047): peak gust (m/s²) and the direction it blows.
static var wind_strength: float = 0.0
static var wind_dir: Vector3 = Vector3.RIGHT

var wheels: Array[Wheel] = []
var _steer_angle: float = 0.0
var _centred_time: float = 0.0
var _since_shift: float = 0.0
var _body_visual: Node3D
var _visual_meshes: Array[MeshInstance3D] = []
var _paint_mat: ShaderMaterial
var _brake_lamps: Array[Node3D] = []
## Night lamps per corner (FL, FR, RL, RR), the brake lamp boxes (L, R) and the headlight beam.
var _lamp_boxes: Array[MeshInstance3D] = []
var _brake_boxes: Array[MeshInstance3D] = []
var _beam: SpotLight3D
var _lamps_node: Node3D
var _lamp_points: Array = []
var _brake_on := false
var _vel_history: Array[Vector3] = []
var _shadow: MeshInstance3D
var _shadow_size: Vector2 = Vector2(2.2, 4.8)
static var _shadow_mesh: PlaneMesh
static var _shadow_mesh_hard: ArrayMesh
var _crash_cooldown: float = 0.0
## Damage zones, wear and lost parts (M11, D-044).
var damage: CarDamage
var _dmg_window: float = 0.0
var _wind_t: float = 0.0
var _dmg_cool: float = 0.0
var _dmg_peak: Vector3 = Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if spec == null:
		spec = load("res://data/cars/placeholder_coupe.tres")
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	_apply_mass_properties()
	can_sleep = false
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp = 0.05
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(func(body: Node) -> void:
		if body is Vehicle:
			car_contacts += 1)
	add_to_group("vehicles")
	_build_collision()
	_build_wheels()
	_build_visuals()
	if spec.wonky:
		mode = Mode.ARCADE
	set_mode(mode)
	if spec.ability != WonkyAbility.Kind.NONE:
		wonky = WonkyAbility.new()
		wonky.name = "Wonky"
		add_child(wonky)
		wonky.setup(self)


## Re-apply car data after it was edited live (tuning panel).
func refresh_from_spec() -> void:
	_apply_mass_properties()
	var mult := tuning.spring_mult if tuning else 1.0
	for w in wheels:
		w.spring = (spec.spring_front if w.is_front else spec.spring_rear) * mult
		w.damper = spec.damper * sqrt(mult)


func _apply_mass_properties() -> void:
	mass = spec.mass
	var com_z := (spec.weight_front - 0.5) * -spec.wheelbase
	center_of_mass = Vector3(0.0, spec.cg_height, com_z)
	var size := spec.body_size
	yaw_inertia = spec.mass / 12.0 * (size.x * size.x + size.z * size.z)
	var k := tuning.inertia_mult if tuning else 1.0
	if is_equal_approx(k, 1.0):
		inertia = Vector3.ZERO
	else:
		inertia = spec.mass / 12.0 * k * Vector3(size.y * size.y + size.z * size.z,
			size.x * size.x + size.z * size.z, size.x * size.x + size.y * size.y)


## ABS: the car's own setting for its mode, unless the player chose On or Off in the settings.
func abs_on() -> bool:
	if uses_player_assists and GameSettings.abs_assist >= 0:
		return GameSettings.abs_assist == 1
	return tuning.abs_enabled


## Traction control, likewise.
func tcs_on() -> bool:
	if uses_player_assists and GameSettings.tcs_assist >= 0:
		return GameSettings.tcs_assist == 1
	return tuning.tcs_enabled


func set_mode(m: Mode) -> void:
	mode = m
	if m == Mode.ARCADE:
		tuning = spec.arcade
		handling = ArcadeHandling.new(tuning)
	else:
		tuning = spec.realistic
		handling = RealisticHandling.new(tuning)
	if not wheels.is_empty():
		refresh_from_spec()
	mode_changed.emit(m)


func toggle_mode() -> void:
	set_mode(Mode.ARCADE if mode == Mode.REALISTIC else Mode.REALISTIC)


func shift_up() -> void:
	if gear < _top_gear():
		gear = 1 if gear == -1 else gear + 1
		shift_timer = _shift_time()


func shift_down() -> void:
	if gear > 1:
		gear -= 1
		shift_timer = _shift_time()
	elif gear == 1 and absf(speed_forward) < 1.0:
		gear = -1


## Highest gear available (a damaged gearbox loses its top gears).
func _top_gear() -> int:
	var n := spec.gear_ratios.size()
	return damage.max_gear(n) if damage else n


func _shift_time() -> float:
	return spec.shift_time * (damage.shift_mult() if damage else 1.0)


func reset_to(xform: Transform3D) -> void:
	global_transform = xform
	reset_physics_interpolation()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gear = 1
	rpm = spec.idle_rpm
	handling.is_drifting = false
	crash_timer = 0.0
	_vel_history.clear()
	_dmg_window = 0.0
	for w in wheels:
		w.grounded = false
		w.compression = 0.0
		w.prev_compression = 0.0


## Angle between where the car points and where it travels (radians). Positive: nose left of travel.
func body_slip_angle() -> float:
	var b := global_transform.basis
	var v := linear_velocity
	var fwd := v.dot(-b.z)
	var side := v.dot(b.x)
	if Vector2(fwd, side).length() < 2.0:
		return 0.0
	return atan2(side, absf(fwd))


func speed_kmh() -> float:
	return linear_velocity.length() * 3.6


## Changes the velocity on behalf of a driving assist (drift, boost, landing). The crash detector
## shifts its history by the same amount, so assists never look like an impact.
func set_assist_velocity(vel: Vector3) -> void:
	var d := vel - linear_velocity
	for i in _vel_history.size():
		_vel_history[i] += d
	linear_velocity = vel


func _physics_process(delta: float) -> void:
	if controls_locked:
		throttle_input = 0.0
		brake_input = 1.0
		handbrake_input = 0.0
	_detect_crash(delta)
	if not _brake_lamps.is_empty():
		var on := brake_input > 0.1 and speed_forward > 0.5
		if on != _brake_on:
			_brake_on = on
			for n in _brake_lamps:
				n.visible = on
	var b := global_transform.basis
	var up := b.y
	speed_forward = linear_velocity.dot(-b.z)
	handling.pre_step(self, delta)
	_update_steering(delta)
	_straight_assist(delta, up)

	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	grounded_count = 0
	for w in wheels:
		w.cast(space, up, exclude)
		w.susp_force = w.spring_force(delta)
		if w.grounded:
			grounded_count += 1
	_anti_roll(wheels[0], wheels[1], spec.anti_roll_front)
	_anti_roll(wheels[2], wheels[3], spec.anti_roll_rear)

	var drive := _update_drivetrain(delta)
	var front_share := spec.front_drive_share()
	var com := to_global(center_of_mass)
	for w in wheels:
		w.load = w.susp_force if w.grounded else 0.0
	# Engine force is split evenly across each driven axle (open differential). Traction control
	# limits the axle as a whole, to what the weaker wheel can take.
	var axle_drive := [drive * front_share * 0.5, drive * (1.0 - front_share) * 0.5]
	if tcs_on():
		for axle in 2:
			var cap := minf(_tcs_cap(wheels[axle * 2]), _tcs_cap(wheels[axle * 2 + 1]))
			if absf(axle_drive[axle]) > cap:
				axle_drive[axle] = signf(axle_drive[axle]) * cap
	for w in wheels:
		if not w.grounded:
			w.long_force = 0.0
			w.lat_force = 0.0
			w.sliding = false
			w.spinning = false
			continue
		apply_force(up * w.susp_force, w.contact_point - global_position)
		_apply_tyre(w, delta, axle_drive[0 if w.is_front else 1], com, up)

	_apply_aero(up)
	handling.post_step(self, delta)
	_update_wheel_visuals(delta)
	_update_blob_shadow()
	if SkidMarks.current:
		for w in wheels:
			SkidMarks.current.report(w, w.mark if w.grounded else 0.0)


## A big sudden change of horizontal speed (hitting a wall or a car hard) throws the car upwards and
## into a tumble, scaled by the impact. Normal driving, braking and landings stay far below the
## threshold. The tumble is not damped by any assist while crash_timer runs.
func _detect_crash(delta: float) -> void:
	crash_timer = maxf(crash_timer - delta, 0.0)
	_crash_cooldown = maxf(_crash_cooldown - delta, 0.0)
	_vel_history.append(linear_velocity)
	if _vel_history.size() > 4:
		_vel_history.pop_front()
	if _vel_history.size() < 4:
		return
	if _crash_cooldown > 0.0 or tuning.crash_launch <= 0.0:
		var dvd := _vel_history[3] - _vel_history[0]
		dvd.y = 0.0
		_track_damage(dvd, delta)
		return
	var dv := _vel_history[3] - _vel_history[0]
	dv.y = 0.0
	_track_damage(dv, delta)
	var excess := dv.length() - spec.crash_threshold
	if excess <= 0.0:
		return
	var k := tuning.crash_launch
	var n := dv.normalized()
	linear_velocity += Vector3.UP * minf(excess * 0.45 * k, 16.0)
	var tumble := Vector3.UP.cross(-n).normalized() * minf(excess * 0.3 * k, 10.0)
	var spin := Vector3.UP * _rng.randf_range(-1.0, 1.0) * minf(excess * 0.2 * k, 6.0)
	angular_velocity += tumble + spin
	crash_timer = 2.5
	_crash_cooldown = 0.6
	crashes += 1
	handling.is_drifting = false


## One impact spans a few physics frames: take the strongest speed change in a short window and
## hand it to the damage model once, then ignore the rest of that impact.
func _track_damage(dv: Vector3, delta: float) -> void:
	_dmg_cool = maxf(_dmg_cool - delta, 0.0)
	if _dmg_window > 0.0:
		_dmg_window -= delta
		if dv.length() > _dmg_peak.length():
			_dmg_peak = dv
		if _dmg_window <= 0.0:
			if damage:
				damage.impact(global_transform.basis.inverse() * _dmg_peak)
			impacted.emit(_dmg_peak.length())
			_dmg_cool = 0.3
	elif _dmg_cool <= 0.0 and dv.length() > CarDamage.THRESHOLD:
		_dmg_window = 0.1
		_dmg_peak = dv


func _update_steering(delta: float) -> void:
	var target := -steer_input * handling.steer_limit(self, linear_velocity.length())
	if damage and absf(speed_forward) > 3.0:
		target += damage.steer_pull(absf(speed_forward))
	var rate := deg_to_rad(tuning.steer_rate_deg) * delta
	if absf(target) < absf(_steer_angle) and signf(target) != -signf(_steer_angle):
		rate *= 2.0
	_steer_angle = move_toward(_steer_angle, target, rate)
	var wob := 0.0
	if wobbly_steering:
		# Joke part (D-072): shopping-trolley steering wobbles more the faster the car goes.
		_wobble_t += delta
		wob = (sin(_wobble_t * 5.3) * 0.6 + sin(_wobble_t * 11.7) * 0.4) * 0.07 * clampf(absf(speed_forward) / 15.0, 0.0, 1.0)
	wheels[0].steer_angle = _steer_angle + wob
	wheels[1].steer_angle = _steer_angle + wob


## Straight-line help (HandlingTuning.straight_assist): once the wheel has been centred for a
## moment and the car is gripping, the body's leftover yaw is damped so the car tracks straight.
func _straight_assist(delta: float, up: Vector3) -> void:
	if absf(steer_input) > 0.05:
		_centred_time = 0.0
		return
	_centred_time += delta
	if tuning.straight_assist <= 0.0 or _centred_time < 0.25 or handling.is_drifting or crash_timer > 0.0:
		return
	if absf(speed_forward) < 8.0 or grounded_count < 3 or absf(body_slip_angle()) > deg_to_rad(6.0):
		return
	var ramp := minf((_centred_time - 0.25) / 0.25, 1.0)
	var yaw_rate := angular_velocity.dot(up)
	apply_torque(-up * yaw_rate * tuning.straight_assist * ramp * yaw_inertia * tuning.inertia_mult)


func _anti_roll(left: Wheel, right: Wheel, stiffness: float) -> void:
	var diff := left.compression - right.compression
	var f := diff * stiffness
	if left.grounded:
		left.susp_force = maxf(left.susp_force + f, 0.0)
	if right.grounded:
		right.susp_force = maxf(right.susp_force - f, 0.0)


func _gear_ratio() -> float:
	if gear == -1:
		return spec.reverse_ratio
	if gear <= 0:
		return 0.0
	return spec.gear_ratios[gear - 1]


func _update_drivetrain(delta: float) -> float:
	shift_timer = maxf(shift_timer - delta, 0.0)
	if controls_locked:
		if gear == -1:
			gear = 1
	elif automatic:
		if gear >= 1 and speed_forward < 0.5 and brake_input > 0.1 and throttle_input < 0.05:
			gear = -1
		elif gear == -1 and speed_forward > -0.5 and throttle_input > 0.1 and brake_input < 0.05:
			gear = 1
	if gear == -1 and automatic:
		eff_throttle = brake_input
		eff_brake = throttle_input
	else:
		eff_throttle = throttle_input
		eff_brake = brake_input

	var total_ratio := _gear_ratio() * spec.final_drive * tuning.final_drive_mult
	var wheel_rpm := absf(speed_forward) / spec.wheel_radius * 60.0 / TAU
	var engine_rpm := wheel_rpm * total_ratio
	var clutch_rpm := spec.idle_rpm + eff_throttle * (0.45 * spec.redline_rpm - spec.idle_rpm)
	var target_rpm := maxf(engine_rpm, clutch_rpm)
	if eff_throttle > 0.05:
		var excess := 0.0
		var front_share := spec.front_drive_share()
		for w in wheels:
			var share := front_share if w.is_front else 1.0 - front_share
			if share > 0.0:
				excess = maxf(excess, w.spin_excess)
		target_rpm += clampf(excess * 1.8, 0.0, 1.0) * (spec.redline_rpm - target_rpm)
	if shift_timer > 0.0:
		target_rpm = maxf(target_rpm, spec.idle_rpm)
	rpm = lerpf(rpm, minf(target_rpm, spec.redline_rpm * 1.02), 1.0 - exp(-delta * 20.0))
	_since_shift += delta

	var top := _top_gear()
	if gear > top:
		gear = top
		shift_timer = _shift_time()
	if automatic and gear >= 1 and shift_timer <= 0.0:
		if rpm > spec.redline_rpm * 0.93 and gear < top:
			gear += 1
			shift_timer = _shift_time()
			_since_shift = 0.0
		elif gear > 1 and _since_shift > 0.5:
			# Judge downshifts on road speed, not engine rpm: spinning or sliding wheels (drifts)
			# keep the rpm high and would otherwise block downshifts entirely.
			var flat := linear_velocity - global_transform.basis.y * linear_velocity.dot(global_transform.basis.y)
			var road_rpm := flat.length() / spec.wheel_radius * 60.0 / TAU * total_ratio
			var down_rpm := road_rpm * spec.gear_ratios[gear - 2] / spec.gear_ratios[gear - 1]
			if road_rpm < spec.redline_rpm * 0.5 and down_rpm < spec.redline_rpm * 0.85:
				gear -= 1
				shift_timer = _shift_time() * 0.6
				_since_shift = 0.0

	if gear == 0 or shift_timer > 0.0:
		return 0.0
	var force := 0.0
	if eff_throttle > 0.02:
		var torque := spec.torque_at(rpm) * eff_throttle * tuning.power_mult * power_scale * (damage.power_factor(rpm / spec.redline_rpm) if damage else 1.0)
		if rpm >= spec.redline_rpm:
			torque = 0.0
		force = torque * total_ratio * spec.drivetrain_efficiency / spec.wheel_radius
		if gear == -1:
			force = -force
	elif absf(speed_forward) > 1.0:
		var eb := spec.engine_braking * spec.torque_at(rpm) * total_ratio / spec.wheel_radius
		force = -signf(speed_forward) * eb * clampf(rpm / spec.redline_rpm, 0.0, 1.0)
	return force


func _apply_tyre(w: Wheel, delta: float, drive_force: float, com: Vector3, up: Vector3) -> void:
	var n := w.contact_normal
	var wf := (-global_transform.basis.z).rotated(up, w.steer_angle)
	wf = (wf - n * wf.dot(n)).normalized()
	var ws := wf.cross(n).normalized()
	var pv := linear_velocity + angular_velocity.cross(w.contact_point - com)
	var vx := pv.dot(wf)
	var vy := pv.dot(ws)

	var nominal := spec.mass * GRAVITY * 0.25
	var rolling := spec.rolling_resistance + (Surface.rolling(w.surface) - Surface.rolling(Surface.TARMAC)) * tuning.offroad_penalty
	if damage:
		rolling += damage.wheel_drag(wheels.find(w))
	var max_f := _max_grip(w)

	# Longitudinal demand: drive, foot brake (with optional ABS), handbrake, rolling resistance.
	var brake := eff_brake * spec.brake_force * (spec.brake_bias_front if w.is_front else 1.0 - spec.brake_bias_front) * 0.5
	if abs_on():
		var brake_cap := 0.95 if w.is_front else 0.55
		brake = minf(brake, max_f * brake_cap)
	if not w.is_front:
		brake += handbrake_input * spec.handbrake_force * 0.5 * handling.handbrake_mult(self)
	var fx_req := drive_force
	if brake > 0.0:
		if absf(vx) > 0.5:
			fx_req -= signf(vx) * brake
		else:
			fx_req += clampf(-vx * spec.mass * 0.125 / delta, -brake, brake)
	if absf(vx) > 0.1:
		fx_req -= signf(vx) * rolling * w.load

	if eff_throttle < 0.05 and brake <= 0.0 and absf(vx) < 0.5:
		var hold := 0.05 * w.load
		fx_req += clampf(-vx * spec.mass * 0.125 / delta, -hold, hold)

	var ratio := absf(fx_req) / maxf(max_f, 1.0)
	var fx: float
	var lat_avail: float
	if ratio <= 1.0:
		fx = fx_req
		lat_avail = max_f * sqrt(maxf(0.0, 1.0 - 0.9 * ratio * ratio))
		w.spin_excess = 0.0
	else:
		var t := clampf((ratio - 1.0) / 0.6, 0.0, 1.0)
		fx = signf(fx_req) * max_f * lerpf(1.0, tuning.kinetic_grip, t)
		var slide_lat := sqrt(1.0 - tuning.kinetic_grip * tuning.kinetic_grip) * 0.7
		lat_avail = max_f * lerpf(sqrt(0.1), slide_lat, t)
		w.spin_excess = minf(ratio - 1.0, 1.0)
	w.spinning = w.spin_excess > 0.1

	var alpha := atan2(vy, maxf(absf(vx), 3.0))
	w.slip_angle = alpha
	var load_ratio := maxf(w.load / nominal, 0.1)
	var peak := deg_to_rad(tuning.peak_slip_angle_deg) * pow(load_ratio, tuning.cornering_load_sensitivity)
	var curve := _slip_curve(absf(alpha) / peak, tuning.slide_grip)
	var fy := -signf(alpha) * curve * lat_avail * handling.lateral_grip_mult(w)
	w.sliding = w.spinning or absf(alpha) > peak * 1.5
	w.long_force = fx
	w.lat_force = fy
	var mark := clampf((absf(alpha) / peak - 1.1) / 1.0, 0.0, 1.0)
	if brake > 0.0 and absf(vx) > 6.0:
		mark = maxf(mark, clampf((ratio - 0.75) / 0.25, 0.0, 1.0) * 0.8)
	mark = maxf(mark, w.spin_excess)
	if handling.is_drifting and not w.is_front:
		mark = maxf(mark, 0.8)
	w.mark = mark if (w.surface == Surface.TARMAC or w.surface == Surface.KERB) else 0.0

	var height := (com - w.contact_point).dot(up)
	var app := w.contact_point + up * height * tuning.roll_reduction
	apply_force(wf * fx + ws * fy, app - global_position)


static func _slip_curve(x: float, slide: float) -> float:
	if x < 1.0:
		return x * (2.0 - x)
	var t := clampf((x - 1.0) * 0.5, 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(1.0, slide, t)


func _apply_aero(up: Vector3) -> void:
	var v := linear_velocity
	var spd := v.length()
	if spd < 0.01:
		return
	apply_central_force(-v * spd * spec.drag * tuning.drag_mult * (damage.drag_mult() if damage else 1.0) * (1.0 - SLIPSTREAM_DRAG_CUT * slipstream))
	if tuning.grass_drag > 0.0:
		var off := 0
		for w in wheels:
			if w.grounded and Surface.is_offroad(w.surface):
				off += 1
		if off > 0:
			apply_central_force(-v * mass * tuning.grass_drag * off * 0.25)
	if tuning.downforce > 0.0 and grounded_count > 0:
		apply_central_force(-up * spd * spd * tuning.downforce)
	if wind_strength > 0.0:
		# Gusts come and go (two slow waves), stronger at speed when the wind meets the car side-on.
		_wind_t += get_physics_process_delta_time()
		var t := _wind_t
		var gust := clampf(0.55 + 0.45 * sin(t * 0.7 + get_instance_id() % 7) * sin(t * 0.23 + 1.3), 0.0, 1.0)
		apply_central_force(wind_dir * mass * wind_strength * gust)


# --- Construction -----------------------------------------------------------------------------

func _build_collision() -> void:
	var size := spec.body_size
	var body := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y * 0.75, size.z)
	body.shape = box
	body.position = Vector3(0.0, size.y * 0.375 + 0.15, 0.0)
	add_child(body)
	var cabin := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(size.x * 0.8, size.y * 0.7, size.z * 0.45)
	cabin.shape = cbox
	cabin.position = Vector3(0.0, size.y * 0.75 + size.y * 0.35 + 0.1, size.z * 0.05)
	add_child(cabin)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.3
	mat.bounce = 0.1
	physics_material_override = mat


func _build_wheels() -> void:
	var hx := spec.track_width * 0.5
	var hz := spec.wheelbase * 0.5
	var layout := [[true, true, -hz], [true, false, -hz], [false, true, hz], [false, false, hz]]
	for entry in layout:
		var w := Wheel.new()
		w.is_front = entry[0]
		w.is_left = entry[1]
		w.radius = spec.wheel_radius
		w.rest_length = spec.rest_length
		w.spring = spec.spring_front if w.is_front else spec.spring_rear
		w.damper = spec.damper
		w.name = ("F" if w.is_front else "R") + ("L" if w.is_left else "R")
		w.position = Vector3(-hx if w.is_left else hx, spec.mount_height, entry[2])
		add_child(w)
		wheels.append(w)


func _build_visuals() -> void:
	var mat := CarModel.material(spec.texture_path, spec.shape().loft != null)
	if headlights_on:
		mat = mat.duplicate()
	_paint_mat = mat
	_visual_meshes.clear()
	_body_visual = Node3D.new()
	add_child(_body_visual)
	_visual_meshes.append(CarModel.build_body(_body_visual, mat, spec.shape(), true))
	for w in wheels:
		var holder := Node3D.new()
		add_child(holder)
		var spin := Node3D.new()
		holder.add_child(spin)
		# Joke part (D-072): square tyres (the physics wheel thumps in step, see Wheel.square).
		w.square = square_tyres
		var mesh := CarModel.build_wheel(spin, w.radius * (1.25 if square_tyres else 1.0), 0.22, mat, 4 if square_tyres else 12)
		mesh.position.x = 0.03 if w.is_left else -0.03
		if w.is_left:
			mesh.rotation.y = PI
		_visual_meshes.append(mesh)
		if spec.wheel_spikes:
			_add_spikes(spin, w)
		w.visual = holder
		holder.set_meta("spin", spin)
	set_colors(paint_color if paint_color.a > 0.0 else spec.body_color, trim_color if trim_color.a > 0.0 else spec.trim_color)
	damage = CarDamage.new()
	damage.name = "Damage"
	add_child(damage)
	damage.setup(self, _visual_meshes[0], paint_color)
	damage.lamp_broken.connect(_on_lamp_broken)
	set_colors(paint_color, trim_color)
	apply_finish()
	_build_blob_shadow()
	if headlights_on:
		_build_lamps()


## Chariot spikes (wonky cosmetic): a long cone out of the hub and short ones round the tyre.
func _add_spikes(spin: Node3D, w: Wheel) -> void:
	var steel := LowPoly.material(Color(0.75, 0.76, 0.78))
	var out := -1.0 if w.is_left else 1.0
	var hub := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.07
	cone.height = 0.42
	cone.radial_segments = 6
	hub.mesh = cone
	hub.material_override = steel
	hub.rotation.z = -PI * 0.5 * out
	hub.position.x = out * 0.3
	spin.add_child(hub)
	for k in 6:
		var a := k * TAU / 6.0
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.035
		c.height = 0.14
		c.radial_segments = 4
		s.mesh = c
		s.material_override = steel
		var dir := Vector3(0.0, cos(a), sin(a))
		s.position = dir * (w.radius + 0.05) + Vector3(out * 0.06, 0, 0)
		s.basis = Basis(Quaternion(Vector3.UP, dir))
		spin.add_child(s)


## Head and tail lamps for night racing: glowing lenses on the nose and tail and a spotlight beam.
func _build_lamps() -> void:
	var shape := spec.shape()
	var front := shape.profile[2]
	var low := shape.profile[1]
	var rear := shape.profile[9]
	var y := (front.y + low.y) * 0.5 + 0.06
	var hw := shape.half_width * 0.7
	var head := StandardMaterial3D.new()
	head.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	head.albedo_color = Color(1.0, 0.97, 0.85)
	var tail := StandardMaterial3D.new()
	tail.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail.albedo_color = Color(0.55, 0.05, 0.04)
	var stop := StandardMaterial3D.new()
	stop.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stop.albedo_color = Color(0.85, 0.1, 0.06)
	var lamps := Node3D.new()
	lamps.name = "Lamps"
	_body_visual.add_child(lamps)
	_lamps_node = lamps
	var heads: Array[MeshInstance3D] = []
	var tails: Array[MeshInstance3D] = []
	for side in [-1.0, 1.0]:
		heads.append(LowPoly.box(lamps, Vector3(0.32, 0.1, 0.04), Vector3(side * hw, y, front.x - 0.01), head))
		tails.append(LowPoly.box(lamps, Vector3(0.3, 0.08, 0.04), Vector3(side * hw, rear.y - 0.12, rear.x + 0.01), tail))
	_lamp_boxes = [heads[0], heads[1], tails[0], tails[1]]
	var brake_group := Node3D.new()
	brake_group.name = "BrakeLamps"
	brake_group.visible = false
	lamps.add_child(brake_group)
	for side in [-1.0, 1.0]:
		_brake_boxes.append(LowPoly.box(brake_group, Vector3(0.34, 0.11, 0.04), Vector3(side * hw, rear.y - 0.12, rear.x + 0.025), stop))
	_brake_lamps.append(brake_group)
	var beam := SpotLight3D.new()
	beam.name = "Headlights"
	beam.position = Vector3(0, y + 0.1, front.x - 0.2)
	beam.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
	beam.light_color = Color(1.0, 0.95, 0.82)
	beam.light_energy = 4.0
	beam.spot_range = 55.0
	beam.spot_angle = 28.0
	beam.spot_attenuation = 0.8
	beam.shadow_enabled = false
	lamps.add_child(beam)
	_beam = beam
	_lamp_points = [[Vector3(-hw, y, front.x - 0.1), Color(1.0, 0.95, 0.82), 1.1], [Vector3(hw, y, front.x - 0.1), Color(1.0, 0.95, 0.82), 1.1],
		[Vector3(-hw, rear.y - 0.12, rear.x + 0.1), Color(0.7, 0.08, 0.05), 0.5], [Vector3(hw, rear.y - 0.12, rear.x + 0.1), Color(0.7, 0.08, 0.05), 0.5]]
	_build_lamp_flares()
	var stop_light := OmniLight3D.new()
	stop_light.name = "BrakeGlow"
	stop_light.position = Vector3(0, rear.y - 0.1, rear.x + 0.6)
	stop_light.light_color = Color(1.0, 0.12, 0.06)
	stop_light.light_energy = 0.5
	stop_light.omni_range = 3.0
	stop_light.shadow_enabled = false
	brake_group.add_child(stop_light)


func _build_lamp_flares() -> void:
	var old := _lamps_node.get_node_or_null("LampFlares")
	if old:
		_lamps_node.remove_child(old)
		old.queue_free()
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var sizes := PackedFloat32Array()
	for i in 4:
		if _lamp_boxes[i].visible:
			pts.append(_lamp_points[i][0])
			cols.append(_lamp_points[i][1])
			sizes.append(_lamp_points[i][2])
	if not pts.is_empty():
		Flares.build(_lamps_node, "LampFlares", pts, cols, 1.0, sizes)


## A smashed lamp goes dark (and the headlight beam dims, then goes out).
func _on_lamp_broken(i: int) -> void:
	if _lamp_boxes.is_empty() or not _lamp_boxes[i].visible:
		return
	_lamp_boxes[i].visible = false
	if i >= 2:
		_brake_boxes[i - 2].visible = false
	var heads := int(_lamp_boxes[0].visible) + int(_lamp_boxes[1].visible)
	_beam.light_energy = 4.0 * heads * 0.5
	_beam.visible = heads > 0
	_build_lamp_flares()


## A broken wheel comes off and rolls away; the corner drops onto the hub.
func drop_wheel(i: int) -> void:
	var w := wheels[i]
	if w.visual == null:
		return
	var spin: Node3D = w.visual.get_meta("spin")
	var world := get_parent()
	if world:
		var rb := RigidBody3D.new()
		rb.mass = 18.0
		rb.collision_layer = CarDamage.PART_LAYER
		rb.collision_mask = 1
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = w.radius
		cyl.height = 0.22
		cs.shape = cyl
		cs.rotation.z = PI * 0.5
		rb.add_child(cs)
		var xf := spin.global_transform
		for c in spin.get_children():
			spin.remove_child(c)
			rb.add_child(c)
			if c is MeshInstance3D:
				_visual_meshes.erase(c)
		world.add_child(rb)
		rb.global_transform = xf
		var out := global_basis.x * (-1.0 if w.is_left else 1.0)
		rb.linear_velocity = linear_velocity * 0.9 + out * 2.5 + Vector3.UP * 1.5
		rb.angular_velocity = global_basis.x * (-speed_forward / w.radius)
		world.get_tree().create_timer(CarDamage.PART_LIFETIME).timeout.connect(rb.queue_free)
	LowPoly.cylinder(spin, 0.13, 0.1, 8, LowPoly.material(Color(0.22, 0.22, 0.24)))
	w.radius = 0.13


## Night tracks: the nearest lights (world xyz + brightness, and colour) for the paint to reflect.
func set_glints(pos: PackedVector4Array, col: PackedVector4Array) -> void:
	if _paint_mat == null:
		return
	_paint_mat.set_shader_parameter("glint_count", pos.size())
	if pos.size() > 0:
		_paint_mat.set_shader_parameter("glint_pos", pos)
		_paint_mat.set_shader_parameter("glint_col", col)


## Repaints the car (body paint and wheel rims/trim).
func set_colors(paint: Color, trim: Color) -> void:
	paint_color = paint
	trim_color = trim
	for mi in _all_paint_meshes():
		mi.set_instance_shader_parameter("paint_color", paint)
		mi.set_instance_shader_parameter("trim_color", trim)


## Sends the paint finish and decal (and the body's size, which places the decals) to the paint.
func apply_finish() -> void:
	if _visual_meshes.is_empty():
		return
	var box := _visual_meshes[0].mesh.get_aabb()
	var lo := Vector4(box.position.x, box.position.y, box.position.z, 0.0)
	var hi := Vector4(box.end.x, box.end.y, box.end.z, 0.0)
	for mi in _all_paint_meshes():
		mi.set_instance_shader_parameter("finish", float(finish))
		mi.set_instance_shader_parameter("decal", float(decal))
		mi.set_instance_shader_parameter("decal_color", decal_color)
		mi.set_instance_shader_parameter("decal_number", float(decal_number))
		mi.set_instance_shader_parameter("body_lo", lo)
		mi.set_instance_shader_parameter("body_hi", hi)
		mi.set_instance_shader_parameter("car_number", Vector4(float(spec.number), float(spec.number_style), 0.0, 0.0))
		mi.set_instance_shader_parameter("car_number_color", spec.number_color)
	CarExtras.rebuild(self)
	CarSignature.rebuild(self)


## Dims the car (body, glass and wheels) to `amount` of full light, e.g. inside a tunnel.
func set_shade(amount: float) -> void:
	if is_equal_approx(amount, shade):
		return
	shade = amount
	for mi in _all_paint_meshes():
		mi.set_instance_shader_parameter("shade", amount)


## Body, wheels and the body pieces (mirrors, wing, scoop) still attached.
func _all_paint_meshes() -> Array[MeshInstance3D]:
	var out := _visual_meshes.duplicate()
	if damage:
		out.append_array(damage.piece_meshes())
	return out



## Old-console car shadow: a soft dark patch laid on the ground under the car instead of real-time
## shadow maps. It follows the plane under the wheels and fades as the car leaves the ground.
func _build_blob_shadow() -> void:
	if _shadow == null:
		if PsxLook.active() and _shadow_mesh_hard == null:
			_shadow_mesh_hard = _hard_shadow_mesh()
		if _shadow_mesh == null:
			var grad := Gradient.new()
			grad.set_color(0, Color(0, 0, 0, 0.62))
			grad.set_color(1, Color(0, 0, 0, 0.0))
			grad.add_point(0.55, Color(0, 0, 0, 0.5))
			var tex := GradientTexture2D.new()
			tex.gradient = grad
			tex.fill = GradientTexture2D.FILL_RADIAL
			tex.fill_from = Vector2(0.5, 0.5)
			tex.fill_to = Vector2(1.0, 0.5)
			tex.width = 64
			tex.height = 64
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_texture = tex
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.disable_receive_shadows = true
			var quad := PlaneMesh.new()
			quad.size = Vector2(1, 1)
			quad.material = mat
			_shadow_mesh = quad
		_shadow = MeshInstance3D.new()
		_shadow.mesh = _shadow_mesh_hard if PsxLook.active() else _shadow_mesh
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shadow.top_level = true
		add_child(_shadow)
	var shape := spec.shape()
	_shadow_size = Vector2(shape.half_width * 2.0 + 0.5, absf(shape.front_z() - shape.rear_z()) + 0.7)


## Period racer shadow (M16 iteration 3/4, D-061): one flat, hard-edged dark polygon under the car,
## a rectangle with cut corners, slightly larger than the body (unit size, scaled like the blob).
static func _hard_shadow_mesh() -> ArrayMesh:
	var c := 0.2
	var ring := [Vector3(-0.5 + c, 0, -0.5), Vector3(0.5 - c, 0, -0.5), Vector3(0.5, 0, -0.5 + c), Vector3(0.5, 0, 0.5 - c),
		Vector3(0.5 - c, 0, 0.5), Vector3(-0.5 + c, 0, 0.5), Vector3(-0.5, 0, 0.5 - c), Vector3(-0.5, 0, -0.5 + c)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ring.size():
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(ring[i])
		st.add_vertex(ring[(i + 1) % ring.size()])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.82)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	st.set_material(mat)
	return st.commit()


func _update_blob_shadow() -> void:
	if _shadow == null:
		return
	var b := global_transform.basis
	var point := Vector3.ZERO
	var normal := Vector3.ZERO
	var n := 0
	for w in wheels:
		if w.grounded:
			point += w.contact_point
			normal += w.contact_normal
			n += 1
	var fade := 1.0
	if n > 0:
		point /= n
		normal = normal.normalized()
	else:
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 30.0)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			_shadow.visible = false
			return
		point = hit.position
		normal = hit.normal
		fade = clampf(1.0 - (global_position.y - point.y - 0.6) / 8.0, 0.0, 1.0)
	_shadow.visible = fade > 0.02
	var fwd := (-b.z - normal * (-b.z).dot(normal)).normalized()
	var right := fwd.cross(normal).normalized()
	var s := _shadow_size * lerpf(1.25, 1.0, fade)
	_shadow.global_transform = Transform3D(Basis(right * s.x, normal, -fwd * s.y), point + normal * 0.05)
	_shadow.transparency = 1.0 - fade

func _update_wheel_visuals(delta: float) -> void:
	for w in wheels:
		if w.visual == null:
			continue
		w.visual.position = w.position - Vector3.UP * w.suspension_length()
		w.visual.rotation = Vector3(0.0, w.steer_angle, 0.0)
		if damage:
			var tilt := damage.wheel_tilt(wheels.find(w))
			if tilt != Vector2.ZERO:
				var shake := sin(w.spin_angle) * 0.06 if damage.comp[CarDamage.Part.WHEEL_FL + wheels.find(w)] >= 0.95 else 0.0
				w.visual.rotation += Vector3(0.0, tilt.x, tilt.y + shake)
		var ground_speed := speed_forward
		if w.spinning and w.long_force * speed_forward >= 0.0 and eff_throttle > 0.5:
			ground_speed += signf(speed_forward + 0.01) * 15.0
		w.spin_angle -= ground_speed / w.radius * delta
		var spin: Node3D = w.visual.get_meta("spin")
		spin.rotation = Vector3(w.spin_angle, 0.0, 0.0)


## Peak tyre force available at this wheel right now (load, load sensitivity, surface).
func _max_grip(w: Wheel) -> float:
	if not w.grounded:
		return 0.0
	var nominal := spec.mass * GRAVITY * 0.25
	var load_factor := clampf(1.0 - tuning.load_sensitivity * (w.load / nominal - 1.0), 0.6, 1.3)
	var surface_grip := 1.0 - (1.0 - Surface.grip(w.surface)) * tuning.offroad_penalty
	return w.load * tuning.grip * load_factor * surface_grip * weather_grip * (damage.wheel_grip(wheels.find(w)) if damage else 1.0)


## Traction-control drive limit for a wheel: leaves room for the cornering force it is using.
func _tcs_cap(w: Wheel) -> float:
	var max_f := _max_grip(w)
	if max_f <= 1.0:
		return 0.0
	var lat_use := clampf(absf(w.lat_force) / max_f, 0.0, 1.0)
	return max_f * 0.95 * sqrt(maxf(0.1, 1.0 - lat_use * lat_use))
