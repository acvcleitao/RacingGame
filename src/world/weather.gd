class_name Weather
extends Node3D
## Race weather (M13, D-047): clear, rain, thunderstorm, snow or sandstorm. Each kind reshapes the
## track's look before it is built (sky, sun, fog, ground colours: apply()), sets tyre grip and wind
## (grip(), wind()), and this node adds what falls or blows round the camera: rain streaks, snow
## flakes, blown sand and dust, plus lightning and thunder in a storm.

enum Kind { CLEAR, RAIN, STORM, SNOW, SAND }
const NAMES := ["Clear", "Rain", "Thunderstorm", "Snow", "Sandstorm"]
const AREA := Vector3(70.0, 34.0, 70.0)

static var _thunder: AudioStreamWAV
static var _wind_sound: AudioStreamWAV

var kind: Kind = Kind.CLEAR
## Split screen (D-064): the camera this weather follows (else the viewport's camera); the second
## player's copy only draws the rain, snow or sand (no sound, no lightning).
var follow: Camera3D
var secondary := false
var env: Environment
var sun: DirectionalLight3D
var flashes := 0
var _base_sun := 1.0
var _base_ambient := 1.0
var _next_flash := 3.0
var _flash_t := -1.0
var _bolt: MeshInstance3D
var _thunder_player: AudioStreamPlayer
var _thunder_at := -1.0
var _fall: GPUParticles3D
var _dust: GPUParticles3D
var _rng := RandomNumberGenerator.new()


## The track's own weather when the player picked "Track default".
static func default_for(def: TrackDefinition) -> Kind:
	return Kind.RAIN if def.rain else Kind.CLEAR


## A copy of the track definition dressed for this weather (sky, light, fog, ground and trees).
static func apply(def: TrackDefinition, k: Kind) -> TrackDefinition:
	var d: TrackDefinition = def.duplicate()
	match k:
		Kind.CLEAR:
			d.rain = false
		Kind.RAIN:
			d.rain = true
		Kind.STORM:
			d.rain = true
			d.sky_top_color = Color(0.16, 0.18, 0.22)
			d.sky_horizon_color = Color(0.42, 0.44, 0.48)
			d.sun_energy = def.sun_energy * 0.35
			d.ambient_energy = def.ambient_energy * 0.6
			d.fog_color = Color(0.36, 0.38, 0.42)
			d.fog_density = maxf(def.fog_density * 2.5, 0.0035)
			d.cloud_count = def.cloud_count * 2 + 6
			d.sun_disc = false
			d.grade_saturation = def.grade_saturation * 0.75
		Kind.SNOW:
			d.rain = false
			var snow := Color(0.86, 0.89, 0.94)
			d.ground_color = snow
			d.shoulder_color = snow.darkened(0.04)
			d.ground_texture = "res://assets/env/snow.png"
			d.shoulder_texture = "res://assets/env/snow.png"
			d.scenery_color = def.scenery_color.lerp(Color(0.8, 0.84, 0.88), 0.45)
			d.road_color = def.road_color.lerp(Color(0.5, 0.52, 0.56), 0.35)
			d.sky_top_color = Color(0.5, 0.56, 0.66)
			d.sky_horizon_color = Color(0.86, 0.88, 0.92)
			d.sun_energy = def.sun_energy * 0.6
			d.sun_color = Color(0.92, 0.95, 1.0)
			d.fog_color = Color(0.85, 0.87, 0.91)
			d.fog_density = maxf(def.fog_density * 3.0, 0.0045)
			d.sun_disc = false
		Kind.SAND:
			d.rain = false
			d.sky_top_color = Color(0.55, 0.4, 0.24)
			d.sky_horizon_color = Color(0.86, 0.66, 0.42)
			d.sun_color = Color(1.0, 0.78, 0.5)
			d.sun_energy = def.sun_energy * 0.6
			d.fog_color = Color(0.8, 0.6, 0.38)
			d.fog_density = maxf(def.fog_density * 5.0, 0.008)
			d.shoulder_color = def.shoulder_color.lerp(Color(0.72, 0.58, 0.38), 0.35)
			d.ground_color = def.ground_color.lerp(Color(0.72, 0.58, 0.38), 0.35)
			d.sun_disc = false
			d.grade_saturation = def.grade_saturation * 0.85
	return d


## Tyre grip in this weather (multiplies the surface grip).
static func grip(def: TrackDefinition, k: Kind) -> float:
	match k:
		Kind.RAIN:
			return def.wet_grip
		Kind.STORM:
			return def.wet_grip * 0.93
		Kind.SNOW:
			return 0.7
		Kind.SAND:
			return 0.9
	return 1.0


## Strength of the gusts pushing the cars sideways (m/s² at the peak of a gust).
static func wind(k: Kind) -> float:
	match k:
		Kind.STORM:
			return 1.1
		Kind.SAND:
			return 1.4
		Kind.SNOW:
			return 0.4
	return 0.0


