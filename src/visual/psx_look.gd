class_name PsxLook
extends RefCounted
## PS1 render (M16 iteration 3, D-060; docs/PSX_Visuals.md, docs/VISUAL_STYLE_GUIDE.md §11): the
## scenery and cars drawn by the PlayStation's rules instead of a filter over a modern picture.
## On the benchmark it is the look after iteration 2 (GameSettings.gt_iter 3), on top of the
## iteration 2 scenery. apply() swaps every scenery material for a PS1 shader (psx.gdshaderinc),
## gives it a small 15-bit copy of its texture and cuts large polygons into smaller ones (affine
## texture mapping warps big polygons, as PS1 games had to work around). set_scene() hands the sun,
## ambient light and haze of the track to those shaders.
## HD console (M16 iteration 4, D-061; gt_iter 4): the same conversion with the PSX_HD shader
## variants: full-resolution textures with smooth filtering and no polygon cutting (textures are
## perspective-correct, so large polygons no longer warp).

const SURFACE_SHADER := "res://src/track/ps1_surface.gdshader"
const SURFACE_PSX := "res://src/track/ps1_surface_psx.gdshader"
const STANDARD_PSX := "res://src/visual/psx_standard.gdshader"
const STANDARD_PSX_BLEND := "res://src/visual/psx_standard_blend.gdshader"
const SURFACE_HD := "res://src/track/ps1_surface_hd.gdshader"
const STANDARD_HD := "res://src/visual/psx_standard_hd.gdshader"
const STANDARD_HD_BLEND := "res://src/visual/psx_standard_hd_blend.gdshader"
## Largest texture side for scenery (PS1 texture pages were 256×256, most textures far smaller).
const TEXTURE_MAX := 128
## Car atlases are kept at half size (one 256×256 page per car, as period racers did).
const CAR_TEXTURE := 256
## Polygons are cut until no edge is longer than this (metres), at most SPLIT_DEPTH times.
const MAX_EDGE := 5.0
const SPLIT_DEPTH := 6
## HD console (D-065): high-detail textures that replace the iteration 2 ones in the HD look.
const HD_TEXTURES := {
	"res://assets/env/gt/gt2_road.png": "res://assets/env/gt/gt4_road.png",
	"res://assets/env/gt/gt2_leaves.png": "res://assets/env/gt/gt4_leaves.png",
	"res://assets/env/gt/gt2_treeline.png": "res://assets/env/gt/gt4_treeline.png",
}
## The HD road is drawn a little lighter, like the period games' polished tarmac.
const HD_ROAD_TINT := 1.16

static var _textures := {}


static func active() -> bool:
	return GameSettings.gt_style and GameSettings.gt_iter >= 3


## The HD console variant (iteration 4) of the PS1 render.
static func hd() -> bool:
	return GameSettings.gt_style and GameSettings.gt_iter >= 4


## Sun, ambient light, haze and sky colour for the PS1 shaders (global shader values).
static func set_scene(env: Environment, sun: DirectionalLight3D, panorama: Texture2D) -> void:
	var basis := sun.global_transform.basis if sun.is_inside_tree() else sun.transform.basis
	RenderingServer.global_shader_parameter_set("psx_sun_dir", basis.z.normalized())
	var sc := sun.light_color.srgb_to_linear() * sun.light_energy
	RenderingServer.global_shader_parameter_set("psx_sun_color", Vector3(sc.r, sc.g, sc.b))
	var ac := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	RenderingServer.global_shader_parameter_set("psx_ambient", Vector3(ac.r, ac.g, ac.b))
	var fc := env.fog_light_color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("psx_fog_color", Vector3(fc.r, fc.g, fc.b))
	var fog := Vector2(env.fog_depth_begin, env.fog_depth_end) if env.fog_enabled else Vector2(1.0e6, 2.0e6)
	RenderingServer.global_shader_parameter_set("psx_fog_range", fog)
	var top := _panorama_color(panorama, 0.25, Color(0.42, 0.58, 0.85)).srgb_to_linear()
	RenderingServer.global_shader_parameter_set("psx_sky", Vector3(top.r, top.g, top.b))


## Converts the scenery under `root` (meshes and multimeshes; vehicles are left to CarModel).
static func apply(root: Node) -> void:
	var done := {}
	_walk(root, done)


static func _walk(n: Node, done: Dictionary) -> void:
	if n is Vehicle:
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if not hd() and mi.mesh is ArrayMesh and mi.mesh.get_aabb().size.length() > MAX_EDGE * 2.0:
			var overrides: Array = []
			for s in mi.mesh.get_surface_count():
				overrides.append(mi.get_surface_override_material(s))
			var split := _subdivide(mi.mesh as ArrayMesh)
			if split:
				mi.mesh = split
				for s in overrides.size():
					mi.set_surface_override_material(s, overrides[s])
		if mi.material_override:
			mi.material_override = _convert(mi.material_override, done)
		elif mi.mesh:
			for s in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(s)
				if m == null:
					m = mi.mesh.surface_get_material(s)
				if m:
					mi.set_surface_override_material(s, _convert(m, done))
	elif n is MultiMeshInstance3D:
		var mmi := n as MultiMeshInstance3D
		if mmi.material_override:
			mmi.material_override = _convert(mmi.material_override, done)
		elif mmi.multimesh and mmi.multimesh.mesh:
			var mesh := mmi.multimesh.mesh
			for s in mesh.get_surface_count():
				var m := mesh.surface_get_material(s)
				if m:
					var c := _convert(m, done)
					if c != m:
						var key := "mesh%d" % mesh.get_instance_id()
						if not done.has(key):
							mesh = mesh.duplicate()
							mmi.multimesh.mesh = mesh
							done[key] = mesh
							done["mesh%d" % mesh.get_instance_id()] = mesh
						mesh.surface_set_material(s, c)
	for c in n.get_children():
		_walk(c, done)


