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
		"mazdo_demia":
			return _demia()
		"toyoda_aristoc":
			return _aristoc()
		"mazdo_presto":
			return _presto()
		"mitsubashi_legnam":
			return _legnam()
		"deloreon_dm82":
			return _deloreon()
		"folks_beedle":
			return _beedle()
		"jagwire_series_e":
			return _jagwire()
		"fjord_mustanger68":
			return _mustanger68()
		"ashton_dv5":
			return _dv5()
		"bmv_dreier":
			return _dreier()
		"fjord_falkon":
			return _falkon()
		"pontiax_fyrebird":
			return _fyrebird()
		"dodgy_charjer":
			return _charjer()
		"ferraro_californio":
			return _californio()
		"fjord_gt41":
			return _gt41()
		"fjord_thunderburd66":
			return _thunderburd66()
		"jeap_wrangle":
			return _wrangle()
		"jeap_cherroky":
			return _cherroky()
		"rovar_ranger":
			return _ranger()
		"umn_altar":
			return _altar()
		"teslo_model_ess":
			return _model_ess()
		"teslo_cyburtruck":
			return _cyburtruck()
		"batmobeel_89":
			return _batmobeel()
		"ecto_uno":
			return _ecto()
		"nite_ryder_kitt":
			return _kitt()
		"ashton_dv5_agent":
			return _dv5_agent()
		"fjord_mustanger68_pursuit":
			return _mustanger68_pursuit()
		"fjord_falkon_interceptor":
			return _falkon_interceptor()
		"lightnin_mckween":
			return _mckween()
		"tow_matter":
			return _matter()
		"fjord_thunderburd66_roadtrip":
			return _thunderburd66_roadtrip()
		"deloreon_timeracer":
			return _timeracer()
		"folks_beedle53":
			return _beedle53()
		"bumbelbi_camarro":
			return _bumbelbi()
		"nissun_skyrider_hakosuka":
			return _hakosuka()
		"datsoon_240zed":
			return _240zed()
		"toyoda_2000gt":
			return _2000gt()
		"hondo_s2k":
			return _s2k()
		"nissun_sylva15":
			return _sylva15()
		"hondo_civvy_typer":
			return _civvy_typer()
		"mitsubashi_lancet_evo6":
			return _lancet_evo6()
		"subaro_impressor22b":
			return _impressor22b()
		"toyoda_celico_gt4":
			return _celico_gt4()
		"nissun_gtr35":
			return _gtr35()
		"toyoda_supremo90":
			return _supremo90()
		"lanchia_delto":
			return _delto()
		"lanchia_strato":
			return _strato()
		"audy_quatro_s1":
			return _quatro_s1()
		"peugeut_205t16":
			return _205t16()
		"fjord_escord_cosworthy":
			return _escord_cosworthy()
		"mino_cupper":
			return _mino_cupper()
		"fiad_cinquino":
			return _cinquino()
		"folks_golfo_gti":
			return _golfo_gti()
		"lamborgino_countash":
			return _countash()
		"ferraro_f40":
			return _f40()
		"ferraro_testarosso":
			return _testarosso()
		"porsha_930_turbo":
			return _930_turbo()
		"mclaran_f1":
			return _mclaran_f1()
		"jagwire_xj220":
			return _xj220()
		"mazdo_787r":
			return _787r()
		"toyoda_gtuno":
			return _gtuno()
		"nissun_r390":
			return _r390()
		"mercedez_clk_gtr":
			return _clk_gtr()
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


# --- car pass 5: Demio, three non-GT1 cars, iconic classics, off-roaders and electric cars ----------------------

## Late-90s tall city hatch: big swept lamps, small grille slot, upright tailgate with tall tail lamps.
static func _demia() -> Dictionary:
	return {"seam_f": 0.33, "seam_r": 0.44, "fseam": 0.33, "rseam": 0.44, "door2": 0.75, "pillars": [[0.1, 0.0, 0.035]], "cpillar": [1.6, -0.4], "details": L([
		fp([0.26, 0.42, 0.755, 0.4, 0.785, 0.51, 0.28, 0.52], "head", {"n": 2, "pod": 0.04, "rim": 0.01, "k": [-9, -1.6]}),
		rr([0.665, 0.785, 0.5, 0.96], "red", {"bars": 3, "rim": 0.008}),
		fr([0.0, 0.25, 0.44, 0.5], "slats", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.29),
		fr([0.0, 0.42, 0.09, 0.2], "mesh", {"rim": 0.012}),
		rplate(0.38),
		exhaust(-0.45, 0.07),
		markers(-1.7, 0.35, 1.78, 0.58),
	])}


## Early-90s big sports saloon: twin projector lamps under one lens, slim chrome grille, four doors, full-width tail lamp band.
static func _aristoc() -> Dictionary:
	return {"seam_f": 0.35, "seam_r": 0.46, "fseam": 0.35, "rseam": 0.46, "door2": 0.86, "pillars": [[0.02, 0.0, 0.035]], "cpillar": [1.1, -0.9], "details": L([
		fe([0.42, 0.487, 0.06, 0.03], "proj", {"rim": 0.008, "rf": "chrome"}),
		fe([0.62, 0.487, 0.06, 0.03], "proj", {"rim": 0.008, "rf": "chrome"}),
		rr([0.0, 0.86, 0.55, 0.67], "red", {"bars": 2, "rim": 0.008}),
		fr([0.3, 0.83, 0.45, 0.525], "dark", {"rim": 0.01}),
		fr([0.0, 0.28, 0.46, 0.52], "slats", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.33),
		fr([0.0, 0.5, 0.08, 0.17], "mesh", {"rim": 0.01}),
		rr([0.0, 0.3, 0.55, 0.67], "redd"),
		rplate(0.4),
		exhaust(-0.45, 0.07),
		exhaust(0.45, 0.07),
		markers(-2.0, 0.37, 2.08, 0.6),
	])}


## Early-90s small V6 coupe: slim oval lamps, tiny grille slot, short notch boot, slim tail band.
static func _presto() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.4, "fseam": 0.28, "rseam": 0.4, "cpillar": [0.95, -0.9], "details": L([
		fe([0.55, 0.42, 0.2, 0.04], "head", {"rim": 0.01, "k": [-9, -1.8]}),
		rr([0.25, 0.795, 0.49, 0.61], "red", {"bars": 2, "rim": 0.008}),
		fe([0.0, 0.42, 0.12, 0.025], "slats", {"rim": 0.008, "pitch": 0.012}),
		fplate(0.26),
		fe([0.0, 0.15, 0.36, 0.07], "mesh", {"rim": 0.012}),
		rr([0.0, 0.25, 0.5, 0.59], "redd"),
		rplate(0.34),
		exhaust(-0.45, 0.07),
		markers(-1.9, 0.3, 1.98, 0.54),
	])}


## Late-90s twin-turbo estate: sharp lamps, chrome grille, big intake, four doors, long roof with a tailgate, tall tail lamps.
static func _legnam() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.48, "fseam": 0.34, "rseam": 0.48, "door2": 0.72, "pillars": [[0.0, 0.0, 0.035], [1.2, 0.0, 0.035]], "cpillar": [1.95, -0.3], "details": L([
		fp([0.3, 0.43, 0.79, 0.42, 0.8, 0.51, 0.3, 0.52], "head", {"n": 2, "pod": 0.04, "rim": 0.01}),
		fe([0.6, 0.18, 0.07, 0.04], "fog", {"rim": 0.008}),
		rr([0.67, 0.82, 0.54, 0.96], "red", {"bars": 3, "rim": 0.008}),
		fr([0.0, 0.28, 0.43, 0.515], "grid", {"pitch": 0.03, "rim": 0.01, "rf": "chrome"}),
		fplate(0.33),
		fr([0.0, 0.44, 0.08, 0.22], "mesh", {"rim": 0.012}),
		trect([-0.2, 1.8, 0.58, 0.6], "black", {"rim": 0.006}),
		rr([0.0, 0.67, 0.78, 0.81], "chrome"),
		rplate(0.42),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.36, 2.08, 0.62),
	])}


## Early-80s stainless wedge: unpainted brushed steel, twin rectangular lamps either side of a black grille band, gull-wing doors, louvred black rear panel.
static func _deloreon() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.27, "fseam": 0.2, "rseam": 0.27, "brushed": true, "cpillar": [0.75, -1.2], "details": L([
		fr([0.36, 0.84, 0.3, 0.37], "head", {"n": 2, "pod": 0.04, "rim": 0.008, "rf": "chrome"}),
		rr([0.32, 0.86, 0.39, 0.52], "red", {"bars": 2, "vbars": 5, "rim": 0.008}),
		fr([0.0, 0.87, 0.29, 0.38], "black"),
		fr([0.0, 0.3, 0.3, 0.36], "slats", {"rim": 0.006}),
		fr([0.0, 0.9, 0.06, 0.16], "black"),
		fplate(0.15),
		tp([0.6, 0.0, 0.6, 0.6, 1.7, 0.7, 1.7, 0.0], "slats", {"pitch": 0.035, "rim": 0.008, "rf": "black"}),
		sr([-2.085, 2.085, 0.28, 0.33], "black"),
		rr([0.0, 0.89, 0.37, 0.59], "black"),
		rr([0.0, 0.3, 0.39, 0.52], "slats", {"rim": 0.006}),
		sr([-2.035, 2.035, 0.0, 0.1], "black"),
		rplate(0.21),
		exhaust(-0.35, 0.06),
		exhaust(0.35, 0.06),
		markers(-1.935, 0.22, 2.015, 0.41),
	])}


