class_name GtLook
extends RefCounted
## M16 look (D-056, docs/VISUAL_STYLE_GUIDE.md), switched by GameSettings.gt_style: one lighting
## model for every piece of scenery. Surfaces are lit per vertex (Gouraud) and matt: no modern
## specular highlights or per-pixel shading on scenery; cars keep their own paint shader.

const SURFACE_SHADER := "res://src/track/ps1_surface.gdshader"
const DAY_SKY := "res://assets/env/gt/gt_sky_day.png"
const OVERCAST_SKY := "res://assets/env/gt/gt_sky_overcast.png"


## Converts the materials under `root` (meshes and multimeshes). Shared materials are duplicated
## once per call, so the cached v0.1 materials stay untouched.
static func apply(root: Node) -> void:
	var done := {}
	_walk(root, done)


static func _walk(n: Node, done: Dictionary) -> void:
	if n is GeometryInstance3D and not (n is VehicleBody3D):
		var gi := n as GeometryInstance3D
		if gi.material_override:
			gi.material_override = _convert(gi.material_override, done)
		if gi is MeshInstance3D:
			var mi := gi as MeshInstance3D
			if mi.mesh:
				for s in mi.mesh.get_surface_count():
					var m := mi.get_surface_override_material(s)
					if m == null:
						m = mi.mesh.surface_get_material(s)
					if m:
						mi.set_surface_override_material(s, _convert(m, done))
		elif gi is MultiMeshInstance3D:
			var mm := (gi as MultiMeshInstance3D).multimesh
			if mm and mm.mesh and gi.material_override == null:
				for s in mm.mesh.get_surface_count():
					var m := mm.mesh.surface_get_material(s)
					if m:
						var c := _convert(m, done)
						if c != m:
							if not done.has("mesh%d" % mm.mesh.get_instance_id()):
								mm.mesh = mm.mesh.duplicate()
								done["mesh%d" % mm.mesh.get_instance_id()] = true
							mm.mesh.surface_set_material(s, c)
	if n is Vehicle:
		return
	for c in n.get_children():
		_walk(c, done)


static func _convert(m: Material, done: Dictionary) -> Material:
	if done.has(m):
		return done[m]
	var out := m
	if m is StandardMaterial3D or m is ORMMaterial3D:
		var b := m as BaseMaterial3D
		if b.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			b = b.duplicate()
			b.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
			b.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			b.metallic_specular = 0.0
			b.roughness = 1.0
			b.metallic = 0.0
			out = b
	elif m is ShaderMaterial:
		var s := m as ShaderMaterial
		var rough: Variant = s.get_shader_parameter("rough")
		if s.shader and s.shader.resource_path == SURFACE_SHADER and (rough == null or float(rough) > 0.5):
			s = s.duplicate()
			s.set_shader_parameter("spec", 0.0)
			s.set_shader_parameter("rough", 1.0)
			if GameSettings.gt_iter >= 2:
				s.set_shader_parameter("saturation", _restraint(s))
			out = s
	if m.next_pass:
		var np := _convert(m.next_pass, done)
		if np != m.next_pass:
			if out == m:
				out = m.duplicate()
			out.next_pass = np
	done[m] = out
	return out


## Iteration 2 colour restraint by surface: natural ground is toned down, man-made colour (kerbs,
## lines, signs) keeps its strength.
static func _restraint(s: ShaderMaterial) -> float:
	if s.get_shader_parameter("use_uv") == true:
		return 1.0
	var tex: Variant = s.get_shader_parameter("albedo_tex")
	var path: String = tex.resource_path if tex is Texture2D else ""
	if "grass" in path:
		return 0.74
	if "rock" in path or "sand" in path or "gravel" in path or "snow" in path:
		return 0.85
	return 0.92


## Iteration 2 panorama for a track: by weather, time of day and scenery.
static func sky2_for(def: TrackDefinition) -> String:
	if def.rain:
		return "res://assets/env/gt/gt2_sky_overcast.png"
	if def.sun_elevation_deg < 14.0:
		return "res://assets/env/gt/gt2_sky_dusk.png"
	match def.scenery:
		"alpine":
			return "res://assets/env/gt/gt2_sky_alpine.png"
		"desert", "rocks", "canyon":
			return "res://assets/env/gt/gt2_sky_desert.png"
	return "res://assets/env/gt/gt2_sky_temperate.png"


## The painted panorama shown as the sky (and reflected by the cars) for a track, or "" to keep
## the v0.1 sky. Rain uses the overcast panorama; night keeps its own sky for now.
static func sky_for(def: TrackDefinition) -> String:
	if not GameSettings.gt_style or def.gt_sky_texture == "" or def.stars or def.street_lights:
		return ""
	if GameSettings.gt_iter >= 2:
		return sky2_for(def)
	return OVERCAST_SKY if def.rain else def.gt_sky_texture


## Average colour of the panorama just above the horizon: the haze the fog fades into.
static func horizon_color(tex: Texture2D) -> Color:
	var img := tex.get_image()
	if img == null:
		return Color(0.72, 0.8, 0.88)
	if img.is_compressed():
		img.decompress()
	var y := int(img.get_height() * (0.5 - 4.0 / 180.0))
	var acc := Color(0, 0, 0, 0)
	var steps := 64
	for k in steps:
		acc += img.get_pixel(k * img.get_width() / steps, y)
	return Color(acc.r / steps, acc.g / steps, acc.b / steps)