static func _convert(m: Material, done: Dictionary) -> Material:
	if done.has(m):
		return done[m]
	var out := m
	if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path == SURFACE_SHADER:
		var src := m as ShaderMaterial
		var s := ShaderMaterial.new()
		s.shader = load(SURFACE_HD if hd() else SURFACE_PSX)
		for p in ["tint", "uv_scale", "use_vcol", "use_uv", "saturation"]:
			var v: Variant = src.get_shader_parameter(p)
			if v != null:
				s.set_shader_parameter(p, v)
		var tex: Variant = src.get_shader_parameter("albedo_tex")
		if tex is Texture2D:
			s.set_shader_parameter("albedo_tex", hd_texture(tex) if hd() else small_texture(tex))
			if hd() and tex is Texture2D and (tex as Texture2D).resource_path.ends_with("gt2_road.png"):
				var t0: Variant = src.get_shader_parameter("tint")
				var tint: Color = t0 if t0 is Color else Color.WHITE
				s.set_shader_parameter("tint", Color(tint.r * HD_ROAD_TINT, tint.g * HD_ROAD_TINT, tint.b * HD_ROAD_TINT, tint.a))
		out = s
	elif m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		if b.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and b.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
				and not b.emission_enabled:
			var blend := b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			var s := ShaderMaterial.new()
			if hd():
				s.shader = load(STANDARD_HD_BLEND if blend else STANDARD_HD)
			else:
				s.shader = load(STANDARD_PSX_BLEND if blend else STANDARD_PSX)
			s.set_shader_parameter("albedo_color", b.albedo_color)
			if b.albedo_texture:
				s.set_shader_parameter("albedo_tex", hd_texture(b.albedo_texture) if hd() else small_texture(b.albedo_texture))
				s.set_shader_parameter("use_tex", true)
			s.set_shader_parameter("uv_scale", b.uv1_scale)
			s.set_shader_parameter("uv_offset", b.uv1_offset)
			s.set_shader_parameter("triplanar", b.uv1_triplanar)
			s.set_shader_parameter("use_vcol", b.vertex_color_use_as_albedo)
			s.set_shader_parameter("vcol_srgb", b.vertex_color_is_srgb)
			if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
				s.set_shader_parameter("alpha_scissor", b.alpha_scissor_threshold)
			elif b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
				s.set_shader_parameter("alpha_scissor", 0.5)
			s.render_priority = b.render_priority
			out = s
	done[m] = out
	return out


## The high-detail replacement of a texture in the HD look (D-065), or the texture itself.
static func hd_texture(tex: Texture2D) -> Texture2D:
	var path := tex.resource_path
	if HD_TEXTURES.has(path) and ResourceLoader.exists(HD_TEXTURES[path]):
		return load(HD_TEXTURES[path])
	return tex


## A small 15-bit copy of a scenery texture (at most TEXTURE_MAX on a side), cached.
static func small_texture(tex: Texture2D, max_side: int = TEXTURE_MAX) -> Texture2D:
	var key := "%d|%d" % [tex.get_rid().get_id(), max_side]
	if _textures.has(key):
		return _textures[key]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var f := minf(1.0, float(max_side) / maxf(img.get_width(), img.get_height()))
	if f < 1.0:
		img.resize(maxi(1, roundi(img.get_width() * f)), maxi(1, roundi(img.get_height() * f)), Image.INTERPOLATE_LANCZOS)
	_to_15bit(img)
	var out := ImageTexture.create_from_image(img)
	_textures[key] = out
	return out


## The car atlas at CAR_TEXTURE: colour averaged, material channel (alpha) kept exact.
static func car_texture(tex: Texture2D) -> Texture2D:
	var key := "car|%d" % tex.get_rid().get_id()
	if _textures.has(key):
		return _textures[key]
	var src := tex.get_image()
	if src == null:
		return tex
	src = src.duplicate()
	if src.is_compressed():
		src.decompress()
	src.clear_mipmaps()
	src.convert(Image.FORMAT_RGBA8)
	var colour: Image = src.duplicate()
	colour.resize(CAR_TEXTURE, CAR_TEXTURE, Image.INTERPOLATE_LANCZOS)
	var mask: Image = src.duplicate()
	mask.resize(CAR_TEXTURE, CAR_TEXTURE, Image.INTERPOLATE_NEAREST)
	for y in CAR_TEXTURE:
		for x in CAR_TEXTURE:
			var c := colour.get_pixel(x, y)
			c.a = mask.get_pixel(x, y).a
			colour.set_pixel(x, y, c)
	_to_15bit(colour)
	var out := ImageTexture.create_from_image(colour)
	_textures[key] = out
	return out


