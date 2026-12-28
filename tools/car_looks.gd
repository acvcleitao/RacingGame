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
		"hondo_integro":
			return _integro()
		"mazdo_eunice":
			return _eunice()
		"mitsubashi_forto":
			return _forto()
		"nissun_108sx":
			return _sx108()
		"subaro_legato":
			return _legato()
		"tvx_cerberon":
			return _cerberon()
		"toyoda_soaro":
			return _soaro()
		"hondo_accolade":
			return _accolade()
		"hondo_delsole":
			return _delsole()
		"hondo_qrx":
			return _qrx()
		"mazdo_kosmo":
			return _kosmo()
		"mazdo_lantern":
			return _lantern()
		"mazdo_savanah":
			return _savanah()
		"mitsubashi_gallant":
			return _gallant()
		"mitsubashi_mirago":
			return _mirago()
		"nissun_primo":
			return _primo()
		"nissun_pulsor":
			return _pulsor()
		"nissun_skyrider32":
			return _skyrider32()
		"nissun_sylva13":
			return _sylva13()
		"subaro_alcyon":
			return _alcyon()
		"toyoda_levyn":
			return _levyn()
		"toyoda_exivo":
			return _exivo()
		"toyoda_marque":
			return _marque()
		"toyoda_starlite":
			return _starlite()
		"toyoda_supremo70":
			return _supremo70()
		"chevrolay_stingrey67":
			return _stingrey67()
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
		fe([0.6, 0.43, 0.13, 0.06], "head", {"n": 2, "pod": 0.04, "rim": 0.01, "k": [-9, -1.4]}),
		fe([0.0, 0.27, 0.026, 0.026], "chrome", {"k": [-9, -1.7]}),
		fe([0.0, 0.15, 0.3, 0.08], "mesh", {"rim": 0.012}),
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


# --- car pass 3: the rest of the late-90s roster ---------------------------------------------------------

## Mid-90s three-door coupe in stripped-out form: four round lamps either side of a slim grille,
## small bumper intake, long sloping glass hatch, full-width tail lamps, tall pedestal wing.
static func _integro() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.42, "fseam": 0.28, "rseam": 0.42, "cpillar": [1.25, -0.55], "details": L([
		fr([0.34, 0.74, 0.35, 0.45], "head", {"n": 2, "pod": 0.042, "rim": 0.01, "k": [-9, -1.85]}),
		fr([0.74, 0.79, 0.36, 0.44], "amber", {"k": [-9, -1.85]}),
		badge(0.4, 0.022),
		fr([0.0, 0.32, 0.37, 0.43], "slats", {"rim": 0.008}),
		fplate(0.25),
		fr([0.0, 0.5, 0.1, 0.19], "mesh", {"rim": 0.01}),
		rr([0.3, 0.8, 0.5, 0.6], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.3, 0.51, 0.59], "redd"),
		badge(0.555, 0.022, "r"),
		rplate(0.36),
		exhaust(-0.5, 0.07),
		markers(-1.98, 0.32, 2.06, 0.55),
	])}


## Early lightweight roadster with its hardtop on: pop-up lamps, small oval mouth, slim indicators,
## wide gridded tail lamps.
static func _eunice() -> Dictionary:
	return {"seam_f": 0.25, "seam_r": 0.33, "fseam": 0.25, "rseam": 0.33, "cpillar": [0.38, -0.45], "details": L([
		popups(-1.84, -1.54, 0.36, 0.68),
		fe([0.0, 0.16, 0.26, 0.07], "mesh", {"rim": 0.012}),
		fr([0.5, 0.68, 0.19, 0.24], "amber", {"rim": 0.006}),
		badge(0.29, 0.024),
		rr([0.3, 0.76, 0.41, 0.5], "red", {"bars": 2, "vbars": 4, "rim": 0.008}),
		rplate(0.33),
		exhaust(-0.45, 0.08, 0.035, 0.025),
		markers(-1.82, 0.3, 1.88, 0.48),
	])}


