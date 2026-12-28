class_name CarExtras
extends Node3D
## Crate extras worn by a car (D-072): a roof topper, an exhaust trail and underglow. Built from
## simple low-poly shapes in the period style; rebuilt whenever the car's look changes.

var vehicle: Vehicle
var _trail: CPUParticles3D
var _glow_mat: StandardMaterial3D
var _glow_light: OmniLight3D
var _rainbow_glow := false
var _t := 0.0


## Replaces the extras of `v` to match its topper / trail / underglow.
static func rebuild(v: Vehicle) -> void:
	if v._body_visual == null:
		return
	var old := v._body_visual.get_node_or_null("Extras")
	if old:
		v._body_visual.remove_child(old)
		old.queue_free()
	if v.topper == "" and v.trail == "" and v.underglow == "":
		return
	var e := CarExtras.new()
	e.name = "Extras"
	e.vehicle = v
	v._body_visual.add_child(e)
	e._build()


func _build() -> void:
	var body: MeshInstance3D = vehicle._visual_meshes[0]
	var box := body.mesh.get_aabb()
	if vehicle.topper != "":
		var roof := _roof_point(body, box)
		var t := _topper(vehicle.topper)
		t.position = roof
		t.name = "Topper"
		add_child(t)
	if vehicle.trail != "":
		_trail = _make_trail(vehicle.trail, box)
		add_child(_trail)
	if vehicle.underglow != "":
		_make_glow(vehicle.underglow, box)


## The middle of the roof: the highest vertices of the body, averaged.
func _roof_point(body: MeshInstance3D, box: AABB) -> Vector3:
	var arrays := body.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var top := box.end.y
	var sum := 0.0
	var n := 0
	for p in verts:
		if p.y > top - 0.05 and absf(p.x) < 0.4:
			sum += p.z
			n += 1
	return Vector3(0.0, top, sum / n if n > 0 else 0.0)


