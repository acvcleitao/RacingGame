class_name Inventory
extends RefCounted
## The player's crates and crate items (D-072), shared by both careers, the story and Quick Race.
## Kept in the save file next to the careers (SaveGame loads and writes it).

static var crates: Dictionary = {}
static var items: Array = []
static var opened: int = 0
## The last item found, for the reveal screen.
static var last_item: Dictionary = {}


static func _ensure() -> void:
	# Loading the careers loads the inventory too.
	SaveGame.career(Vehicle.Mode.REALISTIC)


static func crate_count(kind: String) -> int:
	_ensure()
	return int(crates.get(kind, 0))


static func total_crates() -> int:
	_ensure()
	var n := 0
	for k in crates:
		n += int(crates[k])
	return n


static func add_crate(kind: String, save := true) -> void:
	_ensure()
	crates[kind] = int(crates.get(kind, 0)) + 1
	if save:
		SaveGame.save_game()


static func owns(id: String) -> bool:
	_ensure()
	return id in items


## Opens a crate of `kind` if there is one: returns the item found ({} when there was no crate,
## or the collection is complete — the crate is then kept). Saves.
static func open_crate(kind: String, rng: RandomNumberGenerator = null) -> Dictionary:
	_ensure()
	if crate_count(kind) <= 0:
		return {}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var it := Loot.roll(kind, items, rng)
	if it.is_empty():
		return {}
	crates[kind] = crate_count(kind) - 1
	items.append(it["id"])
	opened += 1
	last_item = it
	SaveGame.save_game()
	return it


static func to_dict() -> Dictionary:
	return {"crates": crates, "items": items, "opened": opened}


static func from_dict(d: Dictionary) -> void:
	crates = {}
	items = []
	opened = int(d.get("opened", 0))
	var c: Dictionary = d.get("crates", {})
	for k in c:
		if Loot.CRATES.has(str(k)):
			crates[str(k)] = maxi(int(c[k]), 0)
	for id in d.get("items", []):
		if not Loot.item(str(id)).is_empty() and not str(id) in items:
			items.append(str(id))


static func reset() -> void:
	crates = {}
	items = []
	opened = 0
	last_item = {}