## Late-90s small V6 coupe: slanted oval lamps in the front corners, big oval mouth in the bumper,
## fog lamps, full-width tail lamp band, pedestal wing.
static func _forto() -> Dictionary:
	return {"seam_f": 0.24, "seam_r": 0.38, "fseam": 0.24, "rseam": 0.38, "cpillar": [1.0, -0.5], "details": L([
		fp([0.36, 0.36, 0.72, 0.33, 0.78, 0.4, 0.42, 0.45], "head", {"n": 2, "pod": 0.034, "rim": 0.01, "k": [-9, -1.85]}),
		badge(0.37, 0.024),
		fplate(0.21),
		fe([0.0, 0.2, 0.34, 0.095], "mesh", {"rim": 0.014}),
		fe([0.63, 0.17, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.3, 0.46, 0.55], "redd"),
		rr([0.3, 0.84, 0.45, 0.56], "red", {"bars": 2, "rim": 0.008}),
		badge(0.505, 0.022, "r"),
		rplate(0.33),
		exhaust(-0.45, 0.07),
		markers(-1.96, 0.3, 2.06, 0.54),
	])}


## Late-80s pop-up-lamp turbo hatch: thin grille strip with corner indicators, bumper intake and
## fog lamps, long glass hatch, full-width tail lamp band, lip spoiler.
static func _sx108() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.38, "fseam": 0.26, "rseam": 0.38, "cpillar": [1.3, -0.55], "details": L([
		popups(-2.06, -1.76, 0.36, 0.72),
		fr([0.7, 0.8, 0.31, 0.37], "amber", {"rim": 0.006}),
		badge(0.35, 0.022),
		fr([0.0, 0.7, 0.32, 0.37], "slats", {"rim": 0.008}),
		fplate(0.22),
		fr([0.0, 0.48, 0.08, 0.17], "mesh", {"rim": 0.01}),
		fe([0.62, 0.13, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.2, 0.46, 0.58], "redd"),
		rr([0.2, 0.82, 0.46, 0.58], "red", {"bars": 2, "rim": 0.008}),
		badge(0.52, 0.022, "r"),
		rplate(0.33),
		exhaust(-0.5, 0.07),
		markers(-1.98, 0.31, 2.06, 0.52),
	])}


## Early-90s turbo four-wheel-drive saloon: wide rectangular lamps, slim chrome-ringed grille,
## bumper intake with fog lamps, bonnet scoop, four doors, wide tail lamps with a red garnish.
static func _legato() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.42, "fseam": 0.32, "rseam": 0.42, "door2": 0.98,
		"pillars": [[0.04, 0.0, 0.035]], "cpillar": [1.05, -0.6], "details": L([
		fr([0.3, 0.76, 0.38, 0.47], "head", {"n": 2, "pod": 0.04, "rim": 0.01}),
		badge(0.425, 0.022),
		fr([0.0, 0.28, 0.39, 0.46], "slats", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.28),
		fe([0.6, 0.17, 0.06, 0.035], "fog", {"rim": 0.008}),
		fr([0.0, 0.42, 0.1, 0.2], "mesh", {"rim": 0.01}),
		rr([0.42, 0.8, 0.48, 0.62], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.5, 0.6], "redd"),
		rplate(0.37),
		exhaust(-0.5, 0.07),
		markers(-1.95, 0.35, 2.06, 0.55),
	])}


