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
	for sky_name in SKY2:
		_save(_sky2.bind(sky_name), sky_name)
	_save(_leaves2, "gt2_leaves")
	_save(_far_tree.bind("pine"), "gt2_far_pine")
	_save(_far_tree.bind("poplar"), "gt2_far_poplar")
	_save(_far_tree.bind("broad"), "gt2_far_broad")
	_save(_treeline2, "gt2_treeline")
	_save(_road2, "gt2_road")
	_save(_road4, "gt4_road")
	_save(_leaves4, "gt4_leaves")
	_save(_treeline4, "gt4_treeline")
	_save(_barrier2, "gt2_barrier")
	_save(_fence2, "gt2_fence")
	_save(_crowd2, "gt2_crowd")
	_save(_stand_side2, "gt2_stand_side")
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


# --- iteration 2 skies (D-057) ---------------------------------------------------------------------

## Palettes for the iteration-2 panoramas: one per environment / weather. Colours are restrained
## (less saturated blue), the horizon is a deep band of haze and three hill ranges fade into it.
const SKY2 := {
	"gt2_sky_temperate": {
		"zenith": Color(0.31, 0.46, 0.7), "upper": Color(0.5, 0.63, 0.8), "haze": Color(0.79, 0.82, 0.85),
		"cloud_top": Color(0.97, 0.96, 0.94), "cloud_under": Color(0.67, 0.71, 0.77), "cloud": 0.5, "cirrus": 0.35,
		"far": Color(0.64, 0.7, 0.77), "mid": Color(0.5, 0.58, 0.62), "near": Color(0.36, 0.44, 0.36),
		"heights": Vector3(5.5, 3.6, 2.2), "snow": 0.0, "ground": Color(0.32, 0.38, 0.3), "glow": Color(0, 0, 0, 0)},
	"gt2_sky_overcast": {
		"zenith": Color(0.45, 0.48, 0.52), "upper": Color(0.55, 0.58, 0.61), "haze": Color(0.7, 0.71, 0.72),
		"cloud_top": Color(0.66, 0.68, 0.7), "cloud_under": Color(0.4, 0.43, 0.47), "cloud": 1.0, "cirrus": 0.0,
		"far": Color(0.62, 0.64, 0.66), "mid": Color(0.52, 0.56, 0.56), "near": Color(0.38, 0.43, 0.39),
		"heights": Vector3(5.0, 3.4, 2.1), "snow": 0.0, "ground": Color(0.3, 0.34, 0.3), "glow": Color(0, 0, 0, 0)},
	"gt2_sky_dusk": {
		"zenith": Color(0.2, 0.25, 0.42), "upper": Color(0.45, 0.43, 0.56), "haze": Color(0.92, 0.7, 0.5),
		"cloud_top": Color(0.98, 0.78, 0.6), "cloud_under": Color(0.45, 0.38, 0.48), "cloud": 0.45, "cirrus": 0.5,
		"far": Color(0.6, 0.5, 0.55), "mid": Color(0.42, 0.37, 0.43), "near": Color(0.25, 0.25, 0.27),
		"heights": Vector3(5.0, 3.2, 2.0), "snow": 0.0, "ground": Color(0.2, 0.2, 0.2), "glow": Color(1.0, 0.72, 0.42, 0.75)},
	"gt2_sky_desert": {
		"zenith": Color(0.33, 0.5, 0.74), "upper": Color(0.56, 0.67, 0.8), "haze": Color(0.88, 0.84, 0.76),
		"cloud_top": Color(0.98, 0.96, 0.92), "cloud_under": Color(0.76, 0.74, 0.74), "cloud": 0.2, "cirrus": 0.45,
		"far": Color(0.78, 0.7, 0.66), "mid": Color(0.7, 0.55, 0.43), "near": Color(0.6, 0.44, 0.32),
		"heights": Vector3(4.2, 3.0, 1.6), "snow": 0.0, "ground": Color(0.55, 0.45, 0.34), "glow": Color(0, 0, 0, 0)},
	"gt2_sky_alpine": {
		"zenith": Color(0.26, 0.42, 0.68), "upper": Color(0.47, 0.6, 0.8), "haze": Color(0.8, 0.84, 0.88),
		"cloud_top": Color(0.98, 0.98, 0.98), "cloud_under": Color(0.7, 0.74, 0.8), "cloud": 0.4, "cirrus": 0.25,
		"far": Color(0.66, 0.72, 0.8), "mid": Color(0.48, 0.54, 0.62), "near": Color(0.32, 0.4, 0.36),
		"heights": Vector3(14.0, 8.0, 3.0), "snow": 1.0, "ground": Color(0.3, 0.36, 0.3), "glow": Color(0, 0, 0, 0)},
}


