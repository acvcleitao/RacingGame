extends CanvasLayer

## Global CRT overlay (autoload). Drawn above every scene and HUD; toggled from the main menu.

var _rect: ColorRect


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
	apply()


func apply() -> void:
	visible = GameSettings.crt_enabled


func set_enabled(on: bool) -> void:
	GameSettings.crt_enabled = on
	GameSettings.save_settings()
	apply()