## Late-90s hand-built V8 coupe: paired round lamps under clear oval covers, low oval mouth, side vents
## behind the front wheels, paired round tail lamps, twin pipes, no bumpers.
static func _cerberon() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "fuel": [], "sill_y": 0.1,
		"cpillar": [1.0, -0.5], "details": L([
		fe([0.54, 0.35, 0.19, 0.06], "head", {"n": 2, "pod": 0.042, "rim": 0.012, "rf": "dark", "k": [-9, -1.75]}),
		fe([0.0, 0.27, 0.035, 0.022], "chrome", {"k": [-9, -1.8]}),
		fe([0.0, 0.13, 0.3, 0.075], "mesh", {"rim": 0.012}),
		re([0.52, 0.41, 0.2, 0.07], "red", {"n": 2, "pod": 0.05, "rim": 0.012, "rf": "dark"}),
		rplate(0.25),
		exhaust(-0.3, 0.08, 0.05, 0.035), exhaust(0.3, 0.08, 0.05, 0.035),
		sr([-0.88, -0.64, 0.28, 0.42], "vslats", {"pitch": 0.04, "rim": 0.006}),
	])}


## Early-90s twin-turbo luxury coupe: very slim wraparound projector lamps, small chrome grille, smooth
## bumper intake, long boot, thin full-width tail lamp band.
static func _soaro() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.36, "fseam": 0.26, "rseam": 0.36, "cpillar": [1.12, -0.55], "details": L([
		fp([0.28, 0.38, 0.76, 0.36, 0.8, 0.42, 0.3, 0.44], "proj", {"n": 3, "pod": 0.026, "rim": 0.01, "k": [-9, -1.85]}),
		badge(0.405, 0.022),
		fr([0.0, 0.26, 0.385, 0.425], "slats", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.22),
		fr([0.0, 0.5, 0.09, 0.17], "mesh", {"rim": 0.01}),
		fe([0.63, 0.15, 0.06, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.3, 0.47, 0.55], "redd"),
		rr([0.3, 0.84, 0.46, 0.56], "red", {"bars": 2, "rim": 0.008}),
		badge(0.51, 0.022, "r"),
		rplate(0.34),
		exhaust(-0.45, 0.07), exhaust(0.45, 0.07),
		markers(-2.0, 0.32, 2.08, 0.52),
	])}


# --- car pass 4: the rest of the GT1 road-car roster ------------------------------------------------

## Mid-90s mid-size saloon: wide wraparound lamps, slim chrome grille, four doors, broad tail lamps.
static func _accolade() -> Dictionary:
	return {"seam_f": 0.36, "seam_r": 0.47, "fseam": 0.36, "rseam": 0.47, "door2": 0.977, "pillars": [[0.02, 0.0, 0.035]], "cpillar": [1.1, -0.9], "details": L([
		fp([0.3, 0.45, 0.8, 0.43, 0.82, 0.53, 0.3, 0.54], "head", {"n": 2, "pod": 0.04, "rim": 0.01}),
		badge(0.495, 0.024),
		fr([0.0, 0.29, 0.46, 0.53], "slats", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.34),
		fr([0.0, 0.48, 0.09, 0.19], "mesh", {"rim": 0.01}),
		rr([0.42, 0.82, 0.54, 0.68], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.56, 0.66], "chrome"),
		rplate(0.41),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.38, 2.08, 0.61),
	])}


## Early-90s targa two-seater: slim swept lamps, small mouth, black lift-out roof panel ahead of a body-coloured targa band, upright rear screen, full-width tail band.
static func _delsole() -> Dictionary:
	return {"seam_f": 0.24, "seam_r": 0.34, "fseam": 0.24, "rseam": 0.34, "cpillar": [0.3, -0.1], "fuel": [1.35, 0.6], "details": L([
		fp([0.3, 0.34, 0.75, 0.32, 0.79, 0.39, 0.34, 0.42], "head", {"rim": 0.01, "k": [-9, -1.65]}),
		badge(0.31, 0.022),
		fe([0.0, 0.16, 0.34, 0.07], "mesh", {"rim": 0.012}),
		fr([0.52, 0.68, 0.17, 0.21], "amber", {"rim": 0.006}),
		trect([-0.07, 0.3, 0.0, 0.58], "black", {"rim": 0.008, "rf": "dark"}),
		sr([0.3, 0.325, 0.64, 1.0], "dark"),
		rr([0.0, 0.2, 0.44, 0.53], "redd"),
		rr([0.2, 0.81, 0.43, 0.55], "red", {"bars": 2, "rim": 0.008}),
		badge(0.485, 0.022, "r"),
		rplate(0.28),
		exhaust(-0.45, 0.07),
		markers(-1.8, 0.26, 1.88, 0.48),
	])}


