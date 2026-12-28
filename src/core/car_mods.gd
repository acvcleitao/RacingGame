class_name CarMods
extends RefCounted
## Car upgrades, paint, finishes and decals (D-071). A car's mods are a small dictionary kept per
## owned car in a career (Career.mods) or, for Quick Race looks, in GameSettings.quick_looks.
## Parts change a copy of the CarSpec when a race starts; the look is shader parameters on the car.

## Upgrade parts: name, level names, price per level as a share of the car's price, and a minimum.
const PARTS := {
	"engine": {"name": "Engine", "levels": ["Stock", "Stage 1", "Stage 2", "Stage 3"],
		"share": [0.0, 0.10, 0.22, 0.40], "min": [0, 900, 2200, 4500]},
	"weight": {"name": "Weight reduction", "levels": ["Stock", "Stage 1", "Stage 2", "Stage 3"],
		"share": [0.0, 0.08, 0.18, 0.32], "min": [0, 700, 1800, 3600]},
	"tyres": {"name": "Tyres", "levels": ["Stock", "Sports", "Racing"],
		"share": [0.0, 0.05, 0.12], "min": [0, 500, 1400]},
	"suspension": {"name": "Suspension", "levels": ["Stock", "Sports", "Racing"],
		"share": [0.0, 0.06, 0.14], "min": [0, 600, 1600]},
	"brakes": {"name": "Brakes", "levels": ["Stock", "Sports", "Racing"],
		"share": [0.0, 0.04, 0.10], "min": [0, 400, 1100]},
}
const PART_ORDER := ["engine", "weight", "tyres", "suspension", "brakes"]

## Effects per level.
const ENGINE_POWER := [1.0, 1.08, 1.17, 1.30]
const WEIGHT_MASS := [1.0, 0.95, 0.90, 0.85]
const TYRE_GRIP := [1.0, 1.06, 1.12]
const SUSPENSION_SPRING := [1.0, 1.12, 1.25]
const SUSPENSION_ROLL := [0.0, 0.1, 0.2]
const SUSPENSION_CG := [1.0, 0.95, 0.9]
const BRAKE_FORCE := [1.0, 1.12, 1.25]

## Finishes and decals: the shop ones first, then the crate ones (D-072, Loot) in shader order.
const FINISHES := ["Gloss", "Metallic", "Pearl", "Matte", "Chrome", "Candy", "Carbon Fibre", "Holographic", "Solid Gold"]
const SHOP_FINISHES := 5
const FINISH_COST := [200, 800, 1500, 1000, 4000]
const DECALS := ["None", "Racing stripes", "Number", "Stripes + number", "Side band", "Flames", "Chequered roof",
	"Pinstripes", "Polka Dots", "Camo", "Chequered Flanks", "Lightning", "Tiger", "Sunburst", "Pixel Storm", "Galaxy"]
const SHOP_DECALS := 7
## Crate extras worn on the car (item ids, "" = none).
const EXTRAS := ["topper", "trail", "underglow", "wheels"]