## Classic round bug: round lamps in the front wings, chrome bumpers, no grille, louvred engine lid and small round tail lamps.
static func _beedle() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.25, "fseam": 0.3, "rseam": 0.25, "cpillar": [0.7, -0.9], "fuel": [], "details": L([
		fe([0.6, 0.54, 0.075, 0.075], "head", {"rim": 0.016, "rf": "chrome", "k": [-9, -1.2]}),
		fe([0.3, 0.38, 0.03, 0.02], "amber", {"rim": 0.006}),
		re([0.58, 0.44, 0.05, 0.07], "red", {"rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.82, 0.18, 0.22], "chrome"),
		fplate(0.27),
		trect([-1.75, -0.8, 0.0, 0.012], "chrome"),
		rr([0.0, 0.82, 0.18, 0.22], "chrome"),
		tp([1.2, 0.0, 1.2, 0.2, 1.4, 0.2, 1.4, 0.0], "slats", {"pitch": 0.03, "rim": 0.006, "rf": "black"}),
		sr([-0.7, 0.7, 0.15, 0.165], "chrome"),
		sr([-0.74, 0.74, -0.06, 0.1], "black"),
		rplate(0.33),
		exhaust(-0.25, 0.12),
		exhaust(0.25, 0.12),
	])}


## Sixties long-bonnet GT: small oval mouth with a chrome bar, glass-covered lamps in the wing tips, chrome bumperettes, side-hinged rear hatch, small tail lamps.
static func _jagwire() -> Dictionary:
	return {"seam_f": 0.14, "seam_r": 0.24, "fseam": 0.14, "rseam": 0.24, "cpillar": [0.8, -1.3], "fuel": [], "details": L([
		fe([0.56, 0.31, 0.08, 0.06], "head", {"rim": 0.014, "rf": "glass", "k": [-9, -1.85]}),
		re([0.6, 0.4, 0.05, 0.035], "red", {"rim": 0.008, "rf": "chrome"}),
		re([0.6, 0.32, 0.04, 0.025], "amber", {"rim": 0.006}),
		fe([0.0, 0.2, 0.2, 0.08], "grid", {"pitch": 0.03, "rim": 0.012, "rf": "chrome"}),
		fr([0.0, 0.2, 0.195, 0.207], "chrome"),
		fr([0.28, 0.75, 0.11, 0.13], "chrome"),
		fplate(0.08),
		trect([-1.6, -0.55, 0.0, 0.008], "black"),
		rr([0.3, 0.79, 0.26, 0.29], "chrome"),
		rplate(0.18),
		exhaust(-0.08, 0.07),
		exhaust(0.08, 0.07),
	])}


## Late-60s fastback pony car: wide recessed black grille with the lamps in its ends, chrome bumper, side scoops ahead of the rear wheels, concave tail with three-bar lamps.
static func _mustanger68() -> Dictionary:
	return {"seam_f": 0.4, "seam_r": 0.4, "fseam": 0.4, "rseam": 0.4, "cpillar": [1.0, -1.4], "fuel": [], "details": L([
		fe([0.7, 0.53, 0.055, 0.055], "head", {"rim": 0.012, "rf": "chrome"}),
		rr([0.32, 0.8, 0.53, 0.67], "red", {"vbars": 3, "rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.82, 0.47, 0.59], "grid", {"pitch": 0.035, "rim": 0.014, "rf": "black"}),
		fr([0.0, 0.86, 0.42, 0.45], "chrome"),
		fplate(0.34),
		fr([0.0, 0.5, 0.1, 0.16], "black"),
		sp([0.5, 0.4, 0.78, 0.4, 0.78, 0.52, 0.6, 0.52], "black", {"rim": 0.008, "rf": "dark"}),
		sr([-1.75, 0.5, 0.505, 0.515], "dark"),
		rr([0.0, 0.84, 0.5, 0.7], "black"),
		rr([0.0, 0.86, 0.44, 0.47], "chrome"),
		rplate(0.34),
		exhaust(-0.55, 0.07),
		exhaust(0.55, 0.07),
		markers(-1.9, 0.42, 1.98, 0.54),
	])}


## Sixties grand tourer: tall rounded grille with a chrome surround and horizontal bars, round lamps under glass covers, slim chrome bumpers, small vertical tail lamps.
static func _dv5() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.34, "fseam": 0.28, "rseam": 0.34, "cpillar": [0.9, -1.2], "fuel": [], "details": L([
		fe([0.58, 0.43, 0.065, 0.065], "head", {"rim": 0.014, "rf": "glass", "k": [-9, -1.9]}),
		fe([0.56, 0.2, 0.03, 0.02], "amber", {"rim": 0.006}),
		rr([0.56, 0.66, 0.38, 0.6], "red", {"bars": 3, "rim": 0.008, "rf": "chrome"}),
		fe([0.0, 0.25, 0.15, 0.11], "slats", {"rim": 0.016, "rf": "chrome", "pitch": 0.02}),
		fr([0.22, 0.8, 0.13, 0.15], "chrome"),
		sr([-0.3, 1.1, 0.595, 0.608], "chrome"),
		rr([0.0, 0.8, 0.14, 0.17], "chrome"),
		fplate(0.1),
		rr([0.0, 0.8, 0.3, 0.33], "chrome"),
		sr([-1.0, -0.8, 0.33, 0.42], "vslats", {"pitch": 0.02, "rim": 0.006, "rf": "chrome"}),
		rplate(0.28),
		exhaust(-0.4, 0.07),
		exhaust(-0.32, 0.07),
	])}


## Late-80s compact two-door saloon: four round lamps across a black grille band, small split centre grille, slim chrome trim, wide tail lamps.
static func _dreier() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.46, "fseam": 0.34, "rseam": 0.46, "cpillar": [0.95, -0.6], "details": L([
		fe([0.44, 0.47, 0.045, 0.045], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.64, 0.47, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.34, 0.775, 0.54, 0.7], "red", {"bars": 3, "rim": 0.008}),
		fr([0.0, 0.785, 0.42, 0.52], "black"),
		fr([0.02, 0.12, 0.42, 0.525], "vslats", {"pitch": 0.014, "rim": 0.01, "rf": "chrome"}),
		fplate(0.31),
		fr([0.0, 0.795, 0.11, 0.2], "black"),
		sr([-1.565, 1.765, 0.69, 0.7], "chrome"),
		rr([0.0, 0.34, 0.56, 0.68], "black", {"bars": 3}),
		rplate(0.4),
		exhaust(-0.45, 0.07),
		markers(-1.965, 0.36, 2.045, 0.6),
	])}


## Mid-70s long muscle coupe: four round lamps in a full-width black grille, big bonnet scoop, slatted rear quarter vents, wide tail lamps.
static func _falkon() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.4, "fseam": 0.34, "rseam": 0.4, "cpillar": [1.0, -1.3], "fuel": [], "details": L([
		fe([0.55, 0.47, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.73, 0.47, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.34, 0.87, 0.51, 0.66], "red", {"bars": 2, "rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.88, 0.41, 0.53], "grid", {"pitch": 0.03, "rim": 0.012, "rf": "chrome"}),
		fr([0.0, 0.9, 0.36, 0.39], "chrome"),
		fplate(0.28),
		sr([1.0, 1.35, 0.78, 0.86], "vslats", {"pitch": 0.025, "rim": 0.006}),
		rr([0.0, 0.9, 0.43, 0.46], "chrome"),
		rplate(0.34),
		exhaust(-0.55, 0.07),
		exhaust(0.55, 0.07),
		markers(-2.0, 0.36, 2.08, 0.54),
	])}


## Late-70s muscle coupe: four square lamps in deep pods, black split beak, shaker scoop, glass T-roof panels, full-width black tail panel, fine gold pinstripes and a big gold bird on the bonnet (own drawing).
static func _fyrebird() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.38, "fseam": 0.3, "rseam": 0.38, "roof": "targa", "cpillar": [1.0, -1.2], "fuel": [], "details": L([
		fr([0.36, 0.83, 0.395, 0.465], "head", {"n": 2, "pod": 0.045, "rim": 0.006}),
		rr([0.3, 0.84, 0.51, 0.65], "red", {"bars": 4, "rim": 0.006, "rf": "black"}),
		fr([0.32, 0.86, 0.38, 0.48], "black", {"rim": 0.012, "rf": "dark"}),
		fp([0.03, 0.45, 0.26, 0.44, 0.26, 0.36, 0.03, 0.37], "grid", {"pitch": 0.02, "rim": 0.01, "rf": "black"}),
		fplate(0.25),
		fr([0.32, 0.86, 0.36, 0.368], "livery"),
		sr([-1.95, 2.05, 0.605, 0.613], "livery"),
		sr([-1.95, 2.05, 0.14, 0.148], "livery"),
		tp([-1.86, 0.0, -1.82, 0.05, -1.7, 0.045, -1.62, 0.03, -0.98, 0.03, -0.9, 0.0], "livery"),
		tp([-1.55, 0.03, -1.72, 0.22, -1.78, 0.42, -1.72, 0.56, -1.6, 0.5, -1.5, 0.56, -1.45, 0.46, -1.33, 0.52, -1.3, 0.4, -1.2, 0.44, -1.2, 0.3, -1.1, 0.3, -1.15, 0.16, -1.2, 0.03], "livery"),
		tp([-1.0, 0.0, -0.95, 0.1, -0.72, 0.2, -0.78, 0.1, -0.68, 0.08, -0.8, 0.0], "livery"),
		trect([-2.0, -0.45, 0.2, 0.21], "livery"),
		trect([-2.0, -0.45, 0.55, 0.56], "livery"),
		rr([0.0, 0.88, 0.48, 0.68], "redd", {"rim": 0.012, "rf": "black"}),
		rr([0.0, 0.88, 0.45, 0.458], "livery"),
		rplate(0.32),
		exhaust(-0.6, 0.07),
		exhaust(0.6, 0.07),
		markers(-2.0, 0.32, 2.08, 0.52),
	])}


## Late-60s muscle coupe: full-width black grille hiding the lamps, slim chrome bumper, long deck, full-width tail lamps in a black panel.
static func _charjer() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.4, "fseam": 0.34, "rseam": 0.4, "cpillar": [0.85, -0.9], "fuel": [], "details": L([
		rr([0.06, 0.85, 0.54, 0.67], "red", {"bars": 2, "rim": 0.006}),
		fr([0.0, 0.89, 0.4, 0.535], "grid", {"pitch": 0.03, "rim": 0.014, "rf": "chrome"}),
		fr([0.0, 0.02, 0.4, 0.535], "chrome"),
		fr([0.0, 0.9, 0.355, 0.385], "chrome"),
		fplate(0.27),
		rr([0.0, 0.89, 0.51, 0.7], "black", {"rim": 0.012, "rf": "chrome"}),
		rr([0.0, 0.9, 0.45, 0.48], "chrome"),
		rplate(0.34),
		exhaust(-0.55, 0.07),
		exhaust(0.55, 0.07),
		markers(-2.0, 0.36, 2.08, 0.54),
	])}


## Late-50s open two-seater: oval egg-crate grille, covered lamps far forward in the wings, chrome bumperettes, open cockpit with a low windscreen, small round tail lamps.
static func _californio() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.26, "fseam": 0.22, "rseam": 0.26, "cpillar": [4.0, 0.0], "fuel": [], "details": L([
		fe([0.6, 0.38, 0.07, 0.06], "head", {"rim": 0.014, "rf": "glass", "k": [-9, -1.9]}),
		re([0.6, 0.46, 0.045, 0.045], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.6, 0.37, 0.035, 0.03], "amber", {"rim": 0.006}),
		fe([0.0, 0.25, 0.24, 0.1], "grid", {"pitch": 0.025, "rim": 0.014, "rf": "chrome"}),
		fr([0.3, 0.8, 0.14, 0.16], "chrome"),
		tp([-1.3, 0.0, -1.3, 0.15, -1.0, 0.15, -1.0, 0.0], "slats", {"pitch": 0.02, "rim": 0.006, "rf": "chrome"}),
		rr([0.3, 0.8, 0.26, 0.29], "chrome"),
		trect([0.06, 0.88, 0.0, 0.71], "dark"),
		trect([0.522, 0.722, 0.08, 0.36], "black", {"rim": 0.01, "rf": "dark"}),
		sr([0.11, 0.85, 0.605, 0.66], "dark"),
		rplate(0.2),
		exhaust(-0.35, 0.07),
		exhaust(-0.25, 0.07),
		exhaust(0.25, 0.07),
		exhaust(0.35, 0.07),
	])}


