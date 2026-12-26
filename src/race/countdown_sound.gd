class_name CountdownSound
extends Node
## Start-light beeps: a short low beep as each red light comes on (3, 2, 1) and a longer, higher
## tone at GO, synthesised once like the other period-style sounds.

const RATE := 22050

static var _ready_beep: AudioStreamWAV
static var _go_beep: AudioStreamWAV

var race: RaceManager
## Beeps played so far (for tests): count of ready beeps and whether GO sounded.
var ready_beeps: int = 0
var go_played: bool = false
var _step := 0
var _player: AudioStreamPlayer


func _ready() -> void:
	if _ready_beep == null:
		_ready_beep = _tone(660.0, 0.22, 0.0)
		_go_beep = _tone(1320.0, 0.75, 2.2)
	_player = AudioStreamPlayer.new()
	_player.bus = "SFX"
	_player.volume_db = -4.0
	add_child(_player)


func _process(_delta: float) -> void:
	if race == null:
		return
	var step := race.lights()
	if step == _step:
		return
	_step = step
	if step >= 1 and step <= 3:
		ready_beeps += 1
		_player.stream = _ready_beep
		_player.play()
	elif step >= 4 and not go_played:
		go_played = true
		_player.stream = _go_beep
		_player.play()


## A square-wave tone with soft edges; `decay` > 0 lets it ring out.
static func _tone(freq: float, seconds: float, decay: float) -> AudioStreamWAV:
	var length := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		var t := float(i) / RATE
		var env := minf(1.0, float(i) / 150.0) * minf(1.0, float(length - i) / 600.0) * exp(-t * decay)
		var s := (1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0) * 0.35 * env
		data.encode_s16(i * 2, int(s * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
