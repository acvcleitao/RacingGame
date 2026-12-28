class_name SaveGame
extends RefCounted
## The player's save file: both careers (Realistic and Arcade, D-030) and story mode (D-033) in one
## JSON file. Each save
## writes a temporary file first and keeps the previous save as a backup, so a crash or a damaged
## file never loses everything: loading falls back to the backup, then to fresh careers.

const VERSION := 1

static var path: String = "user://career.json"
static var _careers: Dictionary = {}
static var _loaded := false
## True if the last load had to use the backup or start fresh because the save was damaged.
static var recovered := false


static func career(mode: int) -> Career:
	if not _loaded:
		load_game()
	if not _careers.has(mode):
		var c := Career.new()
		c.mode = mode
		_careers[mode] = c
	return _careers[mode]


static func load_game() -> void:
	_loaded = true
	_careers = {}
	recovered = false
	Inventory.reset()
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		return
	var data: Variant = _read(path)
	if data == null:
		recovered = true
		data = _read(path + ".bak")
	if data == null:
		return
	if data.get("inventory") is Dictionary:
		Inventory.from_dict(data["inventory"])
	var all: Dictionary = data.get("careers", {})
	for key in [["realistic", Vehicle.Mode.REALISTIC], ["arcade", Vehicle.Mode.ARCADE], ["story", Story.MODE]]:
		if all.has(key[0]) and all[key[0]] is Dictionary:
			_careers[key[1]] = Career.from_dict(all[key[0]], key[1])


static func save_game() -> bool:
	var data := {"version": VERSION, "careers": {
		"realistic": career(Vehicle.Mode.REALISTIC).to_dict(),
		"arcade": career(Vehicle.Mode.ARCADE).to_dict(),
		"story": career(Story.MODE).to_dict(),
	}, "inventory": Inventory.to_dict()}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path) and _read(path) != null:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


## Forgets what is in memory so the next access reads the file again (tests, profile reset).
static func reset_cache() -> void:
	_loaded = false
	_careers = {}
	Inventory.reset()


static func _read(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var text := FileAccess.get_file_as_string(file)
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	var parsed: Variant = json.data
	if parsed is Dictionary and parsed.has("careers"):
		return parsed
	return null