## Career races (D-063): conditions rolled for one race, fitting the track's setting. Night tracks
## stay at night; snow on alpine tracks, sandstorms on rocky ones, rain or storms elsewhere.
static func roll_career(def: TrackDefinition, rng: RandomNumberGenerator) -> Dictionary:
	var out := {}
	if TimeOfDay.default_for(def) != TimeOfDay.Kind.NIGHT:
		var t := rng.randf()
		out["time"] = TimeOfDay.Kind.DAY if t < 0.6 else (TimeOfDay.Kind.DUSK if t < 0.83 else TimeOfDay.Kind.NIGHT)
	var special := Kind.STORM
	if def.scenery == "alpine":
		special = Kind.SNOW
	elif def.scenery == "rocks":
		special = Kind.SAND
	var w := rng.randf()
	out["weather"] = Kind.CLEAR if w < 0.6 else (Kind.RAIN if w < 0.82 else (special if w < 0.94 else Kind.STORM))
	if def.rain and out["weather"] == Kind.CLEAR:
		out["weather"] = Kind.RAIN
	out["hazards"] = rng.randf() < 0.1
	return out


## Extra prize for harder career conditions (D-063), as a fraction of the prize.
static func career_bonus(ev: Dictionary) -> float:
	var b := 0.0
	match int(ev.get("weather", Kind.CLEAR)):
		Kind.RAIN:
			b += 0.15
		Kind.STORM:
			b += 0.3
		Kind.SNOW, Kind.SAND:
			b += 0.25
	match int(ev.get("time", TimeOfDay.Kind.DAY)):
		TimeOfDay.Kind.DUSK:
			b += 0.05
		TimeOfDay.Kind.NIGHT:
			b += 0.1
	if ev.get("hazards", false):
		b += 0.2
	return b


## The fixed conditions of a mission or story event (D-051) as one line, e.g. "Night  ·  Rain  ·
## Hazards"; empty when it keeps the track's own.
static func conditions_text(ev: Dictionary) -> String:
	var bits: Array[String] = []
	if ev.has("time"):
		bits.append(TimeOfDay.NAMES[ev["time"]])
	if ev.has("weather"):
		bits.append(NAMES[ev["weather"]])
	if ev.get("hazards", false):
		bits.append("Hazards")
	return "  ·  ".join(bits)


## Cars run with their lights on in bad weather.
static func needs_lights(k: Kind) -> bool:
	return k != Kind.CLEAR


func _ready() -> void:
	_rng.randomize()
	if sun:
		_base_sun = sun.light_energy
	if env:
		_base_ambient = env.ambient_light_energy
	match kind:
		Kind.RAIN, Kind.STORM:
			var rain := Rain.new()
			rain.name = "Rain"
			rain.heavy = kind == Kind.STORM
			rain.follow = follow
			rain.secondary = secondary
			add_child(rain)
			if kind == Kind.STORM and not secondary:
				_build_storm()
		Kind.SNOW:
			_fall = _flakes(10000, 7.0, Vector3(0.6, -1.0, 0.2), 1.6, 2.6, Color(1, 1, 1, 0.95), Vector2(0.22, 0.22))
			if not secondary:
				_add_wind_sound(-22.0)
		Kind.SAND:
			_fall = _flakes(5000, 1.6, Vector3(1.0, -0.06, 0.25), 14.0, 22.0, Color(0.85, 0.66, 0.42, 0.55), Vector2(0.5, 0.04))
			_dust = _flakes(260, 3.5, Vector3(1.0, 0.0, 0.2), 9.0, 14.0, Color(0.82, 0.62, 0.4, 0.22), Vector2(9.0, 9.0), true)
			if not secondary:
				_add_wind_sound(-12.0)


