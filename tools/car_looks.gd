extends RefCounted
## Per-car painted details for lofted bodies (tools/generate_car_texture.gd paints them).
## Each car is our own drawing of its real mid-90s counterpart's face: lamps, grilles, intakes, vents,
## plates and shut lines. No real badges: emblems are plain chrome shapes.
##
## A detail is a flat shape in one plane of car space (x is the distance from the centreline unless
## "signed"): "pl" = "xy" (seen from the front or rear), "zx" (from above) or "zy" (from the side).
## Shape: "r" [a0, a1, b0, b1] rectangle, "e" [ca, cb, ra, rb] ellipse or "p" [a0, b0, a1, b1, ...]
## polygon. "k" [lo, hi] limits the third axis (xy shapes default to the nose, or the tail with
## "end": "r"). "f" fill, "rim" edge width drawn in "rf", "on" views (s side, t top, f front, r rear).
## The first detail that contains a point wins. Look keys: door2 (rear door edge of a four-door),
## pillars [[z at the belt, lean, half width]], cpillar [z at the belt, lean], roof ("", fabric,
## black, targa), fuel [z, y] or [], seam heights, tone_y (two-tone livery line).


static func get_look(car: String) -> Dictionary:
	match car:
		"chevrolay_camarro":
			return _camarro()
		"chevrolay_nomado":
			return _nomado()
		"chevrolay_stingrey":
			return _stingrey()
		"dodgy_viperion":
			return _viperion()
		"fjord_escapade":
			return _escapade()
		"fjord_mustanger":
			return _mustanger()
		"hondo_civvy":
			return _civvy()
		"hondo_prelyde":
			return _prelyde()
		"lotos_elisa":
			return _elisa()
		"mazdo_breeze":
			return _breeze()
		"mazdo_familio":
			return _familio()
		"mazdo_rotora":
			return _rotora()
		"mitsubashi_eclipso":
			return _eclipso()
		"mitsubashi_lancet":
			return _lancet()
		"nissun_300zr":
			return _z300()
		"nissun_sylva":
			return _sylva()
		"peugeut_360":
			return _p306()
		"placeholder_coupe":
			return _celibra()
		"subaro_impressor":
			return _impressor()
		"toyoda_sprintr":
			return _sprintr()
		"toyoda_supremo":
			return _supremo()
		"hondo_nxr":
			return _nxr()
		"mitsubashi_gusto":
			return _gusto()
		"toyoda_mister":
			return _mister()
		"tvx_gryphon":
			return _gryphon()
		"ashton_dv7":
			return _dv7()
		"toyoda_chazer":
			return _chazer()
	return {}


# --- shape helpers -----------------------------------------------------------------------------------

static func _d(pl: String, key: String, shape: Array, f: String, o: Dictionary, end: String = "") -> Dictionary:
	var d := {"pl": pl, key: shape, "f": f}
	if end != "":
		d["end"] = end
	d.merge(o, true)
	return d