func _sky2(name: String) -> Image:
	var pal: Dictionary = SKY2[name]
	var w := 4096
	var h := 2048
	var hz := h / 2
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var c_big := _noise(701, 0.9, 4)
	var c_soft := _noise(702, 2.2, 3)
	var c_mask := _noise(703, 0.5, 2)
	var cir := _noise(704, 1.0, 3)
	var r_far := _noise(711, 1.0, 5)
	var r_mid := _noise(712, 1.0, 5)
	var r_near := _noise(713, 1.0, 4)
	var leaf := _noise(714, 90.0, 2)
	var heights: Vector3 = pal["heights"]
	var haze: Color = pal["haze"]
	var glow: Color = pal["glow"]
	var px_deg := float(h) / 180.0
	for y in h:
		var elev := (hz - y - 0.5) / px_deg
		if elev < -10.0:
			img.fill_rect(Rect2i(0, y, w, 1), pal["ground"])
			continue
		var base: Color
		if elev >= 0.0:
			var t := clampf(elev / 80.0, 0.0, 1.0)
			base = haze.lerp(pal["upper"], smoothstep(0.0, 0.3, t)).lerp(pal["zenith"], smoothstep(0.25, 1.0, t))
		else:
			base = haze
		var depth := 1.0 / maxf(sin(deg_to_rad(maxf(elev, 0.25))), 0.01)
		var vy := depth * 0.35 + maxf(elev, 0.0) * 0.4
		for x in w:
			var u := float(x) / w
			var c := base
			if glow.a > 0.0:
				var da := absf(fposmod(u - 0.62 + 0.5, 1.0) - 0.5) * 360.0
				c = c.lerp(glow, glow.a * exp(-da * da / 1800.0) * exp(-maxf(elev, 0.0) / 9.0))
			if elev > 0.3:
				c = _cloud2(c, u, elev, vy, pal, c_big, c_soft, c_mask, cir)
			c = _hills2(c, u, elev, heights, pal, r_far, r_mid, r_near, leaf)
			img.set_pixel(x, y, c)
	return img


## Soft painted cumulus (wide soft edges, gentle top-lit shading) plus thin high streaks.
func _cloud2(c: Color, u: float, elev: float, vy: float, pal: Dictionary, big: FastNoiseLite, soft: FastNoiseLite, mask: FastNoiseLite, cir: FastNoiseLite) -> Color:
	var haze: Color = pal["haze"]
	var amount: float = pal["cloud"]
	var band := smoothstep(3.0, 7.5 - amount * 3.0, elev) * (1.0 - smoothstep(14.0 + amount * 20.0, 34.0 + amount * 26.0, elev))
	var m := _ring(mask, u, vy * 0.15, 1.4)
	var d := _ring(big, u, vy * 0.16, 2.6) * 0.7 + _ring(soft, u, vy * 0.4, 2.6) * 0.3
	d = d * band + (m - 0.5) * 0.5 + amount * 0.45 - 0.78
	if d > 0.0:
		var dens := smoothstep(0.0, 0.11, d)
		var lit := clampf(0.6 + (_ring(soft, u, vy * 0.4 - 0.5, 2.6) - _ring(soft, u, vy * 0.4 + 0.5, 2.6)) * 1.8 + d * 0.8, 0.0, 1.0)
		var cc: Color = (pal["cloud_under"] as Color).lerp(pal["cloud_top"], lit)
		cc = cc.lerp(haze, clampf(1.0 - elev / 10.0, 0.0, 0.8))
		c = c.lerp(cc, dens * 0.95)
	var cirrus: float = pal["cirrus"]
	if cirrus > 0.0 and elev > 6.0:
		var streak := smoothstep(0.58, 0.78, _ring(cir, u, elev * 0.12, 3.0)) * cirrus
		c = c.lerp(Color(0.95, 0.95, 0.95), streak * 0.22 * smoothstep(6.0, 14.0, elev))
	return c


