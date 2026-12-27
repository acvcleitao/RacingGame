extends SceneTree
## Paints the textures of the M16 look (D-056, docs/VISUAL_STYLE_GUIDE.md) into assets/env/gt/:
## the period look as a modern emulator with high-quality texture packs shows it: painted, sharp,
## full colour (no 15-bit dithering), lighting partly painted in.
##   gt_sky_day     360° day panorama: deep blue sky, painted cumulus band, two ranges of hazy hills
##   gt_sky_overcast  rain panorama: low grey cloud deck rolling in from the horizon, hills in mist
##   gt_road        asphalt laid along the track: u across the road, v along (24 m a tile); grain,
##                  lengthwise wear, darker tyre lanes, sealed cracks
##   gt_kerb        kerb along the track: u across (outer edge → road), v along (4 m a tile: 2 m red,
##                  2 m white), ribbed, rubber on the road side
##   gt_line        painted edge line along the track (8 m a tile): chipped white paint
## Run: godot --headless --path . -s res://tools/generate_gt_textures.gd [-- name ...]

const DIR := "res://assets/env/gt/"

var _rng := RandomNumberGenerator.new()
var _only := PackedStringArray()


func _initialize() -> void:
	_only = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_save(_sky_day, "gt_sky_day")
	_save(_sky_overcast, "gt_sky_overcast")
	_save(_road, "gt_road")
	_save(_kerb, "gt_kerb")
	_save(_line, "gt_line")
	print("GT textures written to ", DIR)
	quit()


func _save(make: Callable, file: String) -> void:
	if not _only.is_empty() and not file in _only:
		return
	var t := Time.get_ticks_msec()
	var img: Image = make.call()
	var path := DIR + file + ".png"
	img.save_png(path)
	var f := FileAccess.open(path + ".import", FileAccess.WRITE)
	f.store_string(_import_text(file))
	f.close()
	print("  ", file, " ", img.get_size(), " in ", Time.get_ticks_msec() - t, " ms")


