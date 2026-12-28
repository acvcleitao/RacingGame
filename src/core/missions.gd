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
		"track": "hillcrest_circuit", "car": TOYODA, "kind": Kind.TIME_ATTACK, "targets": [67.8, 64.1, 61.0], "time": TimeOfDay.Kind.NIGHT},
	{"id": "r_v8", "mode": Vehicle.Mode.REALISTIC, "title": "Taming the V8",
		"brief": "Heavy and powerful. Use the long straights, and don't overcook the chicane.",
		"track": "hillcrest_circuit", "car": FJORD, "kind": Kind.TIME_ATTACK, "targets": [67.8, 64.1, 61.0], "time": TimeOfDay.Kind.DUSK},
	{"id": "r_from_the_back", "mode": Vehicle.Mode.REALISTIC, "title": "From the Back",
		"brief": "Two laps, five rivals, and you start last. Finish on the podium.",
		"track": "hillcrest_circuit", "car": MITSU, "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.NIGHT},
	{"id": "a_canyon_run", "mode": Vehicle.Mode.ARCADE, "title": "Canyon Run",
		"brief": "A nimble hatch through the canyon. Drift the long bends and keep the boost going.",
		"track": "sunset_canyon_rush", "car": HONDO, "kind": Kind.TIME_ATTACK, "targets": [48.6, 45.9, 43.7]},
	{"id": "a_turbo_tunnel", "mode": Vehicle.Mode.ARCADE, "title": "Turbo Through the Tunnel",
		"brief": "Four-wheel drive and a turbo. Full throttle through the tunnel.",
		"track": "sunset_canyon_rush", "car": MITSU, "kind": Kind.TIME_ATTACK, "targets": [47.7, 45.1, 42.9], "time": TimeOfDay.Kind.NIGHT},
	{"id": "a_hillcrest_slide", "mode": Vehicle.Mode.ARCADE, "title": "Hillcrest Sideways",
		"brief": "The rear-drive coupe on the circuit, Arcade style. Slide it through the hairpin.",
		"track": "hillcrest_circuit", "car": TOYODA, "kind": Kind.TIME_ATTACK, "targets": [62.3, 58.9, 56.0], "time": TimeOfDay.Kind.DUSK},
	{"id": "a_canyon_comeback", "mode": Vehicle.Mode.ARCADE, "title": "Canyon Comeback",
		"brief": "Two laps against five fast rivals, starting last. Win it.",
		"track": "sunset_canyon_rush", "car": FJORD, "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1], "weather": Weather.Kind.SAND},
	{"id": "r_wet_corkscrew", "mode": Vehicle.Mode.REALISTIC, "title": "Wet Corkscrew",
		"brief": "Rain on the hills and a rear-drive coupe. Gentle on the throttle down the corkscrew.",
		"track": "corkscrew_hills", "car": "res://data/cars/nissun_sylva.tres", "kind": Kind.TIME_ATTACK, "targets": [101.2, 95.6, 91.0], "weather": Weather.Kind.RAIN},
	{"id": "r_speedway_night", "mode": Vehicle.Mode.REALISTIC, "title": "Speedway Under Lights",
		"brief": "A V8 on the floodlit oval-and-infield. Brake late, but brake straight.",
		"track": "velocity_speedway", "car": "res://data/cars/chevrolay_stingrey.tres", "kind": Kind.TIME_ATTACK, "targets": [60.4, 57.0, 54.3], "time": TimeOfDay.Kind.NIGHT},
	{"id": "r_pine_dusk", "mode": Vehicle.Mode.REALISTIC, "title": "Pine Ridge at Sundown",
		"brief": "The little roadster through the pines as the sun goes down. Momentum is everything.",
		"track": "pine_ridge", "car": "res://data/cars/mazdo_breeze.tres", "kind": Kind.TIME_ATTACK, "targets": [88.7, 83.8, 79.8], "time": TimeOfDay.Kind.DUSK},
	{"id": "r_ardennes_storm", "mode": Vehicle.Mode.REALISTIC, "title": "Forest Storm",
		"brief": "Thunder over the forest and standing water on the road. Four-wheel drive helps; patience helps more.",
		"track": "ardennes_forest", "car": "res://data/cars/mitsubashi_lancet.tres", "kind": Kind.TIME_ATTACK, "targets": [141.6, 133.7, 127.4], "weather": Weather.Kind.STORM},
	{"id": "r_parkland", "mode": Vehicle.Mode.REALISTIC, "title": "Royal Parkland Lap",
		"brief": "A clean, fast lap of the parkland in the four-wheel-drive Skyrider.",
		"track": "royal_parkland", "car": "res://data/cars/nissun_skyrider.tres", "kind": Kind.TIME_ATTACK, "targets": [131.6, 124.3, 118.4]},
	{"id": "r_borgo_rain", "mode": Vehicle.Mode.REALISTIC, "title": "Rain in the Borgo",
		"brief": "Three laps of the old village streets in the rain. Five rivals, you start last.",
		"track": "castello_borgo", "car": "res://data/cars/hondo_civvy.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "weather": Weather.Kind.RAIN},
	{"id": "r_seaside_dusk", "mode": Vehicle.Mode.REALISTIC, "title": "Coast Road at Dusk",
		"brief": "Seven rivals on the coast as the light fades. Get into the top three.",
		"track": "seaside_highway", "car": "res://data/cars/fjord_mustanger.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.DUSK},
	{"id": "r_alpine_snow", "mode": Vehicle.Mode.REALISTIC, "title": "Snow on the Pass",
		"brief": "One lap up the mountain in fresh snow. Win it from the back.",
		"track": "alpine_pass", "car": "res://data/cars/nissun_skyrider.tres", "kind": Kind.RACE, "laps": 1, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1], "weather": Weather.Kind.SNOW},
	{"id": "r_neon_storm", "mode": Vehicle.Mode.REALISTIC, "title": "Storm Over the City",
		"brief": "Three laps of the night streets in a thunderstorm against seven hard rivals.",
		"track": "neon_boulevard", "car": "res://data/cars/chevrolay_stingrey.tres", "kind": Kind.RACE, "laps": 3, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1], "weather": Weather.Kind.STORM, "time": TimeOfDay.Kind.NIGHT},
	{"id": "r_ardennes_night", "mode": Vehicle.Mode.REALISTIC, "title": "Forest at Night",
		"brief": "Two laps through the dark forest with headlights only.",
		"track": "ardennes_forest", "car": "res://data/cars/nissun_sylva.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.NIGHT},
	{"id": "r_azores_rain", "mode": Vehicle.Mode.REALISTIC, "title": "Island Rain",
		"brief": "Rain over the crater lake. Two laps, five rivals, a long way round.",
		"track": "azores", "car": "res://data/cars/fjord_mustanger.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "weather": Weather.Kind.RAIN},
	{"id": "a_alpine_snow", "mode": Vehicle.Mode.ARCADE, "title": "Snow Drift Summit",
		"brief": "The rally car up the pass in deep snow. Slide it, but keep it on the road.",
		"track": "alpine_pass", "car": "res://data/cars/mitsubashi_lancet.tres", "kind": Kind.TIME_ATTACK, "targets": [130.1, 122.8, 117.0], "weather": Weather.Kind.SNOW},
	{"id": "a_neon_rain", "mode": Vehicle.Mode.ARCADE, "title": "Neon in the Rain",
		"brief": "The rotary on wet city streets at night. Reflections everywhere, grip nowhere.",
		"track": "neon_boulevard", "car": "res://data/cars/mazdo_rotora.tres", "kind": Kind.TIME_ATTACK, "targets": [64.0, 60.5, 57.6], "weather": Weather.Kind.RAIN, "time": TimeOfDay.Kind.NIGHT},
	{"id": "a_castello", "mode": Vehicle.Mode.ARCADE, "title": "Castello Sunset",
		"brief": "The little hatch through the old town as the sun sets over the walls.",
		"track": "castello_old_town", "car": "res://data/cars/hondo_civvy.tres", "kind": Kind.TIME_ATTACK, "targets": [75.6, 71.4, 68.0], "time": TimeOfDay.Kind.DUSK},
	{"id": "a_seaside_sand", "mode": Vehicle.Mode.ARCADE, "title": "Sandstorm on the Coast",
		"brief": "Sand blowing off the beach and a muscle car. Watch the gusts on the seafront.",
		"track": "seaside_highway", "car": "res://data/cars/fjord_mustanger.tres", "kind": Kind.TIME_ATTACK, "targets": [57.0, 53.9, 51.3], "weather": Weather.Kind.SAND},
	{"id": "a_azores", "mode": Vehicle.Mode.ARCADE, "title": "Volcano Island Lap",
		"brief": "The wagon round the island while the ground shakes. Keep going.",
		"track": "azores", "car": "res://data/cars/chevrolay_nomado.tres", "kind": Kind.TIME_ATTACK, "targets": [273.6, 258.3, 246.0], "hazards": true},
	{"id": "a_volcano_canyon", "mode": Vehicle.Mode.ARCADE, "title": "Eruption!",
		"brief": "The canyon volcano is waking up. Two laps, seven rivals, lava bombs. Finish on the podium.",
		"track": "sunset_canyon_rush", "car": "res://data/cars/mazdo_rotora.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1], "hazards": true},
	{"id": "a_speedway_storm", "mode": Vehicle.Mode.ARCADE, "title": "Thunder Speedway",
		"brief": "Three laps of the speedway in a thunderstorm. Win against seven.",
		"track": "velocity_speedway", "car": "res://data/cars/nissun_skyrider.tres", "kind": Kind.RACE, "laps": 3, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1], "weather": Weather.Kind.STORM},
	{"id": "a_pine_snow", "mode": Vehicle.Mode.ARCADE, "title": "Snowy Pines",
		"brief": "Two laps of Pine Ridge in the snow, five rivals, you start last.",
		"track": "pine_ridge", "car": "res://data/cars/mitsubashi_lancet.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "weather": Weather.Kind.SNOW},
	{"id": "a_parkland_night", "mode": Vehicle.Mode.ARCADE, "title": "Midnight in the Park",
		"brief": "The roadster against five rivals in the dark parkland.",
		"track": "royal_parkland", "car": "res://data/cars/mazdo_breeze.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.NIGHT},
	{"id": "a_corkscrew_dusk", "mode": Vehicle.Mode.ARCADE, "title": "Corkscrew Sundown",
		"brief": "Seven rivals on the hills at dusk in the old wagon. Make it to the podium.",
		"track": "corkscrew_hills", "car": "res://data/cars/chevrolay_nomado.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.DUSK},
	{"id": "a_hillcrest_quake", "mode": Vehicle.Mode.ARCADE, "title": "Shaky Ground",
		"brief": "Earthquakes at Hillcrest: boulders on the road and five rivals. Win it.",
		"track": "hillcrest_circuit", "car": "res://data/cars/hondo_civvy.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "hazards": true},
	{"id": "r_palm_bay", "mode": Vehicle.Mode.REALISTIC, "title": "Promenade Sprint",
		"brief": "Two laps along the beach in the light French hatch. Five rivals, you start last.",
		"track": "palm_bay", "car": "res://data/cars/peugeut_360.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "a_redrock", "mode": Vehicle.Mode.ARCADE, "title": "Mesa Blast",
		"brief": "The muscle coupe through the red rock. Seven rivals and a tunnel. Podium or bust.",
		"track": "redrock_mesa", "car": "res://data/cars/chevrolay_camarro.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.DUSK},
	{"id": "r_harbour", "mode": Vehicle.Mode.REALISTIC, "title": "Dockside at Midnight",
		"brief": "Three laps round the harbour at night in the twin-turbo Supremo. Win it.",
		"track": "harbour_lights", "car": "res://data/cars/toyoda_supremo.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "r_greenvale", "mode": Vehicle.Mode.REALISTIC, "title": "Puddles in the Park",
		"brief": "Rain in Greenvale and a four-wheel-drive hatch. Two laps, five rivals.",
		"track": "greenvale_park", "car": "res://data/cars/mazdo_familio.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "a_vineyard", "mode": Vehicle.Mode.ARCADE, "title": "Harvest Run",
		"brief": "The featherweight Sprintr through the vineyards. Slide it between the houses.",
		"track": "vineyard_hills", "car": "res://data/cars/toyoda_sprintr.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "a_frostpeak", "mode": Vehicle.Mode.ARCADE, "title": "Frostpeak Blizzard",
		"brief": "Snow falling on the mountain ring and a rally car. Seven rivals, finish on the podium.",
		"track": "frostpeak_ring", "car": "res://data/cars/subaro_impressor.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1], "weather": Weather.Kind.SNOW},
	{"id": "a_dusty_ridge", "mode": Vehicle.Mode.ARCADE, "title": "Ridge Runner",
		"brief": "The V10 Viperion on the widest track there is. Two laps, seven rivals, win it.",
		"track": "dusty_ridge", "car": "res://data/cars/dodgy_viperion.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "r_nightwood", "mode": Vehicle.Mode.REALISTIC, "title": "Into the Dark Woods",
		"brief": "The Elisa through the pines as night falls. Light, quick and unforgiving.",
		"track": "nightwood", "car": "res://data/cars/lotos_elisa.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.NIGHT},
	{"id": "r_lakeshore", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Lakeside Grand Prix",
		"brief": "A sunny afternoon by the lake in the Skyrider. Seven rivals, three laps, win it.",
		"track": "lakeshore_gp", "car": "res://data/cars/nissun_skyrider.tres", "kind": Kind.RACE, "laps": 3, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "a_bayview", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Over the Crests",
		"brief": "The Viperion up and down the hillside streets. Fly over the crests, beat five rivals.",
		"track": "bayview_heights", "car": "res://data/cars/dodgy_viperion.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_sentinel", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Granite Walls",
		"brief": "The Supremo on the valley floor at dusk, the cliffs glowing above. Seven rivals.",
		"track": "sentinel_valley", "car": "res://data/cars/toyoda_supremo.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.DUSK},
	{"id": "a_notturna", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Eternal City Nights",
		"brief": "The little Familio through the lamplit avenues of the old capital. Five rivals.",
		"track": "via_notturna", "car": "res://data/cars/mazdo_familio.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_midtown", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Rush Hour",
		"brief": "The Camarro between the skyscrapers as the city lights come on, in the rain. Win it.",
		"track": "midtown_grid", "car": "res://data/cars/chevrolay_camarro.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1], "weather": Weather.Kind.RAIN},
	{"id": "r_rustline", "mode": Vehicle.Mode.REALISTIC, "title": "Last Train Out",
		"brief": "A time attack through the old rail yard in the little Breeze. Brake straight under the viaduct.",
		"track": "rustline_junction", "car": "res://data/cars/mazdo_breeze.tres", "kind": Kind.TIME_ATTACK, "targets": [100.9, 95.2, 90.7]},
	{"id": "a_glowstone", "mode": Vehicle.Mode.ARCADE, "title": "Into the Glow",
		"brief": "The rally Impressor through the lamplit caverns. Set a lap, and keep it off the cave walls.",
		"track": "glowstone_caverns", "car": "res://data/cars/subaro_impressor.tres", "kind": Kind.TIME_ATTACK, "targets": [84.0, 79.3, 75.5]},
	{"id": "a_sandpiper", "mode": Vehicle.Mode.ARCADE, "title": "Beach Party",
		"brief": "The Prelyde along the seafront and through the dunes at midday. Two laps, five rivals.",
		"track": "sandpiper_bay", "car": "res://data/cars/hondo_prelyde.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_cape_estuary", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Over the River Mouth",
		"brief": "The 300ZR flat out on the coastal speedway, over the great bridge as the sun goes down. Seven rivals.",
		"track": "cape_estuary", "car": "res://data/cars/nissun_300zr.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1], "time": TimeOfDay.Kind.DUSK},
	{"id": "r_metro_skyway", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Midnight Skyway",
		"brief": "The Eclipso on the elevated expressway at night: long straights, fast sweepers, five rivals. Win it.",
		"track": "metro_skyway", "car": "res://data/cars/mitsubashi_eclipso.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 2,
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