## Late-80s two-seat hatch: flush lamps across a slim nose, long glass hatch ending in a chopped Kamm tail with a vertical glass panel, tail lamps below it.
static func _qrx() -> Dictionary:
	return {"seam_f": 0.24, "seam_r": 0.4, "fseam": 0.24, "rseam": 0.4, "cpillar": [1.2, -0.9], "details": L([
		fr([0.24, 0.76, 0.36, 0.42], "head", {"rim": 0.008, "k": [-9, -1.58]}),
		fr([0.0, 0.24, 0.36, 0.41], "slats", {"rim": 0.006}),
		badge(0.385, 0.02),
		fplate(0.21),
		fr([0.0, 0.5, 0.09, 0.17], "slats", {"rim": 0.008}),
		rr([0.0, 0.74, 0.59, 0.685], "glass", {"rim": 0.012, "rf": "black"}),
		rr([0.0, 0.25, 0.46, 0.55], "redd"),
		rr([0.25, 0.8, 0.45, 0.57], "red", {"bars": 2, "rim": 0.008}),
		badge(0.505, 0.022, "r"),
		rplate(0.34),
		exhaust(-0.45, 0.07),
		markers(-1.68, 0.26, 1.76, 0.54),
	])}


## Early-90s triple-rotor luxury coupe: very slim lamps, low wide mouth, long bonnet, slim wraparound tail lamps.
static func _kosmo() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.38, "fseam": 0.26, "rseam": 0.38, "cpillar": [1.3, -0.9], "details": L([
		fp([0.32, 0.39, 0.84, 0.37, 0.86, 0.43, 0.34, 0.445], "proj", {"n": 3, "pod": 0.025, "rim": 0.01, "k": [-9, -1.8]}),
		badge(0.41, 0.024),
		fe([0.0, 0.17, 0.42, 0.07], "mesh", {"rim": 0.012}),
		fe([0.7, 0.18, 0.08, 0.025], "amber", {"rim": 0.006}),
		rr([0.0, 0.3, 0.48, 0.57], "redd"),
		rr([0.3, 0.86, 0.47, 0.59], "red", {"bars": 2, "rim": 0.008}),
		badge(0.525, 0.022, "r"),
		rplate(0.32),
		exhaust(-0.45, 0.07),
		exhaust(0.45, 0.07),
		markers(-2.0, 0.28, 2.08, 0.52),
	])}


## Mid-90s five-door fastback: slim oval lamps, small grille slot, long sloping hatch, slim tail lamps.
static func _lantern() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.4, "fseam": 0.28, "rseam": 0.4, "door2": 0.85, "pillars": [[0.1, 0.0, 0.035]], "cpillar": [1.35, -0.7], "details": L([
		fe([0.55, 0.415, 0.18, 0.045], "head", {"n": 2, "rim": 0.01, "k": [-9, -1.77]}),
		fe([0.0, 0.42, 0.12, 0.028], "slats", {"rim": 0.008, "rf": "chrome", "pitch": 0.012}),
		badge(0.41, 0.02),
		fplate(0.25),
		fr([0.0, 0.46, 0.09, 0.18], "mesh", {"rim": 0.01}),
		fe([0.6, 0.15, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.25, 0.5, 0.59], "redd"),
		rr([0.25, 0.81, 0.49, 0.61], "red", {"bars": 2, "rim": 0.008}),
		badge(0.545, 0.022, "r"),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		markers(-1.92, 0.3, 2.0, 0.54),
	])}


