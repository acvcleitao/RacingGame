class_name Career
extends RefCounted
## One career (D-030: Realistic and Arcade each have their own): money, owned cars, the car in
## use, and records. Stored by SaveGame.

var mode: int = Vehicle.Mode.REALISTIC
var started: bool = false
var money: int = 0
var cars: Array[String] = []
var active_car: String = ""
var races: int = 0
var wins: int = 0
var podiums: int = 0
var earnings: int = 0
## Best valid lap per "track_id|car_path".
var best_laps: Dictionary = {}
## Mission medals (id -> Missions.NONE..GOLD) and best results (id -> lap time or place).
var medals: Dictionary = {}
var mission_best: Dictionary = {}
## Story mode results (event id -> best finishing place or lap time).
var story_results: Dictionary = {}
## Upgrades, paint, finish and decal per owned car (car path -> CarMods dictionary, D-071).
var mods: Dictionary = {}


## Starts the career with a free starter car and the starting money.
func begin(starter: String) -> void:
	started = true
	money = Economy.STARTING_MONEY
	cars = [starter]
	active_car = starter
	races = 0
	wins = 0
	podiums = 0
	earnings = 0
	best_laps = {}
	medals = {}
	mission_best = {}
	story_results = {}
	mods = {}


func owns(car_path: String) -> bool:
	return car_path in cars


## Buys a car if it is not owned and there is enough money. Returns true on success.
func buy(car_path: String, price: int) -> bool:
	if owns(car_path) or price > money:
		return false
	money -= price
	cars.append(car_path)
	return true


## The mods of an owned car (a normalized copy; defaults when it has none).
func car_mods(car_path: String) -> Dictionary:
	return CarMods.normalized(mods.get(car_path, {}))


## Fits the next level of part `key` to an owned car if there is money for it. Returns true on success.
func buy_part(car_path: String, key: String) -> bool:
	if not owns(car_path):
		return false
	var m := car_mods(car_path)
	var lv: int = m[key] + 1
	if lv > CarMods.max_level(key):
		return false
	var cost := CarMods.part_cost(load(car_path) as CarSpec, key, lv)
	if cost > money:
		return false
	money -= cost
	m[key] = lv
	mods[car_path] = m
	return true


## Changes a look setting (paint, finish, decal, decal_color, number) of an owned car for `cost`.
func set_look(car_path: String, key: String, value: Variant, cost: int) -> bool:
	if not owns(car_path) or cost > money:
		return false
	var m := car_mods(car_path)
	if m[key] == value:
		return true
	money -= cost
	m[key] = value
	mods[car_path] = CarMods.normalized(m)
	return true


## Fits (paying its price) or removes (free) a joke part on an owned car (D-072). True on success.
func toggle_joke(car_path: String, id: String) -> bool:
	if not owns(car_path) or not CarMods.JOKES.has(id):
		return false
	var m := car_mods(car_path)
	var jokes: Array = m["jokes"]
	if id in jokes:
		jokes.erase(id)
	else:
		var price: int = CarMods.JOKES[id]["price"]
		if price > money:
			return false
		money -= price
		jokes.append(id)
	m["jokes"] = jokes
	mods[car_path] = m
	return true


func earn(amount: int) -> void:
	money += amount
	earnings += amount


func best_lap(track_id: String, car_path: String) -> float:
	return float(best_laps.get(track_id + "|" + car_path, -1.0))


## Records a valid lap; returns the time-trial bonus it earns (0 if it is not a new best).
func record_lap(track_id: String, car_path: String, time: float) -> int:
	var prev := best_lap(track_id, car_path)
	var bonus := Economy.lap_bonus(prev, time)
	if prev < 0.0 or time < prev:
		best_laps[track_id + "|" + car_path] = time
	return bonus


## Records a finished race and pays its prize; returns the prize.
func record_race(position: int, field: int, laps: int, difficulty: int) -> int:
	races += 1
	if position == 1:
		wins += 1
	if position >= 1 and position <= 3:
		podiums += 1
	var prize := Economy.race_prize(position, field, laps, difficulty)
	earn(prize)
	return prize


func medal(mission_id: String) -> int:
	return int(medals.get(mission_id, Missions.NONE))


## Records a mission result (lap time or finishing place); keeps the best, pays for a better
## medal and returns the money paid.
func record_mission(m: Dictionary, result: float) -> int:
	if result <= 0.0:
		return 0
	var id: String = m["id"]
	var prev: float = mission_best.get(id, 0.0)
	if prev <= 0.0 or result < prev:
		mission_best[id] = result
	var old := medal(id)
	var new := Missions.medal_for(m, result)
	var paid := Missions.payout(m, old, new)
	if new > old:
		medals[id] = new
		earn(paid)
	return paid


func medal_count() -> int:
	var n := 0
	for k in medals:
		if int(medals[k]) > Missions.NONE:
			n += 1
	return n


func to_dict() -> Dictionary:
	return {
		"started": started, "money": money, "cars": cars, "active_car": active_car,
		"races": races, "wins": wins, "podiums": podiums, "earnings": earnings, "best_laps": best_laps,
		"medals": medals, "mission_best": mission_best, "story_results": story_results, "mods": mods,
	}


static func from_dict(d: Dictionary, for_mode: int) -> Career:
	var c := Career.new()
	c.mode = for_mode
	c.started = bool(d.get("started", false))
	c.money = int(d.get("money", 0))
	for path in d.get("cars", []):
		if ResourceLoader.exists(str(path)):
			c.cars.append(str(path))
	c.active_car = str(d.get("active_car", ""))
	if not c.owns(c.active_car):
		c.active_car = c.cars[0] if not c.cars.is_empty() else ""
	c.races = int(d.get("races", 0))
	c.wins = int(d.get("wins", 0))
	c.podiums = int(d.get("podiums", 0))
	c.earnings = int(d.get("earnings", 0))
	var laps: Dictionary = d.get("best_laps", {})
	for k in laps:
		c.best_laps[str(k)] = float(laps[k])
	var md: Dictionary = d.get("medals", {})
	for k in md:
		c.medals[str(k)] = clampi(int(md[k]), Missions.NONE, Missions.GOLD)
	var sr: Dictionary = d.get("story_results", {})
	for k in sr:
		c.story_results[str(k)] = float(sr[k])
	var mb: Dictionary = d.get("mission_best", {})
	for k in mb:
		c.mission_best[str(k)] = float(mb[k])
	var mo: Dictionary = d.get("mods", {})
	for k in mo:
		if c.owns(str(k)) and mo[k] is Dictionary:
			c.mods[str(k)] = CarMods.normalized(mo[k])
	if c.started and c.cars.is_empty():
		c.started = false
	return c
