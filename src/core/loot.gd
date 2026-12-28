class_name Loot
extends RefCounted
## Crates and cosmetic items (D-072): crates drop from story events and, by chance, after Quick
## Races; opening one gives a random item by rarity. Items are cosmetics only (decals, finishes,
## roof toppers, exhaust trails, underglow, wheel colours) and are kept in the Inventory, shared by
## every career, the story and Quick Race. Crates are earned by playing; nothing is ever sold.

enum Rarity { COMMON, UNCOMMON, RARE, VERY_RARE, LEGENDARY }
const RARITY_NAMES := ["Common", "Uncommon", "Rare", "Very rare", "Legendary"]
const RARITY_COLORS := [Color(0.75, 0.78, 0.85), Color(0.4, 0.9, 0.45), Color(0.35, 0.65, 1.0),
	Color(0.75, 0.45, 1.0), Color(1.0, 0.75, 0.15)]

const KIND_NAMES := {"decal": "Decal", "finish": "Paint finish", "topper": "Roof topper",
	"trail": "Exhaust trail", "underglow": "Underglow", "wheels": "Wheel colour"}

## Crates: name and chance of each rarity (percent, common to legendary).
const CRATES := {
	"street": {"name": "Street Crate", "odds": [55, 28, 12, 4, 1], "color": Color(0.3, 0.75, 1.0)},
	"story": {"name": "Tour Crate", "odds": [35, 33, 20, 9, 3], "color": Color(1.0, 0.6, 0.2)},
}
const CRATE_ORDER := ["street", "story"]

## Quick Race: chance of a Street Crate by finishing place (1st, 2nd, 3rd, the rest).
const QUICK_DROP := [0.6, 0.4, 0.25, 0.08]
## Story: a Tour Crate the first time an event's goal is met; this chance on a replay.
const STORY_REPLAY_DROP := 0.25

