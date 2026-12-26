class_name Missions
extends RefCounted
## Mission catalogue and medal rules (M9). Each career has its own missions. A mission lends its
## car, so it can be played without owning it. Time attacks: set a lap under the target times.
## Races: start at the back of the grid and finish high enough. Each medal pays once; a better
## medal later pays the difference.

enum Kind { TIME_ATTACK, RACE }

const NONE := 0
const BRONZE := 1
const SILVER := 2
const GOLD := 3
const MEDAL_NAMES := ["No medal", "Bronze", "Silver", "Gold"]
const MEDAL_COLORS := [Color(0.5, 0.55, 0.7), Color(0.85, 0.52, 0.26), Color(0.8, 0.84, 0.9), Color(1.0, 0.84, 0.16)]

const TIME_REWARDS := [0, 600, 1200, 2500]
const RACE_REWARDS := [0, 1000, 2000, 4000]

const HONDO := "res://data/cars/hondo_civvy.tres"
const TOYODA := "res://data/cars/placeholder_coupe.tres"
const FJORD := "res://data/cars/fjord_mustanger.tres"
const MITSU := "res://data/cars/mitsubashi_lancet.tres"

## targets: [bronze, silver, gold]; lap times in seconds, or finishing places for races.
const LIST := [
	{"id": "r_first_steps", "mode": Vehicle.Mode.REALISTIC, "title": "First Steps",
		"brief": "Learn Hillcrest in a light front-drive hatch. Brake early, carry speed through the esses.",
		"track": "hillcrest_circuit", "car": HONDO, "kind": Kind.TIME_ATTACK, "targets": [68.4, 64.6, 61.5]},
	{"id": "r_rear_drive", "mode": Vehicle.Mode.REALISTIC, "title": "Rear-Drive Balance",
		"brief": "A balanced rear-drive coupe. Smooth on the throttle out of the hairpin.",
		"track": "hillcrest_circuit", "car": TOYODA, "kind": Kind.TIME_ATTACK, "targets": [67.8, 64.1, 61.0]},
	{"id": "r_v8", "mode": Vehicle.Mode.REALISTIC, "title": "Taming the V8",
		"brief": "Heavy and powerful. Use the long straights, and don't overcook the chicane.",
		"track": "hillcrest_circuit", "car": FJORD, "kind": Kind.TIME_ATTACK, "targets": [67.8, 64.1, 61.0]},
	{"id": "r_from_the_back", "mode": Vehicle.Mode.REALISTIC, "title": "From the Back",
		"brief": "Two laps, five rivals, and you start last. Finish on the podium.",
		"track": "hillcrest_circuit", "car": MITSU, "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "a_canyon_run", "mode": Vehicle.Mode.ARCADE, "title": "Canyon Run",
		"brief": "A nimble hatch through the canyon. Drift the long bends and keep the boost going.",
		"track": "sunset_canyon_rush", "car": HONDO, "kind": Kind.TIME_ATTACK, "targets": [48.6, 45.9, 43.7]},
	{"id": "a_turbo_tunnel", "mode": Vehicle.Mode.ARCADE, "title": "Turbo Through the Tunnel",
		"brief": "Four-wheel drive and a turbo. Full throttle through the tunnel.",
		"track": "sunset_canyon_rush", "car": MITSU, "kind": Kind.TIME_ATTACK, "targets": [47.7, 45.1, 42.9]},
	{"id": "a_hillcrest_slide", "mode": Vehicle.Mode.ARCADE, "title": "Hillcrest Sideways",
		"brief": "The rear-drive coupe on the circuit, Arcade style. Slide it through the hairpin.",
		"track": "hillcrest_circuit", "car": TOYODA, "kind": Kind.TIME_ATTACK, "targets": [62.3, 58.9, 56.0]},
	{"id": "a_canyon_comeback", "mode": Vehicle.Mode.ARCADE, "title": "Canyon Comeback",
		"brief": "Two laps against five fast rivals, starting last. Win it.",
		"track": "sunset_canyon_rush", "car": FJORD, "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
]


static func for_mode(mode: int) -> Array:
	var out: Array = []
	for m in LIST:
		if m["mode"] == mode:
			out.append(m)
	return out


static func find(id: String) -> Dictionary:
	for m in LIST:
		if m["id"] == id:
			return m
	return {}


## Medal for a result: a lap time (lower is better) or a finishing place.
static func medal_for(m: Dictionary, result: float) -> int:
	var t: Array = m["targets"]
	for medal in [GOLD, SILVER, BRONZE]:
		if result > 0.0 and result <= t[medal - 1] + 0.0001:
			return medal
	return NONE


static func rewards(m: Dictionary) -> Array:
	return RACE_REWARDS if m["kind"] == Kind.RACE else TIME_REWARDS


## Money for improving from one medal to a better one (0 if not better).
static func payout(m: Dictionary, old_medal: int, new_medal: int) -> int:
	if new_medal <= old_medal:
		return 0
	var r := rewards(m)
	return r[new_medal] - r[old_medal]


static func format_target(m: Dictionary, value: float) -> String:
	if m["kind"] == Kind.RACE:
		return ["", "1st", "2nd", "3rd"][int(value)] if value <= 3 else "%dth" % int(value)
	return LapTimer.format_time(value)


static func format_result(m: Dictionary, value: float) -> String:
	if value <= 0.0:
		return "—"
	return format_target(m, value) if m["kind"] == Kind.RACE else LapTimer.format_time(value)