## Joke parts (D-072): they make the car worse, but every one fitted adds to the prize money of
## career and story races. "bonus" is the extra share of the prize.
const JOKES := {
	"square_tyres": {"name": "Square tyres", "desc": "Thump-thump-thump. Less grip.", "price": 250, "bonus": 0.6},
	"lawnmower": {"name": "Lawnmower engine", "desc": "Almost half the power.", "price": 200, "bonus": 0.5},
	"piano": {"name": "Grand piano in the boot", "desc": "350 kg of music.", "price": 300, "bonus": 0.3},
	"soap_brakes": {"name": "Soap brakes", "desc": "Brakes 60% weaker.", "price": 150, "bonus": 0.35},
	"trolley": {"name": "Shopping-trolley steering", "desc": "The steering wobbles.", "price": 200, "bonus": 0.4},
	"parachute": {"name": "Open parachute", "desc": "Twice the drag.", "price": 250, "bonus": 0.3},
}
const JOKE_ORDER := ["square_tyres", "lawnmower", "piano", "soap_brakes", "trolley", "parachute"]
const DECAL_COST := 300
const PAINT_COST := 400
## Paint shop colours (period-flavoured solid colours).
const PALETTE := [
	Color(0.62, 0.04, 0.07), Color(0.86, 0.1, 0.08), Color(0.95, 0.42, 0.06), Color(0.97, 0.78, 0.1),
	Color(0.55, 0.78, 0.12), Color(0.06, 0.42, 0.2), Color(0.06, 0.55, 0.6), Color(0.35, 0.72, 0.95),
	Color(0.08, 0.22, 0.62), Color(0.04, 0.07, 0.24), Color(0.38, 0.12, 0.55), Color(0.92, 0.45, 0.62),
	Color(0.94, 0.94, 0.92), Color(0.62, 0.64, 0.66), Color(0.26, 0.27, 0.29), Color(0.05, 0.05, 0.06),
]
## Decal colours.
const DECAL_COLORS := [
	Color(0.95, 0.95, 0.95), Color(0.06, 0.06, 0.07), Color(0.97, 0.78, 0.1), Color(0.86, 0.1, 0.08),
	Color(0.08, 0.22, 0.62), Color(0.35, 0.72, 0.95), Color(0.95, 0.42, 0.06), Color(0.55, 0.78, 0.12),
]


static func defaults() -> Dictionary:
	return {"engine": 0, "weight": 0, "tyres": 0, "suspension": 0, "brakes": 0,
		"paint": "", "finish": 0, "decal": 0, "decal_color": DECAL_COLORS[0].to_html(false), "number": 7,
		"topper": "", "trail": "", "underglow": "", "wheels": "", "jokes": []}


## A clean copy of `d` with every key present and in range (for saves from older versions).
static func normalized(d: Dictionary) -> Dictionary:
	var out := defaults()
	for key: String in PART_ORDER:
		out[key] = clampi(int(d.get(key, 0)), 0, (PARTS[key]["levels"] as Array).size() - 1)
	var paint := str(d.get("paint", ""))
	out["paint"] = paint if paint == "" or Color.html_is_valid(paint) else ""
	out["finish"] = clampi(int(d.get("finish", 0)), 0, FINISHES.size() - 1)
	out["decal"] = clampi(int(d.get("decal", 0)), 0, DECALS.size() - 1)
	var dc := str(d.get("decal_color", out["decal_color"]))
	out["decal_color"] = dc if Color.html_is_valid(dc) else out["decal_color"]
	out["number"] = clampi(int(d.get("number", 7)), 0, 99)
	for key: String in EXTRAS:
		var id := str(d.get(key, ""))
		var it := Loot.item(id)
		out[key] = id if not it.is_empty() and it["kind"] == key else ""
	var jokes: Array = []
	var given: Variant = d.get("jokes", [])
	if given is Array:
		for j in given:
			if JOKES.has(str(j)) and not str(j) in jokes:
				jokes.append(str(j))
	out["jokes"] = jokes
	return out


static func max_level(key: String) -> int:
	return (PARTS[key]["levels"] as Array).size() - 1


static func level_name(key: String, level: int) -> String:
	var levels: Array = PARTS[key]["levels"]
	return levels[clampi(level, 0, levels.size() - 1)]


## Price of buying `level` of part `key` for this car.
static func part_cost(spec: CarSpec, key: String, level: int) -> int:
	var p: Dictionary = PARTS[key]
	level = clampi(level, 0, max_level(key))
	var cost := maxf(float(p["min"][level]), float(spec.price) * float(p["share"][level]))
	return int(round(cost / 50.0)) * 50


## Prize money multiplier from the joke parts fitted (1 = none).
static func prize_multiplier(mods: Dictionary) -> float:
	var m := 1.0
	for j in mods.get("jokes", []):
		if JOKES.has(str(j)):
			m += float(JOKES[str(j)]["bonus"])
	return m