static func fr(r: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("xy", "r", r, f, o)


static func fe(e: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("xy", "e", e, f, o)


static func fp(p: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("xy", "p", p, f, o)


static func rr(r: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("xy", "r", r, f, o, "r")


static func re(e: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("xy", "e", e, f, o, "r")


static func rp(p: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("xy", "p", p, f, o, "r")


static func trect(r: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("zx", "r", r, f, o)


static func tp(p: Array, f: String, o: Dictionary = {}) -> Dictionary:
	return _d("zx", "p", p, f, o)


static func sr(r: Array, f: String, o: Dictionary = {}) -> Dictionary:
	var d := _d("zy", "r", r, f, o)
	if not d.has("on"):
		d["on"] = "s"
	return d


static func sp(p: Array, f: String, o: Dictionary = {}) -> Dictionary:
	var d := _d("zy", "p", p, f, o)
	if not d.has("on"):
		d["on"] = "s"
	return d


## A small chrome diamond badge centred on the car at height y (front or rear).
static func badge(y: float, s: float = 0.03, end: String = "") -> Dictionary:
	return _d("xy", "p", [0.0, y + s * 0.75, s, y, 0.0, y - s * 0.75], "chrome", {}, end)


## Front and rear plates centred at height y.
static func fplate(y: float) -> Dictionary:
	return fr([0.0, 0.15, y - 0.032, y + 0.032], "plate", {"rim": 0.006, "rf": "dark"})


static func rplate(y: float) -> Dictionary:
	return rr([0.0, 0.16, y - 0.05, y + 0.05], "plate", {"rim": 0.006, "rf": "dark"})


static func markers(zf: float, yf: float, zr: float, yr: float) -> Array:
	return [sr([zf - 0.05, zf + 0.05, yf - 0.02, yf + 0.02], "amber"), sr([zr - 0.05, zr + 0.05, yr - 0.022, yr + 0.022], "red")]


static func popups(z0: float, z1: float, x0: float, x1: float) -> Dictionary:
	return trect([z0, z1, x0, x1], "paint", {"rim": 0.007, "g": 0.84})


static func exhaust(x: float, y: float, rx: float = 0.045, ry: float = 0.03) -> Dictionary:
	return re([x, y, rx, ry], "black", {"rim": 0.01, "rf": "chrome", "signed": true})


static func L(parts: Array) -> Array:
	var out: Array = []
	for p in parts:
		if p is Array:
			out.append_array(p)
		else:
			out.append(p)
	return out


# --- cars --------------------------------------------------------------------------------------------

## Fourth-generation V8 pony car: low pointed beak, slim lamps, wide intake, full-width tail band.
static func _camarro() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.3, "fseam": 0.22, "rseam": 0.3, "details": L([
		fp([0.24, 0.33, 0.6, 0.345, 0.66, 0.4, 0.28, 0.405], "head", {"rim": 0.01, "k": [-9, -1.8]}),
		badge(0.3, 0.03),
		fplate(0.215),
		fr([0.0, 0.56, 0.08, 0.18], "mesh", {"rim": 0.01}),
		fr([0.6, 0.72, 0.11, 0.16], "amber", {"rim": 0.006}),
		badge(0.52, 0.03, "r"),
		rr([0.22, 0.8, 0.46, 0.58], "red", {"vbars": 3, "rim": 0.008}),
		rr([0.0, 0.22, 0.46, 0.58], "black"),
		rplate(0.37),
		exhaust(-0.45, 0.07), exhaust(0.45, 0.07),
		markers(-1.98, 0.3, 2.08, 0.5),
	])}


## Mid-50s two-door wagon: chrome bumpers and egg-crate grille, hooded round lamps, slanted pillars,
## tall finned tail lamps and a ribbed tailgate.
static func _nomado() -> Dictionary:
	var d := L([
		fe([0.72, 0.52, 0.075, 0.075], "head", {"n": 1, "pod": 0.058, "rim": 0.012, "rf": "chrome", "k": [-9, -1.9]}),
		fr([0.0, 0.62, 0.3, 0.47], "grid", {"pitch": 0.045, "rim": 0.016, "rf": "chrome"}),
		fr([0.63, 0.74, 0.31, 0.36], "white", {"rim": 0.006, "rf": "chrome"}),
		fe([0.0, 0.57, 0.06, 0.02], "chrome", {"k": [-9, -1.9]}),
		fplate(0.18),
		fr([0.0, 0.9, 0.1, 0.27], "chrome", {"rim": 0.006, "rf": "dark"}),
		rr([0.72, 0.86, 0.42, 0.66], "red", {"rim": 0.012, "rf": "chrome"}),
		rplate(0.36),
		rr([0.0, 0.9, 0.1, 0.27], "chrome", {"rim": 0.006, "rf": "dark"}),
		sr([-2.1, 2.1, 0.44, 0.455], "chrome"),
	])
	for x in [0.0, 0.12, 0.24, 0.36, 0.48]:
		d.append(rr([x - 0.009, x + 0.009, 0.42, 0.7], "chrome"))
	return {"seam_f": 0.27, "seam_r": 0.27, "fseam": 0.27, "rseam": 0.27, "tone_y": 0.43, "fuel": [],
		"pillars": [[0.33, -0.28, 0.035], [1.45, -0.1, 0.03]], "cpillar": [2.0, -0.2], "details": d}


## Fourth-generation two-seater: pop-up lamps, thin bumper lamps and slot intake, side gills, four
## rounded tail lamps on a short tail, tinted targa roof, wrap-around glass hatch.
static func _stingrey() -> Dictionary:
	return {"roof": "targa", "seam_f": 0.2, "seam_r": 0.24, "fseam": 0.2, "rseam": 0.24, "cpillar": [1.55, -0.3], "details": L([
		popups(-1.95, -1.62, 0.36, 0.72),
		fr([0.42, 0.74, 0.205, 0.25], "white", {"rim": 0.006}),
		badge(0.28, 0.028),
		fplate(0.2),
		fr([0.0, 0.62, 0.08, 0.16], "slats", {"rim": 0.008}),
		re([0.33, 0.45, 0.11, 0.065], "red", {"rim": 0.012}),
		re([0.6, 0.45, 0.11, 0.065], "red", {"rim": 0.012}),
		badge(0.45, 0.03, "r"),
		rr([0.0, 0.76, 0.36, 0.54], "black"),
		rplate(0.29),
		exhaust(-0.5, 0.06), exhaust(0.5, 0.06),
		sr([-0.98, -0.62, 0.3, 0.48], "vslats", {"pitch": 0.045, "rim": 0.006}),
		sr([-2.12, 2.12, 0.2, 0.24], "dark"),
		markers(-1.98, 0.26, 2.08, 0.5),
	])}


## Ten-cylinder GT coupe: wide grin of a grille, teardrop lamps, bonnet louvres, side exhaust vents,
## double-bubble roof (painted), oval tail lamps, central exhausts.
static func _viperion() -> Dictionary:
	return {"seam_f": 0.24, "seam_r": 0.28, "fseam": 0.24, "rseam": 0.28, "details": L([
		fp([0.4, 0.36, 0.7, 0.37, 0.74, 0.44, 0.46, 0.47], "head", {"n": 2, "rim": 0.01, "k": [-9, -1.85]}),
		fe([0.0, 0.2, 0.44, 0.09], "mesh", {"rim": 0.012}),
		fe([0.56, 0.21, 0.05, 0.03], "fog", {"rim": 0.006}),
		badge(0.36, 0.03),
		trect([-1.55, -1.1, 0.14, 0.34], "vent", {"rim": 0.006, "pitch": 0.035}),
		re([0.6, 0.48, 0.2, 0.055], "red", {"rim": 0.01}),
		badge(0.48, 0.03, "r"),
		rr([0.0, 0.42, 0.43, 0.53], "black"),
		rplate(0.32),
		exhaust(0.1, 0.1, 0.06, 0.035),
		sr([-0.92, -0.56, 0.16, 0.27], "vent", {"rim": 0.008}),
		sr([-0.92, -0.66, 0.36, 0.5], "vslats", {"pitch": 0.04, "rim": 0.006}),
		markers(-1.98, 0.32, 2.08, 0.5),
	])}


## Rally homologation hatch: small square lamps, slim grille, big bumper intake with round fog lamps,
## bonnet louvres, horizontal tail lamps, whale-tail wing.
static func _escapade() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.4, "fseam": 0.32, "rseam": 0.4, "pillars": [[0.235, 0.0, 0.035]],
		"cpillar": [1.05, -0.6], "details": L([
		fr([0.3, 0.68, 0.38, 0.47], "head", {"n": 2, "rim": 0.01}),
		fr([0.0, 0.04, 0.4, 0.44], "chrome"),
		fr([0.0, 0.28, 0.38, 0.46], "slats", {"rim": 0.01, "rf": "chrome"}),
		fplate(0.28),
		fe([0.62, 0.19, 0.06, 0.04], "fog", {"rim": 0.008}),
		fr([0.0, 0.48, 0.1, 0.25], "mesh", {"rim": 0.012}),
		trect([-1.8, -1.4, 0.2, 0.42], "vent", {"rim": 0.006, "pitch": 0.03}),
		rr([0.42, 0.8, 0.48, 0.62], "red", {"bars": 3, "rim": 0.008}),
		rplate(0.55),
		exhaust(-0.5, 0.07),
		markers(-1.95, 0.34, 2.06, 0.55),
	])}


## Mid-90s V8 pony car: swept lamps, oval grille, side scoop, tri-bar tail lamps.
static func _mustanger() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.3, "fseam": 0.22, "rseam": 0.3, "details": L([
		fp([0.36, 0.34, 0.72, 0.33, 0.76, 0.42, 0.4, 0.45], "head", {"rim": 0.01, "k": [-9, -1.85]}),
		fe([0.0, 0.3, 0.055, 0.035], "chrome"),
		fe([0.0, 0.3, 0.28, 0.07], "mesh", {"rim": 0.012, "rf": "chrome"}),
		fplate(0.15),
		fr([0.0, 0.52, 0.09, 0.2], "mesh", {"rim": 0.01}),
		fe([0.62, 0.15, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.45, 0.8, 0.42, 0.58], "red", {"vbars": 3, "rim": 0.01, "rf": "chrome"}),
		badge(0.5, 0.035, "r"),
		rr([0.0, 0.45, 0.44, 0.56], "black"),
		rplate(0.33),
		exhaust(-0.45, 0.07), exhaust(0.45, 0.07),
		sp([0.86, 0.36, 1.12, 0.4, 1.14, 0.5, 0.9, 0.47], "black", {"rim": 0.008, "rf": "dark"}),
		markers(-1.98, 0.32, 2.08, 0.52),
	])}


## Early-90s three-door hatch: wraparound lamps, thin grille, long glass hatch, wide tail lamps.
static func _civvy() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.44, "fseam": 0.3, "rseam": 0.44, "cpillar": [1.42, -0.6], "details": L([
		fp([0.66, 0.315, 0.79, 0.37, 0.74, 0.42, 0.7, 0.42], "amber", {"k": [-9, -1.6]}),
		fp([0.22, 0.33, 0.66, 0.315, 0.7, 0.42, 0.24, 0.43], "head", {"rim": 0.008, "k": [-9, -1.6]}),
		badge(0.385, 0.025),
		fr([0.0, 0.22, 0.35, 0.42], "slats", {"rim": 0.006}),
		fplate(0.235),
		fr([0.0, 0.46, 0.1, 0.19], "slats", {"rim": 0.008}),
		rr([0.3, 0.76, 0.56, 0.68], "red", {"bars": 2, "rim": 0.008}),
		badge(0.62, 0.025, "r"),
		rr([0.0, 0.3, 0.57, 0.67], "redd"),
		rplate(0.35),
		exhaust(-0.5, 0.07, 0.04, 0.028),
		markers(-1.82, 0.32, 1.86, 0.6),
	])}


## Fourth-generation coupe: very slim full-width lamps, low wide nose, full-width tail lamp bar.
static func _prelyde() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.42, "fseam": 0.28, "rseam": 0.42, "details": L([
		fr([0.2, 0.77, 0.355, 0.41], "head", {"rim": 0.008, "n": 3, "pod": 0.022}),
		fr([0.0, 0.2, 0.36, 0.41], "black"),
		badge(0.385, 0.022),
		fplate(0.25),
		fr([0.0, 0.55, 0.1, 0.2], "slats", {"rim": 0.008}),
		fr([0.6, 0.72, 0.13, 0.18], "fog", {"rim": 0.006}),
		rr([0.3, 0.42, 0.5, 0.6], "white"),
		rr([0.0, 0.8, 0.5, 0.6], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		markers(-1.95, 0.32, 2.06, 0.55),
	])}


## Light mid-engined roadster (with its hard top): covered round lamps, wide grin, side intakes,
## four round tail lamps on a mesh panel.
static func _elisa() -> Dictionary:
	return {"roof": "black", "seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "fuel": [], "sill_y": 0.1,
		"cpillar": [0.42, -0.75], "details": L([
		fe([0.55, 0.39, 0.15, 0.065], "head", {"n": 2, "rim": 0.01, "k": [-9, -1.5]}),
		fe([0.0, 0.3, 0.028, 0.028], "chrome", {"k": [-9, -1.7]}),
		fe([0.0, 0.13, 0.38, 0.075], "mesh", {"rim": 0.012}),
		re([0.4, 0.4, 0.058, 0.058], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.6, 0.4, 0.058, 0.058], "red", {"rim": 0.01, "rf": "chrome"}),
		rr([0.0, 0.28, 0.35, 0.45], "mesh"),
		rplate(0.24),
		exhaust(0.0, 0.11, 0.06, 0.04),
		sp([0.42, 0.24, 0.72, 0.24, 0.72, 0.46, 0.58, 0.46], "mesh", {"rim": 0.008}),
	])}


## First-generation roadster with the soft top up: pop-up lamps, oval mouth, slim tail lamps.
static func _breeze() -> Dictionary:
	return {"roof": "fabric", "seam_f": 0.25, "seam_r": 0.33, "fseam": 0.25, "rseam": 0.33,
		"cpillar": [0.35, -0.5], "details": L([
		popups(-1.82, -1.52, 0.36, 0.68),
		fe([0.0, 0.17, 0.3, 0.075], "mesh", {"rim": 0.012}),
		fr([0.5, 0.68, 0.2, 0.25], "amber", {"rim": 0.006}),
		badge(0.3, 0.025),
		rr([0.32, 0.78, 0.42, 0.5], "red", {"vbars": 3, "rim": 0.008}),
		rplate(0.34),
		exhaust(-0.45, 0.08, 0.035, 0.025),
		markers(-1.8, 0.3, 1.86, 0.48),
	])}


## Turbo four-wheel-drive three-door hatch: rectangular lamps, slatted grille, upright hatch.
static func _familio() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.42, "fseam": 0.3, "rseam": 0.42, "cpillar": [1.3, -0.25], "details": L([
		fr([0.3, 0.72, 0.37, 0.46], "head", {"rim": 0.01, "n": 2}),
		badge(0.41, 0.025),
		fr([0.0, 0.28, 0.37, 0.45], "slats", {"rim": 0.008}),
		fplate(0.25),
		fr([0.0, 0.5, 0.1, 0.2], "mesh", {"rim": 0.01}),
		fe([0.62, 0.15, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.48, 0.8, 0.48, 0.64], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.55),
		exhaust(-0.5, 0.07),
		markers(-1.84, 0.33, 1.82, 0.56),
	])}


## Third-generation rotary coupe: pop-ups, oval mouth, flared fenders, round lamps in a dark tail band.
static func _rotora() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "details": L([
		popups(-1.95, -1.65, 0.36, 0.7),
		fe([0.0, 0.15, 0.32, 0.08], "mesh", {"rim": 0.012}),
		fe([0.52, 0.17, 0.12, 0.035], "amber", {"rim": 0.006}),
		badge(0.27, 0.025),
		rr([0.28, 0.74, 0.42, 0.54], "red", {"n": 3, "pod": 0.042}),
		rr([0.0, 0.8, 0.41, 0.55], "redd", {"rim": 0.008}),
		rplate(0.3),
		exhaust(-0.12, 0.08), exhaust(0.12, 0.08),
		markers(-2.0, 0.26, 2.06, 0.48),
	])}