## Every item. "value": the decal/finish index the paint shader draws, or a colour.
const ITEMS := [
	{"id": "decal_pinstripes", "name": "Pinstripes", "kind": "decal", "rarity": 0, "value": 7},
	{"id": "decal_polka", "name": "Polka Dots", "kind": "decal", "rarity": 0, "value": 8},
	{"id": "decal_camo", "name": "Camo", "kind": "decal", "rarity": 1, "value": 9},
	{"id": "decal_chequer", "name": "Chequered Flanks", "kind": "decal", "rarity": 1, "value": 10},
	{"id": "decal_lightning", "name": "Lightning", "kind": "decal", "rarity": 2, "value": 11},
	{"id": "decal_tiger", "name": "Tiger", "kind": "decal", "rarity": 2, "value": 12},
	{"id": "decal_sunburst", "name": "Sunburst", "kind": "decal", "rarity": 3, "value": 13},
	{"id": "decal_pixels", "name": "Pixel Storm", "kind": "decal", "rarity": 3, "value": 14},
	{"id": "decal_galaxy", "name": "Galaxy", "kind": "decal", "rarity": 4, "value": 15},
	{"id": "finish_candy", "name": "Candy", "kind": "finish", "rarity": 1, "value": 5},
	{"id": "finish_carbon", "name": "Carbon Fibre", "kind": "finish", "rarity": 2, "value": 6},
	{"id": "finish_holo", "name": "Holographic", "kind": "finish", "rarity": 3, "value": 7},
	{"id": "finish_gold", "name": "Solid Gold", "kind": "finish", "rarity": 4, "value": 8},
	{"id": "topper_cone", "name": "Traffic Cone", "kind": "topper", "rarity": 0, "value": Color(1.0, 0.45, 0.05)},
	{"id": "topper_ball", "name": "Antenna Ball", "kind": "topper", "rarity": 0, "value": Color(1.0, 0.85, 0.1)},
	{"id": "topper_party", "name": "Party Hat", "kind": "topper", "rarity": 1, "value": Color(0.95, 0.35, 0.7)},
	{"id": "topper_fin", "name": "Shark Fin", "kind": "topper", "rarity": 1, "value": Color(0.45, 0.5, 0.58)},
	{"id": "topper_crown", "name": "Crown", "kind": "topper", "rarity": 2, "value": Color(1.0, 0.78, 0.2)},
	{"id": "topper_duck", "name": "Rubber Duck", "kind": "topper", "rarity": 2, "value": Color(1.0, 0.88, 0.15)},
	{"id": "topper_horns", "name": "Viking Horns", "kind": "topper", "rarity": 3, "value": Color(0.95, 0.92, 0.82)},
	{"id": "topper_halo", "name": "Halo", "kind": "topper", "rarity": 4, "value": Color(1.0, 0.9, 0.45)},
	{"id": "trail_smoke", "name": "Smoke", "kind": "trail", "rarity": 0, "value": Color(0.7, 0.7, 0.72)},
	{"id": "trail_bubbles", "name": "Bubbles", "kind": "trail", "rarity": 1, "value": Color(0.6, 0.85, 1.0)},
	{"id": "trail_sparks", "name": "Sparks", "kind": "trail", "rarity": 1, "value": Color(0.4, 0.7, 1.0)},
	{"id": "trail_flames", "name": "Afterburner", "kind": "trail", "rarity": 2, "value": Color(1.0, 0.45, 0.1)},
	{"id": "trail_pixels", "name": "Pixels", "kind": "trail", "rarity": 2, "value": Color(0.3, 1.0, 0.5)},
	{"id": "trail_rainbow", "name": "Rainbow", "kind": "trail", "rarity": 3, "value": Color(1.0, 1.0, 1.0)},
	{"id": "trail_stardust", "name": "Stardust", "kind": "trail", "rarity": 4, "value": Color(1.0, 0.85, 0.35)},
	{"id": "glow_cyan", "name": "Cyan Underglow", "kind": "underglow", "rarity": 1, "value": Color(0.2, 0.9, 1.0)},
	{"id": "glow_pink", "name": "Pink Underglow", "kind": "underglow", "rarity": 1, "value": Color(1.0, 0.25, 0.75)},
	{"id": "glow_green", "name": "Green Underglow", "kind": "underglow", "rarity": 2, "value": Color(0.3, 1.0, 0.35)},
	{"id": "glow_purple", "name": "Purple Underglow", "kind": "underglow", "rarity": 2, "value": Color(0.6, 0.25, 1.0)},
	{"id": "glow_rainbow", "name": "Rainbow Underglow", "kind": "underglow", "rarity": 4, "value": Color(1.0, 1.0, 1.0)},
	{"id": "wheels_black", "name": "Black Wheels", "kind": "wheels", "rarity": 0, "value": Color(0.08, 0.08, 0.09)},
	{"id": "wheels_white", "name": "White Wheels", "kind": "wheels", "rarity": 0, "value": Color(0.95, 0.95, 0.95)},
	{"id": "wheels_red", "name": "Red Wheels", "kind": "wheels", "rarity": 1, "value": Color(0.85, 0.1, 0.08)},
	{"id": "wheels_lime", "name": "Lime Wheels", "kind": "wheels", "rarity": 1, "value": Color(0.55, 0.95, 0.1)},
	{"id": "wheels_gold", "name": "Gold Wheels", "kind": "wheels", "rarity": 2, "value": Color(0.95, 0.72, 0.18)},
]


static func item(id: String) -> Dictionary:
	for it: Dictionary in ITEMS:
		if it["id"] == id:
			return it
	return {}


static func items_of(kind: String) -> Array:
	return ITEMS.filter(func(it: Dictionary) -> bool: return it["kind"] == kind)


## The item that draws decal/finish index `value`, or {} for a shop design.
static func item_for_value(kind: String, value: int) -> Dictionary:
	for it: Dictionary in items_of(kind):
		if int(it["value"]) == value:
			return it
	return {}


## Rolls a crate: a rarity by the crate's odds, then an item of that rarity the player does not
## own yet (falling back to the nearest rarity with something left). {} when everything is owned.
static func roll(crate: String, owned: Array, rng: RandomNumberGenerator) -> Dictionary:
	var odds: Array = CRATES[crate]["odds"]
	var total := 0
	for o: int in odds:
		total += o
	var r := rng.randi_range(1, total)
	var rarity := 0
	var acc := 0
	for i in odds.size():
		acc += int(odds[i])
		if r <= acc:
			rarity = i
			break
	for step in 5:
		for dir: int in ([0] if step == 0 else [-1, 1]):
			var want := rarity + step * dir
			if want < 0 or want > Rarity.LEGENDARY:
				continue
			var pool := ITEMS.filter(func(it: Dictionary) -> bool: return it["rarity"] == want and not it["id"] in owned)
			if not pool.is_empty():
				return pool[rng.randi_range(0, pool.size() - 1)]
	return {}


## Chance of a Street Crate after a Quick Race finished in `place` (1 = winner).
static func quick_drop_chance(place: int) -> float:
	if place < 1:
		return 0.0
	return QUICK_DROP[mini(place - 1, QUICK_DROP.size() - 1)]