## Late-80s turbo rotary coupe: pop-up lamps, slim bumper intake, big glass hatch, wide tail lamps with a dark panel.
static func _savanah() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.36, "fseam": 0.22, "rseam": 0.36, "cpillar": [1.25, -0.8], "details": L([
		popups(-2.03, -1.73, 0.34, 0.68),
		fr([0.5, 0.74, 0.25, 0.29], "amber", {"rim": 0.006}),
		badge(0.32, 0.022),
		fplate(0.19),
		fr([0.0, 0.46, 0.08, 0.15], "slats", {"rim": 0.008}),
		rr([0.0, 0.32, 0.45, 0.57], "black"),
		rr([0.32, 0.795, 0.44, 0.58], "red", {"bars": 3, "rim": 0.008}),
		rplate(0.3),
		exhaust(-0.5, 0.07),
		exhaust(0.5, 0.07),
		markers(-1.97, 0.24, 2.05, 0.5),
	])}


## Mid-90s twin-turbo saloon: sharp lamps either side of a chrome grille, big intake and fog lamps, four doors, tall wing.
static func _gallant() -> Dictionary:
	return {"seam_f": 0.36, "seam_r": 0.48, "fseam": 0.36, "rseam": 0.48, "door2": 0.927, "pillars": [[0.0, 0.0, 0.035]], "cpillar": [1.08, -0.9], "details": L([
		fp([0.3, 0.45, 0.79, 0.44, 0.79, 0.53, 0.3, 0.54], "head", {"n": 2, "pod": 0.04, "rim": 0.01}),
		badge(0.495, 0.024),
		fr([0.0, 0.28, 0.45, 0.535], "grid", {"pitch": 0.03, "rim": 0.01, "rf": "chrome"}),
		fplate(0.35),
		fe([0.6, 0.18, 0.07, 0.04], "fog", {"rim": 0.008}),
		fr([0.0, 0.44, 0.08, 0.22], "mesh", {"rim": 0.012}),
		rr([0.42, 0.81, 0.55, 0.69], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.57, 0.67], "redd"),
		rplate(0.42),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.38, 2.08, 0.62),
	])}


## Mid-90s small hatch coupe: slim tapered lamps, thin grille slot, rounded bumper intake, steep tailgate, wide tail lamps.
static func _mirago() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.42, "fseam": 0.3, "rseam": 0.42, "cpillar": [1.45, -0.9], "details": L([
		fp([0.24, 0.41, 0.76, 0.39, 0.79, 0.46, 0.26, 0.48], "head", {"rim": 0.01, "k": [-9, -1.64]}),
		fr([0.0, 0.24, 0.42, 0.46], "black"),
		badge(0.44, 0.02),
		fplate(0.27),
		fe([0.0, 0.15, 0.34, 0.07], "mesh", {"rim": 0.012}),
		rr([0.0, 0.28, 0.52, 0.61], "redd"),
		rr([0.28, 0.8, 0.51, 0.63], "red", {"bars": 2, "rim": 0.008}),
		badge(0.565, 0.022, "r"),
		rplate(0.36),
		exhaust(-0.5, 0.07),
		markers(-1.79, 0.32, 1.87, 0.56),
	])}


## Early-90s European-style saloon: plain rectangular lamps, small oval-ringed grille, four doors, tidy tail lamps.
static func _primo() -> Dictionary:
	return {"seam_f": 0.35, "seam_r": 0.46, "fseam": 0.35, "rseam": 0.46, "door2": 0.895, "pillars": [[0.0, 0.0, 0.035]], "cpillar": [1.05, -0.9], "details": L([
		fr([0.3, 0.77, 0.44, 0.525], "head", {"n": 2, "pod": 0.035, "rim": 0.01}),
		fr([0.77, 0.81, 0.45, 0.51], "amber", {"rim": 0.006}),
		fe([0.0, 0.485, 0.22, 0.045], "slats", {"rim": 0.012, "rf": "chrome", "pitch": 0.014}),
		fplate(0.33),
		fr([0.0, 0.44, 0.09, 0.17], "slats", {"rim": 0.008}),
		rr([0.42, 0.79, 0.53, 0.67], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.55, 0.65], "redd"),
		rplate(0.4),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.37, 2.08, 0.6),
	])}