## Second-generation sport coupe: oval projector lamps, rounded mouth, full-width tail lamp bar.
static func _eclipso() -> Dictionary:
	return {"seam_f": 0.27, "seam_r": 0.42, "fseam": 0.27, "rseam": 0.42, "cpillar": [1.25, -0.55], "details": L([
		fe([0.55, 0.38, 0.17, 0.05], "head", {"n": 2, "rim": 0.01, "k": [-9, -1.8]}),
		badge(0.33, 0.025),
		fe([0.0, 0.18, 0.3, 0.07], "mesh", {"rim": 0.012}),
		fe([0.58, 0.18, 0.06, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.8, 0.5, 0.6], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		markers(-1.95, 0.32, 2.08, 0.55),
	])}


## Fourth-evolution rally saloon: angular lamps, big intakes and fog lamps, four doors, big wing.
static func _lancet() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.42, "fseam": 0.32, "rseam": 0.42, "door2": 0.95,
		"pillars": [[0.005, 0.0, 0.035]], "cpillar": [1.0, -0.6], "details": L([
		fp([0.3, 0.39, 0.72, 0.38, 0.72, 0.47, 0.3, 0.48], "head", {"n": 2, "rim": 0.01}),
		badge(0.44, 0.025),
		fr([0.0, 0.28, 0.4, 0.48], "mesh", {"rim": 0.01, "rf": "chrome"}),
		fplate(0.3),
		fe([0.6, 0.18, 0.07, 0.045], "fog", {"rim": 0.01}),
		fr([0.0, 0.42, 0.08, 0.24], "mesh", {"rim": 0.012}),
		rr([0.45, 0.8, 0.5, 0.64], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.45, 0.52, 0.62], "redd"),
		rplate(0.38),
		exhaust(-0.5, 0.07),
		markers(-1.95, 0.35, 2.06, 0.55),
	])}


