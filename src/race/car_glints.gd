class_name CarGlints
extends Node
## Night tracks: hands each car the nearest neon signs and lamps so its paint, glass and chrome
## reflect them as it drives past (car_paint.gdshader). Cars are refreshed in turn, two per frame.

const RADIUS := 70.0
const COUNT := 12

var track: Track
var cars: Array[Vehicle] = []
var _next := 0


func _process(_delta: float) -> void:
	if track == null or track.glint_pts.is_empty() or cars.is_empty():
		return
	for _k in mini(2, cars.size()):
		_next = (_next + 1) % cars.size()
		var car := cars[_next]
		if is_instance_valid(car):
			_refresh(car)


func _refresh(car: Vehicle) -> void:
	var local := track.to_local(car.global_position)
	var near := track.glints_near(local, RADIUS, COUNT)
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	for k in near:
		var p := track.to_global(track.glint_pts[k])
		var c := track.glint_cols[k]
		pos.append(Vector4(p.x, p.y, p.z, c.a))
		col.append(Vector4(c.r, c.g, c.b, float(track.glint_lamp[k])))
	car.set_glints(pos, col)