## Mid-60s low endurance coupe: oval nose intake, covered round lamps in the front wings, doors cut into the roof, rear-quarter intakes, mesh tail with round lamps.
static func _gt41() -> Dictionary:
	return {"seam_f": 0.12, "seam_r": 0.26, "fseam": 0.12, "rseam": 0.26, "cpillar": [0.4, -1.0], "fuel": [], "details": L([
		fe([0.6, 0.29, 0.065, 0.045], "head", {"rim": 0.012, "rf": "glass", "k": [-9, -1.715]}),
		fe([0.75, 0.2, 0.03, 0.02], "amber", {"rim": 0.006}),
		re([0.68, 0.48, 0.05, 0.05], "red", {"rim": 0.01, "rf": "dark"}),
		fe([0.0, 0.16, 0.22, 0.06], "mesh", {"rim": 0.012}),
		trect([-1.75, -1.4, 0.15, 0.4], "black", {"rim": 0.008, "rf": "dark"}),
		sp([0.42, 0.45, 0.8, 0.45, 0.8, 0.6, 0.55, 0.62], "black", {"rim": 0.008, "rf": "dark"}),
		tp([0.9, 0.05, 0.9, 0.45, 1.6, 0.45, 1.6, 0.05], "vent", {"rim": 0.008}),
		rr([0.0, 0.83, 0.12, 0.56], "mesh"),
		exhaust(-0.2, 0.2),
		exhaust(0.2, 0.2),
	])}


## Mid-60s personal-luxury convertible: wide chrome egg-crate grille with twin round lamps each side, open cockpit, full-width chrome-framed tail lamps.
static func _thunderburd66() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.32, "fseam": 0.34, "rseam": 0.32, "cpillar": [4.0, 0.0], "fuel": [], "details": L([
		fe([0.56, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.74, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.0, 0.89, 0.43, 0.6], "red", {"bars": 2, "rim": 0.016, "rf": "chrome"}),
		fr([0.0, 0.88, 0.4, 0.52], "grid", {"pitch": 0.025, "rim": 0.016, "rf": "chrome"}),
		fr([0.0, 0.91, 0.345, 0.38], "chrome"),
		fplate(0.27),
		rr([0.0, 0.91, 0.36, 0.4], "chrome"),
		sr([-1.9, 1.9, 0.3, 0.315], "chrome"),
		trect([-0.14, 0.93, 0.0, 0.79], "dark"),
		trect([0.459, 0.659, 0.08, 0.36], "black", {"rim": 0.01, "rf": "dark"}),
		sr([-0.09, 0.9, 0.665, 0.72], "dark"),
		rplate(0.26),
		exhaust(-0.55, 0.07),
		exhaust(0.55, 0.07),
		markers(-2.0, 0.36, 2.08, 0.46),
	])}


## Boxy open-top off-roader: round lamps either side of a slotted grille, black bumpers and flares, fabric soft top, spare wheel on the tailgate.
static func _wrangle() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.11, "fseam": 0.2, "rseam": 0.11, "roof": "fabric", "cpillar": [1.0, -0.2], "fuel": [], "details": L([
		fe([0.45, 0.3, 0.08, 0.08], "head", {"rim": 0.014, "rf": "chrome"}),
		fe([0.45, 0.17, 0.04, 0.02], "amber", {"rim": 0.006}),
		rr([0.73, 0.83, 0.2, 0.4], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.85, 0.0, 0.14], "black"),
		fr([0.0, 0.3, 0.18, 0.44], "vslats", {"pitch": 0.05, "rim": 0.01}),
		fplate(0.17),
		rr([0.0, 0.85, 0.0, 0.14], "black"),
		re([0.0, 0.42, 0.2, 0.2], "black", {"rim": 0.03, "rf": "grey"}),
		exhaust(-0.5, 0.05),
	])}


## Square-cut off-roader: twin rectangular lamps each side of a slotted grille, black bumpers, four doors, upright tailgate with tall tail lamps.
static func _cherroky() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.15, "fseam": 0.2, "rseam": 0.15, "door2": 0.75, "pillars": [[0.05, 0.0, 0.04]], "cpillar": [1.9, -0.1], "details": L([
		fr([0.4, 0.77, 0.29, 0.39], "head", {"n": 2, "pod": 0.05, "rim": 0.006}),
		rr([0.71, 0.82, 0.22, 0.5], "red", {"bars": 3, "rim": 0.008}),
		fr([0.0, 0.84, 0.0, 0.15], "black"),
		fr([0.0, 0.8, 0.26, 0.42], "black", {"rim": 0.012, "rf": "chrome"}),
		fr([0.0, 0.37, 0.28, 0.4], "vslats", {"pitch": 0.04}),
		fplate(0.2),
		rr([0.0, 0.84, 0.0, 0.15], "black"),
		rplate(0.18),
		exhaust(-0.5, 0.05),
	])}


## Classic two-door luxury off-roader: round lamps in a wide black slatted grille, clamshell bonnet, tall glasshouse with thin pillars, split tailgate with small low tail lamps.
static func _ranger() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.15, "fseam": 0.22, "rseam": 0.15, "cpillar": [1.95, -0.1], "fuel": [], "details": L([
		fe([0.62, 0.36, 0.07, 0.07], "head", {"rim": 0.012, "rf": "chrome"}),
		fr([0.6, 0.72, 0.22, 0.26], "amber", {"rim": 0.006}),
		rr([0.69, 0.84, 0.2, 0.3], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.87, 0.0, 0.15], "black"),
		fr([0.0, 0.81, 0.28, 0.45], "slats", {"pitch": 0.025, "rim": 0.01}),
		fplate(0.2),
		sr([-2.1, 2.1, 0.5, 0.52], "black"),
		rr([0.0, 0.87, 0.0, 0.15], "black"),
		rr([0.0, 0.85, 0.42, 0.44], "black"),
		rplate(0.18),
		exhaust(-0.5, 0.05),
	])}


## Slab-sided utility 4x4: round lamps in a flat black grille panel, flat bonnet, black bumpers, upright windscreen, spare wheel on the rear door.
static func _altar() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.17, "fseam": 0.26, "rseam": 0.17, "cpillar": [1.75, 0.0], "fuel": [], "details": L([
		fe([0.56, 0.39, 0.08, 0.08], "head", {"rim": 0.014, "rf": "black"}),
		fr([0.5, 0.64, 0.22, 0.26], "amber", {"rim": 0.006}),
		rr([0.7, 0.8, 0.22, 0.38], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.82, 0.0, 0.16], "black"),
		fr([0.0, 0.78, 0.26, 0.5], "slats", {"pitch": 0.03, "rim": 0.012, "rf": "black"}),
		fplate(0.2),
		rr([0.0, 0.82, 0.0, 0.16], "black"),
		re([-0.3, 0.5, 0.2, 0.2], "black", {"rim": 0.03, "rf": "grey"}),
		exhaust(-0.5, 0.05),
	])}


## Modern battery-electric saloon: slim swept lamps, smooth grille-less nose, small lower intake, dark glass roof, four doors, slim tail lamps, no exhausts.
static func _model_ess() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.42, "fseam": 0.28, "rseam": 0.42, "roof": "black", "door2": 0.9, "pillars": [[0.05, 0.0, 0.03]], "cpillar": [1.45, -0.6], "details": L([
		fp([0.42, 0.42, 0.88, 0.4, 0.9, 0.45, 0.46, 0.46], "proj", {"n": 2, "pod": 0.03, "rim": 0.008, "k": [-9, -1.8]}),
		rp([0.4, 0.64, 0.89, 0.62, 0.89, 0.71, 0.4, 0.7], "red", {"rim": 0.008}),
		fe([0.0, 0.39, 0.14, 0.02], "black", {"rim": 0.008}),
		fr([0.0, 0.46, 0.08, 0.15], "mesh", {"rim": 0.012}),
		fplate(0.25),
		rr([0.0, 0.4, 0.66, 0.68], "chrome"),
		rplate(0.36),
		markers(-2.0, 0.3, 2.08, 0.56),
	])}


## Angular electric pickup: flat brushed-steel panels, full-width light bar front and rear, no grille, black arch trim, no exhausts.
static func _cyburtruck() -> Dictionary:
	return {"brushed": true, "seam_f": 0.4, "seam_r": 0.5, "fseam": 0.4, "rseam": 0.5, "cpillar": [0.0, -1.2], "fuel": [], "door2": 0.75, "pillars": [[-0.3, 0.0, 0.03]], "details": L([
		fr([0.0, 0.9, 0.62, 0.645], "white", {"rim": 0.006, "rf": "black"}),
		rr([0.0, 0.9, 0.77, 0.8], "red", {"rim": 0.006, "rf": "black"}),
		fr([0.0, 0.92, 0.0, 0.14], "black"),
		fplate(0.2),
		rr([0.0, 0.92, 0.0, 0.16], "black"),
		tp([0.75, 0.0, 0.75, 0.84, 2.15, 0.84, 2.15, 0.0], "black"),
		rplate(0.4),
	])}


# --- car pass 6: film and cartoon cars (D-076), own drawings ------------------------------------------------

## Film jet car: big round turbine intake in the nose, long black bonnet, small central canopy, tall rear fins, jet exhaust.
static func _batmobeel() -> Dictionary:
	return {"seam_f": 0.14, "seam_r": 0.24, "fseam": 0.14, "rseam": 0.24, "cpillar": [1.0, -0.6], "fuel": [], "details": L([
		fr([0.6, 0.85, 0.22, 0.25], "head", {"rim": 0.006}),
		rr([0.62, 0.86, 0.28, 0.42], "red", {"bars": 3, "rim": 0.006}),
		fe([0.0, 0.22, 0.22, 0.13], "vslats", {"pitch": 0.025, "rim": 0.03, "rf": "chrome"}),
		fr([0.0, 0.93, 0.04, 0.1], "black"),
		tp([-1.6, 0.0, -1.6, 0.2, -0.5, 0.3, -0.5, 0.0], "vent", {"rim": 0.008}),
		re([0.0, 0.32, 0.17, 0.15], "black", {"rim": 0.035, "rf": "grey"}),
		re([0.0, 0.32, 0.09, 0.08], "dark", {"rim": 0.02, "rf": "mesh"}),
		sp([-0.4, 0.2, 0.3, 0.2, 0.2, 0.34, -0.3, 0.32], "vent", {"rim": 0.008}),
	])}


