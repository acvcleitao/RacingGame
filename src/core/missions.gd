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
	{"id": "a_grauhorn", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Under the Horn",
		"brief": "A time attack round the alpine village in the NXR. Through the square, up the woods, and keep an eye off the peak.",
		"track": "grauhorn_village", "car": "res://data/cars/hondo_nxr.tres", "kind": Kind.TIME_ATTACK, "targets": [88.0, 83.2, 79.1]},
	{"id": "r_dockside", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Midnight Harbour",
		"brief": "The Mustanger through the port city at midnight: square corners, flyovers, the tunnel and the long harbour wall. Five rivals.",
		"track": "dockside_nocturne", "car": "res://data/cars/fjord_mustanger.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "a_poggio", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Orchard Run",
		"brief": "The little 360 over the sunny hills, between the orchards and across the stone bridges. Two laps, five rivals.",
		"track": "poggio_dorato", "car": "res://data/cars/peugeut_360.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_cascade", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: By the Falls",
		"brief": "One flying lap of the forest mountain in the Lancet: three tunnels, the cliff and the waterfall, then the plunge back down.",
		"track": "cascade_ridge", "car": "res://data/cars/mitsubashi_lancet.tres", "kind": Kind.TIME_ATTACK, "targets": [107.0, 101.1, 96.2]},
	{"id": "a_montevento", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Up to the Cathedral",
		"brief": "The Civvy against the clock through the hill-top old town: under the arches, across the cathedral square and down past the gates.",
		"track": "montevento", "car": "res://data/cars/hondo_civvy.tres", "kind": Kind.TIME_ATTACK, "targets": [92.9, 87.7, 83.5]},
	{"id": "r_highfield", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Flat Out in the Fields",
		"brief": "The DV7 on the fast banked ring in the farmland. Three laps, seven rivals, slipstream everything.",
		"track": "highfield_speedring", "car": "res://data/cars/ashton_dv7.tres", "kind": Kind.RACE, "laps": 3, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "a_alpweide", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: High Pastures",
		"brief": "The rally Impressor up the mountain road past the chalets, the cows and the little red railway. Two laps, five rivals.",
		"track": "alpweide", "car": "res://data/cars/subaro_impressor.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_darkpine", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Over the Gorge",
		"brief": "One flying lap of the dark forest in the Skyrider: the long straights between the firs, two tunnels and the arch bridge over the river.",
		"track": "darkpine_gorge", "car": "res://data/cars/nissun_skyrider.tres", "kind": Kind.TIME_ATTACK, "targets": [111.7, 105.6, 100.4]},
	{"id": "a_ambermoor", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Red and Gold",
		"brief": "The Eunice on the short twisty ring in the autumn hills, under the hillside grandstand and through the tunnel. Three laps, five rivals.",
		"track": "ambermoor_ring", "car": "res://data/cars/mazdo_eunice.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_westmark", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Top Speed Run",
		"brief": "The Viperion on the proving ground: two huge straights, two banked bends, the speed traps watching. One flying lap.",
		"track": "westmark_proving_ground", "car": "res://data/cars/dodgy_viperion.tres", "kind": Kind.TIME_ATTACK, "targets": [91.5, 86.5, 82.3]},
	{"id": "a_crimson", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Canyon Thunder",
		"brief": "The Camarro through the red-rock canyon: fast sweepers between the mesas and under the stone arch. Two laps, five rivals.",
		"track": "crimson_gulch", "car": "res://data/cars/chevrolay_camarro.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "a_motu", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Island Dirt",
		"brief": "A loose-surface time attack in the Legato round the tropical island: red earth, palm groves, the ridge and the lagoon.",
		"track": "motu_ridge", "car": "res://data/cars/subaro_legato.tres", "kind": Kind.TIME_ATTACK, "targets": [96.0, 90.7, 86.3]},
	{"id": "r_kasumi", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Capital Avenues",
		"brief": "The 300ZR through the capital by day: square corners at the crossings and the raised section by the expressway. Three laps, five rivals.",
		"track": "kasumi_avenue", "car": "res://data/cars/nissun_300zr.tres", "kind": Kind.RACE, "laps": 3, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "a_jade", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Harbour Lights",
		"brief": "The Rotora against the clock in the harbour city at night: the waterfront straight, then the neon streets of the old town.",
		"track": "jade_harbour", "car": "res://data/cars/mazdo_rotora.tres", "kind": Kind.TIME_ATTACK, "targets": [86.6, 81.8, 77.9]},
	{"id": "r_limonara", "mode": Vehicle.Mode.REALISTIC, "title": "Tribute: Lemon Coast",
		"brief": "The Elisa on the cliff road above the sea, through the pastel villages and the lemon terraces. Two laps, five rivals.",
		"track": "costa_limonara", "car": "res://data/cars/lotos_elisa.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "a_castellar", "mode": Vehicle.Mode.ARCADE, "title": "Tribute: Grand Boulevards",
		"brief": "The Sprintr through the old capital: the boulevards, the fountain plazas and under the triumphal gate. Two laps, five rivals.",
		"track": "avenida_castellar", "car": "res://data/cars/toyoda_sprintr.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 1,
		"targets": [3, 2, 1]},
	{"id": "r_ise_eight", "mode": Vehicle.Mode.REALISTIC, "title": "Figure of Eight",
		"brief": "The NXR round the figure eight: the esses, under the bridge, the hairpin and the fast left at the back. Two laps, five rivals.",
		"track": "ise_bay_eight", "car": "res://data/cars/hondo_nxr.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "r_kanto_club", "mode": Vehicle.Mode.REALISTIC, "title": "Club Day",
		"brief": "The Rotora on the short club circuit: two hairpins, a long back straight and every tenth counts.",
		"track": "kanto_club", "car": "res://data/cars/mazdo_rotora.tres", "kind": Kind.TIME_ATTACK, "targets": [77.8, 73.5, 69.9]},
	{"id": "a_snowcap", "mode": Vehicle.Mode.ARCADE, "title": "Under the Volcano",
		"brief": "The Supremo on the long straight beneath the snow-capped peak, then the climb through the final sector. Two laps, five rivals.",
		"track": "snowcap_peak", "car": "res://data/cars/toyoda_supremo.tres", "kind": Kind.RACE, "laps": 2, "opponents": 5, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "r_eifel_ring", "mode": Vehicle.Mode.REALISTIC, "title": "Twenty Kilometres",
		"brief": "One lap of the twenty-kilometre mountain ring in the Skyrider: blind crests, the banked bowl and the valley under the road bridge.",
		"track": "eifel_ring", "car": "res://data/cars/nissun_skyrider.tres", "kind": Kind.TIME_ATTACK, "targets": [549.9, 519.6, 494.4]},
	{"id": "a_riviera", "mode": Vehicle.Mode.ARCADE, "title": "Harbour Streets",
		"brief": "The Elisa between the walls: up past the casino, the tight hairpin, through the tunnel and along the harbour.",
		"track": "riviera_harbour", "car": "res://data/cars/lotos_elisa.tres", "kind": Kind.TIME_ATTACK, "targets": [113.9, 107.7, 102.4]},
	{"id": "r_tablelands", "mode": Vehicle.Mode.REALISTIC, "title": "King of the Mountain",
		"brief": "The Mustanger up the mountain, across the top and down the long straight. Two laps, seven rivals, starting last.",
		"track": "tablelands_mountain", "car": "res://data/cars/fjord_mustanger.tres", "kind": Kind.RACE, "laps": 2, "opponents": 7, "difficulty": 2,
		"targets": [3, 2, 1]},
	{"id": "a_kentish", "mode": Vehicle.Mode.ARCADE, "title": "Down the Hill",
		"brief": "The Integro over the brow and down the steep drop, round the hairpin and out into the woods.",
		"track": "kentish_downs", "car": "res://data/cars/hondo_integro.tres", "kind": Kind.TIME_ATTACK, "targets": [107.1, 101.2, 96.3]},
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