## Early-90s twin-turbo coupe: fixed raked lamps in the nose, low slot intake, T-top roof,
## full-width louvred tail lamp bar.
static func _z300() -> Dictionary:
	return {"roof": "targa", "seam_f": 0.24, "seam_r": 0.34, "fseam": 0.24, "rseam": 0.34, "details": L([
		fp([0.36, 0.36, 0.78, 0.34, 0.82, 0.42, 0.4, 0.5], "head", {"rim": 0.01, "n": 2, "k": [-9, -1.82]}),
		badge(0.32, 0.025),
		fr([0.0, 0.55, 0.1, 0.2], "slats", {"rim": 0.01}),
		fr([0.62, 0.78, 0.14, 0.2], "amber", {"rim": 0.006}),
		fplate(0.25),
		rr([0.0, 0.82, 0.42, 0.54], "red", {"bars": 4, "rim": 0.008}),
		rplate(0.31),
		exhaust(-0.5, 0.07), exhaust(0.5, 0.07),
		markers(-1.98, 0.3, 2.06, 0.5),
	])}


## Mid-90s turbo coupe: slim rounded lamps, narrow grille slot, long boot, wide tail lamps.
static func _sylva() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.38, "fseam": 0.28, "rseam": 0.38, "details": L([
		fp([0.3, 0.38, 0.74, 0.36, 0.78, 0.42, 0.34, 0.46], "head", {"n": 2, "rim": 0.01, "k": [-9, -1.85]}),
		fr([0.0, 0.28, 0.38, 0.43], "black"),
		badge(0.405, 0.022),
		fplate(0.26),
		fr([0.0, 0.5, 0.1, 0.21], "mesh", {"rim": 0.01}),
		fe([0.6, 0.16, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.42, 0.8, 0.48, 0.6], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.5, 0.58], "redd"),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		markers(-1.98, 0.32, 2.06, 0.52),
	])}