## Film ghost-hunting ambulance: white long-roof body, tail fins with red tips, red stripes, crowded roof rack with an unlit light-bar housing, red no-ghost style door emblem (own drawing).
static func _ecto() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.38, "fseam": 0.34, "rseam": 0.38, "door2": 0.72, "pillars": [[0.0, 0.0, 0.04], [0.85, 0.0, 0.04]], "cpillar": [1.38, -0.6], "fuel": [], "details": L([
		sp([-0.45, 0.49, -0.42, 0.52, -0.25, 0.35, -0.28, 0.32], "livery"),
		sp([-0.385, 0.35, -0.4, 0.44, -0.38, 0.485, -0.32, 0.485, -0.3, 0.44, -0.315, 0.35, -0.35, 0.37], "black"),
		sp([-0.24, 0.42, -0.251, 0.468, -0.281, 0.506, -0.326, 0.527, -0.374, 0.527, -0.419, 0.506, -0.449, 0.468, -0.46, 0.42, -0.449, 0.372, -0.419, 0.334, -0.374, 0.313, -0.326, 0.313, -0.281, 0.334, -0.251, 0.372], "white"),
		sp([-0.215, 0.42, -0.228, 0.479, -0.266, 0.526, -0.32, 0.552, -0.38, 0.552, -0.434, 0.526, -0.472, 0.479, -0.485, 0.42, -0.472, 0.361, -0.434, 0.314, -0.38, 0.288, -0.32, 0.288, -0.266, 0.314, -0.228, 0.361], "livery"),
		fr([0.0, 0.82, 0.39, 0.51], "grid", {"pitch": 0.025, "rim": 0.014, "rf": "chrome"}),
		fe([0.58, 0.45, 0.045, 0.045], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.74, 0.45, 0.045, 0.045], "head", {"rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.89, 0.33, 0.37], "chrome"),
		fplate(0.24),
		sr([-2.05, 2.15, 0.6, 0.635], "livery"),
		sp([1.75, 0.74, 2.2, 0.86, 2.2, 0.97, 1.9, 0.84], "livery"),
		re([0.82, 0.84, 0.045, 0.075], "red", {"rim": 0.012, "rf": "chrome"}),
		rr([0.0, 0.89, 0.2, 0.24], "chrome"),
		trect([-0.44, -0.24, 0.05, 0.72], "black", {"rim": 0.014, "rf": "chrome"}),
		trect([-0.4, -0.28, 0.09, 0.68], "dark", {"rim": 0.01, "rf": "grey"}),
		trect([-0.15, 1.35, 0.66, 0.7], "chrome", {"rim": 0.006, "rf": "black"}),
		trect([-0.1, 0.35, 0.1, 0.4], "dark", {"rim": 0.012, "rf": "chrome"}),
		trect([0.45, 0.8, 0.0, 0.25], "black", {"rim": 0.01, "rf": "grey"}),
		trect([0.45, 1.1, 0.35, 0.45], "chrome", {"rim": 0.008, "rf": "dark"}),
		trect([0.85, 1.25, 0.05, 0.3], "dark", {"rim": 0.012, "rf": "chrome"}),
		tp([1.24, 0.52, 1.231, 0.559, 1.206, 0.59, 1.17, 0.608, 1.13, 0.608, 1.094, 0.59, 1.069, 0.559, 1.06, 0.52, 1.069, 0.481, 1.094, 0.45, 1.13, 0.432, 1.17, 0.432, 1.206, 0.45, 1.231, 0.481], "black"),
		trect([1.28, 1.42, 0.0, 0.6], "black", {"rim": 0.008, "rf": "chrome"}),
		trect([-0.2, 1.4, 0.02, 0.05], "chrome", {"rim": 0.006, "rf": "black"}),
		rplate(0.32),
		exhaust(-0.5, 0.07),
		markers(-2.0, 0.36, 2.08, 0.52),
	])}


## Film talking car: black early-80s pony-car wedge, pop-up lamps, a dark scanner slot across the pointed nose (the moving light is added in-game), T-roof, full-width tail lamps.
static func _kitt() -> Dictionary:
	return {"seam_f": 0.18, "seam_r": 0.36, "fseam": 0.18, "rseam": 0.36, "roof": "targa", "cpillar": [1.1, -1.2], "fuel": [], "details": L([
		fr([0.76, 0.85, 0.27, 0.3], "amber", {"rim": 0.006}),
		rr([0.24, 0.83, 0.5, 0.62], "red", {"bars": 3, "rim": 0.006}),
		popups(-2.08, -1.78, 0.3, 0.72),
		fr([0.0, 0.78, 0.325, 0.365], "black", {"rim": 0.006, "rf": "dark"}),
		fr([0.0, 0.4, 0.1, 0.16], "slats", {"rim": 0.006}),
		fplate(0.15),
		rr([0.0, 0.86, 0.48, 0.64], "black", {"rim": 0.008, "rf": "dark"}),
		rplate(0.3),
		exhaust(-0.5, 0.07),
		exhaust(0.5, 0.07),
		markers(-2.0, 0.2, 2.08, 0.5),
	])}


## Film agent's grand tourer: the silver DV5 with gun barrels behind the front indicators, a three-way revolving number plate and a rear armour plate lip.
static func _dv5_agent() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.34, "fseam": 0.28, "rseam": 0.34, "cpillar": [0.9, -1.2], "fuel": [], "details": L([
		fe([0.58, 0.43, 0.065, 0.065], "head", {"rim": 0.014, "rf": "glass", "k": [-9, -1.9]}),
		rr([0.56, 0.66, 0.38, 0.6], "red", {"bars": 3, "rim": 0.008, "rf": "chrome"}),
		fe([0.56, 0.2, 0.028, 0.028], "black", {"rim": 0.012, "rf": "chrome"}),
		fe([0.0, 0.25, 0.15, 0.11], "slats", {"rim": 0.016, "rf": "chrome", "pitch": 0.02}),
		fr([0.22, 0.8, 0.13, 0.15], "chrome"),
		fr([0.0, 0.17, 0.05, 0.12], "vslats", {"pitch": 0.1, "rim": 0.008, "rf": "chrome"}),
		rr([0.0, 0.17, 0.22, 0.29], "vslats", {"pitch": 0.1, "rim": 0.008, "rf": "chrome"}),
		rr([0.0, 0.76, 0.34, 0.37], "grey", {"rim": 0.006, "rf": "black"}),
		sr([-1.0, -0.8, 0.33, 0.42], "vslats", {"pitch": 0.02, "rim": 0.006, "rf": "chrome"}),
		exhaust(-0.4, 0.07),
		exhaust(-0.32, 0.07),
	])}


## Film chase fastback: dark green, plain black grille with no emblem and no fog lamps, blacked-out side scoops, no badges, plain dark wheels.
static func _mustanger68_pursuit() -> Dictionary:
	return {"seam_f": 0.4, "seam_r": 0.4, "fseam": 0.4, "rseam": 0.4, "cpillar": [1.0, -1.4], "fuel": [], "details": L([
		fe([0.7, 0.53, 0.055, 0.055], "head", {"rim": 0.012, "rf": "dark"}),
		rr([0.32, 0.8, 0.53, 0.67], "red", {"vbars": 3, "rim": 0.01, "rf": "black"}),
		fr([0.0, 0.82, 0.47, 0.59], "mesh", {"rim": 0.012, "rf": "black"}),
		fr([0.0, 0.86, 0.42, 0.45], "chrome"),
		fplate(0.34),
		sp([0.55, 0.42, 0.85, 0.42, 0.85, 0.52, 0.65, 0.52], "black"),
		rr([0.0, 0.84, 0.5, 0.7], "black"),
		rr([0.0, 0.86, 0.44, 0.47], "chrome"),
		rplate(0.34),
		exhaust(-0.55, 0.07),
		exhaust(0.55, 0.07),
		markers(-1.9, 0.42, 1.98, 0.54),
	])}


## Film pursuit special: black coupe, angled nose spoiler, supercharger blower through the bonnet, roof and boot spoilers, side exhaust pipes ahead of the rear wheels.
static func _falkon_interceptor() -> Dictionary:
	return {"seam_f": 0.36, "seam_r": 0.44, "fseam": 0.36, "rseam": 0.44, "cpillar": [0.75, -0.5], "fuel": [], "details": L([
		fe([0.55, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.73, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.34, 0.9, 0.55, 0.7], "red", {"bars": 2, "rim": 0.01, "rf": "black"}),
		fr([0.0, 0.91, 0.38, 0.52], "grid", {"pitch": 0.03, "rim": 0.012, "rf": "black"}),
		fr([0.0, 0.94, 0.0, 0.36], "black"),
		trect([-1.45, -1.36, 0.0, 0.27], "grid", {"pitch": 0.03, "rim": 0.01, "rf": "black"}),
		trect([-1.36, -0.85, 0.0, 0.27], "chrome", {"rim": 0.012, "rf": "dark"}),
		sr([-1.45, -0.85, 0.62, 0.9], "chrome", {"rim": 0.01, "rf": "dark"}),
		trect([0.52, 0.66, 0.0, 0.7], "black"),
		sr([-0.6, 0.85, 0.02, 0.06], "chrome", {"rim": 0.006, "rf": "dark"}),
		sr([-0.6, 0.85, 0.075, 0.115], "chrome", {"rim": 0.006, "rf": "dark"}),
		sr([1.0, 1.35, 0.78, 0.86], "vslats", {"pitch": 0.025, "rim": 0.006}),
		rplate(0.38),
		markers(-2.0, 0.38, 2.08, 0.58),
	])}


## Cartoon stock-car racer: bright red, big eyes across the windscreen, a wide grin in the front bumper, yellow lightning bolts down the sides, number 95 on the doors, lip spoiler.
static func _mckween() -> Dictionary:
	return {"seam_f": 0.29, "seam_r": 0.32, "fseam": 0.29, "rseam": 0.32, "cpillar": [0.85, -1.2], "fuel": [], "details": L([
		tp([-0.29, 0.203, -0.301, 0.233, -0.331, 0.252, -0.369, 0.252, -0.399, 0.233, -0.41, 0.203, -0.399, 0.173, -0.369, 0.154, -0.331, 0.154, -0.301, 0.173], "black"),
		tp([-0.24, 0.203, -0.255, 0.25, -0.295, 0.284, -0.35, 0.297, -0.405, 0.284, -0.445, 0.25, -0.46, 0.203, -0.445, 0.156, -0.405, 0.122, -0.35, 0.11, -0.295, 0.122, -0.255, 0.156], "glass"),
		tp([-0.16, 0.22, -0.175, 0.285, -0.219, 0.34, -0.283, 0.377, -0.36, 0.39, -0.437, 0.377, -0.501, 0.34, -0.545, 0.285, -0.56, 0.22, -0.545, 0.155, -0.501, 0.1, -0.437, 0.063, -0.36, 0.05, -0.283, 0.063, -0.219, 0.1, -0.175, 0.155], "white", {"rim": 0.012, "rf": "black"}),
		fp([0.0, 0.2, 0.25, 0.22, 0.45, 0.28, 0.48, 0.25, 0.4, 0.19, 0.2, 0.13, 0.0, 0.12], "black", {"rim": 0.008, "rf": "dark"}),
		fe([0.62, 0.46, 0.1, 0.03], "head", {"rim": 0.008, "k": [-9, -1.85]}),
		sp([1.55, 0.55, 0.55, 0.5, 0.62, 0.56, -0.6, 0.44, 0.2, 0.4, 0.12, 0.35, 1.55, 0.45], "livery"),
		rr([0.45, 0.9, 0.5, 0.58], "red", {"rim": 0.008, "rf": "black"}),
		exhaust(-0.3, 0.07),
	])}


