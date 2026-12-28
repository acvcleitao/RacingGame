extends CanvasLayer

## Global CRT overlay (autoload). Drawn above every scene and HUD; toggled from the main menu.
## Also owns the PS1 picture (D-051): a layer under the HUD and menus that shows the 3D view at a
## console resolution with 15-bit colour and dithering, plus the vertex wobble of the car and track
## shaders (global shader value ps1_snap: the vertical grid vertices snap to, 0 = off).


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
	get_tree().root.size_changed.connect(apply)
	apply()


func apply() -> void:
	visible = GameSettings.crt_enabled
	# Internal 3D resolution (D-056): Godot renders the 3D view at fewer lines and enlarges it with
	# nearest-neighbour scaling; the HUD and menus are drawn on top at full resolution.
	var root := get_tree().root
	var win_h := maxf(float(root.size.y), 1.0)
	var lines := float(GameSettings.render_lines)
	if lines > 0.0 and lines < win_h:
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
		root.scaling_3d_scale = lines / win_h
		root.msaa_3d = Viewport.MSAA_DISABLED
	else:
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = 1.0
		root.msaa_3d = Viewport.MSAA_2X
		lines = win_h
	# Colour depth and dither on the (enlarged) 3D picture, aligned to its own pixels.
	# D-060: with the PS1 render each surface reduces its own colour and dithers as it is drawn, so
	# the picture filter only adds the TV softness (light in the PlayStation preset).
	var psx := PsxLook.active()
	var soft_on := GameSettings.tv_soft and GameSettings.render_lines > 0
	_ps1.visible = soft_on or (not psx and (GameSettings.dither or GameSettings.color_15bit))
	_ps1_mat.set_shader_parameter("soft", (0.5 if GameSettings.playstation_picture() else 1.0) if soft_on else 0.0)
	_ps1_mat.set_shader_parameter("lines", lines)
	_ps1_mat.set_shader_parameter("levels", 32.0 if GameSettings.color_15bit and not psx else 256.0)
	_ps1_mat.set_shader_parameter("dither_amount", 1.0 if GameSettings.dither and not psx else 0.0)
	var snap_lines := lines if GameSettings.render_lines > 0 else 480.0
	# The PlayStation preset snaps to whole console pixels (the real wobble); others to a coarser grid.
	var full := GameSettings.playstation_picture() or psx
	RenderingServer.global_shader_parameter_set("ps1_snap", (snap_lines if full else snap_lines * 0.5) if GameSettings.wobble else 0.0)
	RenderingServer.global_shader_parameter_set("ps1_affine", (1.0 if full else 0.5) if GameSettings.swim else 0.0)
	RenderingServer.global_shader_parameter_set("psx_lines", lines if GameSettings.wobble else 0.0)
	var crt := _rect.material as ShaderMaterial
	crt.set_shader_parameter("scanline_count", clampf(lines, 240.0, 480.0))
	# D-057: gentler scanlines (were 0.34 / 0.2).
	crt.set_shader_parameter("scanline_strength", 0.2 if lines <= 300.0 else 0.12)


## Applies and saves a picture preset.
func set_picture_preset(p: int) -> void:
	GameSettings.apply_picture_preset(p)
	GameSettings.save_settings()
	apply()


## After changing one picture option by hand: the preset becomes Custom.
func picture_changed() -> void:
	GameSettings.picture_preset = GameSettings.PicturePreset.CUSTOM
	GameSettings.save_settings()
	apply()


func set_enabled(on: bool) -> void:
	GameSettings.crt_enabled = on
	GameSettings.save_settings()
	apply()
