class_name Story
extends RefCounted
## Story mode (M10, D-033): a world tour of chapters, one per location, each with three events that
## mix Realistic and Arcade. A recurring rival races you in each chapter's final event. Story mode
## has its own save (money, garage, results) kept with the careers under the id MODE.

const MODE := 2
const RIVAL := "Dario Vance"
const RIVAL_CAR := "res://data/cars/nissun_skyrider.tres"
const RIVAL_PAINT := Color(0.06, 0.06, 0.08)
const RIVAL_TRIM := Color(0.85, 0.68, 0.2)
## A rival drives this much above the event's AI pace.
const RIVAL_PACE := 0.04
## Replaying an event already passed pays this share of its prize.
const REPLAY_SHARE := 0.2

const R := Vehicle.Mode.REALISTIC
const A := Vehicle.Mode.ARCADE

## Events: kind "race" (goal = finishing place or better) or "time" (goal = lap time in seconds).
const CHAPTERS := [
	{"id": "home", "title": "Where It Starts", "location": "Hillcrest, the countryside", "map": Vector2(0.17, 0.36),
		"intro": "Every journey starts somewhere. Yours starts at Hillcrest, a club circuit in the wooded hills. Win here and the tour organisers will notice. One driver already has: Dario Vance, last year's champion, who thinks the tour is his.",
		"outro": "Vance shook your hand and laughed it off: \"Beginner's luck.\" The tour heads for the coast.",
		"events": [
			{"id": "home_sprint", "title": "Club Sprint", "track": "hillcrest_circuit", "mode": R, "kind": "race", "laps": 2, "opponents": 3, "difficulty": 0, "goal": 3, "prize": 1500},
			{"id": "home_trial", "title": "Sideways Trial", "track": "hillcrest_circuit", "mode": A, "kind": "time", "goal": 61.0, "prize": 1200},
			{"id": "home_rival", "title": "Meet the Champion", "track": "hillcrest_circuit", "mode": R, "kind": "race", "laps": 3, "opponents": 5, "difficulty": 1, "goal": 1, "prize": 3000, "rival": true},
		]},
	{"id": "coast", "title": "The Coast Road", "location": "Seaside Highway, the coast", "map": Vector2(0.3, 0.62),
		"intro": "The coast road is fast and unforgiving: a long seafront straight, then a climb into the hills. Vance is already there, telling the press about the rookie he'll put in the sea.",
		"outro": "The sea breeze, a trophy, and a very quiet Vance. Next stop: the desert.",
		"events": [
			{"id": "coast_dash", "title": "Seafront Dash", "track": "seaside_highway", "mode": A, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 1, "goal": 3, "prize": 2000},
			{"id": "coast_lap", "title": "Lighthouse Lap", "track": "seaside_highway", "mode": R, "kind": "time", "goal": 60.0, "prize": 1800, "time": TimeOfDay.Kind.DUSK},
			{"id": "coast_rival", "title": "Coast Showdown", "track": "seaside_highway", "mode": R, "kind": "race", "laps": 3, "opponents": 5, "difficulty": 1, "goal": 1, "prize": 4000, "rival": true, "weather": Weather.Kind.STORM},
		]},
	{"id": "canyon", "title": "Desert Heat", "location": "Sunset Canyon, the desert", "map": Vector2(0.47, 0.56),
		"intro": "Sunset Canyon Rush is pure Arcade: jumps, banked bends and a tunnel through the rock. Vance grew up racing here and knows every bump.",
		"outro": "Beaten on his home track, Vance stops joking. \"See you in the mountains.\"",
		"events": [
			{"id": "canyon_heat", "title": "Canyon Heat", "track": "sunset_canyon_rush", "mode": A, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 1, "goal": 2, "prize": 2500, "weather": Weather.Kind.SAND},
			{"id": "canyon_tunnel", "title": "Tunnel Vision", "track": "sunset_canyon_rush", "mode": A, "kind": "time", "goal": 47.0, "prize": 2000},
			{"id": "canyon_rival", "title": "Desert Duel", "track": "sunset_canyon_rush", "mode": A, "kind": "race", "laps": 3, "opponents": 5, "difficulty": 2, "goal": 1, "prize": 5000, "rival": true, "hazards": true},
		]},
	{"id": "alpine", "title": "Into the Clouds", "location": "Alpine Pass, the mountains", "map": Vector2(0.62, 0.3),
		"intro": "Thin air, cold tyres and a road that climbs into the clouds. The Alpine Pass punishes every mistake, and Vance has been practising.",
		"outro": "Snow on the peaks and the tour's last ticket in your pocket: the night race in the city.",
		"events": [
			{"id": "alpine_valley", "title": "Valley Run", "track": "alpine_pass", "mode": R, "kind": "race", "laps": 1, "opponents": 5, "difficulty": 1, "goal": 3, "prize": 3000, "weather": Weather.Kind.SNOW},
			{"id": "alpine_summit", "title": "Summit Sprint", "track": "alpine_pass", "mode": A, "kind": "race", "laps": 1, "opponents": 7, "difficulty": 2, "goal": 2, "prize": 3500},
			{"id": "alpine_rival", "title": "King of the Mountain", "track": "alpine_pass", "mode": A, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 2, "goal": 1, "prize": 6000, "rival": true, "weather": Weather.Kind.SNOW, "time": TimeOfDay.Kind.DUSK},
		]},
	{"id": "city", "title": "Neon Nights", "location": "Neon Boulevard, the city", "map": Vector2(0.83, 0.46),
		"intro": "The final round runs at night through the streets, between glowing towers and neon signs. Everything comes down to this.",
		"outro": "Under the neon, the tour is yours. Vance is the first to congratulate you: \"Next year, rookie.\" Season two starts in the forest.",
		"events": [
			{"id": "city_qualifier", "title": "Midnight Qualifier", "track": "neon_boulevard", "mode": R, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 1, "goal": 2, "prize": 4000},
			{"id": "city_rush", "title": "Neon Rush", "track": "neon_boulevard", "mode": A, "kind": "race", "laps": 2, "opponents": 7, "difficulty": 2, "goal": 2, "prize": 4500, "weather": Weather.Kind.RAIN},
			{"id": "city_final", "title": "The Final", "track": "neon_boulevard", "mode": R, "kind": "race", "laps": 5, "opponents": 7, "difficulty": 2, "goal": 1, "prize": 10000, "rival": true, "weather": Weather.Kind.STORM},
		]},	{"id": "forest", "title": "Season Two: The Old Forest", "location": "Ardennes, the forest hills of the north", "map": Vector2(0.1, 0.8),
		"intro": "A new season and a new tour. It opens deep in the forest on a fast, old-fashioned road circuit, and the weather here never behaves. Vance is back, and he has a new car.",
		"outro": "Soaked, muddy and first. Vance blames the rain. The tour moves south to the old towns.",
		"events": [
			{"id": "forest_rain", "title": "Forest Downpour", "track": "ardennes_forest", "mode": R, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 1, "goal": 3, "prize": 4500, "weather": Weather.Kind.RAIN},
			{"id": "forest_trial", "title": "Night Trial", "track": "ardennes_forest", "mode": R, "kind": "time", "goal": 137.9, "prize": 4000, "time": TimeOfDay.Kind.NIGHT},
			{"id": "forest_rival", "title": "Thunder in the Trees", "track": "ardennes_forest", "mode": R, "kind": "race", "laps": 3, "opponents": 5, "difficulty": 2, "goal": 1, "prize": 8000, "rival": true, "weather": Weather.Kind.STORM},
		]},
	{"id": "castello", "title": "Old Stones", "location": "Castello, the medieval hill towns", "map": Vector2(0.3, 0.9),
		"intro": "Cobbles, walls and hairpins between houses older than cars. Two circuits, one in the old town and one in the village below.",
		"outro": "The town band played you out of the square. Vance did not stay for the music.",
		"events": [
			{"id": "castello_dusk", "title": "Sundown in the Square", "track": "castello_old_town", "mode": A, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 1, "goal": 2, "prize": 5000, "time": TimeOfDay.Kind.DUSK},
			{"id": "borgo_trial", "title": "Village Sprint", "track": "castello_borgo", "mode": A, "kind": "time", "goal": 50.5, "prize": 4500},
			{"id": "castello_rival", "title": "The Old Town Duel", "track": "castello_old_town", "mode": R, "kind": "race", "laps": 3, "opponents": 7, "difficulty": 2, "goal": 1, "prize": 9000, "rival": true, "time": TimeOfDay.Kind.NIGHT},
		]},
	{"id": "speedway", "title": "Speed Kings", "location": "Speedway, Velocity Speedway and Corkscrew Hills", "map": Vector2(0.5, 0.8),
		"intro": "Two very different tracks: the flat-out speedway and the swooping Corkscrew Hills. Raw speed and nerve.",
		"outro": "Fastest on the banking and down the corkscrew. Vance is starting to sound worried.",
		"events": [
			{"id": "speedway_night", "title": "Lights on the Banking", "track": "velocity_speedway", "mode": R, "kind": "race", "laps": 3, "opponents": 7, "difficulty": 2, "goal": 3, "prize": 5500, "time": TimeOfDay.Kind.NIGHT},
			{"id": "speedway_trial", "title": "Flying Lap", "track": "velocity_speedway", "mode": R, "kind": "time", "goal": 61.9, "prize": 5000},
			{"id": "speedway_rival", "title": "Corkscrew Storm", "track": "corkscrew_hills", "mode": A, "kind": "race", "laps": 3, "opponents": 7, "difficulty": 2, "goal": 1, "prize": 10000, "rival": true, "weather": Weather.Kind.STORM},
		]},
	{"id": "parkland", "title": "Royal Grounds", "location": "Parkland, Royal Parkland and Pine Ridge", "map": Vector2(0.68, 0.9),
		"intro": "Gentle parkland and tight pine forest, with snow forecast in the hills. The last stop before the island.",
		"outro": "One more chapter. Vance says the island is where legends are made.",
		"events": [
			{"id": "pine_snow", "title": "First Snow", "track": "pine_ridge", "mode": A, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 2, "goal": 2, "prize": 6000, "weather": Weather.Kind.SNOW},
			{"id": "parkland_trial", "title": "Parkland at Dusk", "track": "royal_parkland", "mode": A, "kind": "time", "goal": 107.9, "prize": 5500, "time": TimeOfDay.Kind.DUSK},
			{"id": "parkland_rival", "title": "The Royal Race", "track": "royal_parkland", "mode": R, "kind": "race", "laps": 3, "opponents": 7, "difficulty": 2, "goal": 1, "prize": 11000, "rival": true},
		]},
	{"id": "island", "title": "Fire Island", "location": "Azores, the volcano island", "map": Vector2(0.86, 0.76),
		"intro": "The season ends on a volcanic island in the middle of the ocean: crater lakes, cliffs, a waterfall, and a mountain that rumbles.",
		"outro": "Lava, rain and the last chequered flag of the season. Vance hands you the trophy himself: \"Fine. You're the real thing.\" The end of season two.",
		"events": [
			{"id": "island_rain", "title": "Crater Rain", "track": "azores", "mode": R, "kind": "race", "laps": 2, "opponents": 5, "difficulty": 2, "goal": 2, "prize": 7000, "weather": Weather.Kind.RAIN},
			{"id": "azores_trial", "title": "Ring of Fire", "track": "azores", "mode": R, "kind": "time", "goal": 292.6, "prize": 6500, "hazards": true},
			{"id": "island_rival", "title": "The Eruption", "track": "azores", "mode": A, "kind": "race", "laps": 3, "opponents": 7, "difficulty": 2, "goal": 1, "prize": 15000, "rival": true, "time": TimeOfDay.Kind.DUSK, "hazards": true},
		]},
]