## Cartoon tow truck: rusty brown with teal patches, cartoon eyes in the windscreen, buck teeth in the grille, one headlamp missing, open bed kept clear at the back for the modelled tow boom.
static func _matter() -> Dictionary:
	return {"seam_f": 0.38, "seam_r": 0.2, "fseam": 0.38, "rseam": 0.2, "cpillar": [0.15, 0.0], "fuel": [], "details": L([
		tp([-0.355, 0.203, -0.36, 0.233, -0.37, 0.252, -0.383, 0.252, -0.393, 0.233, -0.398, 0.203, -0.393, 0.173, -0.383, 0.154, -0.37, 0.154, -0.36, 0.173], "black"),
		tp([-0.338, 0.203, -0.343, 0.25, -0.357, 0.284, -0.377, 0.297, -0.396, 0.284, -0.41, 0.25, -0.415, 0.203, -0.41, 0.156, -0.396, 0.122, -0.377, 0.11, -0.357, 0.122, -0.343, 0.156], "glass"),
		tp([-0.31, 0.22, -0.315, 0.285, -0.331, 0.34, -0.353, 0.377, -0.38, 0.39, -0.407, 0.377, -0.429, 0.34, -0.445, 0.285, -0.45, 0.22, -0.445, 0.155, -0.429, 0.1, -0.407, 0.063, -0.38, 0.05, -0.353, 0.063, -0.331, 0.1, -0.315, 0.155], "white", {"rim": 0.012, "rf": "black"}),
		fe([0.6, 0.56, 0.06, 0.06], "head", {"rim": 0.014, "rf": "chrome", "signed": true}),
		fe([-0.6, 0.56, 0.06, 0.06], "black", {"rim": 0.014, "rf": "grey", "signed": true}),
		fr([0.015, 0.1, 0.3, 0.4], "white", {"rim": 0.006, "rf": "black"}),
		fr([0.0, 0.32, 0.3, 0.55], "vslats", {"pitch": 0.03, "rim": 0.014, "rf": "chrome"}),
		fr([0.0, 0.86, 0.06, 0.14], "grey"),
		sp([-1.9, 0.3, -1.5, 0.28, -1.4, 0.5, -1.75, 0.55], "livery"),
		sp([-0.3, 0.2, 0.05, 0.25, 0.1, 0.55, -0.25, 0.6], "livery"),
		sp([0.5, 0.25, 1.1, 0.22, 1.2, 0.45, 0.6, 0.5], "paint", {"g": 0.45}),
		trect([-1.6, -1.0, 0.1, 0.35], "livery"),
		trect([0.35, 2.0, 0.0, 0.76], "dark", {"rim": 0.01, "rf": "black"}),
		trect([0.35, 2.0, 0.2, 0.23], "grey"),
		rr([0.76, 0.84, 0.28, 0.36], "red", {"rim": 0.006}),
		exhaust(-0.5, 0.07),
	])}


## Film road-trip convertible: turquoise, top down, white seats, luggage piled on the back seat, chrome grille with twin lamps.
static func _thunderburd66_roadtrip() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.32, "fseam": 0.34, "rseam": 0.32, "cpillar": [4.0, 0.0], "fuel": [], "details": L([
		fe([0.56, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.74, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.0, 0.89, 0.43, 0.6], "red", {"bars": 2, "rim": 0.016, "rf": "chrome"}),
		fr([0.0, 0.88, 0.4, 0.52], "grid", {"pitch": 0.025, "rim": 0.016, "rf": "chrome"}),
		fr([0.0, 0.91, 0.345, 0.38], "chrome"),
		fplate(0.27),
		trect([0.45, 0.75, 0.05, 0.4], "grey", {"rim": 0.012, "rf": "black"}),
		trect([0.5, 0.8, 0.45, 0.7], "fabric", {"rim": 0.012, "rf": "black"}),
		trect([0.05, 0.3, 0.1, 0.7], "paint", {"g": 0.97, "rim": 0.01, "rf": "dark"}),
		trect([-0.14, 0.93, 0.0, 0.79], "dark"),
		sr([-0.09, 0.9, 0.665, 0.72], "dark"),
		rr([0.0, 0.91, 0.36, 0.4], "chrome"),
		sr([-1.9, 1.9, 0.3, 0.315], "chrome"),
		rplate(0.26),
		exhaust(-0.55, 0.07),
		exhaust(0.55, 0.07),
		markers(-2.0, 0.36, 2.08, 0.46),
	])}


## Film time machine: the stainless gull-wing with ribbed vents and coils on the engine deck, a roof canister at the back, cable runs along the sides and a vented rear panel.
static func _timeracer() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.27, "fseam": 0.2, "rseam": 0.27, "brushed": true, "cpillar": [0.75, -1.2], "details": L([
		fr([0.36, 0.84, 0.3, 0.37], "head", {"n": 2, "pod": 0.04, "rim": 0.008, "rf": "chrome"}),
		fr([0.0, 0.87, 0.29, 0.38], "black"),
		fr([0.0, 0.3, 0.3, 0.36], "slats", {"rim": 0.006}),
		fr([0.0, 0.9, 0.06, 0.16], "black"),
		fplate(0.15),
		tp([0.72, 0.0, 0.708, 0.043, 0.675, 0.078, 0.627, 0.097, 0.573, 0.097, 0.525, 0.078, 0.492, 0.043, 0.48, 0.0, 0.492, -0.043, 0.525, -0.078, 0.573, -0.097, 0.627, -0.097, 0.675, -0.078, 0.708, -0.043], "chrome", {"rim": 0.012, "rf": "black"}),
		trect([0.95, 1.65, 0.12, 0.16], "chrome", {"rim": 0.006, "rf": "black"}),
		trect([0.95, 1.65, 0.36, 0.4], "chrome", {"rim": 0.006, "rf": "black"}),
		trect([0.9, 1.75, 0.0, 0.6], "grid", {"pitch": 0.03, "rim": 0.01, "rf": "dark"}),
		sr([-2.085, 2.085, 0.28, 0.33], "black"),
		tp([0.6, 0.0, 0.6, 0.6, 0.88, 0.62, 0.88, 0.0], "slats", {"pitch": 0.035, "rim": 0.008, "rf": "black"}),
		sr([0.2, 1.6, 0.6, 0.612], "black"),
		sr([1.6, 2.0, 0.3, 0.5], "grid", {"pitch": 0.025, "rim": 0.008, "rf": "dark"}),
		rr([0.32, 0.86, 0.39, 0.52], "red", {"bars": 2, "vbars": 5, "rim": 0.008}),
		rr([0.0, 0.3, 0.37, 0.59], "grid", {"pitch": 0.03, "rim": 0.01, "rf": "chrome"}),
		rr([0.0, 0.89, 0.37, 0.59], "black"),
		sr([-2.035, 2.035, 0.0, 0.1], "black"),
		rplate(0.21),
		exhaust(-0.35, 0.06),
		exhaust(0.35, 0.06),
		markers(-1.935, 0.22, 2.015, 0.41),
	])}


## Film racing bug: pearl white, red-white-blue stripes over the whole body, number 53 roundels on the doors and bonnet, chrome bumpers.
static func _beedle53() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.25, "fseam": 0.3, "rseam": 0.25, "cpillar": [0.7, -0.9], "fuel": [], "details": L([
		fe([0.6, 0.54, 0.075, 0.075], "head", {"rim": 0.016, "rf": "chrome", "k": [-9, -1.2]}),
		re([0.58, 0.44, 0.05, 0.07], "red", {"rim": 0.01, "rf": "chrome"}),
		tp([-1.32, 0.0, -1.323, 0.013, -1.331, 0.023, -1.343, 0.029, -1.357, 0.029, -1.369, 0.023, -1.377, 0.013, -1.38, 0.0, -1.377, -0.013, -1.369, -0.023, -1.357, -0.029, -1.343, -0.029, -1.331, -0.023, -1.323, -0.013], "black"),
		tp([-1.19, 0.0, -1.206, 0.069, -1.25, 0.125, -1.314, 0.156, -1.386, 0.156, -1.45, 0.125, -1.494, 0.069, -1.51, 0.0, -1.494, -0.069, -1.45, -0.125, -1.386, -0.156, -1.314, -0.156, -1.25, -0.125, -1.206, -0.069], "paint", {"g": 0.98, "rim": 0.012, "rf": "black"}),
		trect([-2.2, 2.2, 0.0, 0.05], "red"),
		trect([-2.2, 2.2, 0.05, 0.07], "paint", {"g": 0.98}),
		trect([-2.2, 2.2, 0.07, 0.1], "livery"),
		fr([0.0, 0.05, 0.25, 0.6], "red"),
		fr([0.07, 0.1, 0.25, 0.6], "livery"),
		rr([0.0, 0.05, 0.25, 0.6], "red"),
		rr([0.07, 0.1, 0.25, 0.6], "livery"),
		fe([0.3, 0.38, 0.03, 0.02], "amber", {"rim": 0.006}),
		fr([0.0, 0.82, 0.18, 0.22], "chrome"),
		fplate(0.27),
		rr([0.0, 0.82, 0.18, 0.22], "chrome"),
		tp([1.2, 0.12, 1.2, 0.3, 1.4, 0.3, 1.4, 0.12], "slats", {"pitch": 0.03, "rim": 0.006, "rf": "black"}),
		sr([-0.7, 0.7, 0.15, 0.165], "chrome"),
		sr([-0.74, 0.74, -0.06, 0.1], "black"),
		rplate(0.33),
		exhaust(-0.25, 0.12),
		exhaust(0.25, 0.12),
	])}


## Film robot car: bright yellow 2007-concept pony car, twin black stripes, black trim, wide black grille with slim lamps and a small robot-face emblem (own drawing), slit side windows.
static func _bumbelbi() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.44, "fseam": 0.3, "rseam": 0.44, "cpillar": [0.85, -1.0], "fuel": [], "details": L([
		fr([0.67, 0.87, 0.4, 0.46], "proj", {"n": 2, "pod": 0.03, "rim": 0.008}),
		fp([0.0, 0.41, 0.02, 0.42, 0.035, 0.435, 0.0, 0.44], "black"),
		fp([0.0, 0.37, 0.03, 0.38, 0.05, 0.42, 0.045, 0.46, 0.02, 0.47, 0.0, 0.465], "chrome"),
		fr([0.0, 0.87, 0.37, 0.48], "mesh", {"rim": 0.012, "rf": "black"}),
		fr([0.0, 0.89, 0.06, 0.2], "black"),
		fplate(0.25),
		trect([-2.2, 2.2, 0.06, 0.16], "black"),
		fr([0.06, 0.16, 0.48, 0.62], "black"),
		rr([0.06, 0.16, 0.7, 0.9], "black"),
		sr([-2.0, 2.0, 0.0, 0.1], "black"),
		rr([0.42, 0.89, 0.6, 0.7], "red", {"bars": 2, "rim": 0.008, "rf": "black"}),
		rr([0.0, 0.91, 0.58, 0.72], "black"),
		rplate(0.38),
		exhaust(-0.4, 0.07),
		exhaust(0.4, 0.07),
		markers(-2.0, 0.32, 2.08, 0.58),
	])}


# --- car pass 7: Japanese GT icons, European rally cars and hatches, supercars, Le Mans racers (own drawings) ---------

