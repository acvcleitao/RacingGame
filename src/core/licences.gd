class_name Licences
extends RefCounted
## Licence tests (D-068): three licences (C, B, A), three short tests each, in both careers.
## A test is part of a track driven alone in a lent car: SECTOR (from the start gate to the finish
## gate) or BRAKE (stop inside the box at the end). Leaving the road or hitting a wall fails it.
## Medals by time, paid like missions (smaller amounts); bronze or better in all three tests earns
## the licence and its bonus. Results are kept in the career (medals / mission_best, ids "lic_*").
## Licences do not lock any races (Proposal, see D-068).

enum Kind { SECTOR, BRAKE }

## Bronze / silver / gold pay this much per test (once each, like missions).
const REWARDS := [0, 300, 700, 1500]
## Licence earned (bronze or better in all three tests).
const LICENCE_BONUS := {"C": 3000, "B": 6000, "A": 12000}
const LICENCE_NAMES := {"C": "C Licence", "B": "B Licence", "A": "A Licence"}
const ORDER := ["C", "B", "A"]
## Braking box length (m), centred on the finish point.
const BOX := 12.0

const HONDO := "res://data/cars/hondo_civvy.tres"
const TOYODA := "res://data/cars/placeholder_coupe.tres"
const NISSUN := "res://data/cars/nissun_skyrider.tres"

## start / finish: fraction of the lap along the track. speed: rolling start (m/s, 0 = standing).
## targets_r / targets_a: [bronze, silver, gold] seconds for Realistic / Arcade careers, from
## tools/measure_licences.gd (AI run: gold +2%, silver +10%, bronze +20%).
const LIST := [
	{"id": "lic_c1", "licence": "C", "title": "Start and Stop", "kind": Kind.BRAKE,
		"brief": "Pull away, build speed down the straight and stop inside the box.",
		"track": "hillcrest_circuit", "car": HONDO, "start": 0.0, "finish": 0.045, "speed": 0.0,
		"targets_r": [12.6, 11.6, 10.7], "targets_a": [11.9, 10.9, 10.1]},
	{"id": "lic_c2", "licence": "C", "title": "First Corner", "kind": Kind.SECTOR,
		"brief": "From a rolling start, brake for the first corner and power out to the gate.",
		"track": "hillcrest_circuit", "car": HONDO, "start": 0.06, "finish": 0.24, "speed": 25.0,
		"targets_r": [15.2, 14.0, 12.9], "targets_a": [14.1, 12.9, 12.0]},
	{"id": "lic_c3", "licence": "C", "title": "Hillcrest Sector", "kind": Kind.SECTOR,
		"brief": "The back half of Hillcrest from a standing start. Smooth and tidy.",
		"track": "hillcrest_circuit", "car": HONDO, "start": 0.5, "finish": 0.97, "speed": 0.0,
		"targets_r": [39.2, 35.9, 33.3], "targets_a": [35.2, 32.3, 29.9]},
	{"id": "lic_b1", "licence": "B", "title": "High-Speed Stop", "kind": Kind.BRAKE,
		"brief": "Arrive fast and stop inside the box. Brake hard, but keep it straight.",
		"track": "hillcrest_circuit", "car": TOYODA, "start": 0.0, "finish": 0.075, "speed": 30.0,
		"targets_r": [13.1, 12.0, 11.2], "targets_a": [13.8, 12.7, 11.7]},
	{"id": "lic_b2", "licence": "B", "title": "Rear-Drive Esses", "kind": Kind.SECTOR,
		"brief": "A rear-drive coupe through the esses. Gentle with the throttle on the way out.",
		"track": "pine_ridge", "car": TOYODA, "start": 0.2, "finish": 0.45, "speed": 20.0,
		"targets_r": [24.6, 22.5, 20.9], "targets_a": [21.6, 19.8, 18.3]},
	{"id": "lic_b3", "licence": "B", "title": "Corkscrew Descent", "kind": Kind.SECTOR,
		"brief": "Over the crest and down the corkscrew. Brake before the drop, not on it.",
		"track": "corkscrew_hills", "car": TOYODA, "start": 0.45, "finish": 0.75, "speed": 25.0,
		"targets_r": [30.9, 28.3, 26.2], "targets_a": [27.8, 25.4, 23.6]},
	{"id": "lic_a1", "licence": "A", "title": "Braking from the Top", "kind": Kind.BRAKE,
		"brief": "Four-wheel drive at full speed. One stop, inside the box.",
		"track": "velocity_speedway", "car": NISSUN, "start": 0.0, "finish": 0.1, "speed": 50.0,
		"targets_r": [16.0, 14.6, 13.6], "targets_a": [16.7, 15.3, 14.2]},
	{"id": "lic_a2", "licence": "A", "title": "Mountain Switchbacks", "kind": Kind.SECTOR,
		"brief": "The switchbacks of the Alpine Pass. Slow in, fast out.",
		"track": "alpine_pass", "car": NISSUN, "start": 0.3, "finish": 0.55, "speed": 20.0,
		"targets_r": [44.3, 40.6, 37.6], "targets_a": [38.7, 35.5, 32.9]},
	{"id": "lic_a3", "licence": "A", "title": "Nearly a Lap", "kind": Kind.SECTOR,
		"brief": "Almost a full lap of the Velocity Speedway from a standing start. Keep it on the road.",
		"track": "velocity_speedway", "car": NISSUN, "start": 0.0, "finish": 0.95, "speed": 0.0,
		"targets_r": [70.4, 64.6, 59.9], "targets_a": [62.6, 57.4, 53.2]},
]


static func find(id: String) -> Dictionary:
	for t in LIST:
		if t["id"] == id:
			return t
	return {}


static func tests_for(licence: String) -> Array:
	var out: Array = []
	for t in LIST:
		if t["licence"] == licence:
			out.append(t)
	return out


static func targets(t: Dictionary, mode: int) -> Array:
	return t["targets_a"] if mode == Vehicle.Mode.ARCADE else t["targets_r"]


static func medal_for(t: Dictionary, mode: int, time: float) -> int:
	var tg := targets(t, mode)
	for medal in [Missions.GOLD, Missions.SILVER, Missions.BRONZE]:
		if time > 0.0 and time <= tg[medal - 1] + 0.0001:
			return medal
	return Missions.NONE


static func has_licence(career: Career, licence: String) -> bool:
	for t in tests_for(licence):
		if career.medal(t["id"]) < Missions.BRONZE:
			return false
	return true


## Records a test time; pays for a better medal and the licence bonus when the licence is earned.
## Returns [money paid, licence just earned].
static func record(career: Career, t: Dictionary, time: float) -> Array:
	if time <= 0.0:
		return [0, false]
	var id: String = t["id"]
	var prev: float = career.mission_best.get(id, 0.0)
	if prev <= 0.0 or time < prev:
		career.mission_best[id] = time
	var had := has_licence(career, t["licence"])
	var old := career.medal(id)
	var new := medal_for(t, career.mode, time)
	var paid := 0
	if new > old:
		career.medals[id] = new
		paid = REWARDS[new] - REWARDS[old]
	var earned := not had and has_licence(career, t["licence"])
	if earned:
		paid += LICENCE_BONUS[t["licence"]]
	if paid > 0:
		career.earn(paid)
	return [paid, earned]