static func event(id: String) -> Dictionary:
	for ch in CHAPTERS:
		for ev in ch["events"]:
			if ev["id"] == id:
				return ev
	return {}


static func chapter_of(id: String) -> int:
	for ci in CHAPTERS.size():
		for ev in CHAPTERS[ci]["events"]:
			if ev["id"] == id:
				return ci
	return -1


static func goal_met(ev: Dictionary, result: float) -> bool:
	return result > 0.0 and result <= float(ev["goal"]) + 0.0001


static func passed(c: Career, id: String) -> bool:
	var ev := event(id)
	return not ev.is_empty() and goal_met(ev, c.story_results.get(id, 0.0))


static func chapter_done(c: Career, ci: int) -> bool:
	for ev in CHAPTERS[ci]["events"]:
		if not passed(c, ev["id"]):
			return false
	return true


static func chapter_unlocked(c: Career, ci: int) -> bool:
	return ci == 0 or chapter_done(c, ci - 1)


static func event_unlocked(c: Career, ci: int, ei: int) -> bool:
	if not chapter_unlocked(c, ci):
		return false
	return ei == 0 or passed(c, CHAPTERS[ci]["events"][ei - 1]["id"])


static func progress(c: Career) -> Vector2i:
	var done := 0
	var total := 0
	for ch in CHAPTERS:
		for ev in ch["events"]:
			total += 1
			if passed(c, ev["id"]):
				done += 1
	return Vector2i(done, total)


