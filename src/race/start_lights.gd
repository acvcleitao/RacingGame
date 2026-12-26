class_name StartLights
extends Node3D
## Start lights on the start gantry, facing the grid: three columns of lamps light red one by one
## during the countdown and all turn green at GO. Without a race (time trial) they stay dark.

const OFF := Color(0.16, 0.05, 0.05)
const RED := Color(1.0, 0.08, 0.04)
const GREEN := Color(0.1, 1.0, 0.25)
const COLUMNS := 3
const ROWS := 2

var race: RaceManager
var lamps: Array[MeshInstance3D] = []
var _shown := -2


func _ready() -> void:
	LowPoly.box(self, Vector3(3.4, 1.7, 0.4), Vector3.ZERO, LowPoly.material(Color(0.06, 0.06, 0.07)))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.62)
	for c in COLUMNS:
		for r in ROWS:
			var lamp := MeshInstance3D.new()
			lamp.mesh = quad
			lamp.position = Vector3((c - 1) * 1.05, 0.38 - r * 0.76, 0.21)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.disable_fog = true
			lamp.material_override = m
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(lamp)
			lamps.append(lamp)
	_show(-1)


func _process(_delta: float) -> void:
	_show(race.lights() if race else -1)


## Lamp colour per column for a countdown step (see RaceManager.lights()); -1 = all dark.
func column_color(step: int, column: int) -> Color:
	if step >= 4:
		return GREEN
	return RED if column < step else OFF


func _show(step: int) -> void:
	if step == _shown:
		return
	_shown = step
	for k in lamps.size():
		(lamps[k].material_override as StandardMaterial3D).albedo_color = column_color(step, k / ROWS)
