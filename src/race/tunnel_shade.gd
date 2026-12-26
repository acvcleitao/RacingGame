class_name TunnelShade
extends Node
## Darkens every car while it drives through the track's tunnel, fading in and out at the mouths.

var track: Track
var cars: Array[Vehicle] = []
var _hints := {}


func _physics_process(_delta: float) -> void:
	if track == null or track.tunnel_length == 0:
		return
	for car in cars:
		if not is_instance_valid(car):
			continue
		var i := track.nearest_index(car.global_position, _hints.get(car, -1))
		_hints[car] = i
		car.set_shade(track.tunnel_shade(i))