## Early-90s stubby rally hatch: slim lamps, small grille, big bonnet scoop, fog lamps in the bumper, upright tailgate with tall tail lamps.
static func _pulsor() -> Dictionary:
	return {"seam_f": 0.36, "seam_r": 0.46, "fseam": 0.36, "rseam": 0.46, "cpillar": [1.62, -0.6], "details": L([
		fp([0.26, 0.46, 0.765, 0.45, 0.785, 0.53, 0.26, 0.54], "head", {"n": 2, "pod": 0.035, "rim": 0.01}),
		fr([0.0, 0.25, 0.47, 0.53], "slats", {"rim": 0.008}),
		badge(0.5, 0.02),
		fplate(0.34),
		fe([0.58, 0.18, 0.07, 0.045], "fog", {"rim": 0.01}),
		fr([0.0, 0.4, 0.08, 0.22], "mesh", {"rim": 0.012}),
		rr([0.42, 0.795, 0.46, 0.69], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.52, 0.64], "black"),
		rplate(0.4),
		exhaust(-0.5, 0.07),
		markers(-1.79, 0.38, 1.87, 0.6),
	])}


## Late-80s twin-turbo coupe: slim rectangular lamps, slatted grille, deep bumper intake, square tail with four round lamps, lip wing.
static func _skyrider32() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.45, "fseam": 0.34, "rseam": 0.45, "cpillar": [1.05, -0.9], "details": L([
		fr([0.32, 0.795, 0.44, 0.51], "head", {"n": 2, "pod": 0.032, "rim": 0.01}),
		fr([0.0, 0.3, 0.44, 0.51], "slats", {"rim": 0.008, "rf": "chrome"}),
		badge(0.475, 0.022),
		fplate(0.31),
		fr([0.0, 0.52, 0.08, 0.2], "mesh", {"rim": 0.012}),
		fr([0.56, 0.74, 0.12, 0.17], "amber", {"rim": 0.006}),
		re([0.36, 0.6, 0.07, 0.07], "red", {"rim": 0.012, "rf": "dark"}),
		re([0.6, 0.6, 0.07, 0.07], "red", {"rim": 0.012, "rf": "dark"}),
		rr([0.0, 0.26, 0.55, 0.65], "black"),
		rplate(0.39),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.36, 2.08, 0.59),
	])}


## Late-80s turbo coupe: very slim projector lamps across a low nose, no grille, notchback boot, wide tail lamps.
static func _sylva13() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.4, "fseam": 0.28, "rseam": 0.4, "cpillar": [1.12, -0.9], "details": L([
		fr([0.3, 0.775, 0.41, 0.46], "proj", {"n": 2, "pod": 0.024, "rim": 0.01}),
		fr([0.775, 0.815, 0.41, 0.45], "amber", {"rim": 0.006}),
		badge(0.43, 0.02),
		fplate(0.26),
		fr([0.0, 0.5, 0.09, 0.18], "slats", {"rim": 0.008}),
		fe([0.62, 0.14, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.35, 0.5, 0.59], "redd"),
		rr([0.35, 0.805, 0.49, 0.61], "red", {"bars": 2, "rim": 0.008}),
		badge(0.545, 0.022, "r"),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.3, 2.08, 0.54),
	])}