## French three-door hot hatch: slim slanted lamps and grille, sloping hatch, corner tail lamps.
static func _p306() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.42, "fseam": 0.3, "rseam": 0.42, "cpillar": [1.35, -0.6], "details": L([
		fp([0.25, 0.37, 0.72, 0.35, 0.76, 0.41, 0.27, 0.45], "head", {"rim": 0.01, "k": [-9, -1.7]}),
		fr([0.0, 0.03, 0.38, 0.42], "chrome"),
		fr([0.0, 0.23, 0.37, 0.43], "slats", {"rim": 0.006}),
		fplate(0.25),
		fr([0.0, 0.45, 0.1, 0.2], "slats", {"rim": 0.008}),
		fe([0.58, 0.15, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.45, 0.78, 0.5, 0.62], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.53),
		exhaust(-0.5, 0.07, 0.04, 0.028),
		markers(-1.82, 0.33, 1.84, 0.56),
	])}


## Sixth-generation turbo four-wheel-drive coupe: four round lamps, slim slot intake, big wing.
static func _celibra() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.4, "fseam": 0.26, "rseam": 0.4, "cpillar": [1.15, -0.55], "details": L([
		fr([0.3, 0.74, 0.33, 0.44], "head", {"n": 2, "pod": 0.05, "rim": 0.008, "k": [-9, -1.85]}),
		badge(0.33, 0.025),
		fe([0.0, 0.17, 0.3, 0.034], "slats", {"rim": 0.008, "pitch": 0.014}),
		fr([0.52, 0.7, 0.15, 0.2], "amber", {"rim": 0.006}),
		rr([0.35, 0.8, 0.5, 0.6], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.35, 0.51, 0.59], "redd"),
		badge(0.55, 0.025, "r"),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		markers(-1.9, 0.3, 2.0, 0.55),
	])}