## Snow flakes, sand grains or dust clouds in a box that follows the camera.
func _flakes(count: int, life: float, dir: Vector3, v_min: float, v_max: float, col: Color, size: Vector2, soft: bool = false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.preprocess = life
	p.local_coords = false
	p.visibility_aabb = AABB(-AREA, AREA * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = AREA * 0.5
	pm.direction = dir.normalized()
	pm.spread = 12.0
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = not soft
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 4.0
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	if soft:
		pm.angle_min = 0.0
		pm.angle_max = 360.0
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if soft else BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if soft or kind == Kind.SNOW:
		m.albedo_texture = CarDamageFx.puff_texture()
	if soft:
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 3.0
	quad.material = m
	p.draw_pass_1 = quad
	add_child(p)
	return p


func _process(delta: float) -> void:
	var cam := follow if follow else get_viewport().get_camera_3d()
	if cam:
		var ahead := -cam.global_transform.basis.z
		ahead.y = 0.0
		var at := cam.global_position + ahead.normalized() * 18.0
		if _fall:
			_fall.global_position = at + Vector3.UP * (10.0 if kind == Kind.SNOW else 2.0) - Vector3(AREA.x * 0.3, 0.0, 0.0) * (1.0 if kind == Kind.SAND else 0.0)
		if _dust:
			_dust.global_position = at + Vector3.UP * 2.0
	if kind == Kind.STORM and not secondary:
		_storm_step(delta, cam)


# --- Thunderstorm ---------------------------------------------------------------------------------

func _build_storm() -> void:
	_bolt = MeshInstance3D.new()
	_bolt.name = "Lightning"
	_bolt.visible = false
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.92, 0.95, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.8, 0.85, 1.0)
	m.emission_energy_multiplier = 4.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	_bolt.material_override = m
	_bolt.top_level = true
	add_child(_bolt)
	if _thunder == null:
		_thunder = _make_thunder()
	_thunder_player = AudioStreamPlayer.new()
	_thunder_player.stream = _thunder
	_thunder_player.volume_db = -4.0
	_thunder_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	add_child(_thunder_player)
	_add_wind_sound(-18.0)


## Lightning every few seconds: a jagged bolt somewhere round the camera, the sky and the scene
## flash twice, and the thunder follows after the time sound takes to arrive.
func _storm_step(delta: float, cam: Camera3D) -> void:
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = _rng.randf_range(4.0, 11.0)
		_flash_t = 0.0
		flashes += 1
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(250.0, 900.0)
		var centre := cam.global_position if cam else global_position
		var base := centre + Vector3(cos(ang), 0.0, sin(ang)) * dist
		_bolt.mesh = _bolt_mesh(base, _rng)
		_thunder_at = dist / 343.0
	if _thunder_at >= 0.0:
		_thunder_at -= delta
		if _thunder_at < 0.0 and _thunder_player:
			_thunder_player.pitch_scale = _rng.randf_range(0.8, 1.1)
			_thunder_player.play()
	if _flash_t >= 0.0:
		_flash_t += delta
		var k := 0.0
		if _flash_t < 0.06:
			k = 1.0
		elif _flash_t < 0.12:
			k = 0.2
		elif _flash_t < 0.2:
			k = 0.8
		elif _flash_t < 0.45:
			k = (0.45 - _flash_t) / 0.25 * 0.4
		else:
			_flash_t = -1.0
		_bolt.visible = _flash_t >= 0.0 and _flash_t < 0.22
		if sun:
			sun.light_energy = _base_sun + k * 2.5
		if env:
			env.ambient_light_energy = _base_ambient + k * 2.0


static func _bolt_mesh(base: Vector3, rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := base + Vector3(rng.randf_range(-60, 60), 420.0, rng.randf_range(-60, 60))
	var branches := [[top, base, 5.0]]
	var segs := 0
	while not branches.is_empty() and segs < 120:
		var b: Array = branches.pop_back()
		var a: Vector3 = b[0]
		var end: Vector3 = b[1]
		var w: float = b[2]
		var steps := 14
		var prev := a
		for i in range(1, steps + 1):
			var t := float(i) / steps
			var p := a.lerp(end, t)
			if i < steps:
				p += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 0.3), rng.randf_range(-1, 1)) * (a.distance_to(end) * 0.035)
			var side := (p - prev).cross(Vector3(0.3, 0.0, 1.0)).normalized() * w * 0.5
			for v in [prev - side, prev + side, p + side, prev - side, p + side, p - side]:
				st.add_vertex(v)
			segs += 1
			if w > 2.0 and rng.randf() < 0.12:
				branches.append([p, p + Vector3(rng.randf_range(-90, 90), -rng.randf_range(60, 160), rng.randf_range(-90, 90)), w * 0.45])
			prev = p
	return st.commit()


## Rolling thunder: a sharp crack, then low rumbles that swell and fade.
static func _make_thunder() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 5
	var out := PackedFloat32Array()
	out.resize(n)
	var rs := [911]
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / rate
		var noise := CarAudio._noise(rs)
		lp += 0.02 * (noise - lp)
		lp2 += 0.004 * (noise - lp2)
		var crack := noise * exp(-t * 18.0) * 0.6
		var swell := (0.6 + 0.4 * sin(t * 2.3) * sin(t * 5.1)) * exp(-t * 0.65) * minf(t * 6.0, 1.0)
		out[i] = crack + lp * 6.0 * swell + lp2 * 14.0 * swell
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(out[i], -1.0, 1.0) * 30000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _add_wind_sound(db: float) -> void:
	if _wind_sound == null:
		var rs := [303]
		var lp := 0.0
		var out := PackedFloat32Array()
		out.resize(CarAudio.LOOP_SAMPLES * 2)
		for i in out.size():
			lp += 0.01 * (CarAudio._noise(rs) - lp)
			var gust := 0.7 + 0.3 * sin(float(i) / out.size() * TAU * 3.0)
			out[i] = lp * 5.0 * gust
		_wind_sound = CarAudio._to_wav(out, 0.9)
	var p := AudioStreamPlayer.new()
	p.name = "Wind"
	p.stream = _wind_sound
	p.volume_db = db
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	p.autoplay = true
	add_child(p)