## Early-90s flat-six GT: wedge nose with slim wraparound lamps, glass canopy (black roof) with the window-in-window line along the side glass, full-width tail band.
static func _alcyon() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.42, "fseam": 0.26, "rseam": 0.42, "roof": "black", "cpillar": [1.32, -0.9], "details": L([
		fp([0.2, 0.39, 0.825, 0.37, 0.845, 0.43, 0.22, 0.445], "head", {"n": 3, "pod": 0.026, "rim": 0.01, "k": [-9, -1.8]}),
		badge(0.33, 0.022),
		fplate(0.23),
		fr([0.0, 0.52, 0.09, 0.17], "slats", {"rim": 0.008}),
		fe([0.64, 0.14, 0.05, 0.03], "fog", {"rim": 0.006}),
		sp([-0.55, 0.77, 1.15, 0.77, 1.15, 0.79, -0.5, 0.79], "paint", {"g": 0.84}),
		sr([0.3, 0.33, 0.64, 0.78], "paint", {"g": 0.84}),
		rr([0.0, 0.845, 0.51, 0.63], "red", {"bars": 2, "rim": 0.008}),
		badge(0.565, 0.022, "r"),
		rplate(0.36),
		exhaust(-0.45, 0.07),
		exhaust(0.45, 0.07),
		markers(-2.0, 0.28, 2.08, 0.56),
	])}


## Late-90s compact two-door coupe: slim angular lamps, thin grille, bumper intake, short boot with a lip spoiler, wide tail lamps.
static func _levyn() -> Dictionary:
	return {"seam_f": 0.33, "seam_r": 0.46, "fseam": 0.33, "rseam": 0.46, "cpillar": [1.02, -0.9], "details": L([
		fp([0.26, 0.43, 0.77, 0.42, 0.79, 0.5, 0.28, 0.51], "head", {"n": 2, "pod": 0.032, "rim": 0.01}),
		fr([0.0, 0.25, 0.45, 0.49], "slats", {"rim": 0.006}),
		badge(0.47, 0.02),
		fplate(0.31),
		fr([0.0, 0.46, 0.09, 0.19], "mesh", {"rim": 0.01}),
		rr([0.42, 0.79, 0.53, 0.67], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.55, 0.65], "redd"),
		rplate(0.4),
		exhaust(-0.5, 0.07),
		markers(-1.96, 0.35, 2.04, 0.6),
	])}


## Mid-90s four-door pillarless hardtop: slim lamps, narrow grille, low roofline, full-width tail lamp band.
static func _exivo() -> Dictionary:
	return {"seam_f": 0.33, "seam_r": 0.43, "fseam": 0.33, "rseam": 0.43, "door2": 0.91, "pillars": [[-0.05, 0.0, 0.02]], "cpillar": [1.05, -0.9], "details": L([
		fp([0.28, 0.44, 0.77, 0.43, 0.79, 0.5, 0.3, 0.51], "proj", {"n": 2, "pod": 0.03, "rim": 0.01}),
		fr([0.0, 0.27, 0.45, 0.495], "slats", {"rim": 0.006, "rf": "chrome"}),
		badge(0.472, 0.02),
		fplate(0.31),
		fr([0.0, 0.48, 0.09, 0.18], "mesh", {"rim": 0.01}),
		fe([0.62, 0.15, 0.05, 0.03], "fog", {"rim": 0.006}),
		rr([0.0, 0.3, 0.53, 0.62], "redd"),
		rr([0.3, 0.81, 0.52, 0.64], "red", {"bars": 2, "rim": 0.008}),
		badge(0.575, 0.022, "r"),
		rplate(0.37),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.35, 2.08, 0.57),
	])}


## Early-90s four-door hardtop: wide lamps, chrome-framed grille, fog lamps, four doors, wide tail lamps over a chrome garnish.
static func _marque() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.44, "fseam": 0.34, "rseam": 0.44, "door2": 0.975, "pillars": [[0.05, 0.0, 0.03]], "cpillar": [1.15, -0.9], "details": L([
		fr([0.3, 0.805, 0.44, 0.51], "head", {"n": 2, "pod": 0.034, "rim": 0.01}),
		badge(0.475, 0.024),
		fr([0.0, 0.29, 0.44, 0.51], "grid", {"pitch": 0.028, "rim": 0.012, "rf": "chrome"}),
		fplate(0.32),
		fr([0.0, 0.5, 0.09, 0.2], "mesh", {"rim": 0.012}),
		fe([0.64, 0.16, 0.06, 0.03], "fog", {"rim": 0.006}),
		rr([0.42, 0.815, 0.51, 0.65], "red", {"bars": 2, "rim": 0.008}),
		rr([0.0, 0.42, 0.53, 0.63], "chrome"),
		rplate(0.38),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.36, 2.08, 0.58),
	])}