## Three ranges: far (pale, almost the haze), middle (blue-grey), near (muted green with a soft
## canopy texture). Faces are shaded by gullies running down the slopes; snow lies above a ragged
## snow line; each range fades into the haze at its foot.
func _hills2(c: Color, u: float, elev: float, heights: Vector3, pal: Dictionary, far: FastNoiseLite, mid: FastNoiseLite, near: FastNoiseLite, leaf: FastNoiseLite) -> Color:
	var haze: Color = pal["haze"]
	var snow: float = pal["snow"]
	var ranges := [[far, heights.x, pal["far"], 2.0, 0.55], [mid, heights.y, pal["mid"], 3.0, 0.35], [near, heights.z, pal["near"], 4.5, 0.12]]
	for k in 3:
		var r: Array = ranges[k]
		var n: FastNoiseLite = r[0]
		var radius: float = r[3]
		var hgt: float = r[1]
		var ridge := 1.0 - absf(_ring(n, u, 0.0, radius) * 2.0 - 1.0)
		var top := 0.4 + (ridge * 0.65 + _ring(n, u, 7.0, radius * 2.5) * 0.35) * hgt
		if k == 2:
			top += (_ring(leaf, u, 0.0, 1.0) - 0.5) * 0.25
		if elev >= top:
			continue
		var col: Color = r[2]
		var face := _ring(n, u + elev * 0.004, 5.0, radius * 4.0)
		var lit := clampf(0.5 + (face - 0.5) * 1.8, 0.0, 1.0)
		col = col.darkened(0.12).lerp(col.lightened(0.12), lit)
		if k == 2:
			col *= 0.92 + _ring(leaf, u, elev * 0.02, 1.0) * 0.16
		if snow > 0.0 and k < 2:
			var line := hgt * (0.66 + (face - 0.5) * 0.5)
			var white := Color(0.93, 0.95, 0.98).darkened(0.12 * (1.0 - lit)).lerp(haze, float(r[4]) * 0.6)
			col = col.lerp(white, snow * smoothstep(line, line + 0.5, elev))
		var foot := clampf(1.0 - (top - elev) / maxf(hgt, 1.0), 0.0, 1.0)
		col = col.lerp(haze, float(r[4]) + (1.0 - float(r[4])) * 0.25 * (1.0 - foot))
		c = col
	if elev < 0.0:
		c = c.lerp(pal["ground"], clampf(-elev / 2.0, 0.0, 1.0))
	return c


# --- iteration 2 surfaces and scenery (D-057) -------------------------------------------------------