## Early-70s box coupe: single round lamps in a full-width black grille, bolt-on arch flares, surf line, twin round tail lamps.
static func _hakosuka() -> Dictionary:
	return {"seam_f": 0.38, "seam_r": 0.42, "fseam": 0.38, "rseam": 0.42, "cpillar": [1.05, -0.9], "details": L([
		fe([0.62, 0.5, 0.06, 0.06], "head", {"rim": 0.01, "rf": "chrome"}),
		re([0.5, 0.66, 0.055, 0.055], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.66, 0.66, 0.055, 0.055], "red", {"rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.79, 0.43, 0.57], "slats", {"rim": 0.01, "rf": "chrome", "pitch": 0.014}),
		fplate(0.33),
		fr([0.0, 0.81, 0.36, 0.4], "chrome"),
		sr([0.75, 1.75, 0.66, 0.675], "dark"),
		sr([1.0, 1.6, 0.06, 0.14], "black"),
		sr([-1.6, -0.95, 0.06, 0.14], "black"),
		rr([0.0, 0.81, 0.48, 0.52], "chrome"),
		rplate(0.36),
		exhaust(-0.45, 0.07),
		markers(-2.0, 0.4, 2.08, 0.56),
	])}


## Early-70s long-bonnet fastback: round lamps in deep buckets at the wing tips, small mouth, slim tail band with a black panel.
static func _240zed() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.3, "fseam": 0.2, "rseam": 0.3, "cpillar": [1.0, -0.6], "details": L([
		fe([0.6, 0.38, 0.065, 0.065], "head", {"rim": 0.022, "rf": "dark"}),
		fe([0.55, 0.2, 0.04, 0.02], "amber", {"rim": 0.006}),
		rr([0.42, 0.76, 0.47, 0.57], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.35, 0.22, 0.3], "mesh", {"rim": 0.01, "rf": "chrome"}),
		fplate(0.15),
		fr([0.0, 0.79, 0.17, 0.2], "chrome"),
		rr([0.0, 0.76, 0.46, 0.58], "black"),
		rr([0.0, 0.79, 0.36, 0.39], "chrome"),
		rplate(0.24),
		exhaust(-0.4, 0.07),
		markers(-1.86, 0.22, 1.94, 0.44),
	])}


## Sixties curvaceous GT: pop-up lamps, big round driving lamps in the nose corners, slim oval mouth, small round tail lamps.
static func _2000gt() -> Dictionary:
	return {"seam_f": 0.14, "seam_r": 0.26, "fseam": 0.14, "rseam": 0.26, "cpillar": [1.0, -0.6], "details": L([
		fe([0.55, 0.24, 0.075, 0.075], "fog", {"rim": 0.014, "rf": "chrome"}),
		re([0.45, 0.48, 0.04, 0.04], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.6, 0.48, 0.04, 0.04], "red", {"rim": 0.01, "rf": "chrome"}),
		fe([0.0, 0.16, 0.3, 0.05], "mesh", {"rim": 0.012, "rf": "chrome"}),
		fplate(0.06),
		popups(-1.84, -1.54, 0.38, 0.7),
		rr([0.0, 0.77, 0.32, 0.35], "chrome"),
		rplate(0.2),
		exhaust(-0.35, 0.07),
		exhaust(0.35, 0.07),
		markers(-1.89, 0.16, 1.97, 0.4),
	])}


## Turn-of-the-century roadster: slim swept lamps, small grille slot, roll hoops behind the seats, slim tail lamps.
static func _s2k() -> Dictionary:
	return {"seam_f": 0.2, "seam_r": 0.32, "fseam": 0.2, "rseam": 0.32, "cpillar": [4.0, 0.0], "fuel": [], "details": L([
		fp([0.3, 0.34, 0.795, 0.32, 0.825, 0.39, 0.32, 0.4], "proj", {"n": 2, "pod": 0.035, "rim": 0.01, "k": [-9, -1.767]}),
		rr([0.45, 0.825, 0.54, 0.64], "red", {"bars": 3, "rim": 0.008}),
		fr([0.0, 0.3, 0.22, 0.3], "mesh", {"rim": 0.01}),
		fplate(0.14),
		trect([-0.09, 0.78, 0.0, 0.725], "dark"),
		trect([0.4, 0.6, 0.08, 0.36], "black", {"rim": 0.01, "rf": "dark"}),
		sr([-0.04, 0.75, 0.645, 0.7], "dark"),
		trect([0.12, 0.2, 0.15, 0.4], "black", {"rim": 0.01, "rf": "chrome"}),
		rplate(0.26),
		exhaust(-0.4, 0.07),
		exhaust(0.4, 0.07),
		markers(-1.867, 0.22, 1.947, 0.46),
	])}


## Late-90s turbo coupe: sharp angular projector lamps, wide lower intake, pedestal wing, clear-red tail lamps.
static func _sylva15() -> Dictionary:
	return {"seam_f": 0.26, "seam_r": 0.4, "fseam": 0.26, "rseam": 0.4, "cpillar": [1.1, -0.9], "details": L([
		fp([0.32, 0.39, 0.8, 0.36, 0.82, 0.45, 0.4, 0.46], "proj", {"n": 2, "pod": 0.035, "rim": 0.01, "k": [-9, -1.9]}),
		rr([0.45, 0.81, 0.62, 0.72], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.55, 0.06, 0.2], "mesh", {"rim": 0.012}),
		fplate(0.18),
		rplate(0.34),
		exhaust(-0.45, 0.07),
		markers(-2.0, 0.28, 2.08, 0.54),
	])}


## Late-90s hot hatch: slim lamps, mesh grille with a red badge, red seats, white wheels, tall tail lamps.
static func _civvy_typer() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.46, "fseam": 0.28, "rseam": 0.46, "cpillar": [1.55, -0.4], "details": L([
		fp([0.25, 0.4, 0.79, 0.38, 0.8, 0.47, 0.27, 0.47], "head", {"n": 2, "pod": 0.035, "rim": 0.01, "k": [-9, -1.79]}),
		fe([0.0, 0.43, 0.035, 0.018], "red", {"rim": 0.004}),
		sr([-0.3, 1.0, 0.18, 0.2], "white"),
		rr([0.68, 0.8, 0.57, 0.97], "red", {"bars": 3, "rim": 0.008}),
		fr([0.0, 0.24, 0.4, 0.46], "mesh", {"rim": 0.008, "rf": "chrome"}),
		fplate(0.23),
		fr([0.0, 0.5, 0.07, 0.18], "mesh", {"rim": 0.01}),
		rplate(0.4),
		exhaust(-0.45, 0.07),
		markers(-1.89, 0.3, 1.97, 0.6),
	])}


## Rally-replica saloon: big square lamps, huge mesh mouth with an offset plate, white stripes, tall pedestal wing.
static func _lancet_evo6() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.46, "fseam": 0.34, "rseam": 0.46, "door2": 0.865, "pillars": [[0.05, 0.0, 0.035]], "cpillar": [1.0, -0.9], "details": L([
		fr([0.42, 0.825, 0.44, 0.52], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.35, 0.835, 0.66, 0.79], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.62, 0.05, 0.25], "mesh", {"rim": 0.012}),
		fr([0.32, 0.6, 0.13, 0.19], "plate", {"rim": 0.006, "rf": "dark"}),
		sr([-2.125, 2.125, 0.36, 0.42], "livery"),
		trect([-2.175, -0.82, 0.14, 0.24], "livery"),
		trect([1.12, 2.175, 0.14, 0.24], "livery"),
		rplate(0.4),
		exhaust(0.5, 0.07),
		markers(-1.975, 0.36, 2.055, 0.6),
	])}


## Wide two-door homologation coupe: deep blue, big bonnet scoop, round fog lamps in the bumper, flared arches, gold wheels.
static func _impressor22b() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.46, "fseam": 0.32, "rseam": 0.46, "cpillar": [1.0, -0.9], "details": L([
		fp([0.3, 0.44, 0.825, 0.41, 0.845, 0.51, 0.32, 0.51], "head", {"n": 2, "pod": 0.04, "rim": 0.01, "k": [-9, -1.885]}),
		fe([0.62, 0.16, 0.06, 0.06], "fog", {"rim": 0.012, "rf": "dark"}),
		rr([0.4, 0.835, 0.68, 0.79], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.28, 0.43, 0.5], "mesh", {"rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.42, 0.08, 0.2], "mesh", {"rim": 0.01}),
		fplate(0.24),
		rplate(0.4),
		exhaust(0.45, 0.07),
		markers(-1.985, 0.34, 2.065, 0.6),
	])}


## Mid-90s rally liftback: four round lamps, small mouth, bonnet scoop, raised rear wing, full-width tail band; red side stripe.
static func _celico_gt4() -> Dictionary:
	return {"seam_f": 0.24, "seam_r": 0.42, "fseam": 0.24, "rseam": 0.42, "cpillar": [1.45, -0.6], "details": L([
		fe([0.46, 0.39, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.66, 0.39, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.0, 0.825, 0.63, 0.73], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.45, 0.06, 0.2], "mesh", {"rim": 0.01}),
		fplate(0.19),
		sr([-2.15, 2.15, 0.33, 0.37], "livery"),
		rplate(0.36),
		exhaust(-0.45, 0.07),
		markers(-2.0, 0.26, 2.08, 0.56),
	])}


## Modern super-coupe: swept LED lamps, big trapezoid grille, side vents behind the front wheels, four round tail lamps.
static func _gtr35() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.5, "fseam": 0.3, "rseam": 0.5, "cpillar": [1.2, -0.9], "details": L([
		fp([0.36, 0.45, 0.9, 0.4, 0.92, 0.5, 0.42, 0.51], "proj", {"n": 2, "pod": 0.035, "rim": 0.01, "k": [-9, -1.85]}),
		re([0.5, 0.75, 0.06, 0.06], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.75, 0.75, 0.06, 0.06], "red", {"rim": 0.01, "rf": "chrome"}),
		fp([0.0, 0.39, 0.32, 0.39, 0.4, 0.06, 0.0, 0.06], "mesh", {"rim": 0.012, "rf": "chrome"}),
		fplate(0.27),
		sr([-0.8, -0.6, 0.3, 0.45], "vent"),
		rplate(0.44),
		exhaust(-0.55, 0.07),
		exhaust(-0.42, 0.07),
		exhaust(0.42, 0.07),
		exhaust(0.55, 0.07),
		markers(-2.0, 0.32, 2.08, 0.64),
	])}


## Modern double-bubble coupe: narrow swept lamps, big low intake with a centre bar, vertical side vents, slim tail lamps over a ducktail.
static func _supremo90() -> Dictionary:
	return {"seam_f": 0.22, "seam_r": 0.4, "fseam": 0.22, "rseam": 0.4, "cpillar": [1.2, -0.6], "details": L([
		fp([0.4, 0.39, 0.87, 0.34, 0.9, 0.42, 0.44, 0.43], "proj", {"n": 2, "pod": 0.03, "rim": 0.01, "k": [-9, -1.84]}),
		rr([0.45, 0.89, 0.68, 0.73], "red", {"rim": 0.008}),
		fr([0.0, 0.5, 0.05, 0.31], "mesh", {"rim": 0.012}),
		fr([0.0, 0.5, 0.15, 0.18], "paint"),
		fplate(0.11),
		sr([0.0, 0.18, 0.18, 0.35], "vent"),
		rplate(0.34),
		exhaust(-0.45, 0.07),
		exhaust(0.45, 0.07),
		markers(-1.99, 0.24, 2.07, 0.54),
	])}