func _mesh(m: Mesh, color: Color, pos: Vector3, emissive := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = LowPoly.material(color, emissive)
	mi.position = pos
	return mi


func _cone(r: float, h: float, segs := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c


func _cyl(r: float, h: float, segs := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return c


func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 4
	return s


func _topper(id: String) -> Node3D:
	var it := Loot.item(id)
	var col: Color = it.get("value", Color.WHITE)
	var n := Node3D.new()
	match id:
		"topper_cone":
			n.add_child(_mesh(_cone(0.16, 0.42), col, Vector3(0, 0.21, 0)))
			n.add_child(_mesh(_cyl(0.105, 0.07), Color(0.95, 0.95, 0.95), Vector3(0, 0.2, 0)))
			var base := BoxMesh.new()
			base.size = Vector3(0.36, 0.03, 0.36)
			n.add_child(_mesh(base, col, Vector3(0, 0.015, 0)))
		"topper_ball":
			n.add_child(_mesh(_cyl(0.008, 0.55, 4), Color(0.15, 0.15, 0.15), Vector3(0.3, 0.27, 0.25)))
			n.add_child(_mesh(_ball(0.07), col, Vector3(0.3, 0.58, 0.25)))
		"topper_party":
			n.add_child(_mesh(_cone(0.13, 0.36), col, Vector3(0, 0.18, 0)))
			n.add_child(_mesh(_cyl(0.085, 0.05), Color(0.3, 0.8, 1.0), Vector3(0, 0.13, 0)))
			n.add_child(_mesh(_ball(0.05), Color(1.0, 0.9, 0.2), Vector3(0, 0.37, 0)))
		"topper_fin":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pts := [Vector3(0, 0, -0.25), Vector3(0, 0, 0.2), Vector3(0, 0.3, 0.18)]
			for side: float in [-1.0, 1.0]:
				var o := Vector3(side * 0.025, 0, 0)
				st.add_vertex(pts[0] + o)
				st.add_vertex(pts[1] + o if side > 0 else pts[2] + o)
				st.add_vertex(pts[2] + o if side > 0 else pts[1] + o)
			st.generate_normals()
			n.add_child(_mesh(st.commit(), col, Vector3.ZERO))
		"topper_crown":
			var ring := _cyl(0.17, 0.1, 10)
			n.add_child(_mesh(ring, col, Vector3(0, 0.05, 0)))
			for i in 5:
				var a := TAU * i / 5.0
				n.add_child(_mesh(_cone(0.045, 0.12, 4), col, Vector3(cos(a) * 0.15, 0.16, sin(a) * 0.15)))
				n.add_child(_mesh(_ball(0.025), Color(0.85, 0.1, 0.2), Vector3(cos(a) * 0.17, 0.06, sin(a) * 0.17)))
		"topper_duck":
			n.add_child(_mesh(_ball(0.15), col, Vector3(0, 0.13, 0.03)))
			n.add_child(_mesh(_ball(0.1), col, Vector3(0, 0.32, -0.08)))
			var beak := BoxMesh.new()
			beak.size = Vector3(0.09, 0.04, 0.09)
			n.add_child(_mesh(beak, Color(1.0, 0.5, 0.05), Vector3(0, 0.3, -0.19)))
			for side: float in [-1.0, 1.0]:
				n.add_child(_mesh(_ball(0.018), Color(0.05, 0.05, 0.05), Vector3(side * 0.05, 0.35, -0.16)))
		"topper_horns":
			n.add_child(_mesh(_ball(0.16), Color(0.55, 0.58, 0.62), Vector3(0, 0.02, 0)))
			for side: float in [-1.0, 1.0]:
				var h := _mesh(_cone(0.06, 0.34, 6), col, Vector3(side * 0.2, 0.18, 0))
				h.rotation = Vector3(0, 0, -side * 0.75)
				n.add_child(h)
		"topper_halo":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.2
			torus.outer_radius = 0.25
			torus.rings = 16
			torus.ring_segments = 6
			n.add_child(_mesh(torus, col, Vector3(0, 0.26, 0), true))
	return n


func _make_trail(id: String, box: AABB) -> CPUParticles3D:
	var it := Loot.item(id)
	var col: Color = it.get("value", Color.WHITE)
	var p := CPUParticles3D.new()
	p.name = "Trail"
	p.position = Vector3(0.0, box.position.y + 0.2, box.end.z - 0.05)
	p.local_coords = false
	p.amount = 48
	p.lifetime = 0.7
	p.emitting = false
	p.direction = Vector3(0, 0.1, 1)
	p.spread = 12.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.5
	p.gravity = Vector3.ZERO
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(box.size.x * 0.25, 0.04, 0.02)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	quad.material = mat
	p.mesh = quad
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
	match id:
		"trail_smoke":
			p.scale_amount_min = 1.0
			p.scale_amount_max = 2.5
			p.gravity = Vector3(0, 0.6, 0)
		"trail_bubbles":
			var ball := SphereMesh.new()
			ball.radius = 0.06
			ball.height = 0.12
			ball.radial_segments = 6
			ball.rings = 3
			var bm: StandardMaterial3D = mat.duplicate()
			bm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			ball.material = bm
			p.mesh = ball
			p.gravity = Vector3(0, 1.2, 0)
			p.lifetime = 1.1
		"trail_sparks":
			p.initial_velocity_max = 4.0
			p.spread = 30.0
			p.gravity = Vector3(0, -4.0, 0)
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.6
		"trail_flames":
			grad.set_color(0, Color(1.0, 0.9, 0.3))
			grad.add_point(0.4, col)
			grad.set_color(grad.get_point_count() - 1, Color(0.6, 0.05, 0.0, 0.0))
			p.scale_amount_min = 1.2
			p.scale_amount_max = 2.0
			p.lifetime = 0.35
		"trail_pixels":
			var cube := BoxMesh.new()
			cube.size = Vector3(0.09, 0.09, 0.09)
			var pm: StandardMaterial3D = mat.duplicate()
			pm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			cube.material = pm
			p.mesh = cube
			p.hue_variation_min = -1.0
			p.hue_variation_max = 1.0
		"trail_rainbow":
			grad = Gradient.new()
			grad.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
			grad.colors = PackedColorArray([Color(1, 0.1, 0.1), Color(1, 0.6, 0.1), Color(1, 1, 0.2),
				Color(0.2, 1, 0.3), Color(0.2, 0.5, 1), Color(0.6, 0.2, 1, 0.0)])
			p.scale_amount_min = 1.5
			p.scale_amount_max = 1.5
			p.spread = 2.0
			p.lifetime = 1.0
		"trail_stardust":
			p.scale_amount_min = 0.3
			p.scale_amount_max = 0.8
			p.spread = 40.0
			p.lifetime = 1.0
			p.gravity = Vector3(0, -0.5, 0)
	p.color_ramp = grad
	return p


func _make_glow(id: String, box: AABB) -> void:
	var it := Loot.item(id)
	var col: Color = it.get("value", Color.WHITE)
	_rainbow_glow = id == "glow_rainbow"
	var s := vehicle.spec
	var ground := s.mount_height - s.rest_length * 0.6 - s.wheel_radius + 0.03
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	tex.gradient = g
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.albedo_texture = tex
	_glow_mat.albedo_color = col
	_glow_mat.no_depth_test = false
	var plane := PlaneMesh.new()
	plane.size = Vector2(box.size.x + 1.2, box.size.z + 1.0)
	var mi := MeshInstance3D.new()
	mi.name = "Underglow"
	mi.mesh = plane
	mi.material_override = _glow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, ground, box.get_center().z)
	add_child(mi)
	_glow_light = OmniLight3D.new()
	_glow_light.light_color = col
	_glow_light.omni_range = 2.6
	_glow_light.light_energy = 1.4
	_glow_light.position = Vector3(0.0, ground + 0.15, box.get_center().z)
	add_child(_glow_light)


func _process(delta: float) -> void:
	_t += delta
	if _trail:
		_trail.emitting = vehicle.linear_velocity.length() > 4.0 or vehicle.has_meta("showroom")
	if _rainbow_glow and _glow_mat:
		var c := Color.from_hsv(fmod(_t * 0.25, 1.0), 0.85, 1.0)
		_glow_mat.albedo_color = c
		_glow_light.light_color = c
