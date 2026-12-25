class_name TrackMap
extends Control
## Small overhead map of the circuit with a dot for every car (the player's is larger and
## outlined) and a mark at the start line. North-up, scaled to fit the box.

const BOX := Vector2(200, 200)

var track: Track
var cars: Array = []
var player: Vehicle

var _outline := PackedVector2Array()
var _scale: float = 1.0
var _origin := Vector2.ZERO
var _min := Vector2.ZERO


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -BOX.x - 24.0
	offset_right = -24.0
	offset_top = 20.0
	offset_bottom = 20.0 + BOX.y
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(t: Track) -> void:
	track = t
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in t.samples:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	var span := hi - lo
	_scale = (BOX.x - 24.0) / maxf(span.x, span.y)
	_min = lo
	_origin = (BOX - span * _scale) * 0.5
	_outline.clear()
	var step := maxi(1, t.sample_count() / 240)
	for i in range(0, t.sample_count(), step):
		_outline.append(_to_map(t.samples[i]))
	_outline.append(_outline[0])
	queue_redraw()


func _to_map(p: Vector3) -> Vector2:
	return _origin + (Vector2(p.x, p.z) - _min) * _scale


func _process(_delta: float) -> void:
	if track:
		queue_redraw()


func _draw() -> void:
	if track == null:
		return
	draw_rect(Rect2(Vector2.ZERO, BOX), Color(0.03, 0.05, 0.1, 0.45))
	draw_polyline(_outline, Color(0, 0, 0, 0.8), 7.0, true)
	draw_polyline(_outline, Color(0.92, 0.93, 0.95), 3.5, true)
	var s := _to_map(track.samples[0])
	var right := Vector2(track.rights[0].x, track.rights[0].z).normalized()
	draw_line(s - right * 7.0, s + right * 7.0, Color(1.0, 0.85, 0.1), 3.0)
	for c in cars:
		var v := c as Vehicle
		if v == null or v == player or not is_instance_valid(v):
			continue
		draw_circle(_to_map(v.global_position), 4.0, Color(0.3, 0.75, 1.0))
	if player and is_instance_valid(player):
		var p := _to_map(player.global_position)
		draw_circle(p, 7.0, Color.BLACK)
		draw_circle(p, 5.5, Color(1.0, 0.25, 0.2))
