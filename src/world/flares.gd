class_name Flares
extends RefCounted
## Lamp flares for night scenes: one MultiMesh of camera-facing star glows (flare.gdshader), with a
## procedurally painted glow-and-streak texture shared by every flare.

static var _texture: ImageTexture
static var _shader: Shader


## Adds a batch of flares under `parent`; points are in the parent's local space. `sizes` may be
## empty (then every flare is `size` metres across).
static func build(parent: Node3D, node_name: String, points: PackedVector3Array, colors: PackedColorArray,
		size: float, sizes: PackedFloat32Array = PackedFloat32Array()) -> MultiMeshInstance3D:
	if points.is_empty():
		return null
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	if _shader == null:
		_shader = load("res://src/world/flare.gdshader")
	mat.shader = _shader
	mat.set_shader_parameter("flare", texture())
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = points.size()
	for i in points.size():
		var s := sizes[i] if i < sizes.size() else size
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * s), points[i]))
		mm.set_instance_color(i, colors[i] if i < colors.size() else Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.name = node_name
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 8.0
	parent.add_child(mi)
	return mi


## 64 px flare: a bright core, a soft halo and a thin horizontal streak with a fainter vertical one.
static func texture() -> ImageTexture:
	if _texture:
		return _texture
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var dx := (x + 0.5) / n * 2.0 - 1.0
			var dy := (y + 0.5) / n * 2.0 - 1.0
			var r2 := dx * dx + dy * dy
			var v := exp(-r2 * 40.0) + exp(-r2 * 7.0) * 0.32
			v += exp(-dy * dy * 900.0) * exp(-dx * dx * 2.2) * 0.55
			v += exp(-dx * dx * 900.0) * exp(-dy * dy * 6.0) * 0.25
			v *= clampf((1.0 - r2) * 2.0, 0.0, 1.0)
			v = clampf(v, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v))
	_texture = ImageTexture.create_from_image(img)
	return _texture