static func _to_15bit(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(roundf(c.r * 31.0) / 31.0, roundf(c.g * 31.0) / 31.0, roundf(c.b * 31.0) / 31.0, c.a))


static func _panorama_color(tex: Texture2D, v: float, fallback: Color) -> Color:
	if tex == null:
		return fallback
	var img := tex.get_image()
	if img == null:
		return fallback
	if img.is_compressed():
		img = img.duplicate()
		img.decompress()
	var y := int(img.get_height() * v)
	var acc := Color(0, 0, 0, 0)
	for k in 32:
		acc += img.get_pixel(k * img.get_width() / 32, y)
	return Color(acc.r / 32.0, acc.g / 32.0, acc.b / 32.0)


# --- Polygon subdivision (affine mapping) ----------------------------------------------------------

## A copy of `mesh` with every triangle cut until its edges are at most MAX_EDGE long, or null when
## nothing needed cutting. Vertex position, normal, UV and colour are interpolated; the cut of an
## edge depends on that edge alone, so neighbouring triangles stay joined.
static func _subdivide(mesh: ArrayMesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	var changed := false
	for s in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var arrays := mesh.surface_get_arrays(s)
		var src_v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var src_n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var src_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var src_c: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var acc := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
		var count := idx.size() if idx.size() > 0 else src_v.size()
		var has_n := src_n.size() == src_v.size()
		var has_uv := src_uv.size() == src_v.size()
		var has_c := src_c.size() == src_v.size()
		for i in range(0, count, 3):
			var t := [i, i + 1, i + 2]
			if idx.size() > 0:
				t = [idx[i], idx[i + 1], idx[i + 2]]
			var tri := []
			for k in 3:
				var j: int = t[k]
				tri.append([src_v[j], src_n[j] if has_n else Vector3.UP, src_uv[j] if has_uv else Vector2.ZERO,
					src_c[j] if has_c else Color.WHITE])
			if _split(tri, acc, 0):
				changed = true
		var na := []
		na.resize(Mesh.ARRAY_MAX)
		na[Mesh.ARRAY_VERTEX] = acc["v"]
		if has_n:
			na[Mesh.ARRAY_NORMAL] = acc["n"]
		if has_uv:
			na[Mesh.ARRAY_TEX_UV] = acc["uv"]
		if has_c:
			na[Mesh.ARRAY_COLOR] = acc["c"]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out if changed else null


## Cuts triangle `tri` ([pos, normal, uv, colour] × 3) on its long edges; returns whether it cut.
static func _split(tri: Array, acc: Dictionary, depth: int) -> bool:
	var long := []
	for k in 3:
		long.append((tri[k][0] as Vector3).distance_to(tri[(k + 1) % 3][0]) > MAX_EDGE)
	if depth >= SPLIT_DEPTH or not (long[0] or long[1] or long[2]):
		for k in 3:
			acc["v"].append(tri[k][0])
			acc["n"].append(tri[k][1])
			acc["uv"].append(tri[k][2])
			acc["c"].append(tri[k][3])
		return false
	# Only long edges are cut (at their middle), so a neighbour sharing an edge cuts it the same way
	# and no cracks open. Winding is kept (a → b → c in the original order).
	var n_long := int(long[0]) + int(long[1]) + int(long[2])
	if n_long == 3:
		var m := [_mid(tri[0], tri[1]), _mid(tri[1], tri[2]), _mid(tri[2], tri[0])]
		_split([tri[0], m[0], m[2]], acc, depth + 1)
		_split([m[0], tri[1], m[1]], acc, depth + 1)
		_split([m[2], m[1], tri[2]], acc, depth + 1)
		_split([m[0], m[1], m[2]], acc, depth + 1)
	elif n_long == 1:
		var k: int = long.find(true)
		var a: Array = tri[k]
		var b: Array = tri[(k + 1) % 3]
		var c: Array = tri[(k + 2) % 3]
		var m := _mid(a, b)
		_split([a, m, c], acc, depth + 1)
		_split([m, b, c], acc, depth + 1)
	else:
		var k: int = long.find(false)
		var a: Array = tri[k]
		var b: Array = tri[(k + 1) % 3]
		var c: Array = tri[(k + 2) % 3]
		var m1 := _mid(b, c)
		var m2 := _mid(c, a)
		_split([a, b, m1], acc, depth + 1)
		_split([a, m1, m2], acc, depth + 1)
		_split([m2, m1, c], acc, depth + 1)
	return true


static func _mid(a: Array, b: Array) -> Array:
	return [((a[0] as Vector3) + b[0]) * 0.5, ((a[1] as Vector3) + b[1]).normalized(),
		((a[2] as Vector2) + b[2]) * 0.5, (a[3] as Color).lerp(b[3], 0.5)]
