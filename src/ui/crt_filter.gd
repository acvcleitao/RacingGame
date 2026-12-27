extends CanvasLayer

## Global CRT overlay (autoload). Drawn above every scene and HUD; toggled from the main menu.
## Also owns the PS1 picture (D-051): a layer under the HUD and menus that shows the 3D view at a
## console resolution with 15-bit colour and dithering, plus the vertex wobble of the car and track
## shaders (global shader value ps1_snap: the vertical grid vertices snap to, 0 = off).

const PS1_LINES := 240.0
const PS1_LINES_SHARP := 480.0

var _rect: ColorRect
var _ps1: CanvasLayer
var _ps1_mat: ShaderMaterial


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.load_settings()
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/ui/crt.gdshader")
	_rect.material = mat
	add_child(_rect)
	_ps1 = CanvasLayer.new()
	_ps1.layer = -1
	var pr := ColorRect.new()
	pr.set_anchors_preset(Control.PRESET_FULL_RECT)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://src/ui/ps1_screen.gdshader")
	pr.material = pm
	_ps1_mat = pm
	_ps1.add_child(pr)
	add_child(_ps1)
	apply()


func apply() -> void:
	visible = GameSettings.crt_enabled
	_ps1.visible = GameSettings.ps1_look
	var lines := lines_now()
	_ps1_mat.set_shader_parameter("lines", lines)
	_ps1_mat.set_shader_parameter("dither_amount", 0.6 if GameSettings.ps1_sharp else 1.0)
	RenderingServer.global_shader_parameter_set("ps1_snap", lines * 0.5 if GameSettings.ps1_look else 0.0)
	RenderingServer.global_shader_parameter_set("ps1_affine", 0.5 if GameSettings.ps1_look else 0.0)
	var crt := _rect.material as ShaderMaterial
	var sharp := GameSettings.ps1_look and GameSettings.ps1_sharp
	crt.set_shader_parameter("scanline_count", 480.0 if sharp else 240.0)
	crt.set_shader_parameter("scanline_strength", 0.2 if sharp else 0.34)


## Lines of the PS1 picture in its current setting.
func lines_now() -> float:
	return PS1_LINES_SHARP if GameSettings.ps1_sharp else PS1_LINES


## Cycles the PS1 picture: Sharp -> Classic -> Off -> Sharp.
func cycle_ps1() -> void:
	if not GameSettings.ps1_look:
		GameSettings.ps1_look = true
		GameSettings.ps1_sharp = true
	elif GameSettings.ps1_sharp:
		GameSettings.ps1_sharp = false
	else:
		GameSettings.ps1_look = false
	GameSettings.save_settings()
	apply()


func set_ps1(on: bool) -> void:
	GameSettings.ps1_look = on
	GameSettings.save_settings()
	apply()


func set_enabled(on: bool) -> void:
	GameSettings.crt_enabled = on
	GameSettings.save_settings()
	apply()
