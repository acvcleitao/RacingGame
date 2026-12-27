extends SceneTree
## Paints the environment textures in a PS1-era style (small tiling textures, painted sprites,
## 15-bit colour with ordered dithering) into assets/env/:
##   tiling surfaces: grass, asphalt, concrete, gravel, sand, rock
##   billboard sprites: tree_pine, tree_broad, shrub, cactus; chain-link fence
##   scenery strips: tree_wall (forest band), crowd (spectators on stands), truss (steel lattice)
##   building front: pit_facade (pit garages with a window band above)
##   360° sky panoramas (also used for car reflections): sky_hillcrest, sky_canyon
##   new locations: palm (sprite), mountain_wall (snowy peaks strip), facade (lit office windows),
##   skyline (night city strip), sky_sunset (evening coast panorama), sky_canyon_sunset (desert
##   sunset with mesa silhouettes), sky_overcast (rain), town_facade, roof_tiles, cobbles, stone_paving, old_facade and
##   hydrangea (flowering hedge sprite), snow (snowy ground for the snow weather, D-047)
##   (old-town houses, tinted per house). Each has its own random stream so older textures never change.
## Run: godot --headless --path . -s res://tools/generate_environment_textures.gd [-- name ...]
## (with names after --, only those textures are written).

const DIR := "res://assets/env/"
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
## Detail scale of the tiling surfaces (D-054): 4 = 512-pixel tiles with fine grain, close to
## photographic textures on simple shapes.
const S := 4

var _rng := RandomNumberGenerator.new()
var _only := PackedStringArray()


func _initialize() -> void:
	_rng.seed = 1997
	_only = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	_save(_grass(), "grass")
	_save(_asphalt(), "asphalt")
	_save(_concrete(), "concrete")
	_save(_gravel(), "gravel")
	_save(_sand(), "sand")
	_save(_rock(), "rock")
	_save(_pine(), "tree_pine")
	_save(_broadleaf(), "tree_broad")
	_save(_shrub(), "shrub")
	_save(_hydrangea(), "hydrangea")
	_save(_cactus(), "cactus")
	_save(_fence(), "fence")
	_save(_tree_wall(), "tree_wall")
	_save(_crowd(), "crowd")
	_save(_truss(), "truss")
	_save(_upres(_pit_facade(), 2, 6290, 0.05), "pit_facade")
	_save(_cliff_wall(), "cliff_wall")
	_save(_panorama(false), "sky_hillcrest")
	_save(_panorama(true), "sky_canyon")
	_save(_palm(), "palm")
	_save(_mountain_wall(), "mountain_wall")
	_save(_upres(_facade(), 4, 2210, 0.06), "facade")
	_save(_skyline(), "skyline")
	_save(_night_panorama(), "sky_city")
	_save(_granite(), "granite")
	_save(_sunset_panorama(12.0, false), "sky_sunset")
	_save(_sunset_panorama(5.0, true), "sky_canyon_sunset")
	_save(_overcast_panorama(), "sky_overcast")
	_save(_upres(_town_facade(), 4, 7351, 0.05), "town_facade")
	_save(_upres(_cobbles(), 4, 9150, 0.06), "cobbles")
	_save(_upres(_roof_tiles(), 4, 7360, 0.06), "roof_tiles")
	_save(_upres(_stone_paving(), 4, 4245, 0.05), "stone_paving")
	_save(_upres(_old_facade(), 4, 5153, 0.07), "old_facade")
	_save(_snow(), "snow")
	print("environment textures written to ", DIR)
	quit()


# --- helpers ---------------------------------------------------------------------------------------

func _noise(seed: int, freq: float, octaves: int = 3) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n


## Tileable noise as a 0..1 grid.
func _tile(seed: int, size: Vector2i, freq: float, octaves: int = 3) -> Image:
	return _noise(seed, freq, octaves).get_seamless_image(size.x, size.y, false, false, 0.15, true)


func _v(img: Image, x: int, y: int) -> float:
	return img.get_pixel(x, y).r


## Noise that wraps around horizontally (u in 0..1), sampled on a cylinder.
func _ring(n: FastNoiseLite, u: float, y: float, radius: float) -> float:
	return n.get_noise_3d(cos(u * TAU) * radius, sin(u * TAU) * radius, y) * 0.5 + 0.5


func _save(img: Image, file: String) -> void:
	if not _only.is_empty() and not file in _only:
		return
	_dither(img)
	var path := DIR + file + ".png"
	img.save_png(path)
	var f := FileAccess.open(path + ".import", FileAccess.WRITE)
	f.store_string(_import_text(file))
	f.close()


## Patterned tiles drawn on a small design grid, enlarged k times (D-054): edges stay crisp, each
## edge gets a one-pixel light or dark bevel and the surface gets fine tileable grain.
func _upres(img: Image, k: int, seed: int, grain: float = 0.08) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w * k, h * k, false, Image.FORMAT_RGBA8)
	var fine := _tile(seed, Vector2i(w * k, h * k), 0.35, 2)
	var mid := _tile(seed + 1, Vector2i(w * k, h * k), 0.06, 2)
	for y in h * k:
		for x in w * k:
			var dx := x / k
			var dy := y / k
			var c := img.get_pixel(dx, dy)
			var l := c.get_luminance()
			if y % k == 0:
				var up := img.get_pixel(dx, (dy - 1 + h) % h).get_luminance()
				if absf(up - l) > 0.06:
					c = c.lightened(0.12) if l > up else c.darkened(0.15)
			elif y % k == k - 1:
				var dn := img.get_pixel(dx, (dy + 1) % h).get_luminance()
				if absf(dn - l) > 0.06:
					c = c.darkened(0.1) if l > dn else c.lightened(0.06)
			if x % k == 0:
				var lf := img.get_pixel((dx - 1 + w) % w, dy).get_luminance()
				if absf(lf - l) > 0.06:
					c = c.lightened(0.08) if l > lf else c.darkened(0.12)
			var a := c.a
			c *= 1.0 + (_v(fine, x, y) - 0.5) * grain * 2.0 + (_v(mid, x, y) - 0.5) * grain
			c.a = a
			out.set_pixel(x, y, c)
	return out