## Turbo boxer rally saloon: big lamps, hexagonal grille, fog lamps, bonnet scoop, four doors.
static func _impressor() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.42, "fseam": 0.32, "rseam": 0.42, "door2": 0.98,
		"pillars": [[0.035, 0.0, 0.035]], "cpillar": [1.05, -0.6], "details": L([
		fp([0.28, 0.38, 0.74, 0.38, 0.74, 0.47, 0.32, 0.48], "head", {"n": 2, "rim": 0.01}),
		badge(0.435, 0.022),
		fp([0.0, 0.39, 0.24, 0.39, 0.27, 0.44, 0.22, 0.48, 0.0, 0.48], "mesh", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.29),
		fe([0.6, 0.17, 0.07, 0.04], "fog", {"rim": 0.01}),
		fr([0.0, 0.45, 0.09, 0.23], "mesh", {"rim": 0.012}),
		rr([0.5, 0.8, 0.48, 0.64], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.57),
		exhaust(-0.5, 0.07),
		markers(-1.95, 0.35, 2.06, 0.55),
	])}


## Mid-80s three-door liftback: pop-up lamps, slim full-width grille band, panda two-tone,
## full-width black tail panel.
static func _sprintr() -> Dictionary:
	return {"tone_y": 0.34, "seam_f": 0.3, "seam_r": 0.38, "fseam": 0.3, "rseam": 0.38, "cpillar": [1.2, -0.55], "details": L([
		popups(-1.86, -1.56, 0.34, 0.7),
		fr([0.62, 0.78, 0.35, 0.42], "amber", {"rim": 0.006}),
		badge(0.385, 0.02),
		fr([0.0, 0.62, 0.35, 0.42], "slats", {"rim": 0.008}),
		fplate(0.25),
		fr([0.0, 0.4, 0.12, 0.2], "slats", {"rim": 0.008}),
		rr([0.32, 0.78, 0.42, 0.53], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.32, 0.42, 0.53], "black"),
		rplate(0.32),
		exhaust(-0.45, 0.08, 0.035, 0.025),
		markers(-1.86, 0.32, 1.88, 0.5),
	])}


