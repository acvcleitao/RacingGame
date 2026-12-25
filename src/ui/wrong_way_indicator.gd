class_name WrongWayIndicator
extends Control
## Flashing "WRONG WAY" warning at the top of the screen: a U-turn arrow showing which way to
## turn around, plus a two-tone warning beep while the car keeps going the wrong way.

const SIZE := Vector2(360, 170)

var side: float = 1.0
var active: bool = false:
	set(value):
		if value and not active:
			_t = 0.0
			_beep_t = 0.0
		active = value
		visible = value

var _t: float = 0.0
var _beep_t: float = 0.0
var _label: Label
var _beep: AudioStreamPlayer


func _ready() -> void:
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -SIZE.x * 0.5
	offset_right = SIZE.x * 0.5
	offset_top = 14.0
	offset_bottom = 14.0 + SIZE.y
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.text = "WRONG WAY"
	_label.position = Vector2(0, 118)
	_label.size = Vector2(SIZE.x, 50)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 38)
	_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.15))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	add_child(_label)
	_beep = AudioStreamPlayer.new()
	_beep.stream = _make_beep()
	_beep.volume_db = -8.0
	_beep.bus = "SFX"
	add_child(_beep)
	visible = false


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	_beep_t -= delta
	if _beep_t <= 0.0:
		_beep.play()
		_beep_t = 1.6
	var on := fmod(_t, 0.6) < 0.42
	modulate.a = 1.0 if on else 0.25
	queue_redraw()


## U-turn arrow: a thick arc over the top, ending in an arrowhead pointing back down on the
## side the driver should turn towards.
func _draw() -> void:
	var c := Vector2(SIZE.x * 0.5, 92)
	var r := 46.0
	var w := 18.0
	var pts := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		var a := PI + PI * float(i) / steps
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	var start := c + Vector2(-r * side, 0)
	var end := c + Vector2(r * side, 0)
	var line := PackedVector2Array([start + Vector2(0, 26)])
	if side > 0.0:
		line.append_array(pts)
	else:
		var rev := pts.duplicate()
		rev.reverse()
		line.append_array(rev)
	var outline := Color(0, 0, 0, 0.9)
	var red := Color(1.0, 0.18, 0.12)
	draw_polyline(line, outline, w + 8.0, true)
	var head := PackedVector2Array([end + Vector2(-24, -2), end + Vector2(24, -2), end + Vector2(0, 30)])
	var head_out := PackedVector2Array([end + Vector2(-31, -6), end + Vector2(31, -6), end + Vector2(0, 38)])
	draw_colored_polygon(head_out, outline)
	draw_polyline(line, red, w, true)
	draw_colored_polygon(head, red)


## Two short descending tones, the classic arcade "warning" beep.
static func _make_beep() -> AudioStreamWAV:
	var rate := 22050
	var tone := int(rate * 0.16)
	var gap := int(rate * 0.06)
	var length := tone * 2 + gap
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		var s := 0.0
		var j := i if i < tone else i - tone - gap
		if j >= 0 and j < tone:
			var f := 990.0 if i < tone else 740.0
			var t := float(j) / rate
			var env := minf(1.0, float(j) / 200.0) * minf(1.0, float(tone - j) / 400.0)
			s = (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.35 * env
		data.encode_s16(i * 2, int(s * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