## The first chapter not yet finished (or the last one when the tour is complete).
static func current_chapter(c: Career) -> int:
	for ci in CHAPTERS.size():
		if not chapter_done(c, ci):
			return ci
	return CHAPTERS.size() - 1


static func goal_text(ev: Dictionary) -> String:
	if ev["kind"] == "time":
		return "Lap under %s" % LapTimer.format_time(ev["goal"])
	var g: int = ev["goal"]
	if g == 1:
		return "Win the race"
	if g <= 3:
		return "Finish %s or better" % ["", "1st", "2nd", "3rd"][g]
	return "Finish in the top %d" % g


static func result_text(ev: Dictionary, result: float) -> String:
	if result <= 0.0:
		return "not raced"
	if ev["kind"] == "time":
		return LapTimer.format_time(result)
	var p := int(result)
	return ["", "1st", "2nd", "3rd"][p] if p <= 3 else "%dth" % p


## Records an event result (finishing place or lap time), keeps the best and pays the prize: in
## full the first time the goal is met, a share on later wins. Returns the money paid.
static func record(c: Career, ev: Dictionary, result: float) -> int:
	if result <= 0.0:
		return 0
	var id: String = ev["id"]
	var was_passed := passed(c, id)
	var prev: float = c.story_results.get(id, 0.0)
	if prev <= 0.0 or result < prev:
		c.story_results[id] = result
	if ev["kind"] == "race":
		c.races += 1
		if int(result) == 1:
			c.wins += 1
		if int(result) <= 3:
			c.podiums += 1
	if not goal_met(ev, result):
		return 0
	var paid: int = ev["prize"] if not was_passed else int(round(ev["prize"] * REPLAY_SHARE / 10.0)) * 10
	c.earn(paid)
	return paid