static func has_joke(mods: Dictionary, id: String) -> bool:
	return id in mods.get("jokes", [])


## Whether a finish or decal index may be used: shop designs always, crate ones once found.
static func finish_available(i: int) -> bool:
	return i < SHOP_FINISHES or Inventory.owns(Loot.item_for_value("finish", i).get("id", ""))


static func decal_available(i: int) -> bool:
	return i < SHOP_DECALS or Inventory.owns(Loot.item_for_value("decal", i).get("id", ""))


static func has_parts(mods: Dictionary) -> bool:
	if not (mods.get("jokes", []) as Array).is_empty():
		return true
	for key: String in PART_ORDER:
		if int(mods.get(key, 0)) > 0:
			return true
	return false


## The car as modified by its parts: a copy of `spec`, or `spec` itself when nothing is fitted.
static func apply(spec: CarSpec, mods: Dictionary) -> CarSpec:
	if not has_parts(mods):
		return spec
	var m := normalized(mods)
	var s: CarSpec = spec.duplicate(true)
	var power: float = ENGINE_POWER[m["engine"]]
	var curve := PackedVector2Array()
	for p in s.torque_curve:
		curve.append(Vector2(p.x, p.y * power))
	s.torque_curve = curve
	s.mass *= WEIGHT_MASS[m["weight"]]
	var spring: float = SUSPENSION_SPRING[m["suspension"]]
	s.spring_front *= spring
	s.spring_rear *= spring
	s.damper *= sqrt(spring)
	s.anti_roll_front *= spring
	s.anti_roll_rear *= spring
	s.cg_height *= SUSPENSION_CG[m["suspension"]]
	s.brake_force *= BRAKE_FORCE[m["brakes"]]
	for t: HandlingTuning in [s.realistic, s.arcade]:
		if t == null:
			continue
		t.grip *= TYRE_GRIP[m["tyres"]]
		t.roll_reduction = clampf(t.roll_reduction + SUSPENSION_ROLL[m["suspension"]], 0.0, 1.0)
		if has_joke(m, "square_tyres"):
			t.grip *= 0.85
		if has_joke(m, "parachute"):
			t.drag_mult *= 2.0
	if has_joke(m, "lawnmower"):
		var weak := PackedVector2Array()
		for p in s.torque_curve:
			weak.append(Vector2(p.x, p.y * 0.55))
		s.torque_curve = weak
	if has_joke(m, "piano"):
		s.mass += 350.0
	if has_joke(m, "soap_brakes"):
		s.brake_force *= 0.4
	return s


## Paints and decorates `v` (before it is added to the scene, or any time after).
static func apply_look(v: Vehicle, mods: Dictionary) -> void:
	var m := normalized(mods)
	if m["paint"] != "":
		v.paint_color = Color.html(m["paint"])
	v.finish = m["finish"]
	v.decal = m["decal"]
	v.decal_color = Color.html(m["decal_color"])
	v.decal_number = m["number"]
	if m["wheels"] != "":
		v.trim_color = Loot.item(m["wheels"])["value"]
	v.topper = m["topper"]
	v.trail = m["trail"]
	v.underglow = m["underglow"]
	v.square_tyres = has_joke(m, "square_tyres")
	v.wobbly_steering = has_joke(m, "trolley")
	v.apply_finish()


## Short description of the fitted parts, e.g. "Engine Stage 2 · Racing tyres"; "" when stock.
static func parts_text(mods: Dictionary) -> String:
	var bits: Array[String] = []
	for key: String in PART_ORDER:
		var lv := int(mods.get(key, 0))
		if lv > 0:
			bits.append("%s %s" % [PARTS[key]["name"], level_name(key, lv)])
	for j in mods.get("jokes", []):
		if JOKES.has(str(j)):
			bits.append(JOKES[str(j)]["name"])
	return " · ".join(bits)
