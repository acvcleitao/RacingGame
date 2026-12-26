class_name RacingLine
extends RefCounted
## A smooth racing line for a Track: per-sample lateral offsets from the centre line that sweep
## through corners (outside → apex → outside) while keeping the car on the road.
## Method (after the well-known "K1999" approach used by open-source racing AI): each point is moved
## sideways until the curvature through it equals the average curvature of its neighbours, which
## spreads every turn over as much distance as the road width allows. Done coarse to fine: first on
## widely spaced points, then halving the spacing and interpolating in between.

const STEPS := [[32, 60], [16, 60], [8, 80], [4, 100], [2, 120], [1, 160]]

## Lateral offset from the centre line per sample (positive = right of travel).
var offsets: PackedFloat32Array = PackedFloat32Array()
var points: PackedVector3Array = PackedVector3Array()
var curvature: PackedFloat32Array = PackedFloat32Array()
## Distance from each point to the next along the line.
var step: PackedFloat32Array = PackedFloat32Array()
## Largest offset allowed either side of the centre line.
var limit: float = 0.0
## Largest offset at each point (the road can narrow and widen).
var limits: PackedFloat32Array = PackedFloat32Array()

var _base := PackedVector2Array()
var _right := PackedVector2Array()


static func compute(track: Track, margin: float = 1.4) -> RacingLine:
	var line := RacingLine.new()
	var n := track.sample_count()
	line.limit = maxf(track.definition.road_width * 0.5 - margin, 0.0)
	for i in n:
		line.limits.append(maxf(track.definition.road_width * 0.5 * track.width_scale_at(i) - margin, 0.0))
	line.offsets.resize(n)
	line.offsets.fill(0.0)
	for i in n:
		line._base.append(Vector2(track.samples[i].x, track.samples[i].z))
		line._right.append(Vector2(track.rights[i].x, track.rights[i].z).normalized())
	var prev_step := 0
	for entry in STEPS:
		var s: int = entry[0]
		if prev_step > 0:
			line._interpolate(prev_step)
		for _it in entry[1]:
			for i in range(0, n, s):
				var target := (line._signed_curv((i - s + n) % n, s) + line._signed_curv((i + s) % n, s)) * 0.5
				line._adjust(i, s, target)
		prev_step = s

	for i in n:
		line.points.append(track.samples[i] + track.rights[i] * line.offsets[i])
	# Curvature over the same span as the track's centre line (±4 samples), then lightly smoothed.
	var raw := PackedFloat32Array()
	for i in n:
		raw.append(absf(_curv(line._p((i - 4 + n) % n), line._p(i), line._p((i + 4) % n))))
		line.step.append(line.points[i].distance_to(line.points[(i + 1) % n]))
	for i in n:
		var sum := raw[(i - 2 + n) % n] + raw[(i - 1 + n) % n] * 2.0 + raw[i] * 3.0 + raw[(i + 1) % n] * 2.0 + raw[(i + 2) % n]
		line.curvature.append(sum / 9.0)
	return line


func _p(i: int) -> Vector2:
	return _base[i] + _right[i] * offsets[i]


func _signed_curv(i: int, s: int) -> float:
	var n := offsets.size()
	return _curv(_p((i - s + n) % n), _p(i), _p((i + s) % n))


## Moves point i sideways so the curvature through its neighbours (±s) matches `target`.
func _adjust(i: int, s: int, target: float) -> void:
	var n := offsets.size()
	var a := _p((i - s + n) % n)
	var c := _p((i + s) % n)
	var old := offsets[i]
	var c0 := _curv(a, _base[i] + _right[i] * old, c)
	var dd := 0.05
	var c1 := _curv(a, _base[i] + _right[i] * (old + dd), c)
	if absf(c1 - c0) < 1e-9:
		return
	var wanted := old + (target - c0) * dd / (c1 - c0)
	offsets[i] = clampf(lerpf(old, wanted, 0.7), -limits[i], limits[i])


## Fills points between the coarse ones (spacing s) by linear interpolation of their offsets.
func _interpolate(s: int) -> void:
	var n := offsets.size()
	for i in range(0, n, s):
		var j := i + s
		var o0 := offsets[i]
		var o1 := offsets[j % n] if j < n else offsets[0]
		var span := mini(s, n - i) if j >= n else s
		for k in range(1, span):
			offsets[(i + k) % n] = lerpf(o0, o1, float(k) / span)


## Signed curvature of the circle through three points (positive = turning one way, negative the other).
static func _curv(a: Vector2, b: Vector2, c: Vector2) -> float:
	var ab := b - a
	var bc := c - b
	var ac := c - a
	var denom := ab.length() * bc.length() * ac.length()
	if denom < 1e-6:
		return 0.0
	return 2.0 * (ab.x * bc.y - ab.y * bc.x) / denom