func _dither(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var t: float = (BAYER[(y % 4) * 4 + (x % 4)] / 16.0 - 0.5) / 31.0
			c.r = floorf(clampf(c.r + t, 0.0, 1.0) * 31.0 + 0.5) / 31.0
			c.g = floorf(clampf(c.g + t, 0.0, 1.0) * 31.0 + 0.5) / 31.0
			c.b = floorf(clampf(c.b + t, 0.0, 1.0) * 31.0 + 0.5) / 31.0
			img.set_pixel(x, y, c)


func _import_text(file: String) -> String:
	return """[remap]

importer="texture"
type="CompressedTexture2D"
path="res://.godot/imported/%s.png.ctex"
metadata={
"vram_texture": false
}

[deps]

source_file="res://assets/env/%s.png"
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


# --- tiling surfaces (detail textures are near-white so the track colours tint them) -------------

func _grass() -> Image:
	var s := Vector2i(128, 128) * S
	var big := _tile(1, s, 0.025 / S, 3)
	var mid := _tile(2, s, 0.09 / S, 2)
	var fine := _tile(3, s, 0.45, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	var dark := Color(0.2, 0.36, 0.11)
	var light := Color(0.42, 0.6, 0.2)
	var dry := Color(0.58, 0.58, 0.28)
	for y in s.y:
		for x in s.x:
			var c := dark.lerp(light, clampf(_v(big, x, y) * 0.8 + _v(mid, x, y) * 0.4 - 0.1, 0.0, 1.0))
			c = c.lerp(dry, smoothstep(0.68, 0.85, _v(mid, x, y)) * 0.5)
			var blade := _v(fine, x, y)
			c *= 0.82 + blade * 0.32
			if _rng.randf() < 0.04:
				c = c.lightened(0.18)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _asphalt() -> Image:
	var s := Vector2i(128, 128) * S
	var blotch := _tile(11, s, 0.03 / S, 3)
	var fine := _tile(12, s, 0.6, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	for y in s.y:
		for x in s.x:
			var g := 0.88 + (_v(fine, x, y) - 0.5) * 0.09 + (_v(blotch, x, y) - 0.5) * 0.07
			var r := _rng.randf()
			if r < 0.03:
				g += _rng.randf_range(0.05, 0.12)
			elif r < 0.08:
				g -= _rng.randf_range(0.04, 0.09)
			var seam := absf(_v(blotch, x, y) - 0.5)
			if seam < 0.0025:
				g *= 0.95
			img.set_pixel(x, y, Color(g, g, g * 1.01, 1.0))
	return img


func _concrete() -> Image:
	var s := Vector2i(128, 128) * S
	var blotch := _tile(21, s, 0.04 / S, 3)
	var fine := _tile(22, s, 0.5, 1)
	var streak := _tile(23, Vector2i(128, 128) * S, 0.08 / S, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	for y in s.y:
		for x in s.x:
			var g := 0.9 + (_v(blotch, x, y) - 0.5) * 0.12 + (_v(fine, x, y) - 0.5) * 0.08
			# Rain streaks: darker vertical smears, stronger towards the bottom of each panel.
			g -= smoothstep(0.6, 0.85, _v(streak, x, 0)) * 0.1 * (float(y % (64 * S)) / (64.0 * S))
			if x % (64 * S) < S + 1:
				g *= 0.62
			elif x % (64 * S) == S + 1:
				g *= 1.06
			if y % (64 * S) < 2:
				g *= 0.8
			img.set_pixel(x, y, Color(g, g, g * 0.98, 1.0))
	return img


func _gravel() -> Image:
	var s := Vector2i(128, 128) * S
	var blotch := _tile(31, s, 0.05 / S, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	var base := Color(0.8, 0.68, 0.52)
	for y in s.y:
		for x in s.x:
			var c := base * (0.88 + _v(blotch, x, y) * 0.2)
			var r := _rng.randf()
			if r < 0.18:
				c = c.darkened(_rng.randf_range(0.1, 0.35))
			elif r < 0.3:
				c = c.lightened(_rng.randf_range(0.1, 0.25))
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Snowy ground: near-white with soft blue-grey drifts, footprint-like dimples and sparkle.
func _snow() -> Image:
	var s := Vector2i(128, 128) * S
	var drift := _tile(141, s, 0.03 / S, 3)
	var fine := _tile(142, s, 0.45, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	var a := Color(0.8, 0.84, 0.9)
	var b := Color(0.98, 0.98, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 143
	for y in s.y:
		for x in s.x:
			var c := a.lerp(b, _v(drift, x, y) * 0.8 + 0.2)
			c *= 0.95 + _v(fine, x, y) * 0.07
			if rng.randf() < 0.012:
				c = Color(1.0, 1.0, 1.0)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _sand() -> Image:
	var s := Vector2i(128, 128) * S
	var blotch := _tile(41, s, 0.03 / S, 3)
	var fine := _tile(42, s, 0.4, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	var a := Color(0.86, 0.62, 0.4)
	var b := Color(0.95, 0.74, 0.5)
	for y in s.y:
		for x in s.x:
			var ripple := sin((float(y) + _v(blotch, x, y) * 18.0 * S) * TAU * 8.0 / (128.0 * S)) * 0.5 + 0.5
			var c := a.lerp(b, _v(blotch, x, y) * 0.7 + ripple * 0.3)
			c *= 0.92 + _v(fine, x, y) * 0.14
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


func _rock() -> Image:
	var s := Vector2i(128, 128) * S
	var warp := _tile(51, s, 0.05 / S, 3)
	var fine := _tile(52, s, 0.35, 2)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	var bands := [Color(0.72, 0.36, 0.2), Color(0.86, 0.52, 0.32), Color(0.66, 0.3, 0.18), Color(0.92, 0.64, 0.42), Color(0.78, 0.44, 0.26)]
	for y in s.y:
		for x in s.x:
			var t := fposmod(float(y) / (128.0 * S) * 5.0 + (_v(warp, x, y) - 0.5) * 0.9, 5.0)
			var i := int(t)
			var c: Color = bands[i].lerp(bands[(i + 1) % 5], smoothstep(0.75, 1.0, t - i))
			c *= 0.8 + _v(fine, x, y) * 0.32
			if _v(fine, x, y) < 0.18:
				c = c.darkened(0.3)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


# --- sprites -----------------------------------------------------------------------------------------

func _pine() -> Image:
	# D-055: 256x512 conifer drawn from drooping branch layers of needle clusters, lit from the
	# upper left, with sky showing through between the layers and a visible trunk.
	var w := 256
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var needle := _noise(62, 0.5, 2)
	var clump := _noise(63, 0.08, 3)
	var edge := _noise(61, 0.05, 2)
	var dark := Color(0.04, 0.13, 0.07)
	var mid := Color(0.12, 0.32, 0.15)
	var light := Color(0.38, 0.56, 0.27)
	var cx := 128.0
	for y in h:
		for x in w:
			var dx := float(x) - cx
			if y >= 420 and absf(dx) < 7.0 + (y - 420) * 0.05:
				var bark := 0.75 + needle.get_noise_2d(x * 0.6, y * 3.0) * 0.25 + (0.15 if dx < -2.0 else -0.1)
				img.set_pixel(x, y, Color(0.3 * bark, 0.2 * bark, 0.13 * bark, 1.0))
				continue
			if y < 8 or y > 450:
				continue
			var down := (float(y) - 8.0) / 442.0
			var layers := 9.0
			var spread := (8.0 + down * 112.0)
			var droop := clampf(absf(dx) / maxf(spread, 1.0), 0.0, 1.0)
			var t := (float(y) - 8.0) / 442.0 * layers - pow(droop, 1.4) * 0.75 + edge.get_noise_2d(x * 2.0, 0.0) * 0.12
			var tier := fposmod(t, 1.0)
			var hw := spread * (0.45 + 0.55 * pow(tier, 0.6))
			hw += edge.get_noise_2d(x, y) * 16.0 + clump.get_noise_2d(x, y) * 10.0
			if absf(dx) > hw:
				continue
			var gap := clump.get_noise_2d(x * 1.7, y * 1.7)
			if gap < -0.42 and absf(dx) > hw * 0.45:
				continue
			var side := dx / maxf(hw, 1.0)
			var shade := 0.62 - side * 0.35 - (1.0 - tier) * 0.3 + needle.get_noise_2d(x, y) * 0.45 + gap * 0.3
			shade -= (1.0 - absf(side)) * 0.12
			var c := dark.lerp(mid, clampf(shade * 1.6, 0.0, 1.0))
			c = c.lerp(light, clampf(shade * 1.6 - 1.0, 0.0, 1.0))
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img

func _broadleaf() -> Image:
	# D-055: 256x512 deciduous tree: a crown of many small leaf clumps, each lit as a little sphere
	# from the upper left, darker deep inside the crown, gaps where the sky shows, a forked trunk.
	var w := 256
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var clumps: Array[Vector3] = []
	for i in 140:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf())
		clumps.append(Vector3(128.0 + cos(a) * r * 92.0, 190.0 + sin(a) * r * 140.0, _rng.randf_range(12.0, 24.0)))
	var leaf := _noise(71, 0.35, 2)
	var dark := Color(0.04, 0.14, 0.04)
	var mid := Color(0.13, 0.33, 0.09)
	var light := Color(0.45, 0.62, 0.2)
	var light_dir := Vector3(-0.55, -0.6, 0.6).normalized()
	for y in h:
		for x in w:
			var p := Vector2(x, y)
			var fx := float(x) - 128.0
			var trunk := absf(fx + (y - 500.0) * 0.02) < 9.0 - (500.0 - y) * 0.012 and y > 250 and y < 505
			var branch := (y > 240 and y < 340 and absf(fx + (y - 340.0) * 0.55) < 4.0) \
				or (y > 250 and y < 350 and absf(fx - (y - 350.0) * 0.45) < 4.0) \
				or (y > 200 and y < 300 and absf(fx - 4.0 + (y - 300.0) * 0.1) < 3.5)
			var best := -1.0
			var nrm := Vector3.ZERO
			var depth := 0.0
			for cl in clumps:
				var d := p.distance_to(Vector2(cl.x, cl.y))
				var rr := cl.z + leaf.get_noise_2d(x * 1.6, y * 1.6) * 9.0
				if d < rr:
					var q := 1.0 - d / rr
					if q > best:
						best = q
						var off := (p - Vector2(cl.x, cl.y)) / rr
						nrm = Vector3(off.x, off.y, sqrt(maxf(0.0, 1.0 - off.length_squared())))
						depth = Vector2(cl.x - 128.0, (cl.y - 190.0) * 0.66).length() / 92.0
			if best >= 0.0:
				var shade := nrm.dot(light_dir) * 0.5 + 0.38 + leaf.get_noise_2d(x * 2, y * 2) * 0.5
				shade -= (1.0 - minf(depth, 1.0)) * 0.15
				shade *= lerpf(1.0, 0.7, clampf((y - 120.0) / 220.0, 0.0, 1.0))
				var c := dark.lerp(mid, clampf(shade * 1.7, 0.0, 1.0))
				c = c.lerp(light, clampf(shade * 1.7 - 1.0, 0.0, 1.0))
				c.a = 1.0
				img.set_pixel(x, y, c)
			elif trunk or branch:
				var bark := 0.7 + leaf.get_noise_2d(x * 0.5, y * 2.5) * 0.2 + (0.25 if fx < -1.0 else 0.0)
				img.set_pixel(x, y, Color(0.3 * bark, 0.22 * bark, 0.15 * bark, 1.0))
	return img

func _shrub() -> Image:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(81, 0.2, 2)
	for y in 64:
		for x in 64:
			var p := Vector2((x - 32.0) / 30.0, (y - 44.0) / 22.0)
			var r := p.length() + n.get_noise_2d(x, y) * 0.3
			if r < 1.0 and y < 63:
				var shade := clampf(0.6 - p.x * 0.25 - p.y * 0.35 + n.get_noise_2d(x * 3, y * 3) * 0.4, 0.0, 1.0)
				var c := Color(0.3, 0.3, 0.16).lerp(Color(0.62, 0.6, 0.34), shade)
				c.a = 1.0
				img.set_pixel(x, y, c)
	return img


## Hydrangea hedge sprite (wider than tall): a dark green bush covered in round blue and violet
## flower heads, as along the roads of the Azores.
func _hydrangea() -> Image:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(83, 0.25, 2)
	for y in 32:
		for x in 64:
			var p := Vector2((x - 32.0) / 31.0, (y - 31.0) / 26.0)
			var r := Vector2(p.x, p.y * 1.0).length() + n.get_noise_2d(x, y) * 0.18
			if r < 1.0 and y < 31:
				var shade := clampf(0.5 - p.y * 0.4 + n.get_noise_2d(x * 3, y * 3) * 0.4, 0.0, 1.0)
				var c := Color(0.12, 0.26, 0.12).lerp(Color(0.28, 0.46, 0.22), shade)
				c.a = 1.0
				img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 83
	var colors := [Color(0.42, 0.56, 0.95), Color(0.58, 0.5, 0.92), Color(0.36, 0.48, 0.88), Color(0.72, 0.62, 0.95), Color(0.82, 0.86, 0.98)]
	for k in 34:
		var cx := rng.randf_range(6.0, 58.0)
		var cy := rng.randf_range(4.0, 22.0)
		var rad := rng.randf_range(2.5, 4.2)
		var col: Color = colors[rng.randi() % colors.size()]
		for y in range(int(cy - rad), int(cy + rad) + 1):
			for x in range(int(cx - rad), int(cx + rad) + 1):
				if x < 0 or y < 0 or x >= 64 or y >= 32 or img.get_pixel(x, y).a < 0.5:
					continue
				var d := Vector2(x - cx, y - cy).length() / rad
				if d < 1.0:
					var c: Color = col.lightened(0.25 * (1.0 - d)) if (x + y) % 3 != 0 else col.darkened(0.15)
					c.a = 1.0
					img.set_pixel(x, y, c)
	return img


func _cactus() -> Image:
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Column and arms as rounded capsules: [x0, y0, x1, y1, radius]
	var parts := [[32, 14, 32, 127, 7.0], [32, 70, 14, 70, 5.0], [14, 70, 14, 40, 5.0], [32, 58, 50, 58, 5.0], [50, 58, 50, 32, 5.0]]
	for y in 128:
		for x in 64:
			var p := Vector2(x, y)
			for part in parts:
				var a := Vector2(part[0], part[1])
				var b := Vector2(part[2], part[3])
				var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)
				var d := p.distance_to(a.lerp(b, t))
				var rad: float = part[4]
				if d < rad:
					var across := (p - a.lerp(b, t))
					var vert := absf(b.x - a.x) < 0.5
					var s := (across.x if vert else -across.y) / rad
					var rib := 0.85 + 0.15 * cos(s * PI * 3.0)
					var c := Color(0.22, 0.42, 0.2).lerp(Color(0.45, 0.66, 0.34), clampf(0.55 - s * 0.45, 0.0, 1.0)) * rib
					c.a = 1.0
					img.set_pixel(x, y, c)
					break
	return img


func _fence() -> Image:
	var img := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var wire := Color(0.72, 0.74, 0.76, 1.0)
	for y in 64:
		for x in 128:
			var a := posmod(x + y, 16)
			var b := posmod(x - y, 16)
			if a == 0 or b == 0 or y < 3:
				img.set_pixel(x, y, wire * (0.85 if y >= 3 else 1.0))
			if x < 3:
				img.set_pixel(x, y, Color(0.6, 0.62, 0.64, 1.0))
	return img


# --- sky panoramas (equirectangular: x = direction around, y = elevation +90° .. -90°) -------------

func _panorama(canyon: bool) -> Image:
	var w := 2048
	var h := 1024
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var zenith := Color(0.26, 0.24, 0.55) if canyon else Color(0.26, 0.46, 0.84)
	var horizon := Color(1.0, 0.62, 0.34) if canyon else Color(0.72, 0.82, 0.94)
	var ground := Color(0.7, 0.46, 0.3) if canyon else Color(0.28, 0.42, 0.2)
	var far_col := Color(0.6, 0.36, 0.38) if canyon else Color(0.5, 0.6, 0.7)
	var near_col := Color(0.42, 0.2, 0.16) if canyon else Color(0.1, 0.24, 0.12)
	var far_n := _noise(91 if canyon else 101, 1.0, 4)
	var near_n := _noise(92 if canyon else 102, 2.5, 3)
	var bump_n := _noise(93, 18.0, 2)
	var cloud_n := _noise(94 if canyon else 104, 1.0, 5)
	var sun_u := 0.75
	var sun_e := 5.0 if canyon else 40.0
	var far_h := PackedFloat32Array()
	var near_h := PackedFloat32Array()
	for x in w:
		var u := float(x) / w
		var fh: float
		if canyon:
			# Mesas: flat tops and steep sides.
			fh = 1.5 + 7.5 * smoothstep(0.48, 0.53, _ring(far_n, u, 0.0, 1.6)) + _ring(bump_n, u, 3.0, 0.3) * 0.4
		else:
			fh = 3.0 + 9.0 * _ring(far_n, u, 0.0, 1.4)
		far_h.append(fh)
		var nh := (0.6 if canyon else 1.4) + (1.8 if canyon else 3.0) * _ring(near_n, u, 5.0, 1.2)
		if not canyon:
			nh += absf(_ring(bump_n, u, 9.0, 1.0) - 0.5) * 2.2
		near_h.append(nh)
	for y in h:
		var e := (0.5 - (float(y) + 0.5) / h) * 180.0
		for x in w:
			var u := float(x) / w
			var c: Color
			if e < 0.0:
				c = ground.lerp(ground.darkened(0.4), clampf(-e / 30.0, 0.0, 1.0))
				c = c.lerp(horizon, clampf(1.0 + e / 1.5, 0.0, 1.0) * 0.5)
			else:
				var t := clampf(e / 70.0, 0.0, 1.0)
				c = horizon.lerp(zenith, pow(t, 0.42))
				# Sun glow.
				var du := minf(absf(u - sun_u), 1.0 - absf(u - sun_u)) * 360.0
				var ang := sqrt(du * du + (e - sun_e) * (e - sun_e))
				var glow := exp(-ang * ang / (2.0 * 9.0 * 9.0))
				var sun_col := Color(1.0, 0.85, 0.55) if canyon else Color(1.0, 0.98, 0.9)
				c = c.lerp(sun_col, glow * (0.8 if canyon else 0.35))
				if ang < (3.5 if canyon else 2.5):
					c = sun_col.lightened(0.3)
				# Clouds: wispy, stretched horizontally, thinning towards the horizon and the zenith.
				if e > 1.5 and e < 55.0:
					var cn := _ring(cloud_n, u, e * 0.05, 2.2)
					var mask := smoothstep(0.56, 0.72, cn) * smoothstep(1.5, 8.0, e) * (1.0 - smoothstep(30.0, 55.0, e))
					if mask > 0.0:
						var cloud := Color(1.0, 0.8, 0.7) if canyon else Color(0.97, 0.97, 0.98)
						var under := cloud.darkened(0.18)
						c = c.lerp(cloud.lerp(under, clampf((0.72 - cn) * 4.0, 0.0, 1.0)), mask * 0.9)
				# Distant ranges then the near tree line / ridge.
				var fh := far_h[x]
				if e < fh:
					var haze := 0.35 + 0.3 * (1.0 - e / fh)
					c = far_col.lerp(horizon, haze)
					if canyon and e > fh - 0.6:
						c = c.lightened(0.15)
				var nh := near_h[x]
				if e < nh:
					var tex := _ring(bump_n, u, e * 2.0, 4.0)
					c = near_col * (0.8 + tex * 0.4)
					c = c.lerp(horizon, 0.12)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


# --- scenery strips: flat painted images that fake depth along the circuit ------------------------

## A band of forest, tileable left to right: a ragged canopy line on top, round clumps of foliage
## shaded light above and dark below, darkest at the base where trunks show.
func _tree_wall() -> Image:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var top := _noise(71, 1.0, 3)
	var spikes := _noise(72, 1.0, 1)
	var leaf := _noise(73, 0.18, 3)
	var dark := Color(0.04, 0.12, 0.07)
	var mid := Color(0.12, 0.3, 0.14)
	var light := Color(0.3, 0.46, 0.22)
	var canopy := PackedFloat32Array()
	for x in w:
		var u := float(x) / w
		var c := 14.0 + 30.0 * _ring(top, u, 0.0, 1.6) + 22.0 * pow(_ring(spikes, u, 7.0, 5.0), 3.0)
		canopy.append(c)
	for y in h:
		for x in w:
			var c0 := canopy[x]
			if y < int(c0):
				continue
			var u := float(x) / w
			var depth := (float(y) - c0) / maxf(h - c0, 1.0)
			var clump := _ring(leaf, u, float(y) * 0.15, 6.0)
			var above := _ring(leaf, u, float(y - 3) * 0.15, 6.0)
			var shade := 0.8 - depth * 0.6 + (clump - 0.5) * 0.8 + (clump - above) * 2.5
			if y < c0 + 4.0:
				shade += 0.15
			var col := dark.lerp(mid, clampf(shade * 1.4, 0.0, 1.0)).lerp(light, clampf((shade - 0.6) * 2.0, 0.0, 1.0))
			if y > h - 14 and posmod(x * 7 + int(clump * 40.0), 23) < 2:
				col = Color(0.16, 0.11, 0.07)
			col.a = 1.0
			img.set_pixel(x, y, col)
	return img


## Spectators on a grandstand, tileable both ways: rows of seated people (heads and shirts in many
## colours) with the odd empty seat, as the dense colourful noise of 90s crowd textures.
func _crowd() -> Image:
	# D-055: 512x512 grandstand crowd: rows of seated spectators with round heads, hair, shirts with
	# a lit and a shaded side, some standing or waving, a few flags, seat steps between rows.
	var w := 512
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var seat := Color(0.3, 0.31, 0.34, 1.0)
	img.fill(seat)
	var shirts := [Color(0.75, 0.12, 0.1), Color(0.12, 0.25, 0.6), Color(0.88, 0.88, 0.84), Color(0.85, 0.7, 0.15),
		Color(0.15, 0.45, 0.25), Color(0.1, 0.1, 0.12), Color(0.55, 0.2, 0.55), Color(0.9, 0.45, 0.1), Color(0.4, 0.6, 0.8),
		Color(0.95, 0.95, 0.95), Color(0.2, 0.2, 0.45), Color(0.65, 0.1, 0.2)]
	var skins := [Color(0.92, 0.74, 0.6), Color(0.78, 0.56, 0.4), Color(0.5, 0.33, 0.22), Color(0.95, 0.8, 0.68)]
	var hairs := [Color(0.08, 0.06, 0.05), Color(0.32, 0.2, 0.1), Color(0.75, 0.6, 0.3), Color(0.2, 0.2, 0.2), Color(0.85, 0.85, 0.82)]
	var row_h := 32
	for row in h / row_h:
		var y0 := row * row_h
		for x in w:
			for k in 4:
				img.set_pixel(x, y0 + row_h - 1 - k, seat.darkened(0.2 + k * 0.1))
		var x := _rng.randi_range(0, 6)
		while x < w:
			var pw := _rng.randi_range(11, 14)
			if _rng.randf() < 0.08:
				x += pw
				continue
			var shirt: Color = shirts[_rng.randi() % shirts.size()]
			var skin: Color = skins[_rng.randi() % skins.size()]
			var hair: Color = hairs[_rng.randi() % hairs.size()]
			var stand := 4 if _rng.randf() < 0.15 else 0
			var lift := _rng.randi_range(0, 2) + stand
			var cxp := float(pw) * 0.5
			var hy := float(y0 + 9 - lift)
			for dx in pw:
				var px := posmod(x + dx, w)
				var u := (float(dx) + 0.5 - cxp) / cxp
				# Torso with shoulders.
				var top := y0 + 15 - lift + int(absf(u) * 2.0)
				for yy in range(top, y0 + row_h - 4):
					if yy < 0:
						continue
					var sh := 1.05 - (u + 1.0) * 0.18 - float(yy - top) * 0.012
					img.set_pixel(px, yy, shirt * sh)
				# Head.
				for yy in range(int(hy) - 5, int(hy) + 6):
					var hv := (float(yy) - hy) / 5.0
					var hu := (float(dx) + 0.5 - cxp) / 4.2
					if yy >= 0 and hu * hu + hv * hv < 1.0:
						var c: Color = skin * (1.05 - (hu + 1.0) * 0.12)
						if hv < -0.2 - hu * 0.2:
							c = hair
						img.set_pixel(px, yy, c)
			if _rng.randf() < 0.1:
				var ax := posmod(x + (pw if _rng.randf() < 0.5 else -2), w)
				for yy in range(y0 + 2 - lift, y0 + 16 - lift):
					for k in 2:
						img.set_pixel(posmod(ax + k, w), maxi(yy, 0), skin)
				if _rng.randf() < 0.5:
					var flag: Color = shirts[_rng.randi() % shirts.size()]
					for fy in 8:
						for fx in 12:
							img.set_pixel(posmod(ax + 2 + fx, w), maxi(y0 + 2 - lift + fy, 0), flag * (0.9 + 0.1 * sin(fx * 0.8)))
			x += pw + _rng.randi_range(0, 2)
	return img

## Steel lattice for the grandstand supports, tileable: two posts and crossed braces, transparent
## in between.
func _truss() -> Image:
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var steel := Color(0.5, 0.52, 0.55, 1.0)
	for y in s:
		for x in s:
			var post := x < 4 or x >= s - 4
			var rail := y < 3 or (y >= s / 2 - 1 and y < s / 2 + 1)
			var brace := absi(x - y) < 2 or absi(x - (s - 1 - y)) < 2
			if post or rail or brace:
				var c := steel * (1.1 if post and x % 4 == 0 else (0.8 if brace else 1.0))
				c.a = 1.0
				img.set_pixel(x, y, c)
	return img


## Pit building front, tileable left to right: concrete parapet, a band of tinted windows, a stripe,
## then garage bays (some shutters down, some open onto a dark garage).
func _pit_facade() -> Image:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var concrete := Color(0.62, 0.62, 0.6, 1.0)
	var grain := _noise(81, 0.3, 2)
	for y in h:
		for x in w:
			var c := concrete * (0.92 + grain.get_noise_2d(x, y) * 0.1)
			c.a = 1.0
			if y >= 18 and y < 52:
				var pane := posmod(x, 32)
				if pane >= 2 and y >= 20 and y < 50:
					var glass := Color(0.12, 0.17, 0.24).lerp(Color(0.45, 0.55, 0.65), clampf(1.0 - absf(float(pane - y + 20) - 8.0) / 10.0, 0.0, 1.0) * 0.6)
					c = glass
					c.a = 1.0
				else:
					c = Color(0.25, 0.26, 0.28, 1.0)
			elif y >= 54 and y < 59:
				c = Color(0.55, 0.12, 0.1, 1.0)
			elif y >= 64 and y < 124:
				var bay := posmod(x, 64)
				var open := (x / 64) % 2 == 1
				if bay >= 5 and bay < 59 and y >= 68:
					if open:
						c = Color(0.06, 0.06, 0.07, 1.0).lerp(Color(0.18, 0.18, 0.2, 1.0), float(y - 68) / 56.0 * 0.4)
					else:
						c = Color(0.5, 0.52, 0.55, 1.0) * (0.85 if posmod(y, 4) == 0 else 1.0)
						c.a = 1.0
			elif y >= 124:
				c = Color(0.2, 0.2, 0.21, 1.0)
			img.set_pixel(x, y, c)
	return img


## Painted canyon cliffs for the far backdrop strips: stepped mesa tops, sandstone strata, vertical
## cracks and a pale scree slope at the foot. Tiles horizontally; transparent sky above the tops.
func _cliff_wall() -> Image:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var top := _noise(81, 1.0, 2)
	var jag := _noise(82, 1.0, 1)
	var warp := _noise(83, 0.08, 2)
	var crack := _noise(84, 1.0, 1)
	var fine := _noise(85, 0.4, 2)
	var bands := [Color(0.62, 0.32, 0.19), Color(0.76, 0.46, 0.29), Color(0.56, 0.27, 0.17), Color(0.82, 0.56, 0.37), Color(0.68, 0.38, 0.23)]
	var scree := Color(0.74, 0.6, 0.48)
	# Broad plateaus: blocks 26-60 px wide at differing heights (never thin spires), joined by
	# sloped shoulders from a box blur. Own random stream so the other textures stay unchanged.
	var rng := RandomNumberGenerator.new()
	rng.seed = 86
	var heights := [60.0, 44.0, 28.0, 14.0]
	var block := PackedFloat32Array()
	block.resize(w)
	var x0 := 0
	var last := -1
	while x0 < w:
		var len := rng.randi_range(26, 60)
		if w - (x0 + len) < 26:
			len = w - x0
		var pick := rng.randi_range(0, heights.size() - 1)
		while pick == last:
			pick = rng.randi_range(0, heights.size() - 1)
		last = pick
		for k in range(x0, mini(x0 + len, w)):
			block[k] = heights[pick]
		x0 += len
	var tops := PackedFloat32Array()
	for x in w:
		var sum := 0.0
		for o in range(-7, 8):
			sum += block[posmod(x + o, w)]
		tops.append(sum / 15.0 + (_ring(jag, float(x) / w, 3.0, 1.5) - 0.5) * 2.0)
	for y in h:
		for x in w:
			var t0 := tops[x]
			if y < int(t0):
				continue
			var u := float(x) / w
			var depth := (float(y) - t0) / maxf(h - t0, 1.0)
			var s := fposmod(float(y) / 16.0 + (_ring(warp, u, float(y) * 0.05, 4.0) - 0.5) * 1.2, 5.0)
			var i := int(s)
			var c: Color = bands[i].lerp(bands[(i + 1) % 5], smoothstep(0.7, 1.0, s - i))
			c *= 1.08 - depth * 0.38 + (_ring(fine, u, float(y) * 0.4, 20.0) - 0.5) * 0.25
			if y < t0 + 3.0:
				c = c.lightened(0.18)
			var cu := u + (_ring(warp, u, float(y) * 0.3, 3.0) - 0.5) * 0.02
			var cv := _ring(crack, cu, float(y) * 0.02, 10.0)
			if cv < 0.24 and y > t0 + 5.0 and _ring(fine, u, float(y) * 0.05, 8.0) > 0.42:
				c = c.darkened(0.12 + (0.24 - cv) * 1.2)
			var foot := float(h - y) / 22.0 + (_ring(jag, u, 11.0, 6.0) - 0.5) * 0.6
			if foot < 1.0:
				c = c.lerp(scree * (0.9 + _ring(fine, u, float(y), 30.0) * 0.2), clampf(1.0 - foot, 0.0, 1.0))
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


# --- new locations (coast, alpine, city) -----------------------------------------------------------

## A palm tree sprite: a gently curved, ringed trunk and a crown of drooping fronds.
func _palm() -> Image:
	var img := Image.create(128, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bark := _noise(201, 0.3, 1)
	for y in range(70, 256):
		var t := (256.0 - y) / 186.0
		var cx := 64.0 + sin(t * 1.6) * 16.0
		var hw := 5.0 - t * 1.5
		for x in 128:
			var dx := float(x) - cx
			if absf(dx) > hw:
				continue
			var ring := 0.85 + 0.15 * float(int(y / 5) % 2)
			var c := Color(0.5, 0.38, 0.24) * (ring * (0.85 - dx / hw * 0.2) + bark.get_noise_2d(x, y) * 0.1)
			c.a = 1.0
			img.set_pixel(x, y, c)
	var top := Vector2(64.0 + sin(1.6) * 16.0, 70.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for f in 9:
		var ang := -PI * 0.5 + (f - 4) * 0.42 + rng.randf_range(-0.1, 0.1)
		var length := rng.randf_range(44.0, 60.0)
		var droop := rng.randf_range(0.9, 1.5)
		var steps := 60
		for k in steps:
			var t := float(k) / steps
			var dir := Vector2(cos(ang), sin(ang))
			var p := top + dir * length * t + Vector2(0, droop * 40.0 * t * t)
			var width := (1.0 - t) * 7.0 + 1.0
			var shade := 0.7 + 0.3 * (1.0 - t) - (0.15 if f % 2 == 0 else 0.0)
			for o in range(-int(width), int(width) + 1):
				var q := p + Vector2(-dir.y, dir.x) * o
				var qx := int(q.x)
				var qy := int(q.y)
				if qx < 0 or qx >= 128 or qy < 0 or qy >= 256:
					continue
				var leaf := 0.85 if absi(o) % 3 == 0 else 1.0
				var c := Color(0.16, 0.42, 0.16).lerp(Color(0.32, 0.56, 0.22), shade - 0.5) * leaf
				c.a = 1.0
				img.set_pixel(qx, qy, c)
	return img


## Snowy mountain peaks, tileable left to right: big faceted triangles in two rock tones with
## white caps, distant blue-grey ones behind; transparent sky.
func _mountain_wall() -> Image:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 211
	var fine := _noise(212, 0.5, 2)
	for layer in 2:
		var far := layer == 0
		var x0 := rng.randf_range(0.0, 40.0)
		var peaks: Array = []
		var x := x0
		while x < w + x0:
			var half := rng.randf_range(34.0, 60.0) if far else rng.randf_range(26.0, 46.0)
			var top := rng.randf_range(6.0, 28.0) if far else rng.randf_range(26.0, 52.0)
			peaks.append([x, half, top])
			x += half * rng.randf_range(1.0, 1.5)
		for y in h:
			for px in w:
				var best := INF
				var lean := 0.0
				var peak_top := 0.0
				for pk in peaks:
					for wrap in [-w, 0, w]:
						var dx: float = float(px) - (pk[0] + wrap)
						if absf(dx) > pk[1]:
							continue
						var surface: float = pk[2] + absf(dx) / pk[1] * (h - pk[2])
						if surface < best:
							best = surface
							lean = signf(dx)
							peak_top = pk[2]
				if y < best:
					continue
				var depth := (float(y) - peak_top) / maxf(h - peak_top, 1.0)
				var c: Color
				if far:
					c = Color(0.52, 0.58, 0.7) if lean < 0.0 else Color(0.44, 0.5, 0.62)
					if depth < 0.22:
						c = Color(0.86, 0.9, 0.96) if lean < 0.0 else Color(0.74, 0.8, 0.9)
				else:
					c = Color(0.44, 0.44, 0.46) if lean < 0.0 else Color(0.32, 0.32, 0.35)
					c *= 0.92 + fine.get_noise_2d(px, y) * 0.12
					var snow := 0.3 + fine.get_noise_2d(px * 0.7, 40.0) * 0.08
					if depth < snow:
						c = Color(0.95, 0.96, 0.98) if lean < 0.0 else Color(0.8, 0.84, 0.9)
					elif depth > 0.8:
						c = c.lerp(Color(0.2, 0.3, 0.18), (depth - 0.8) * 4.0)
				c.a = 1.0
				img.set_pixel(px, y, c)
	return img


## Office tower facade tile at night: dark concrete, a grid of windows, most lit warm or cool.
func _facade() -> Image:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 221
	img.fill(Color(0.1, 0.1, 0.13))
	for row in 8:
		for col in 8:
			var r := rng.randf()
			var c := Color(0.04, 0.05, 0.08)
			if r < 0.42:
				c = Color(1.0, 0.82, 0.5) * rng.randf_range(0.75, 1.0)
			elif r < 0.62:
				c = Color(0.72, 0.86, 1.0) * rng.randf_range(0.7, 0.95)
			for y in range(row * 8 + 2, row * 8 + 7):
				for x in range(col * 8 + 2, col * 8 + 7):
					var cc := c
					if y == row * 8 + 2:
						cc = c.darkened(0.25)
					cc.a = 1.0
					img.set_pixel(x, y, cc)
	return img


## Night skyline strip, tileable: towers of varied height and width with lit windows and a few
## red aircraft lights, transparent sky above.
func _skyline() -> Image:
	var w := 512
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 231
	for layer in 2:
		var x := 0
		while x < w:
			var bw := rng.randi_range(14, 40)
			if w - (x + bw) < 14:
				bw = w - x
			var top := rng.randi_range(10, 70) if layer == 0 else rng.randi_range(50, 100)
			var body := Color(0.08, 0.08, 0.14) if layer == 0 else Color(0.05, 0.05, 0.09)
			for y in range(top, h):
				for px in range(x, mini(x + bw, w)):
					var c := body
					var lx := (px - x) % 4
					var ly := (y - top) % 5
					if px > x and px < x + bw - 1 and lx == 1 and ly == 2 and rng.randf() < 0.5:
						c = Color(1.0, 0.85, 0.55) if rng.randf() < 0.7 else Color(0.7, 0.85, 1.0)
						c *= 0.65 if layer == 0 else 0.9
					c.a = 1.0
					img.set_pixel(px, y, c)
			if layer == 0 and top < 30 and bw > 4:
				var lamp := Color(1.0, 0.2, 0.15)
				img.set_pixel(x + bw / 2, top - 1, lamp)
			x += bw
	return img


## Grey mountain rock (alpine and coast landforms and tunnels): blotchy granite with cracks.
func _granite() -> Image:
	var s := Vector2i(128, 128) * S
	var blotch := _tile(251, s, 0.06 / S, 3)
	var fine := _tile(252, s, 0.4, 2)
	var crack := _tile(253, s, 0.12 / S, 1)
	var img := Image.create(s.x, s.y, false, Image.FORMAT_RGBA8)
	for y in s.y:
		for x in s.x:
			var c := Color(0.62, 0.62, 0.64).lerp(Color(0.85, 0.85, 0.86), _v(blotch, x, y))
			c *= 0.85 + _v(fine, x, y) * 0.25
			if absf(_v(crack, x, y) - 0.5) < 0.025:
				c = c.darkened(0.35)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Night panorama for the city's car reflections: dark sky, a glowing horizon and bands of lit
## windows.
func _night_panorama() -> Image:
	var w := 1024
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 241
	for y in h:
		var e := (0.5 - (float(y) + 0.5) / h) * 180.0
		for x in w:
			var c: Color
			if e < 0.0:
				c = Color(0.05, 0.05, 0.08)
			else:
				c = Color(0.28, 0.12, 0.3).lerp(Color(0.02, 0.02, 0.07), clampf(e / 30.0, 0.0, 1.0))
				if e < 9.0 and rng.randf() < 0.06:
					c = Color(1.0, 0.8, 0.5) if rng.randf() < 0.6 else Color(0.5, 0.9, 1.0)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Evening panorama: an orange-to-violet sky with a low sun glow at u = 0.75, dark headlands on the
## horizon and a sea that catches a streak of sunlight.
## Sunset panorama with the sun `sun_e` degrees up at u = 0.75 (azimuth 95° in track data).
## canyon = desert version: flat-topped mesa silhouettes and dusty ground below the horizon.
func _sunset_panorama(sun_e: float, canyon: bool) -> Image:
	var w := 1024
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var hills := _noise(735 if canyon else 733, 3.0, 3)
	var waves := _noise(734, 40.0, 2)
	var sun_u := 0.75
	var lift := clampf((sun_e - 4.0) / 16.0, 0.0, 1.0)
	for y in h:
		var e := (0.5 - (float(y) + 0.5) / h) * 180.0
		for x in w:
			var u := float(x) / w
			var du := absf(u - sun_u)
			du = minf(du, 1.0 - du)
			var c: Color
			var ridge := 1.5 + maxf(_ring(hills, u, 0.0, 1.0), 0.0) * 9.0 * (1.0 if du > 0.12 else du / 0.12)
			if canyon:
				var n := maxf(_ring(hills, u, 0.0, 1.0) - 0.42, 0.0)
				ridge = 1.0 + snappedf(n, 0.05) * 50.0
			if e >= 0.0:
				c = Color(1.0, 0.56, 0.26).lerp(Color(0.85, 0.36, 0.42), clampf(e / 14.0, 0.0, 1.0))
				c = c.lerp(Color(0.2, 0.17, 0.42), clampf((e - 12.0) / 50.0, 0.0, 1.0))
				if canyon:
					c = c.lerp(Color(0.95, 0.3, 0.2), 0.25 * clampf(1.0 - e / 30.0, 0.0, 1.0))
				c = c.lerp(Color(0.98, 0.78, 0.6) if e < 20.0 else Color(0.38, 0.4, 0.68), lift * 0.35)
				var glow := exp(-pow(du * 9.0, 2.0) - pow((e - sun_e * 0.6) / 18.0, 2.0))
				c = c.lerp(Color(1.0, 0.9, 0.6), glow * 0.8)
				if du * 360.0 < 4.0 and absf(e - sun_e) < 4.0:
					c = Color(1.0, 0.95, 0.75)
				if e < ridge:
					c = Color(0.16, 0.1, 0.16).lerp(Color(0.3, 0.16, 0.18), clampf(1.0 - du * 3.0, 0.0, 1.0))
					if canyon:
						c = Color(0.28, 0.12, 0.12).lerp(Color(0.5, 0.22, 0.16), clampf(1.0 - du * 3.0, 0.0, 1.0))
			elif canyon:
				var depth := clampf(-e / 40.0, 0.0, 1.0)
				c = Color(0.56, 0.3, 0.22).lerp(Color(0.24, 0.14, 0.14), depth)
			else:
				var depth := clampf(-e / 40.0, 0.0, 1.0)
				c = Color(0.36, 0.24, 0.32).lerp(Color(0.1, 0.1, 0.22), depth)
				var streak := exp(-pow(du * 30.0 / (0.3 + depth), 2.0)) * (0.6 + 0.4 * waves.get_noise_2d(x, y))
				c = c.lerp(Color(1.0, 0.7, 0.35), clampf(streak, 0.0, 1.0) * 0.8)
			c.a = 1.0
			img.set_pixel(x, y, c)
	_dither(img)
	return img


## Rainy-day panorama: low grey cloud deck with darker rolls, misty wooded hills, wet dark ground.
func _overcast_panorama() -> Image:
	var w := 1024
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var clouds := _noise(811, 2.2, 4)
	var hills := _noise(812, 3.0, 3)
	for y in h:
		var e := (0.5 - (float(y) + 0.5) / h) * 180.0
		for x in w:
			var u := float(x) / w
			var c: Color
			var ridge := 1.0 + _ring(hills, u, 0.0, 1.0) * 7.0
			if e >= 0.0:
				var roll := _ring(clouds, u, e * 0.05, 1.4)
				c = Color(0.62, 0.64, 0.67).lerp(Color(0.42, 0.44, 0.48), clampf(e / 50.0, 0.0, 1.0))
				c = c.lerp(Color(0.32, 0.34, 0.37), clampf((roll - 0.5) * 2.2, 0.0, 1.0) * 0.7)
				if e < ridge:
					c = Color(0.28, 0.33, 0.3).lerp(Color(0.5, 0.53, 0.55), clampf(1.0 - (ridge - e) / 6.0, 0.0, 1.0) * 0.6)
			else:
				var depth := clampf(-e / 40.0, 0.0, 1.0)
				c = Color(0.3, 0.33, 0.32).lerp(Color(0.14, 0.16, 0.16), depth)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Cobbled street (tiles every 1.5 m when used at road_tile 1.5): rows of rounded grey-brown setts
## of varied tone, offset every other row, with dark joints.
func _cobbles() -> Image:
	var w := 32
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var grain := _noise(915, 0.4, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 915
	var tones: Array[float] = []
	for k in 64:
		tones.append(rng.randf_range(0.78, 1.08))
	for y in h:
		var row := y / 8
		var off := 4 if row % 2 == 1 else 0
		for x in w:
			var col := ((x + off) % w) / 8
			var lx := float((x + off) % 8) - 3.5
			var ly := float(y % 8) - 3.5
			var r := maxf(absf(lx), absf(ly)) + 0.35 * minf(absf(lx), absf(ly))
			var t := tones[(row * 4 + col) % 64]
			var c := Color(0.5, 0.47, 0.42) * t * (0.92 + grain.get_noise_2d(x, y) * 0.1)
			if r > 3.4:
				c = Color(0.33, 0.31, 0.28)
			elif r > 2.8:
				c = c.darkened(0.12)
			elif lx + ly < -2.5:
				c = c.lightened(0.1)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Old-town house wall tile (one window per tile): pale stucco with grain, a dark window with a
## stone sill and wooden shutters either side. Light enough to be tinted per house.
func _town_facade() -> Image:
	var w := 32
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var grain := _noise(735, 0.3, 2)
	for y in h:
		for x in w:
			var c := Color(0.93, 0.91, 0.86) * (0.92 + 0.08 * grain.get_noise_2d(x, y))
			if x >= 12 and x < 20 and y >= 8 and y < 22:
				c = Color(0.12, 0.13, 0.15)
				if x == 15 or x == 16 or y == 14:
					c = Color(0.45, 0.42, 0.38)
			elif (x >= 7 and x < 12 or x >= 20 and x < 25) and y >= 8 and y < 22:
				c = Color(0.36, 0.42, 0.3) if y % 3 != 0 else Color(0.26, 0.3, 0.22)
			elif x >= 11 and x < 21 and y >= 22 and y < 24:
				c = Color(0.82, 0.8, 0.75)
			c.a = 1.0
			img.set_pixel(x, y, c)
	_dither(img)
	return img


## Old stone street: big worn paving slabs of uneven size (wrapping Voronoi cells), smooth from
## centuries of wheels, faint joints and mottled grey-ochre weathering. One tile = a few metres.
func _stone_paving() -> Image:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var mottle := _noise(4243, 0.04, 3)
	var grain := _noise(4244, 0.5, 2)
	var row_h := 8
	var rows := h / row_h
	# Each row of slabs: cut points along x (wrapping), a random tone per slab.
	var cuts: Array = []
	var tones: Array = []
	for r in rows:
		var xs: Array[int] = []
		var x0 := rng.randi_range(0, 11)
		var x := x0
		while x < x0 + w - 10:
			xs.append(x % w)
			x += rng.randi_range(11, 18)
		cuts.append(xs)
		var t: Array[float] = []
		for k in xs.size():
			t.append(rng.randf_range(0.88, 1.1))
		tones.append(t)
	for y in h:
		var r := y / row_h
		var yin := y % row_h
		var xs: Array[int] = cuts[r]
		for x in w:
			var slab := xs.size() - 1
			var joint := yin == 0
			var near_edge := yin == 1 or yin == row_h - 1
			for k in xs.size():
				if x >= xs[k]:
					slab = k
				if x == xs[k]:
					joint = true
				elif x == (xs[k] + 1) % w or x == (xs[k] - 1 + w) % w:
					near_edge = true
			var m := mottle.get_noise_2d(x, y)
			var base := Color(0.5, 0.5, 0.51).lerp(Color(0.58, 0.57, 0.55), 0.5 + m * 0.5)
			var c: Color = base * tones[r][slab] * (0.96 + grain.get_noise_2d(x, y) * 0.06)
			if joint:
				c = c.darkened(0.28)
			elif near_edge:
				c = c.darkened(0.08)
			else:
				var crack := absf(grain.get_noise_2d(x * 0.35 + 40.0, y * 0.35))
				if crack < 0.012:
					c = c.darkened(0.18)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Medieval house wall tile: courses of rough stone blocks in mortar, a small deep window with a
## stone arch and a weathered wooden shutter. Light enough to be tinted per house.
func _old_facade() -> Image:
	var w := 32
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	var grain := _noise(5152, 0.35, 2)
	var tones: Array[float] = []
	for k in 128:
		tones.append(rng.randf_range(0.8, 1.08))
	for y in h:
		var course := y / 4
		var off := (course * 3) % 7
		for x in w:
			var block := ((x + off) % w) / 6
			var lx := (x + off) % 6
			var ly := y % 4
			var t := tones[(course * 7 + block) % 128]
			var c := Color(0.86, 0.82, 0.74) * t * (0.93 + grain.get_noise_2d(x, y) * 0.07)
			if ly == 0 or lx == 0:
				c = Color(0.66, 0.63, 0.57)
			# Window with a round arch head.
			var wx := float(x) - 15.5
			var in_win := absf(wx) < 3.5 and y >= 11 and y < 24 and (y >= 14 or wx * wx + (y - 14.0) * (y - 14.0) < 12.5)
			var arch := absf(wx) < 4.6 and y >= 9 and y < 15 and wx * wx + (y - 14.0) * (y - 14.0) < 21.0
			if in_win:
				c = Color(0.1, 0.09, 0.09)
				if y >= 16 and absf(wx) > 1.2:
					c = Color(0.36, 0.25, 0.16) if (x + y) % 3 != 0 else Color(0.28, 0.19, 0.12)
			elif arch:
				c = Color(0.74, 0.7, 0.62)
			elif absf(wx) < 4.5 and y >= 24 and y < 26:
				c = Color(0.76, 0.72, 0.64)
			c.a = 1.0
			img.set_pixel(x, y, c)
	return img


## Terracotta roof tiles: rows of half-round tiles with shaded gaps.
func _roof_tiles() -> Image:
	var w := 32
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var tone := _noise(736, 0.2, 2)
	for y in h:
		for x in w:
			var u := fposmod(x, 8.0) / 8.0
			var v := fposmod(y, 8.0) / 8.0
			var shade := 0.7 + 0.3 * sin(u * PI)
			if v > 0.82:
				shade *= 0.6
			var c := Color(0.74, 0.36, 0.2) * shade * (0.9 + 0.1 * tone.get_noise_2d(x * 3.0, y * 3.0))
			c.a = 1.0
			img.set_pixel(x, y, c)
	_dither(img)
	return img