func _noise(seed: int, freq: float, octaves: int = 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n


## Tileable noise grid, 0..1.
func _tile(seed: int, size: Vector2i, freq: float, octaves: int = 3) -> Image:
	return _noise(seed, freq, octaves).get_seamless_image(size.x, size.y, false, false, 0.15, true)


## Bilinear, wrapping sample of a noise grid at fractional pixel coordinates.
func _bil(img: Image, x: float, y: float) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := int(floorf(x))
	var y0 := int(floorf(y))
	var fx := x - x0
	var fy := y - y0
	var a := img.get_pixel(posmod(x0, w), posmod(y0, h)).r
	var b := img.get_pixel(posmod(x0 + 1, w), posmod(y0, h)).r
	var c := img.get_pixel(posmod(x0, w), posmod(y0 + 1, h)).r
	var d := img.get_pixel(posmod(x0 + 1, w), posmod(y0 + 1, h)).r
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## Noise wrapping around horizontally (u 0..1), sampled on a cylinder.
func _ring(n: FastNoiseLite, u: float, y: float, radius: float) -> float:
	return n.get_noise_3d(cos(u * TAU) * radius, sin(u * TAU) * radius, y) * 0.5 + 0.5


func _import_text(file: String) -> String:
	return """[remap]

importer="texture"
type="CompressedTexture2D"
path="res://.godot/imported/%s.png.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://assets/env/gt/%s.png"
dest_files=["res://.godot/imported/%s.png.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
mipmaps/preserve_alpha_test_coverage=true
mipmaps/alpha_test_threshold=0.5
roughness/mode=0
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
""" % [file, file, file]


# --- sky -------------------------------------------------------------------------------------------

## Equirectangular: row h/2 is the horizon. Only what the player sees is painted in detail: the sky
## and the hills; below the horizon the haze darkens slowly to a muted green (seen past the land).
func _sky_day() -> Image:
	var w := 4096
	var h := 2048
	var hz := h / 2
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var zenith := Color(0.16, 0.34, 0.74)
	var upper := Color(0.29, 0.5, 0.86)
	var haze := Color(0.72, 0.8, 0.88)
	var cloud_big := _noise(301, 1.0, 4)
	var cloud_fine := _noise(302, 4.0, 3)
	var cloud_shape := _noise(303, 0.6, 2)
	var ridge_far := _noise(311, 1.0, 4)
	var ridge_near := _noise(312, 1.0, 5)
	var trees := _noise(313, 120.0, 2)
	var px_deg := float(h) / 180.0
	for y in h:
		var elev := (hz - y - 0.5) / px_deg
		if elev < -8.0:
			var g := Color(0.33, 0.4, 0.3).lerp(Color(0.25, 0.31, 0.22), clampf((-elev - 8.0) / 40.0, 0.0, 1.0))
			img.fill_rect(Rect2i(0, y, w, 1), g)
			continue
		var base: Color
		if elev >= 0.0:
			var t := clampf(elev / 75.0, 0.0, 1.0)
			base = haze.lerp(upper, smoothstep(0.0, 0.35, t)).lerp(zenith, smoothstep(0.3, 1.0, t))
		else:
			base = haze.lerp(Color(0.45, 0.52, 0.47), clampf(-elev / 8.0, 0.0, 1.0))
		for x in w:
			var u := float(x) / w
			var c := base
			if elev > 0.4 and elev < 42.0:
				c = _cloud(c, u, elev, cloud_big, cloud_fine, cloud_shape, haze)
			# Far range: blue-grey, faded into the haze; near range: hazy green with tree texture.
			var far_top := 1.2 + _ring(ridge_far, u, 0.0, 2.2) * 4.6 + _ring(ridge_far, u, 9.0, 9.0) * 0.8
			if elev < far_top:
				var k := clampf((far_top - elev) / 3.0, 0.0, 1.0)
				c = Color(0.58, 0.66, 0.76).lerp(Color(0.5, 0.58, 0.66), k)
				if elev > far_top - 0.15:
					c = c.lerp(Color(0.68, 0.75, 0.84), 0.5)
			var near_top := 0.3 + pow(_ring(ridge_near, u, 3.0, 3.4), 1.6) * 3.4 + _ring(trees, u, 0.0, 1.0) * 0.18
			if elev < near_top:
				var lit := _ring(ridge_near, u + 0.002, 3.0, 3.4) - _ring(ridge_near, u - 0.002, 3.0, 3.4)
				var tex := _ring(trees, u, elev * 0.017, 1.0)
				c = Color(0.33, 0.43, 0.36).lerp(Color(0.43, 0.52, 0.45), clampf(0.5 + lit * 6.0, 0.0, 1.0))
				c *= 0.9 + tex * 0.2
				c = c.lerp(haze, 0.22 * clampf(1.0 - (near_top - elev) / 2.0, 0.0, 1.0))
			if elev < 0.0:
				c = c.lerp(Color(0.38, 0.45, 0.36), clampf(-elev / 3.0, 0.0, 1.0))
			img.set_pixel(x, y, c)
	return img


## Painted cumulus: lumps in a band above the horizon, flattened by perspective towards the horizon,
## bright tops, blue-grey undersides, soft edges.
func _cloud(c: Color, u: float, elev: float, big: FastNoiseLite, fine: FastNoiseLite, shape: FastNoiseLite, haze: Color) -> Color:
	# Perspective: rows near the horizon cover a lot of distance, so the clouds squash and crowd.
	var depth := 1.0 / maxf(sin(deg_to_rad(elev)), 0.05)
	var vy := depth * 0.35 + elev * 0.4
	var band := smoothstep(0.4, 4.0, elev) * (1.0 - smoothstep(18.0, 40.0, elev))
	var d := _ring(big, u, vy * 0.18, 2.6) * 0.75 + _ring(fine, u, vy * 0.5, 2.6) * 0.35 + _ring(shape, u, vy * 0.08, 1.5) * 0.3
	d = d * band - 0.62
	if d <= 0.0:
		return c
	var dens := clampf(d / 0.12, 0.0, 1.0)
	# Light from above: sample density a little lower in the sky (towards the horizon) for the base.
	var e2 := maxf(elev - 1.2, 0.3)
	var below := _ring(big, u, ((1.0 / maxf(sin(deg_to_rad(e2)), 0.05)) * 0.35 + e2 * 0.4) * 0.18, 2.6)
	var shade := clampf(0.55 + (_ring(fine, u, vy * 0.5 + 0.7, 2.6) - 0.5) * 0.9 + (0.5 - below) * 0.6, 0.0, 1.0)
	var top := Color(0.98, 0.98, 0.97)
	var under := Color(0.66, 0.72, 0.82)
	var cc := under.lerp(top, shade)
	# Far clouds near the horizon fade into the haze.
	cc = cc.lerp(haze, clampf(1.0 - elev / 6.0, 0.0, 0.6))
	return c.lerp(cc, dens)


## Rain: a low deck of grey cloud with darker rolls, brighter thin patches, hills fading into mist.
func _sky_overcast() -> Image:
	var w := 4096
	var h := 2048
	var hz := h / 2
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var zenith := Color(0.42, 0.45, 0.5)
	var haze := Color(0.66, 0.68, 0.71)
	var rolls := _noise(321, 1.0, 5)
	var fine := _noise(322, 5.0, 3)
	var ridge_far := _noise(311, 1.0, 4)
	var ridge_near := _noise(312, 1.0, 5)
	var px_deg := float(h) / 180.0
	for y in h:
		var elev := (hz - y - 0.5) / px_deg
		if elev < -8.0:
			img.fill_rect(Rect2i(0, y, w, 1), Color(0.3, 0.34, 0.3))
			continue
		var t := clampf(elev / 70.0, 0.0, 1.0)
		var base := haze.lerp(zenith, smoothstep(0.0, 1.0, t))
		var depth := 1.0 / maxf(sin(deg_to_rad(maxf(elev, 0.3))), 0.05)
		var vy := depth * 0.5 + elev * 0.3
		for x in w:
			var u := float(x) / w
			var c := base
			if elev > 0.0:
				var r := _ring(rolls, u, vy * 0.12, 2.0) * 0.8 + _ring(fine, u, vy * 0.4, 2.0) * 0.3
				var k := clampf((r - 0.55) * 1.6, -0.5, 0.6)
				var fade := clampf(elev / 10.0, 0.0, 1.0)
				c = c.darkened(maxf(k, 0.0) * 0.32 * fade).lightened(maxf(-k, 0.0) * 0.18 * fade)
			var far_top := 1.2 + _ring(ridge_far, u, 0.0, 2.2) * 4.6 + _ring(ridge_far, u, 9.0, 9.0) * 0.8
			if elev < far_top:
				c = c.lerp(Color(0.56, 0.59, 0.62), 0.45)
			var near_top := 0.3 + pow(_ring(ridge_near, u, 3.0, 3.4), 1.6) * 3.4
			if elev < near_top:
				c = Color(0.4, 0.45, 0.42).lerp(haze, 0.35 * clampf(1.0 - (near_top - elev) / 2.0, 0.0, 1.0))
			if elev < 0.0:
				c = c.lerp(Color(0.36, 0.4, 0.36), clampf(-elev / 3.0, 0.0, 1.0))
			img.set_pixel(x, y, c)
	return img


# --- road ------------------------------------------------------------------------------------------

## Near-neutral detail around 0.9 so the track's road colour sets the tone.
func _road() -> Image:
	var s := Vector2i(512, 1024)
	var grain := _tile(401, s, 0.5, 1)
	var blotch := _tile(402, s, 0.006, 3)
	var streak := _tile(403, Vector2i(512, 64), 0.08, 3)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
	for y in s.y:
		for x in s.x:
			var u := float(x) / s.x
			var g := 0.92 + (_v(grain, x, y) - 0.5) * 0.12 + (_v(blotch, x, y) - 0.5) * 0.1
			# Lengthwise wear: streaks stretched along the road.
			g += (_bil(streak, x, y / 16.0) - 0.5) * 0.09
			# Tyre lanes polished darker, the centre and edges a little dustier.
			var lanes := exp(-pow((u - 0.3) / 0.07, 2.0)) + exp(-pow((u - 0.7) / 0.07, 2.0))
			g -= lanes * 0.07
			g += exp(-pow((u - 0.5) / 0.05, 2.0)) * 0.02 - exp(-pow((u - 0.5) / 0.03, 2.0)) * 0.035
			g += (smoothstep(0.1, 0.0, u) + smoothstep(0.9, 1.0, u)) * 0.05
			var r := _rng.randf()
			if r < 0.025:
				g += _rng.randf_range(0.06, 0.14)
			elif r < 0.07:
				g -= _rng.randf_range(0.04, 0.1)
			img.set_pixel(x, y, Color(g, g, g * 1.015))
	# Sealed cracks: thin dark tar lines wandering along and across, wrapping so the tile repeats.
	for k in 4:
		var x := _rng.randf_range(20.0, s.x - 20.0)
		var y := _rng.randf() * s.y
		var along := _rng.randf() < 0.65
		var dir := Vector2(0.0, 1.0) if along else Vector2(1.0, 0.0)
		var steps := _rng.randi_range(120, 420)
		for st in steps:
			dir = dir.rotated(_rng.randf_range(-0.25, 0.25))
			if along:
				dir.y = absf(dir.y) + 0.2
			else:
				dir.x = absf(dir.x) + 0.2
			dir = dir.normalized()
			x = clampf(x + dir.x, 2.0, s.x - 3.0)
			y = fposmod(y + dir.y, s.y)
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var p := Vector2i(int(x) + o.x, posmod(int(y) + o.y, s.y))
				var cc := img.get_pixelv(p)
				img.set_pixelv(p, cc * 0.84)
	return img


func _v(img: Image, x: int, y: int) -> float:
	return img.get_pixel(x % img.get_width(), y % img.get_height()).r


## u: 0 outer (raised) edge → 1 road edge. v: 4 m, red first half, white second half.
func _kerb() -> Image:
	var s := Vector2i(128, 256)
	var grain := _tile(501, s, 0.6, 1)
	var dirt := _tile(502, s, 0.05, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
	var red := Color(0.78, 0.13, 0.1)
	var white := Color(0.93, 0.93, 0.9)
	for y in s.y:
		var block := y < s.y / 2
		var by := float(y % (s.y / 2)) / (s.y / 2)
		for x in s.x:
			var u := float(x) / s.x
			var c := red if block else white
			# Ribs across the kerb every 0.25 m: lit leading face, shaded trailing face.
			var rib := fposmod(by * 8.0, 1.0)
			c *= 1.0 + (0.08 if rib < 0.18 else (-0.1 if rib > 0.82 else 0.0))
			# Outer edge bevel and a dark joint between colour blocks.
			if u < 0.06:
				c = c.darkened(0.25)
			elif u < 0.1:
				c = c.lightened(0.1)
			if by < 0.015 or by > 0.985:
				c = c.darkened(0.45)
			# Rubber and grime on the road side, dust on the outer side.
			c = c.lerp(Color(0.2, 0.2, 0.21), smoothstep(0.55, 1.0, u) * (0.25 + _v(dirt, x, y) * 0.45))
			c *= 0.93 + _v(grain, x, y) * 0.14
			img.set_pixel(x, y, c)
	return img


## Edge line: u across (one line), v 8 m along. Chipped white paint over asphalt grain.
func _line() -> Image:
	var s := Vector2i(32, 512)
	var grain := _tile(601, s, 0.7, 1)
	var chips := _tile(602, s, 0.09, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
	for y in s.y:
		for x in s.x:
			var g := 0.95 + (_v(grain, x, y) - 0.5) * 0.12
			if _v(chips, x, y) > 0.8:
				g = 0.42 + (_v(grain, x, y) - 0.5) * 0.1
			if x == 0 or x == s.x - 1:
				g *= 0.9
			img.set_pixel(x, y, Color(g, g, g * 0.99))
	return img