## Fourth-generation twin-turbo GT: projector lamps, big mouth, round tail lamps, hoop wing.
static func _supremo() -> Dictionary:
	return {"seam_f": 0.25, "seam_r": 0.34, "fseam": 0.25, "rseam": 0.34, "details": L([
		fe([0.56, 0.39, 0.19, 0.055], "proj", {"n": 3, "pod": 0.03, "rim": 0.01, "k": [-9, -1.9]}),
		badge(0.32, 0.025),
		fe([0.0, 0.17, 0.32, 0.08], "mesh", {"rim": 0.012}),
		fe([0.6, 0.15, 0.08, 0.035], "amber", {"rim": 0.006}),
		rr([0.32, 0.82, 0.42, 0.56], "red", {"n": 2, "pod": 0.06, "rim": 0.01}),
		rr([0.0, 0.32, 0.44, 0.54], "redd"),
		rplate(0.3),
		exhaust(-0.5, 0.07), exhaust(0.5, 0.07),
		markers(-1.98, 0.3, 2.1, 0.52),
	])}


# --- car pass 2: more of the late-90s roster -----------------------------------------------------------

## Early-90s aluminium mid-engined coupe: pop-up lamps over a slim bumper, black glass canopy, side
## intakes ahead of the rear wheels, full-width tail lamp bar under a spoiler.
static func _nxr() -> Dictionary:
	return {"roof": "black", "seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "fuel": [1.75, 0.5],
		"cpillar": [0.95, -0.2], "details": L([
		popups(-2.02, -1.72, 0.36, 0.72),
		fr([0.46, 0.74, 0.21, 0.25], "amber", {"rim": 0.006}),
		badge(0.29, 0.025),
		fplate(0.17),
		fr([0.0, 0.56, 0.07, 0.13], "slats", {"rim": 0.008}),
		badge(0.5, 0.025, "r"),
		rr([0.48, 0.88, 0.45, 0.55], "red", {"bars": 2, "rim": 0.01}),
		rr([0.0, 0.9, 0.42, 0.58], "black"),
		rplate(0.31),
		exhaust(-0.4, 0.07), exhaust(-0.28, 0.07),
		sp([0.56, 0.28, 0.86, 0.3, 0.86, 0.48, 0.64, 0.47], "black", {"rim": 0.008, "rf": "dark"}),
		markers(-2.02, 0.27, 2.1, 0.5),
	])}


## Early-90s twin-turbo four-wheel-drive GT: pop-up lamps, wide bumper intake with fog lamps, side
## scoops behind the doors, full-width tail lamp band, ducktail spoiler.
static func _gusto() -> Dictionary:
	return {"seam_f": 0.24, "seam_r": 0.4, "fseam": 0.24, "rseam": 0.4, "cpillar": [1.18, -0.55], "details": L([
		popups(-2.02, -1.72, 0.36, 0.74),
		fr([0.0, 0.6, 0.31, 0.36], "slats", {"rim": 0.008}),
		badge(0.335, 0.026),
		fr([0.56, 0.78, 0.25, 0.29], "amber", {"rim": 0.006}),
		fplate(0.24),
		fr([0.0, 0.5, 0.08, 0.2], "mesh", {"rim": 0.01}),
		fe([0.66, 0.15, 0.06, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.14, 0.46, 0.56], "black"),
		badge(0.51, 0.026, "r"),
		rr([0.14, 0.86, 0.45, 0.57], "red", {"bars": 3, "rim": 0.008}),
		rplate(0.34),
		exhaust(-0.5, 0.07), exhaust(0.5, 0.07),
		sp([0.62, 0.36, 0.84, 0.38, 0.84, 0.5, 0.68, 0.5], "slats", {"rim": 0.008}),
		markers(-2.02, 0.32, 2.1, 0.55),
	])}


