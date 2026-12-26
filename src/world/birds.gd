class_name Birds
extends Node3D
## Flocks of small dark birds circling over the treetops, wings flapping, with sparse birdsong
## (a looped track of synthesised chirps) for forest scenery.

var centres: PackedVector3Array = PackedVector3Array()
var per_flock := 9

var _mm: MultiMesh
var _birds: Array = []
var _time := 0.0
static var _song: AudioStreamWAV


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# A flat "V": two wing triangles meeting at the body; wings are flapped by scaling Y per frame.
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0, 0, -0.25), Vector3(0, 0, 0.25), Vector3(-1.0, 0.35, 0.05),
		Vector3(0, 0, -0.25), Vector3(1.0, 0.35, 0.05), Vector3(0, 0, 0.25)])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.08, 0.08, 0.09)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = mesh
	for c in centres:
		for k in per_flock:
			_birds.append({"c": c + Vector3(rng.randf_range(-12, 12), rng.randf_range(-4, 6), rng.randf_range(-12, 12)),
				"r": rng.randf_range(18.0, 40.0), "w": rng.randf_range(0.25, 0.45) * (1.0 if rng.randf() < 0.85 else -1.0),
				"p": rng.randf() * TAU, "f": rng.randf_range(7.0, 10.0), "s": rng.randf_range(0.3, 0.45)})
	_mm.instance_count = _birds.size()
	var mi := MultiMeshInstance3D.new()
	mi.name = "Flocks"
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 60.0
	add_child(mi)
	_update()
	if _song == null:
		_song = _make_song()
	var p := AudioStreamPlayer.new()
	p.name = "Birdsong"
	p.stream = _song
	p.volume_db = -20.0
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	p.autoplay = true
	add_child(p)


func _process(delta: float) -> void:
	_time += delta
	_update()


func _update() -> void:
	for i in _birds.size():
		var b: Dictionary = _birds[i]
		var a: float = b["p"] + _time * b["w"]
		var pos: Vector3 = b["c"] + Vector3(cos(a), 0.25 * sin(a * 2.0), sin(a)) * float(b["r"])
		var heading := Vector3(-sin(a), 0.0, cos(a)) * signf(b["w"])
		var flap := 0.35 + 0.65 * absf(sin(_time * float(b["f"]) + float(b["p"])))
		var basis := Basis.looking_at(heading, Vector3.UP).scaled(Vector3(1.0, flap, 1.0) * float(b["s"]))
		_mm.set_instance_transform(i, Transform3D(basis, pos))


## Eight seconds of quiet with a few chirps and trills (rising and falling whistles).
static func _make_song() -> AudioStreamWAV:
	var rate := CarAudio.RATE
	var out := PackedFloat32Array()
	out.resize(rate * 8)
	var rs := [91]
	var t0 := 0
	while t0 < out.size() - rate:
		var notes := 1 + int((CarAudio._noise(rs) * 0.5 + 0.5) * 4.0)
		var f0 := 2600.0 + CarAudio._noise(rs) * 900.0
		var start := t0
		for k in notes:
			var dur := int(rate * (0.06 + 0.05 * (CarAudio._noise(rs) * 0.5 + 0.5)))
			var sweep := CarAudio._noise(rs) * 1400.0
			var ph := 0.0
			for s in dur:
				var idx := start + s
				if idx >= out.size():
					break
				var u := float(s) / dur
				ph += TAU * (f0 + sweep * u) / rate
				out[idx] += sin(ph) * sin(PI * u) * 0.5
			start += dur + int(rate * 0.03)
		t0 = start + int(rate * (0.4 + 1.6 * (CarAudio._noise(rs) * 0.5 + 0.5)))
	return CarAudio._to_wav(out, 0.8)