## Boxy late-80s rally hatch: four round lamps in a black grille, box-flared arches, white with blue and red stripes.
static func _delto() -> Dictionary:
	return {"seam_f": 0.34, "seam_r": 0.44, "fseam": 0.34, "rseam": 0.44, "cpillar": [1.55, -0.4], "details": L([
		fe([0.5, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.7, 0.46, 0.05, 0.05], "head", {"rim": 0.01, "rf": "chrome"}),
		sr([-1.9, 1.9, 0.4, 0.43], "red"),
		trect([-1.95, -0.77, 0.26, 0.3], "red"),
		trect([1.77, 1.95, 0.26, 0.3], "red"),
		rr([0.635, 0.835, 0.64, 0.78], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.835, 0.39, 0.53], "black", {"rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.18, 0.41, 0.51], "mesh", {"rim": 0.008}),
		fplate(0.28),
		sr([-1.9, 1.9, 0.45, 0.5], "livery"),
		sr([-1.9, 1.9, 0.36, 0.38], "livery"),
		trect([-1.95, -0.77, 0.16, 0.24], "livery"),
		trect([1.77, 1.95, 0.16, 0.24], "livery"),
		rplate(0.38),
		exhaust(-0.4, 0.07),
		markers(-1.75, 0.36, 1.83, 0.58),
	])}


## Mid-70s rally wedge: pop-up lamps, wraparound visor screen, rear-deck louvres, round tail lamps; white with green and red stripes.
static func _strato() -> Dictionary:
	return {"seam_f": 0.08, "seam_r": 0.28, "fseam": 0.08, "rseam": 0.28, "cpillar": [0.85, -0.5], "details": L([
		fe([0.25, 0.25, 0.05, 0.05], "fog", {"rim": 0.01, "rf": "black"}),
		sr([-1.805, 1.805, 0.29, 0.31], "red"),
		trect([-1.855, -0.72, 0.1, 0.13], "red"),
		trect([1.02, 1.855, 0.1, 0.13], "red"),
		re([0.55, 0.5, 0.05, 0.05], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.7, 0.5, 0.05, 0.05], "red", {"rim": 0.01, "rf": "chrome"}),
		popups(-1.555, -1.255, 0.35, 0.68),
		fr([0.0, 0.55, 0.06, 0.2], "mesh", {"rim": 0.01}),
		tp([0.25, 0.0, 0.25, 0.6, 1.4, 0.6, 1.4, 0.0], "slats", {"pitch": 0.03, "rim": 0.006, "rf": "black"}),
		sr([-1.805, 1.805, 0.22, 0.27], "livery"),
		trect([-1.855, -0.72, 0.0, 0.08], "livery"),
		trect([1.02, 1.855, 0.0, 0.08], "livery"),
		rplate(0.22),
		exhaust(-0.3, 0.07),
		exhaust(0.3, 0.07),
		markers(-1.655, 0.1, 1.735, 0.42),
	])}


## Mid-80s Group B monster: short nose with a huge cooling mouth, four slim lamps, box flares, giant rear wing; white with gold and red stripes.
static func _quatro_s1() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.44, "fseam": 0.3, "rseam": 0.44, "cpillar": [0.9, -0.9], "details": L([
		fr([0.35, 0.86, 0.42, 0.48], "head", {"rim": 0.008, "rf": "chrome", "vbars": 2}),
		sr([-2.03, 2.03, 0.36, 0.38], "red"),
		rr([0.0, 0.87, 0.63, 0.75], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.7, 0.05, 0.39], "mesh", {"rim": 0.012}),
		fplate(0.38),
		sr([-2.03, 2.03, 0.4, 0.46], "livery"),
		trect([-2.08, -0.62, 0.0, 0.12], "livery"),
		trect([1.02, 2.08, 0.0, 0.12], "livery"),
		rplate(0.38),
		exhaust(-0.4, 0.07),
		markers(-1.88, 0.32, 1.96, 0.58),
	])}


## Mid-80s Group B hatch: slim lamps over a wide black intake, side intakes behind the doors; white with blue, yellow and red stripes.
static func _205t16() -> Dictionary:
	return {"seam_f": 0.28, "seam_r": 0.42, "fseam": 0.28, "rseam": 0.42, "cpillar": [1.45, -0.5], "details": L([
		fr([0.3, 0.78, 0.39, 0.46], "head", {"rim": 0.008, "rf": "chrome"}),
		sr([-1.86, 1.86, 0.31, 0.33], "amber"),
		sr([-1.86, 1.86, 0.34, 0.36], "red"),
		rr([0.6, 0.79, 0.59, 0.72], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.28, 0.4, 0.45], "slats", {"rim": 0.008}),
		fr([0.0, 0.7, 0.05, 0.2], "mesh", {"rim": 0.012}),
		fplate(0.23),
		sr([0.75, 1.05, 0.35, 0.5], "vent"),
		sr([-1.86, 1.86, 0.25, 0.3], "livery"),
		rr([0.0, 0.8, 0.58, 0.73], "black"),
		rplate(0.36),
		exhaust(-0.35, 0.07),
		markers(-1.71, 0.3, 1.79, 0.56),
	])}


## Early-90s rally hatch: slim lamps, big lower intake, bonnet vents, two-tier whale-tail wing; white with blue stripes.
static func _escord_cosworthy() -> Dictionary:
	return {"seam_f": 0.3, "seam_r": 0.46, "fseam": 0.3, "rseam": 0.46, "cpillar": [1.5, -0.4], "details": L([
		fr([0.3, 0.81, 0.42, 0.48], "head", {"rim": 0.008, "rf": "chrome"}),
		fe([0.7, 0.14, 0.05, 0.05], "fog", {"rim": 0.01, "rf": "dark"}),
		rr([0.65, 0.82, 0.62, 0.8], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.28, 0.42, 0.47], "mesh", {"rim": 0.008}),
		fr([0.0, 0.62, 0.06, 0.22], "mesh", {"rim": 0.012}),
		fplate(0.22),
		tp([-1.7, 0.2, -1.7, 0.4, -1.45, 0.4, -1.45, 0.2], "vent", {"rim": 0.006, "rf": "black"}),
		sr([-2.055, 2.055, 0.3, 0.36], "livery"),
		trect([-2.105, -0.82, 0.14, 0.22], "livery"),
		trect([1.62, 2.105, 0.14, 0.22], "livery"),
		rplate(0.4),
		exhaust(-0.4, 0.07),
		markers(-1.905, 0.32, 1.985, 0.6),
	])}


## Sixties tiny box: round lamps on the wing fronts, chrome moustache grille, white roof, external door seams, tiny tail lamps.
static func _mino_cupper() -> Dictionary:
	return {"seam_f": 0.23, "seam_r": 0.24, "fseam": 0.23, "rseam": 0.24, "cpillar": [1.08, -0.1], "details": L([
		fe([0.45, 0.37, 0.06, 0.06], "head", {"rim": 0.01, "rf": "chrome"}),
		trect([-0.4, 0.95, 0.0, 0.585], "white"),
		rr([0.585, 0.665, 0.35, 0.55], "red", {"rim": 0.008, "rf": "chrome"}),
		fr([0.0, 0.3, 0.25, 0.4], "slats", {"rim": 0.012, "rf": "chrome", "pitch": 0.018}),
		fr([0.0, 0.685, 0.12, 0.16], "chrome"),
		fplate(0.2),
		rr([0.0, 0.685, 0.12, 0.16], "chrome"),
		rplate(0.18),
		exhaust(-0.3, 0.07),
		markers(-1.325, 0.25, 1.405, 0.38),
	])}


## Fifties round city car: round lamps high on the front, chrome moustache badge, folding fabric sunroof, louvred engine lid, small tail lamps.
static func _cinquino() -> Dictionary:
	return {"seam_f": 0.1, "seam_r": 0.16, "fseam": 0.1, "rseam": 0.16, "cpillar": [0.92, -0.2], "fuel": [], "details": L([
		fe([0.42, 0.4, 0.055, 0.055], "head", {"rim": 0.01, "rf": "chrome"}),
		re([0.5, 0.47, 0.035, 0.05], "red", {"rim": 0.008, "rf": "chrome"}),
		fp([0.0, 0.34, 0.28, 0.4, 0.28, 0.38, 0.0, 0.32], "chrome"),
		fr([0.0, 0.63, 0.1, 0.13], "chrome"),
		fplate(0.22),
		trect([-0.25, 0.45, 0.0, 0.32], "dark", {"rim": 0.01, "rf": "chrome"}),
		tp([1.05, 0.0, 1.05, 0.3, 1.35, 0.3, 1.35, 0.0], "slats", {"pitch": 0.025, "rim": 0.006, "rf": "paint"}),
		rr([0.0, 0.63, 0.1, 0.13], "chrome"),
		rplate(0.1),
		exhaust(0.3, 0.07),
	])}


## Seventies square hatch: round lamps in a black grille with a red stripe round it, black bumpers and arch trims, slim tail lamps.
static func _golfo_gti() -> Dictionary:
	return {"seam_f": 0.32, "seam_r": 0.44, "fseam": 0.32, "rseam": 0.44, "cpillar": [1.5, -0.25], "details": L([
		fe([0.6, 0.45, 0.06, 0.06], "head", {"rim": 0.01, "rf": "chrome"}),
		fr([0.0, 0.76, 0.355, 0.37], "red"),
		rr([0.59, 0.76, 0.6, 0.74], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.76, 0.37, 0.52], "slats", {"rim": 0.01, "rf": "black", "pitch": 0.016}),
		fr([0.0, 0.79, 0.08, 0.18], "black"),
		fplate(0.13),
		sr([-1.91, 1.91, 0.08, 0.13], "black"),
		rr([0.0, 0.79, 0.08, 0.18], "black"),
		rplate(0.38),
		exhaust(-0.4, 0.07),
		markers(-1.71, 0.34, 1.79, 0.58),
	])}


## Seventies-eighties poster wedge: pop-up lamps, slim parking lamps in the nose, NACA ducts in the doors, box arches, V-wing, square tail lamps.
static func _countash() -> Dictionary:
	return {"seam_f": 0.06, "seam_r": 0.24, "fseam": 0.06, "rseam": 0.24, "cpillar": [1.2, -0.4], "details": L([
		fr([0.45, 0.91, 0.21, 0.25], "amber", {"rim": 0.006, "rf": "dark"}),
		fr([0.2, 0.43, 0.21, 0.25], "head", {"rim": 0.006, "rf": "dark"}),
		rr([0.5, 0.92, 0.4, 0.52], "red", {"rim": 0.008, "rf": "dark"}),
		rr([0.35, 0.49, 0.4, 0.52], "amber", {"rim": 0.008, "rf": "dark"}),
		popups(-1.72, -1.37, 0.38, 0.72),
		fr([0.0, 0.5, 0.05, 0.16], "mesh", {"rim": 0.01}),
		sp([-0.2, 0.5, 0.2, 0.55, 0.25, 0.4], "black"),
		sr([0.6, 1.0, 0.42, 0.55], "vent"),
		rr([0.0, 0.33, 0.38, 0.54], "vent"),
		rplate(0.18),
		exhaust(-0.3, 0.07),
		exhaust(-0.18, 0.07),
		exhaust(0.18, 0.07),
		exhaust(0.3, 0.07),
		markers(-1.87, 0.08, 1.95, 0.38),
	])}


