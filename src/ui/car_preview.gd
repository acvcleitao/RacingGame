class_name CarPreview
extends SubViewportContainer
## Showroom view for the menu: the selected car on a turntable, lit and reflecting a sky.

const VIEW_SIZE := Vector2i(380, 190)

var _viewport: SubViewport
var _stage: Node3D
var _car: Vehicle
var _cam: Camera3D
var _angle: float = 0.6


func _ready() -> void:
	custom_minimum_size = Vector2(VIEW_SIZE)
	stretch = true
	_viewport = SubViewport.new()
	_viewport.size = VIEW_SIZE
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_stage = Node3D.new()
	_viewport.add_child(_stage)

	var sky_tex: Texture2D = load("res://assets/env/sky_hillcrest.png")
	CarModel.set_environment(sky_tex)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.08, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.95)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = false
	_stage.add_child(sun)
	PsxLook.set_scene(env, sun, sky_tex)

	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	shape.shape = box
	shape.position = Vector3(0, -0.5, 0)
	floor_body.add_child(shape)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 3.4
	cyl.bottom_radius = 3.4
	cyl.height = 0.04
	cyl.radial_segments = 32
	disc.mesh = cyl
	disc.position = Vector3(0, -0.02, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.12, 0.16)
	mat.roughness = 0.6
	disc.material_override = mat
	floor_body.add_child(disc)
	_stage.add_child(floor_body)

	_cam = Camera3D.new()
	_cam.fov = 34.0
	_stage.add_child(_cam)


func show_car(path: String, look: Dictionary = {}) -> void:
	if _car:
		_car.queue_free()
	_car = Vehicle.new()
	_car.spec = load(path)
	_car.set_meta("showroom", true)
	# D-071: paint, finish and decal.
	if not look.is_empty():
		CarMods.apply_look(_car, look)
	_car.position = Vector3(0, 0.4, 0)
	_stage.add_child(_car)


func _process(delta: float) -> void:
	_angle += delta * 0.45
	var target := Vector3(0, 0.55, 0)
	if _car:
		target = _car.global_position + Vector3(0, 0.25, 0)
	_cam.position = Vector3(sin(_angle) * 6.2, 1.9, cos(_angle) * 6.2)
	_cam.look_at(target, Vector3.UP)