## Mid-90s turbo city hatch: big oval lamps, small grille, bumper intake, near-vertical tailgate, tall corner tail lamps.
static func _starlite() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.44, "fseam": 0.34, "rseam": 0.44, "cpillar": [1.66, -0.5], "details": L([
		fe([0.52, 0.475, 0.2, 0.05], "head", {"n": 2, "pod": 0.035, "rim": 0.01, "k": [-9, -1.55]}),
		fe([0.0, 0.47, 0.18, 0.035], "slats", {"rim": 0.008, "pitch": 0.014}),
		badge(0.47, 0.02),
		fplate(0.31),
		fe([0.0, 0.16, 0.36, 0.08], "mesh", {"rim": 0.012}),
		rr([0.5, 0.765, 0.44, 0.67], "red", {"bars": 2, "rim": 0.008}),
		rplate(0.38),
		exhaust(-0.45, 0.07),
		markers(-1.7, 0.36, 1.78, 0.58),
	])}


## Late-80s twin-turbo GT: pop-up lamps over a slim slatted bumper, long glass hatch, square tail with a full-width lamp band.
static func _supremo70() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.4, "fseam": 0.26, "rseam": 0.4, "cpillar": [1.4, -0.8], "details": L([
		popups(-2.06, -1.76, 0.36, 0.74),
		fr([0.0, 0.81, 0.34, 0.4], "slats", {"rim": 0.008}),
		fr([0.67, 0.81, 0.29, 0.33], "amber", {"rim": 0.006}),
		badge(0.44, 0.022),
		fplate(0.22),
		fr([0.0, 0.5, 0.08, 0.16], "mesh", {"rim": 0.01}),
		rr([0.0, 0.22, 0.5, 0.59], "redd"),
		rr([0.22, 0.83, 0.49, 0.61], "red", {"bars": 2, "rim": 0.008}),
		badge(0.545, 0.022, "r"),
		rplate(0.34),
		exhaust(-0.5, 0.07),
		exhaust(0.5, 0.07),
		markers(-2.0, 0.28, 2.08, 0.54),
	])}


## Late-60s big-block sports car: hidden lamps, slim chrome bumpers, wide grille mouth, fender humps, louvres behind the front wheels, side pipes, fastback with a centre ridge, four round tail lamps.
static func _stingrey67() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "cpillar": [0.95, -1.2], "fuel": [], "details": L([
		popups(-2.04, -1.74, 0.4, 0.68),
		fr([0.42, 0.845, 0.2, 0.23], "chrome"),
		fe([0.0, 0.14, 0.5, 0.07], "grid", {"pitch": 0.03, "rim": 0.012, "rf": "chrome"}),
		badge(0.34, 0.03),
		re([0.36, 0.44, 0.055, 0.055], "red", {"rim": 0.012, "rf": "chrome"}),
		re([0.58, 0.44, 0.055, 0.055], "red", {"rim": 0.012, "rf": "chrome"}),
		rr([0.0, 0.845, 0.16, 0.19], "chrome"),
		rplate(0.26),
		sr([-0.6, 0.55, -0.12, -0.07], "chrome", {"rim": 0.008, "rf": "dark"}),
		sr([-0.95, -0.7, 0.28, 0.42], "vslats", {"pitch": 0.045, "rim": 0.006}),
		trect([0.5, 1.5, 0.0, 0.012], "dark"),
	])}