## Late-80s twin-turbo racer for the road: pop-up lamps behind clear covers, wide low mouth, NACA ducts, louvred rear screen, full-width wing, round twin tail lamps.
static func _f40() -> Dictionary:
	return {"seam_f": 0.08, "seam_r": 0.3, "fseam": 0.08, "rseam": 0.3, "cpillar": [0.9, -0.5], "details": L([
		fr([0.5, 0.89, 0.24, 0.28], "amber", {"rim": 0.006, "rf": "dark"}),
		re([0.55, 0.52, 0.055, 0.055], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.72, 0.52, 0.055, 0.055], "red", {"rim": 0.01, "rf": "chrome"}),
		popups(-1.88, -1.56, 0.4, 0.75),
		fr([0.0, 0.65, 0.05, 0.2], "mesh", {"rim": 0.01}),
		tp([-1.3, 0.0, -1.3, 0.1, -1.0, 0.07, -1.0, 0.0], "black"),
		tp([0.35, 0.0, 0.35, 0.5, 1.3, 0.55, 1.3, 0.0], "slats", {"pitch": 0.03, "rim": 0.006, "rf": "black"}),
		sp([0.5, 0.42, 0.95, 0.5, 0.95, 0.4], "black"),
		rr([0.0, 0.42, 0.42, 0.61], "mesh", {"rim": 0.008}),
		rplate(0.24),
		exhaust(-0.1, 0.07),
		exhaust(0.0, 0.07),
		exhaust(0.1, 0.07),
		markers(-1.98, 0.1, 2.06, 0.44),
	])}


## Eighties wide flat-twelve: pop-up lamps, slim grille with lamps in it, long side strakes into the rear intakes, black grille across the tail lamps.
static func _testarosso() -> Dictionary:
	return {"seam_f": 0.1, "seam_r": 0.34, "fseam": 0.1, "rseam": 0.34, "cpillar": [0.95, -0.5], "details": L([
		fr([0.55, 0.75, 0.18, 0.24], "fog", {"rim": 0.006}),
		rr([0.0, 0.91, 0.5, 0.64], "red", {"rim": 0.006}),
		popups(-1.9, -1.58, 0.4, 0.75),
		fr([0.0, 0.88, 0.16, 0.26], "slats", {"rim": 0.008, "rf": "dark"}),
		fplate(0.07),
		sr([-0.2, 1.3, 0.25, 0.48], "vslats" , {"pitch": 0.04}),
		rr([0.0, 0.91, 0.49, 0.65], "slats", {"pitch": 0.018, "rim": 0.008, "rf": "black"}),
		rplate(0.28),
		exhaust(-0.4, 0.07),
		exhaust(-0.3, 0.07),
		exhaust(0.3, 0.07),
		exhaust(0.4, 0.07),
		markers(-2.0, 0.12, 2.08, 0.48),
	])}


## Seventies-eighties rear-engined turbo coupe: upright round lamps on the wing tops, rubber-tipped bumpers, flared hips, tea-tray wing, full-width red tail band.
static func _930_turbo() -> Dictionary:
	return {"seam_f": 0.14, "seam_r": 0.32, "fseam": 0.14, "rseam": 0.32, "cpillar": [1.0, -0.4], "fuel": [], "details": L([
		fe([0.58, 0.46, 0.075, 0.075], "head", {"rim": 0.01, "rf": "chrome"}),
		fe([0.62, 0.18, 0.05, 0.025], "amber", {"rim": 0.006}),
		rr([0.0, 0.86, 0.44, 0.56], "red", {"bars": 2, "rim": 0.008}),
		fr([0.0, 0.88, 0.08, 0.14], "black"),
		fr([0.0, 0.5, 0.15, 0.22], "mesh", {"rim": 0.008}),
		fplate(0.26),
		rr([0.0, 0.88, 0.08, 0.14], "black"),
		rplate(0.26),
		exhaust(-0.4, 0.07),
		markers(-1.945, 0.16, 2.025, 0.46),
	])}


## Nineties carbon hypercar: small oval lamp clusters, low mouth, dihedral doors with a side intake, roof scoop, slim round tail lamps.
static func _mclaran_f1() -> Dictionary:
	return {"seam_f": 0.1, "seam_r": 0.26, "fseam": 0.1, "rseam": 0.26, "cpillar": [0.95, -0.5], "details": L([
		fe([0.62, 0.26, 0.12, 0.04], "proj", {"rim": 0.01, "rf": "dark"}),
		re([0.6, 0.5, 0.04, 0.04], "red", {"rim": 0.01, "rf": "chrome"}),
		re([0.72, 0.5, 0.04, 0.04], "red", {"rim": 0.01, "rf": "chrome"}),
		fe([0.0, 0.14, 0.4, 0.07], "mesh", {"rim": 0.012}),
		trect([0.25, 0.7, 0.0, 0.1], "black", {"rim": 0.01, "rf": "dark"}),
		sp([0.55, 0.35, 1.0, 0.45, 1.0, 0.3], "black"),
		rr([0.0, 0.5, 0.06, 0.42], "mesh", {"rim": 0.008}),
		exhaust(0.0, 0.07),
		markers(-1.945, 0.12, 2.025, 0.4),
	])}


## Early-90s long silver supercar: lamps under a long clear strip, small oval mouth, deep side scallop into an intake, slim full-width tail lamps.
static func _xj220() -> Dictionary:
	return {"seam_f": 0.08, "seam_r": 0.26, "fseam": 0.08, "rseam": 0.26, "cpillar": [1.2, -0.5], "details": L([
		fr([0.35, 0.92, 0.24, 0.28], "proj", {"rim": 0.008, "rf": "dark"}),
		rr([0.0, 0.93, 0.5, 0.56], "red", {"rim": 0.006}),
		fe([0.0, 0.13, 0.3, 0.06], "mesh", {"rim": 0.012, "rf": "chrome"}),
		fplate(0.12),
		sp([-0.3, 0.38, 0.75, 0.48, 0.75, 0.25], "black"),
		rr([0.0, 0.6, 0.06, 0.18], "mesh", {"rim": 0.008}),
		rplate(0.2),
		exhaust(-0.35, 0.07),
		exhaust(0.35, 0.07),
		markers(-2.0, 0.1, 2.08, 0.4),
	])}


## Early-90s rotary Le Mans prototype in our own colours: green body with orange blocks and lines, white number roundels, big rear wing.
static func _787r() -> Dictionary:
	return {"seam_f": -0.02, "seam_r": 0.19, "fseam": -0.02, "rseam": 0.19, "cpillar": [0.4, -0.6], "fuel": [], "details": L([
		fe([0.65, 0.26, 0.12, 0.04], "proj", {"rim": 0.01, "rf": "dark"}),
		rr([0.55, 0.91, 0.43, 0.49], "red", {"rim": 0.006}),
		fr([0.0, 0.75, 0.04, 0.14], "mesh", {"rim": 0.012}),
		fr([0.0, 0.97, 0.0, 0.05], "black"),
		sr([-0.6, 0.6, 0.1, 0.34], "livery"),
		sr([-2.15, 2.15, 0.36, 0.38], "livery"),
		trect([-2.1, -1.3, 0.3, 0.62], "livery"),
		trect([0.47, 2.2, 0.0, 0.1], "livery"),
		trect([0.2, 0.5, 0.0, 0.12], "black", {"rim": 0.01, "rf": "dark"}),
		rr([0.0, 0.89, 0.0, 0.37], "mesh", {"rim": 0.008}),
		exhaust(-0.25, 0.07),
		exhaust(0.25, 0.07),
	])}


## Late-90s GT1 racer: long low white body with red sweeps over the wings and down the flanks, roof intake, huge rear wing.
static func _gtuno() -> Dictionary:
	return {"seam_f": 0.0, "seam_r": 0.22, "fseam": 0.0, "rseam": 0.22, "cpillar": [0.55, -0.6], "fuel": [], "details": L([
		fe([0.65, 0.28, 0.12, 0.04], "proj", {"rim": 0.01, "rf": "dark"}),
		rr([0.55, 0.92, 0.46, 0.52], "red", {"rim": 0.006}),
		fr([0.0, 0.75, 0.04, 0.14], "mesh", {"rim": 0.012}),
		fr([0.0, 0.98, 0.0, 0.05], "black"),
		sr([-1.2, 0.4, 0.12, 0.3], "livery"),
		trect([-2.1, -1.1, 0.35, 0.75], "livery"),
		trect([0.15, 0.55, 0.0, 0.12], "black", {"rim": 0.01, "rf": "dark"}),
		rr([0.0, 0.9, 0.0, 0.4], "mesh", {"rim": 0.008}),
		exhaust(-0.25, 0.07),
		exhaust(0.25, 0.07),
	])}


## Late-90s GT1 racer: white with a blue lower body and red lines, long tail, roof scoop, rear wing on tall posts.
static func _r390() -> Dictionary:
	return {"seam_f": 0.02, "seam_r": 0.24, "fseam": 0.02, "rseam": 0.24, "cpillar": [0.85, -0.6], "fuel": [], "details": L([
		fe([0.65, 0.3, 0.12, 0.04], "proj", {"rim": 0.01, "rf": "dark"}),
		sr([-2.15, 2.15, 0.23, 0.26], "red"),
		trect([-2.2, -0.72, 0.0, 0.08], "red"),
		trect([0.92, 2.2, 0.0, 0.08], "red"),
		rr([0.55, 0.92, 0.48, 0.54], "red", {"rim": 0.006}),
		fr([0.0, 0.75, 0.04, 0.14], "mesh", {"rim": 0.012}),
		fr([0.0, 0.98, 0.0, 0.05], "black"),
		sr([-2.15, 2.15, 0.0, 0.22], "livery"),
		trect([0.25, 0.6, 0.0, 0.12], "black", {"rim": 0.01, "rf": "dark"}),
		rr([0.0, 0.9, 0.0, 0.42], "mesh", {"rim": 0.008}),
		exhaust(-0.25, 0.07),
		exhaust(0.25, 0.07),
	])}


## Late-90s GT1 racer: silver, with a coupe-style twin-lamp face, black lower edges, roof intake and a tall rear wing.
static func _clk_gtr() -> Dictionary:
	return {"seam_f": 0.04, "seam_r": 0.28, "fseam": 0.04, "rseam": 0.28, "cpillar": [0.75, -0.6], "fuel": [], "details": L([
		fe([0.65, 0.32, 0.12, 0.04], "proj", {"rim": 0.01, "rf": "dark"}),
		fe([0.42, 0.3, 0.06, 0.04], "head", {"rim": 0.01, "rf": "chrome"}),
		rr([0.5, 0.895, 0.52, 0.58], "red", {"rim": 0.006}),
		fr([0.0, 0.75, 0.04, 0.14], "mesh", {"rim": 0.012}),
		fr([0.0, 0.955, 0.0, 0.05], "black"),
		fr([0.0, 0.2, 0.14, 0.24], "black"),
		sr([-2.15, 2.15, 0.0, 0.12], "black"),
		trect([0.3, 0.65, 0.0, 0.12], "black", {"rim": 0.01, "rf": "dark"}),
		rr([0.0, 0.875, 0.0, 0.46], "mesh", {"rim": 0.008}),
		exhaust(-0.25, 0.07),
		exhaust(0.25, 0.07),
	])}