## Grey leaf clumps (the tree's own green comes from its colour): lit clumps, dark gaps.
func _leaves2() -> Image:
	var s := Vector2i(64, 64)
	var clump := _tile(801, s, 0.12, 2)
	var fine := _tile(802, s, 0.5, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	for y in s.y:
		for x in s.x:
			var v := _v(clump, x, y)
			var g := 0.72 + smoothstep(0.35, 0.7, v) * 0.24 + (_v(fine, x, y) - 0.5) * 0.12
			if v < 0.3:
				g *= 0.84
			img.set_pixel(x, y, Color(g, g, g * 0.95, 1.0))
	return img


## Far cut-outs: flat painted silhouettes in three tones, lit from the left.
func _far_tree(kind: String) -> Image:
	var s := Vector2i(64, 128) if kind != "broad" else Vector2i(64, 64)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var jag := _noise(810 + kind.length(), 0.2, 2)
	for y in s.y:
		var t := 1.0 - float(y) / s.y
		for x in s.x:
			var cx := (float(x) + 0.5) / s.x - 0.5
			var inside := false
			var trunk := false
			var lit := 0.5 - cx * 1.2
			match kind:
				"pine":
					var tier := fposmod(t * 3.2, 1.0)
					var w := (1.0 - t) * 0.46 * (0.75 + (1.0 - tier) * 0.35) + jag.get_noise_2d(x, y) * 0.03
					inside = t > 0.12 and absf(cx) < w
					trunk = t <= 0.12 and absf(cx) < 0.04
					lit += (1.0 - tier) * 0.3 - 0.15
				"poplar":
					var w2 := sin(clampf((t - 0.08) / 0.92, 0.0, 1.0) * PI) * 0.42 + jag.get_noise_2d(x, y) * 0.04
					inside = t > 0.08 and absf(cx) < w2 * (0.9 if t > 0.6 else 1.0)
					trunk = t <= 0.08 and absf(cx) < 0.05
				_:
					var d := Vector2(cx, (t - 0.6) * 1.1).length()
					var d2 := Vector2(cx + 0.2, (t - 0.45) * 1.2).length()
					var d3 := Vector2(cx - 0.22, (t - 0.47) * 1.2).length()
					var edge := jag.get_noise_2d(x * 1.5, y * 1.5) * 0.05
					inside = minf(d - 0.36, minf(d2 - 0.24, d3 - 0.24)) < edge
					trunk = not inside and t < 0.4 and absf(cx) < 0.05
					lit += (t - 0.5) * 0.6
			if inside:
				var g := 0.62 + clampf(lit, 0.0, 1.0) * 0.38
				g = floorf(g * 4.0) / 4.0 + 0.1
				img.set_pixel(x, y, Color(g, g, g * 0.95, 1.0))
			elif trunk:
				img.set_pixel(x, y, Color(0.42, 0.3, 0.22, 1.0))
	return img


## Tree line strip (512 x 128, 22-30 m a tile): a row of distinct crowns, narrow tiered pines and
## broad, ragged deciduous trees of different heights and muted greens; leaf clumps in two tones
## with a lit edge; transparent sky above.
func _treeline2() -> Image:
	var s := Vector2i(512, 128)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 821
	var clump := _tile(822, s, 0.09, 2)
	var edge := _noise(823, 0.18, 2)
	var greens := [Color(0.19, 0.29, 0.2), Color(0.24, 0.33, 0.19), Color(0.28, 0.36, 0.2), Color(0.21, 0.31, 0.25), Color(0.3, 0.34, 0.21)]
	var crowns := []
	var x := 0.0
	while x < s.x + 40:
		var pine := rng.randf() < 0.5
		var w := rng.randf_range(15.0, 22.0) if pine else rng.randf_range(22.0, 38.0)
		var h := (rng.randf_range(0.62, 1.0) if pine else rng.randf_range(0.42, 0.72)) * s.y
		crowns.append([x, w, h, pine, greens[rng.randi() % greens.size()] * rng.randf_range(0.88, 1.08), rng.randf() * 100.0])
		x += w * rng.randf_range(0.55, 0.95)
	crowns.sort_custom(func(a, b): return a[2] > b[2])
	for c in crowns:
		var cx: float = c[0]
		var w: float = c[1]
		var hgt: float = c[2]
		var col: Color = c[4]
		var off: float = c[5]
		for yy in s.y:
			var t := float(s.y - yy) / hgt
			if t > 1.05:
				continue
			for dx in range(int(-w * 1.2), int(w * 1.2) + 1):
				var px := posmod(int(cx) + dx, s.x)
				var fx := dx / w
				var n := edge.get_noise_2d(px + off * 7.0, yy) * 0.22
				var inside := false
				var lit := 0.45 - fx * 0.6
				if c[3]:
					var tier := fposmod(t * 4.0, 1.0)
					inside = absf(fx) < pow(1.0 - t, 0.75) * (0.6 + (1.0 - tier) * 0.45) + n * 0.5
					lit += (1.0 - tier) * 0.35 - 0.2
				else:
					# Ragged crown: wider than tall, lumpy edge, flat-ish bottom hidden by the trees below.
					var e := Vector2(fx * 0.95, (t - 0.55) * 2.0).length()
					inside = e < 1.0 + n * 1.6 or (t < 0.5 and absf(fx) < 0.9 + n)
					lit += (t - 0.5) * 0.8
				if inside:
					var k := clampf(lit + (_v(clump, px, yy) - 0.5) * 0.9, 0.0, 1.0)
					var tone := 0.7 if k < 0.35 else (0.88 if k < 0.72 else 1.04)
					tone *= 0.75 + 0.25 * clampf(t * 2.0, 0.0, 1.0)
					img.set_pixel(px, yy, Color(col.r * tone, col.g * tone, col.b * tone, 1.0))
	return img


## Road, iteration 2: lower resolution (256 x 512 for 24 m), chunkier grain, faint warm and cool
## patches, subtle rubber in the tyre lanes and a few faint skid streaks. Not dirty.
func _road2() -> Image:
	var s := Vector2i(256, 512)
	var grain := _tile(831, s, 0.6, 1)
	var patch := _tile(832, s, 0.008, 3)
	var tone := _tile(833, s, 0.005, 2)
	var streak := _tile(834, Vector2i(256, 32), 0.08, 3)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
	for y in s.y:
		for x in s.x:
			var u := float(x) / s.x
			var g := 0.93 + (_v(grain, x, y) - 0.5) * 0.15 + (_v(patch, x, y) - 0.5) * 0.08
			g += (_bil(streak, x, y / 16.0) - 0.5) * 0.06
			var lanes := exp(-pow((u - 0.31) / 0.06, 2.0)) + exp(-pow((u - 0.69) / 0.06, 2.0))
			g -= lanes * 0.06
			var r := _rng.randf()
			if r < 0.04:
				g += _rng.randf_range(0.05, 0.11)
			elif r < 0.09:
				g -= _rng.randf_range(0.04, 0.09)
			var w := (_v(tone, x, y) - 0.5) * 0.06
			img.set_pixel(x, y, Color(g * (1.0 + w), g, g * (1.0 - w) * 1.01))
	# A few faint skid marks curving across the lanes.
	for k in 5:
		var x0 := _rng.randf_range(40.0, s.x - 40.0)
		var y0 := _rng.randf() * s.y
		var bend := _rng.randf_range(-0.25, 0.25)
		for st in _rng.randi_range(60, 150):
			var px := int(x0 + bend * st * 0.5)
			var py := posmod(int(y0 + st), s.y)
			for o in [0, 7]:
				var q := Vector2i(clampi(px + o, 0, s.x - 1), py)
				img.set_pixelv(q, img.get_pixelv(q) * 0.9)
	return img


# --- HD console look (D-065): high-detail versions, swapped in by PsxLook in the HD look --------------

## Road, HD (512 x 1024 for the same 24 m): fine aggregate, long streaks running along the road (the
## polished look of period racing tarmac), rubber in the tyre lanes. Lighter than iteration 2.
func _road4() -> Image:
	var s := Vector2i(512, 1024)
	var grain := _tile(931, s, 0.9, 1)
	var pebble := _tile(932, s, 0.25, 2)
	var patch := _tile(933, s, 0.006, 3)
	var streak := _tile(934, Vector2i(512, 16), 0.12, 3)
	var streak2 := _tile(935, Vector2i(512, 8), 0.35, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
	for y in s.y:
		for x in s.x:
			var u := float(x) / s.x
			var g := 0.95 + (_v(grain, x, y) - 0.5) * 0.11 + (_v(pebble, x, y) - 0.5) * 0.06 + (_v(patch, x, y) - 0.5) * 0.07
			g += (_bil(streak, x, y / 64.0) - 0.5) * 0.09 + (_bil(streak2, x, y / 128.0) - 0.5) * 0.05
			var lanes := exp(-pow((u - 0.31) / 0.07, 2.0)) + exp(-pow((u - 0.69) / 0.07, 2.0))
			g -= lanes * 0.07
			var r := _rng.randf()
			if r < 0.03:
				g += _rng.randf_range(0.05, 0.12)
			elif r < 0.07:
				g -= _rng.randf_range(0.04, 0.1)
			img.set_pixel(x, y, Color(g, g, g * 1.01))
	return img


## Foliage, HD (256 x 256, tiling): thousands of small leaf clusters lit from above-left, dark gaps
## between them, larger clumps of light and shade: reads as photographed foliage at any distance.
func _leaves4() -> Image:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var clump := _tile(941, Vector2i(n, n), 0.03, 2)
	var buf := PackedFloat32Array()
	buf.resize(n * n)
	for i in n * n:
		buf[i] = 0.34 + (_v(clump, i % n, i / n) - 0.5) * 0.12
	var rng := RandomNumberGenerator.new()
	rng.seed = 942
	for k in 5200:
		var cx := rng.randf() * n
		var cy := rng.randf() * n
		var r := rng.randf_range(2.2, 5.5)
		var light := (_v(clump, int(cx) % n, int(cy) % n) - 0.5) * 0.5 + rng.randf_range(-0.08, 0.08)
		var ang := rng.randf() * TAU
		var ax := Vector2(cos(ang), sin(ang))
		for dy in range(int(-r) - 1, int(r) + 2):
			for dx in range(int(-r) - 1, int(r) + 2):
				var pv := Vector2(dx, dy)
				var along := pv.dot(ax)
				var across := pv.dot(Vector2(-ax.y, ax.x))
				var e := (along * along) / (r * r) + (across * across) / (r * r * 0.35)
				if e > 1.0:
					continue
				var shade := 0.62 + light + (-dx - dy) / (r * 2.8) * 0.22 - e * 0.12
				var idx := posmod(int(cy) + dy, n) * n + posmod(int(cx) + dx, n)
				buf[idx] = clampf(shade, 0.18, 1.05)
	for i in n * n:
		var g := buf[i]
		img.set_pixel(i % n, i / n, Color(g, g, g * 0.95, 1.0))
	return img


## Tree line strip, HD (1024 x 256): the iteration 2 strip at twice the resolution, each crown
## filled with leaf-cluster detail instead of flat tones.
func _treeline4() -> Image:
	var s := Vector2i(1024, 256)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 821
	var clump := _tile(822, s, 0.045, 2)
	var leaf := _leaves4()
	var edge := _noise(823, 0.09, 2)
	var greens := [Color(0.19, 0.29, 0.2), Color(0.24, 0.33, 0.19), Color(0.28, 0.36, 0.2), Color(0.21, 0.31, 0.25), Color(0.3, 0.34, 0.21)]
	var crowns := []
	var x := 0.0
	while x < s.x + 80:
		var pine := rng.randf() < 0.5
		var w := rng.randf_range(30.0, 44.0) if pine else rng.randf_range(44.0, 76.0)
		var h := (rng.randf_range(0.62, 1.0) if pine else rng.randf_range(0.42, 0.72)) * s.y
		crowns.append([x, w, h, pine, greens[rng.randi() % greens.size()] * rng.randf_range(0.88, 1.08), rng.randf() * 100.0])
		x += w * rng.randf_range(0.55, 0.95)
	crowns.sort_custom(func(a, b): return a[2] > b[2])
	for c in crowns:
		var cx: float = c[0]
		var w: float = c[1]
		var hgt: float = c[2]
		var col: Color = c[4]
		var off: float = c[5]
		for yy in s.y:
			var t := float(s.y - yy) / hgt
			if t > 1.05:
				continue
			for dx in range(int(-w * 1.2), int(w * 1.2) + 1):
				var px := posmod(int(cx) + dx, s.x)
				var fx := dx / w
				var nn := edge.get_noise_2d(px + off * 7.0, yy) * 0.22
				var inside := false
				var lit := 0.45 - fx * 0.6
				if c[3]:
					var tier := fposmod(t * 4.0, 1.0)
					inside = absf(fx) < pow(1.0 - t, 0.75) * (0.6 + (1.0 - tier) * 0.45) + nn * 0.5
					lit += (1.0 - tier) * 0.35 - 0.2
				else:
					var e := Vector2(fx * 0.95, (t - 0.55) * 2.0).length()
					inside = e < 1.0 + nn * 1.6 or (t < 0.5 and absf(fx) < 0.9 + nn)
					lit += (t - 0.5) * 0.8
				if inside:
					var k := clampf(lit + (_v(clump, px, yy) - 0.5) * 0.9, 0.0, 1.0)
					var tone := 0.72 + k * 0.34
					tone *= 0.6 + leaf.get_pixel(px % 256, yy % 256).r * 0.55
					tone *= 0.75 + 0.25 * clampf(t * 2.0, 0.0, 1.0)
					img.set_pixel(px, yy, Color(col.r * tone, col.g * tone, col.b * tone, 1.0))
	return img


## Concrete barrier panel, 256 x 64 for 4 m x full height: joint at the panel edge, a lighter lip
## along the top, grime and rain streaks towards the foot.
func _barrier2() -> Image:
	var s := Vector2i(256, 64)
	var grain := _tile(841, s, 0.5, 1)
	var blot := _tile(842, s, 0.04, 2)
	var drip := _tile(843, Vector2i(256, 8), 0.2, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGB8)
	for y in s.y:
		var t := float(y) / s.y
		for x in s.x:
			var g := 0.82 + (_v(grain, x, y) - 0.5) * 0.1 + (_v(blot, x, y) - 0.5) * 0.08
			g -= smoothstep(0.55, 1.0, t) * 0.18
			g -= smoothstep(0.55, 0.8, _bil(drip, x, y / 8.0)) * 0.08 * t
			if t < 0.08:
				g += 0.08
			elif t < 0.11:
				g -= 0.1
			if x % 128 < 2:
				g *= 0.55
			img.set_pixel(x, y, Color(g, g, g * 1.02))
	return img


## Catch fence, 128 x 96 for 4 m x 2.6 m: a post at the tile edge, top and middle rails, coarse
## diamond mesh; transparent between the wires.
func _fence2() -> Image:
	var s := Vector2i(128, 96)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in s.y:
		for x in s.x:
			var a := posmod(x + y, 10)
			var b := posmod(x - y, 10)
			var c := Color(0, 0, 0, 0)
			if a == 0 or b == 0:
				c = Color(0.72, 0.74, 0.74, 1.0)
			if y < 4 or (y >= 46 and y < 48):
				c = Color(0.8, 0.8, 0.78, 1.0) if y % 4 < 2 else Color(0.5, 0.5, 0.5, 1.0)
			if x < 4:
				c = Color(0.62, 0.62, 0.6, 1.0) if x < 2 else Color(0.38, 0.38, 0.38, 1.0)
			img.set_pixel(x, y, c)
	return img


## Crowd, 256 x 128 for 8 m of stand: rows of simple spectators (4 x 6 pixel figures in shirt
## colours) over grey seat steps; clearly figures, no fine detail.
func _crowd2() -> Image:
	var s := Vector2i(256, 128)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 850
	var shirts := [Color(0.75, 0.2, 0.15), Color(0.2, 0.3, 0.6), Color(0.85, 0.85, 0.8), Color(0.85, 0.7, 0.2), Color(0.25, 0.5, 0.3), Color(0.3, 0.3, 0.32), Color(0.6, 0.35, 0.55), Color(0.9, 0.5, 0.25)]
	var skins := [Color(0.85, 0.66, 0.52), Color(0.7, 0.5, 0.36), Color(0.5, 0.34, 0.24), Color(0.92, 0.75, 0.62)]
	var row_h := 16
	for y in s.y:
		var step := y % row_h
		var g := 0.5 if step < 3 else (0.62 if step < 12 else 0.42)
		img.fill_rect(Rect2i(0, y, s.x, 1), Color(g, g, g * 1.03))
	for row in s.y / row_h:
		var yb := row * row_h + 12
		var x := rng.randi_range(0, 3)
		while x < s.x - 4:
			if rng.randf() < 0.88:
				var shirt: Color = shirts[rng.randi() % shirts.size()] * rng.randf_range(0.85, 1.05)
				var skin: Color = skins[rng.randi() % skins.size()]
				var stand := rng.randf() < 0.15
				var top := yb - (10 if stand else 8)
				img.fill_rect(Rect2i(x, top + 3, 4, yb - top - 3), Color(shirt, 1.0))
				img.fill_rect(Rect2i(x + 1, top, 2, 3), Color(skin, 1.0))
				img.fill_rect(Rect2i(x + 1, top, 2, 1), Color(0.2, 0.15, 0.1, 1.0) if rng.randf() < 0.7 else Color(skin, 1.0))
				img.fill_rect(Rect2i(x + 3, top + 3, 1, yb - top - 3), Color(shirt.darkened(0.3), 1.0))
			x += rng.randi_range(5, 7)
	return img


## Grandstand underside, 128 x 128 for 8 m x 4 m: a painted steel frame with dark bays (texture
## detail instead of a see-through lattice).
func _stand_side2() -> Image:
	var s := Vector2i(128, 128)
	var grain := _tile(861, s, 0.5, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	for y in s.y:
		for x in s.x:
			var g := 0.16 + (_v(grain, x, y) - 0.5) * 0.04
			var c := Color(g, g, g * 1.1)
			if x % 32 < 4 or y % 64 < 4:
				var k := 0.55 + (_v(grain, x, y) - 0.5) * 0.06
				c = Color(k, k * 1.01, k * 1.05)
				if x % 32 == 3 or y % 64 == 3:
					c = c.darkened(0.3)
			if absf(float(x % 32) - float(y % 64) * 0.5) < 1.2 and x % 32 >= 4:
				c = Color(0.45, 0.46, 0.48)
			img.set_pixel(x, y, Color(c, 1.0))
	return img
