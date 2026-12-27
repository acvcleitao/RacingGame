extends CanvasLayer

## Global CRT overlay (autoload). Drawn above every scene and HUD; toggled from the main menu.
## Also owns the PS1 picture (D-051): a layer under the HUD and menus that shows the 3D view at a
## console resolution with 15-bit colour and dithering, plus the vertex wobble of the car and track
## shaders (global shader value ps1_snap: the vertical grid vertices snap to, 0 = off).

const PS1_LINES := 240.0

var _rect: ColorRect
var _ps1: CanvasLayer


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
	pm.set_shader_parameter("lines", PS1_LINES)
	pr.material = pm
	_ps1.add_child(pr)
	add_child(_ps1)
	apply()


func apply() -> void:
	visible = GameSettings.crt_enabled
	_ps1.visible = GameSettings.ps1_look
	RenderingServer.global_shader_parameter_set("ps1_snap", PS1_LINES * 0.5 if GameSettings.ps1_look else 0.0)


func set_ps1(on: bool) -> void:
	GameSettings.ps1_look = on
	GameSettings.save_settings()
	apply()


func set_enabled(on: bool) -> void:
	GameSettings.crt_enabled = on
	GameSettings.save_settings()
	apply()
