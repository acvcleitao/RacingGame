class_name LowPoly
extends RefCounted
## Helpers for building flat-shaded, low-poly placeholder geometry in code.

static var _materials: Dictionary = {}


static func material(color: Color, emissive: bool = false) -> StandardMaterial3D:
	var key := "%s_%s" % [color.to_html(), emissive]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.metallic_specular = 0.2
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.5
	_materials[key] = m
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Cylinder with its axis along X (used for wheels).
static func cylinder(parent: Node3D, radius: float, width: float, segments: int, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = width
	cm.radial_segments = segments
	cm.rings = 1
	mi.mesh = cm
	mi.rotation = Vector3(0.0, 0.0, PI * 0.5)
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func cone(parent: Node3D, radius: float, height: float, segments: int, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	cm.rings = 1
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Trapezoid prism (car cabin): base along Z of length size.z, top 55% as long, extruded along X.
static func wedge(parent: Node3D, size: Vector3, base_center: Vector3, mat: Material) -> MeshInstance3D:
	var hx := size.x * 0.5
	var hb := size.z * 0.5
	var ht := size.z * 0.28
	var h := size.y
	var top_shift := size.z * 0.06
	var p := [
		Vector3(-hx, 0, -hb), Vector3(hx, 0, -hb), Vector3(hx, 0, hb), Vector3(-hx, 0, hb),
		Vector3(-hx * 0.92, h, -ht + top_shift), Vector3(hx * 0.92, h, -ht + top_shift),
		Vector3(hx * 0.92, h, ht + top_shift), Vector3(-hx * 0.92, h, ht + top_shift)]
	var faces := [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7], [3, 2, 1, 0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for f in faces:
		var a: Vector3 = p[f[0]]
		var b: Vector3 = p[f[1]]
		var c: Vector3 = p[f[2]]
		var d: Vector3 = p[f[3]]
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = base_center
	mi.material_override = mat
	parent.add_child(mi)
	return mi
