class_name Economy
extends RefCounted
## Money rules for the careers (D-030): race prizes by finishing position, a time-trial bonus for
## a new best lap, and the starting money. Amounts are first values, to be balanced with the shop.

const STARTING_MONEY := 2000
## Free starter cars to choose from in a new career: the two cheapest cars.
const STARTER_CARS := ["res://data/cars/hondo_civvy.tres", "res://data/cars/placeholder_coupe.tres"]
## Prize for 1st, 2nd, ... in a 6-car, 3-lap, Medium race; finishing further back pays the last value.
const POSITION_PRIZE := [1000, 650, 450, 300, 200, 150, 120, 100]
const DIFFICULTY_FACTOR := [0.7, 1.0, 1.4]
const FIRST_LAP_BONUS := 100
const BEST_LAP_BONUS := 150


## Every car on sale in the shop, in roster order.
static func catalogue() -> Array:
	return GameSettings.CARS.duplicate()


## Makers that have cars in the shop, alphabetical.
static func makers() -> Array:
	var out: Array = []
	for path in catalogue():
		var m: String = (load(path) as CarSpec).maker
		if not m in out:
			out.append(m)
	out.sort()
	return out


static func race_prize(position: int, field: int, laps: int, difficulty: int) -> int:
	if position < 1:
		return 0
	var base: float = POSITION_PRIZE[mini(position - 1, POSITION_PRIZE.size() - 1)]
	var lap_factor := 0.5 + 0.5 * float(laps) / 3.0
	var field_factor := sqrt(float(maxi(field, 2)) / 6.0)
	var diff: float = DIFFICULTY_FACTOR[clampi(difficulty, 0, DIFFICULTY_FACTOR.size() - 1)]
	return int(round(base * lap_factor * field_factor * diff / 10.0)) * 10


## Time-trial reward for a valid lap: a small amount for the first lap on a track with a car,
## more for beating the previous best, nothing otherwise.
static func lap_bonus(previous_best: float, time: float) -> int:
	if time <= 0.0:
		return 0
	if previous_best < 0.0:
		return FIRST_LAP_BONUS
	return BEST_LAP_BONUS if time < previous_best else 0


static func format_money(amount: int) -> String:
	var digits := str(absi(amount))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if amount < 0 else "") + "$" + digits + out


static func count(n: int, noun: String) -> String:
	return "%d %s" % [n, noun if n == 1 else noun + "s"]