## Second-generation small mid-engined turbo coupe: pop-up lamps, slim bumper vents, side intakes
## ahead of the rear wheels, tail lamps either side of a dark panel, lip spoiler.
static func _mister() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.32, "fseam": 0.22, "rseam": 0.32, "fuel": [1.7, 0.5],
		"cpillar": [0.88, -0.35], "details": L([
		popups(-1.92, -1.62, 0.34, 0.7),
		fr([0.48, 0.72, 0.21, 0.25], "amber", {"rim": 0.006}),
		badge(0.29, 0.024),
		fplate(0.17),
		fr([0.0, 0.42, 0.07, 0.12], "slats", {"rim": 0.008}),
		fr([0.5, 0.7, 0.07, 0.12], "slats", {"rim": 0.008}),
		badge(0.48, 0.024, "r"),
		rr([0.0, 0.3, 0.42, 0.54], "black"),
		rr([0.3, 0.8, 0.42, 0.54], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.3),
		exhaust(-0.4, 0.08), exhaust(0.4, 0.08),
		sp([0.5, 0.3, 0.76, 0.32, 0.76, 0.48, 0.56, 0.47], "slats", {"rim": 0.008, "pitch": 0.03}),
		markers(-1.92, 0.27, 2.0, 0.5),
	])}


## Early-90s hand-built V8 roadster with its roof panel in: smooth bumperless body, round lamps in
## recesses, small oval mouth, round tail lamps, twin pipes.
static func _gryphon() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "fuel": [], "sill_y": 0.1,
		"cpillar": [0.48, -0.7], "details": L([
		fe([0.55, 0.37, 0.095, 0.075], "head", {"n": 1, "pod": 0.058, "rim": 0.014, "rf": "dark", "k": [-9, -1.55]}),
		fe([0.0, 0.3, 0.05, 0.025], "chrome", {"k": [-9, -1.75]}),
		fe([0.0, 0.14, 0.3, 0.07], "mesh", {"rim": 0.012}),
		fr([0.6, 0.72, 0.18, 0.22], "amber", {"rim": 0.006}),
		re([0.38, 0.38, 0.06, 0.06], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.6, 0.38, 0.06, 0.06], "amber", {"rim": 0.01, "rf": "chrome"}),
		rplate(0.24),
		exhaust(-0.3, 0.09, 0.045, 0.035), exhaust(0.3, 0.09, 0.045, 0.035),
		sr([-0.86, -0.66, 0.3, 0.42], "vslats", {"pitch": 0.04, "rim": 0.006}),
	])}


## Mid-90s supercharged British grand tourer: wide oval grille, oval lamps under clear covers, side
## strakes behind the front wheels, slim tail lamps on a short ducktail.
static func _dv7() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.34, "fseam": 0.22, "rseam": 0.34, "cpillar": [1.12, -0.55], "details": L([
		fe([0.58, 0.39, 0.17, 0.055], "head", {"n": 2, "pod": 0.04, "rim": 0.01, "rf": "chrome", "k": [-9, -1.85]}),
		fe([0.0, 0.27, 0.26, 0.085], "grid", {"pitch": 0.04, "rim": 0.014, "rf": "chrome"}),
		badge(0.41, 0.03),
		fe([0.6, 0.16, 0.05, 0.03], "fog", {"rim": 0.006}),
		fr([0.3, 0.5, 0.09, 0.15], "mesh", {"rim": 0.008}),
		fplate(0.12),
		badge(0.51, 0.026, "r"),
		rr([0.0, 0.36, 0.49, 0.53], "chrome"),
		rr([0.36, 0.84, 0.45, 0.57], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.33),
		exhaust(-0.45, 0.07), exhaust(0.45, 0.07),
		sr([-0.86, -0.7, 0.34, 0.46], "vslats", {"pitch": 0.035, "rim": 0.006, "rf": "chrome"}),
		markers(-2.05, 0.32, 2.1, 0.55),
	])}


## Late-90s four-door rear-drive saloon: slim lamps either side of a chrome-ringed grille, wide lower
## intake, four doors, tail lamps with a red garnish between, boot lip spoiler.
static func _chazer() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.42, "fseam": 0.32, "rseam": 0.42, "door2": 1.05,
		"pillars": [[0.085, 0.0, 0.035]], "cpillar": [1.12, -0.6], "details": L([
		fp([0.3, 0.4, 0.76, 0.38, 0.77, 0.45, 0.3, 0.47], "head", {"n": 2, "rim": 0.01}),
		badge(0.435, 0.024),
		fr([0.0, 0.29, 0.39, 0.47], "slats", {"rim": 0.01, "rf": "chrome"}),
		fplate(0.3),
		fr([0.0, 0.5, 0.09, 0.22], "mesh", {"rim": 0.012}),
		fe([0.65, 0.17, 0.06, 0.03], "fog", {"rim": 0.006}),
		rr([0.42, 0.82, 0.5, 0.62], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.52, 0.6], "redd"),
		rplate(0.38),
		exhaust(-0.5, 0.07),
		markers(-2.08, 0.36, 2.1, 0.56),
	])}
