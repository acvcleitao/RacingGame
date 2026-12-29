class_name GameSettings
extends RefCounted
## Selection made in the menu, read by the driving scene.

enum RaceType { TIME_TRIAL, RACE }

const TEST_AREA := "test_area"
const TRACKS := {
	TEST_AREA: {"name": "Test Area", "path": ""},
	"hillcrest_circuit": {"name": "Hillcrest Circuit", "path": "res://data/tracks/hillcrest_circuit.tres"},
	"sunset_canyon_rush": {"name": "Sunset Canyon Rush", "path": "res://data/tracks/sunset_canyon_rush.tres"},
	"seaside_highway": {"name": "Seaside Highway", "path": "res://data/tracks/seaside_highway.tres"},
	"alpine_pass": {"name": "Alpine Pass", "path": "res://data/tracks/alpine_pass.tres"},
	"neon_boulevard": {"name": "Neon Boulevard", "path": "res://data/tracks/neon_boulevard.tres"},
	"corkscrew_hills": {"name": "Corkscrew Hills Raceway", "path": "res://data/tracks/corkscrew_hills.tres"},
	"velocity_speedway": {"name": "Velocity Speedway", "path": "res://data/tracks/velocity_speedway.tres"},
	"pine_ridge": {"name": "Pine Ridge Circuit", "path": "res://data/tracks/pine_ridge.tres"},
	"castello_old_town": {"name": "Castello Old Town", "path": "res://data/tracks/castello_old_town.tres"},
	"castello_borgo": {"name": "Castello Borgo", "path": "res://data/tracks/castello_borgo.tres"},
	"royal_parkland": {"name": "Royal Parkland Autodrome", "path": "res://data/tracks/royal_parkland.tres"},
	"ardennes_forest": {"name": "Ardennes Forest Circuit", "path": "res://data/tracks/ardennes_forest.tres"},
	"ise_bay_eight": {"name": "Ise Bay Figure Eight", "path": "res://data/tracks/ise_bay_eight.tres", "laps": [2, 3]},
	"kanto_club": {"name": "Kanto Club Circuit", "path": "res://data/tracks/kanto_club.tres"},
	"snowcap_peak": {"name": "Snowcap Peak Speedway", "path": "res://data/tracks/snowcap_peak.tres"},
	"eifel_ring": {"name": "Eifel Mountain Ring", "path": "res://data/tracks/eifel_ring.tres", "laps": [1, 2]},
	"riviera_harbour": {"name": "Riviera Harbour Circuit", "path": "res://data/tracks/riviera_harbour.tres"},
	"tablelands_mountain": {"name": "Tablelands Mountain Circuit", "path": "res://data/tracks/tablelands_mountain.tres", "laps": [2, 3]},
	"kentish_downs": {"name": "Kentish Downs Circuit", "path": "res://data/tracks/kentish_downs.tres"},
	"sarthe_endurance": {"name": "Sarthe Endurance Circuit", "path": "res://data/tracks/sarthe_endurance.tres", "laps": [1, 2]},
	"northants_airfield": {"name": "Northants Airfield Circuit", "path": "res://data/tracks/northants_airfield.tres"},
	"paulista_bowl": {"name": "Paulista Bowl Circuit", "path": "res://data/tracks/paulista_bowl.tres"},
	"atlantic_speedway": {"name": "Atlantic Speedway Road Course", "path": "res://data/tracks/atlantic_speedway.tres"},
	"finger_lakes": {"name": "Finger Lakes Circuit", "path": "res://data/tracks/finger_lakes.tres"},
	"mojave_willow": {"name": "Mojave Willow Raceway", "path": "res://data/tracks/mojave_willow.tres"},
	"styrian_ring": {"name": "Styrian Alpine Ring", "path": "res://data/tracks/styrian_ring.tres"},
	"azores": {"name": "Azores", "path": "res://data/tracks/azores.tres", "laps": [2, 3]},
	"palm_bay": {"name": "Palm Bay Promenade", "path": "res://data/tracks/palm_bay.tres"},
	"redrock_mesa": {"name": "Redrock Mesa Raceway", "path": "res://data/tracks/redrock_mesa.tres"},
	"harbour_lights": {"name": "Harbour Lights", "path": "res://data/tracks/harbour_lights.tres"},
	"greenvale_park": {"name": "Greenvale Park", "path": "res://data/tracks/greenvale_park.tres"},
	"vineyard_hills": {"name": "Vineyard Hills", "path": "res://data/tracks/vineyard_hills.tres"},
	"frostpeak_ring": {"name": "Frostpeak Ring", "path": "res://data/tracks/frostpeak_ring.tres"},
	"dusty_ridge": {"name": "Dusty Ridge", "path": "res://data/tracks/dusty_ridge.tres"},
	"nightwood": {"name": "Nightwood Circuit", "path": "res://data/tracks/nightwood.tres"},
	"glowstone_caverns": {"name": "Glowstone Caverns", "path": "res://data/tracks/glowstone_caverns.tres"},
	"rustline_junction": {"name": "Rustline Junction", "path": "res://data/tracks/rustline_junction.tres"},
	"sandpiper_bay": {"name": "Sandpiper Bay", "path": "res://data/tracks/sandpiper_bay.tres"},
	"lakeshore_gp": {"name": "Lakeshore Grand Prix", "path": "res://data/tracks/lakeshore_gp.tres"},
	"bayview_heights": {"name": "Bayview Heights", "path": "res://data/tracks/bayview_heights.tres"},
	"sentinel_valley": {"name": "Sentinel Valley", "path": "res://data/tracks/sentinel_valley.tres"},
	"via_notturna": {"name": "Via Notturna", "path": "res://data/tracks/via_notturna.tres"},
	"midtown_grid": {"name": "Midtown Grid", "path": "res://data/tracks/midtown_grid.tres"},
	"cape_estuary": {"name": "Cape Estuary Speedway", "path": "res://data/tracks/cape_estuary.tres"},
	"metro_skyway": {"name": "Metro Skyway", "path": "res://data/tracks/metro_skyway.tres"},
	"grauhorn_village": {"name": "Grauhorn Village", "path": "res://data/tracks/grauhorn_village.tres"},
	"dockside_nocturne": {"name": "Dockside Nocturne", "path": "res://data/tracks/dockside_nocturne.tres"},
	"poggio_dorato": {"name": "Poggio Dorato", "path": "res://data/tracks/poggio_dorato.tres"},
	"cascade_ridge": {"name": "Cascade Ridge", "path": "res://data/tracks/cascade_ridge.tres"},
	"montevento": {"name": "Montevento", "path": "res://data/tracks/montevento.tres"},
	"highfield_speedring": {"name": "Highfield Speedring", "path": "res://data/tracks/highfield_speedring.tres"},
	"alpweide": {"name": "Alpweide", "path": "res://data/tracks/alpweide.tres"},
	"darkpine_gorge": {"name": "Darkpine Gorge", "path": "res://data/tracks/darkpine_gorge.tres"},
	"ambermoor_ring": {"name": "Ambermoor Ring", "path": "res://data/tracks/ambermoor_ring.tres"},
	"westmark_proving_ground": {"name": "Westmark Proving Ground", "path": "res://data/tracks/westmark_proving_ground.tres"},
	"crimson_gulch": {"name": "Crimson Gulch Speedway", "path": "res://data/tracks/crimson_gulch.tres"},
	"motu_ridge": {"name": "Motu Ridge Trail", "path": "res://data/tracks/motu_ridge.tres"},
	"kasumi_avenue": {"name": "Kasumi Avenue", "path": "res://data/tracks/kasumi_avenue.tres"},
	"jade_harbour": {"name": "Jade Harbour", "path": "res://data/tracks/jade_harbour.tres"},
	"costa_limonara": {"name": "Costa Limonara", "path": "res://data/tracks/costa_limonara.tres"},
	"avenida_castellar": {"name": "Avenida Castellar", "path": "res://data/tracks/avenida_castellar.tres"},
	"blackbark_hollow": {"name": "Blackbark Hollow", "path": "res://data/tracks/blackbark_hollow.tres"},
	"gletscherpass": {"name": "Gletscherpass", "path": "res://data/tracks/gletscherpass.tres"},
	"boulevard_lumiere": {"name": "Boulevard Lumiere", "path": "res://data/tracks/boulevard_lumiere.tres"},
	"riverlight_central": {"name": "Riverlight Central", "path": "res://data/tracks/riverlight_central.tres"},
	"vermilion_rim": {"name": "Vermilion Rim", "path": "res://data/tracks/vermilion_rim.tres"},
	"mont_givre": {"name": "Mont Givre", "path": "res://data/tracks/mont_givre.tres"},
	"colle_cipressi": {"name": "Colle dei Cipressi", "path": "res://data/tracks/colle_cipressi.tres"},
	"aozora_expressway": {"name": "Aozora Expressway", "path": "res://data/tracks/aozora_expressway.tres"},
	"sodium_loop": {"name": "Sodium Loop", "path": "res://data/tracks/sodium_loop.tres"},
	"kamena_bay": {"name": "Kamena Bay", "path": "res://data/tracks/kamena_bay.tres"},
	"momiji_hills": {"name": "Momiji Hills", "path": "res://data/tracks/momiji_hills.tres"},
	"azure_point": {"name": "Azure Point Speedway", "path": "res://data/tracks/azure_point.tres"},
	"lago_serena": {"name": "Lago Serena", "path": "res://data/tracks/lago_serena.tres"},
	"rebstock_village": {"name": "Rebstock Village", "path": "res://data/tracks/rebstock_village.tres"},
	"capo_mirto": {"name": "Capo Mirto", "path": "res://data/tracks/capo_mirto.tres"},
}
## Selectable cars (fictional parody makers, D-013).
const CARS := [
	"res://data/cars/placeholder_coupe.tres",
	"res://data/cars/hondo_civvy.tres",
	"res://data/cars/mitsubashi_lancet.tres",
	"res://data/cars/fjord_mustanger.tres",
	"res://data/cars/nissun_skyrider.tres",
	"res://data/cars/nissun_sylva.tres",
	"res://data/cars/mazdo_rotora.tres",
	"res://data/cars/mazdo_breeze.tres",
	"res://data/cars/chevrolay_stingrey.tres",
	"res://data/cars/chevrolay_nomado.tres",
	"res://data/cars/subaro_impressor.tres",
	"res://data/cars/hondo_prelyde.tres",
	"res://data/cars/toyoda_supremo.tres",
	"res://data/cars/toyoda_sprintr.tres",
	"res://data/cars/mitsubashi_eclipso.tres",
	"res://data/cars/nissun_300zr.tres",
	"res://data/cars/mazdo_familio.tres",
	"res://data/cars/fjord_escapade.tres",
	"res://data/cars/chevrolay_camarro.tres",
	"res://data/cars/dodgy_viperion.tres",
	"res://data/cars/lotos_elisa.tres",
	"res://data/cars/peugeut_360.tres",
	"res://data/cars/hondo_nxr.tres",
	"res://data/cars/mitsubashi_gusto.tres",
	"res://data/cars/toyoda_mister.tres",
	"res://data/cars/tvx_gryphon.tres",
	"res://data/cars/ashton_dv7.tres",
	"res://data/cars/toyoda_chazer.tres",
	"res://data/cars/hondo_integro.tres",
	"res://data/cars/mazdo_eunice.tres",
	"res://data/cars/mitsubashi_forto.tres",
	"res://data/cars/nissun_108sx.tres",
	"res://data/cars/subaro_legato.tres",
	"res://data/cars/tvx_cerberon.tres",
	"res://data/cars/toyoda_soaro.tres",
	"res://data/cars/hondo_accolade.tres",
	"res://data/cars/hondo_delsole.tres",
	"res://data/cars/hondo_qrx.tres",
	"res://data/cars/mazdo_kosmo.tres",
	"res://data/cars/mazdo_lantern.tres",
	"res://data/cars/mazdo_savanah.tres",
	"res://data/cars/mitsubashi_gallant.tres",
	"res://data/cars/mitsubashi_mirago.tres",
	"res://data/cars/nissun_primo.tres",
	"res://data/cars/nissun_pulsor.tres",
	"res://data/cars/nissun_skyrider32.tres",
	"res://data/cars/nissun_sylva13.tres",
	"res://data/cars/subaro_alcyon.tres",
	"res://data/cars/toyoda_levyn.tres",
	"res://data/cars/toyoda_exivo.tres",
	"res://data/cars/toyoda_marque.tres",
	"res://data/cars/toyoda_starlite.tres",
	"res://data/cars/toyoda_supremo70.tres",
	"res://data/cars/chevrolay_stingrey67.tres",
	"res://data/cars/mazdo_demia.tres",
	"res://data/cars/toyoda_aristoc.tres",
	"res://data/cars/mazdo_presto.tres",
	"res://data/cars/mitsubashi_legnam.tres",
	"res://data/cars/deloreon_dm82.tres",
	"res://data/cars/folks_beedle.tres",
	"res://data/cars/jagwire_series_e.tres",
	"res://data/cars/fjord_mustanger68.tres",
	"res://data/cars/ashton_dv5.tres",
	"res://data/cars/bmv_dreier.tres",
	"res://data/cars/fjord_falkon.tres",
	"res://data/cars/pontiax_fyrebird.tres",
	"res://data/cars/dodgy_charjer.tres",
	"res://data/cars/ferraro_californio.tres",
	"res://data/cars/fjord_gt41.tres",
	"res://data/cars/fjord_thunderburd66.tres",
	"res://data/cars/jeap_wrangle.tres",
	"res://data/cars/jeap_cherroky.tres",
	"res://data/cars/rovar_ranger.tres",
	"res://data/cars/umn_altar.tres",
	"res://data/cars/teslo_model_ess.tres",
	"res://data/cars/teslo_cyburtruck.tres",
	"res://data/cars/batmobeel_89.tres",
	"res://data/cars/ecto_uno.tres",
	"res://data/cars/nite_ryder_kitt.tres",
	"res://data/cars/ashton_dv5_agent.tres",
	"res://data/cars/fjord_mustanger68_pursuit.tres",
	"res://data/cars/fjord_falkon_interceptor.tres",
	"res://data/cars/lightnin_mckween.tres",
	"res://data/cars/tow_matter.tres",
	"res://data/cars/fjord_thunderburd66_roadtrip.tres",
	"res://data/cars/deloreon_timeracer.tres",
	"res://data/cars/folks_beedle53.tres",
	"res://data/cars/bumbelbi_camarro.tres",
	"res://data/cars/nissun_skyrider_hakosuka.tres",
	"res://data/cars/datsoon_240zed.tres",
	"res://data/cars/toyoda_2000gt.tres",
	"res://data/cars/hondo_s2k.tres",
	"res://data/cars/nissun_sylva15.tres",
	"res://data/cars/hondo_civvy_typer.tres",
	"res://data/cars/mitsubashi_lancet_evo6.tres",
	"res://data/cars/subaro_impressor22b.tres",
	"res://data/cars/toyoda_celico_gt4.tres",
	"res://data/cars/nissun_gtr35.tres",
	"res://data/cars/toyoda_supremo90.tres",
	"res://data/cars/lanchia_delto.tres",
	"res://data/cars/lanchia_strato.tres",
	"res://data/cars/audy_quatro_s1.tres",
	"res://data/cars/peugeut_205t16.tres",
	"res://data/cars/fjord_escord_cosworthy.tres",
	"res://data/cars/mino_cupper.tres",
	"res://data/cars/fiad_cinquino.tres",
	"res://data/cars/folks_golfo_gti.tres",
	"res://data/cars/lamborgino_countash.tres",
	"res://data/cars/ferraro_f40.tres",
	"res://data/cars/ferraro_testarosso.tres",
	"res://data/cars/porsha_930_turbo.tres",
	"res://data/cars/mclaran_f1.tres",
	"res://data/cars/jagwire_xj220.tres",
	"res://data/cars/mazdo_787r.tres",
	"res://data/cars/toyoda_gtuno.tres",
	"res://data/cars/nissun_r390.tres",
	"res://data/cars/mercedez_clk_gtr.tres",
]
## Wonky cars (M12, D-045): Arcade quick races only (working assumption for D-OPEN-18).
const WONKY_CARS := [
	"res://data/cars/bonkers_bullet.tres",
	"res://data/cars/bonkers_hopper.tres",
	"res://data/cars/bonkers_kaboom.tres",
]
const OPPONENT_CHOICES := [3, 5, 7]
const LAP_CHOICES := [1, 3, 5]
const DIFFICULTY_NAMES := ["Easy", "Medium", "Hard"]


## Lap counts offered for a race on this track: long tracks offer fewer (D-043).
static func lap_choices(id: String) -> Array:
	return TRACKS.get(id, {}).get("laps", LAP_CHOICES)


## The chosen lap count, fitted to what this track offers.
static func laps_for(id: String) -> int:
	var c := lap_choices(id)
	if laps in c:
		return laps
	var best: int = c[0]
	for v in c:
		if v <= laps:
			best = v
	return best

## Fictional AI drivers and their paint / rim colours (placeholders until the car roster exists).
const AI_DRIVERS := [
	["R. Castell", Color(0.1, 0.35, 0.85), Color(0.85, 0.85, 0.88)],
	["M. Okafor", Color(0.95, 0.75, 0.1), Color(0.15, 0.15, 0.17)],
	["J. Lindqvist", Color(0.92, 0.92, 0.9), Color(0.85, 0.7, 0.3)],
	["T. Moreau", Color(0.1, 0.55, 0.3), Color(0.85, 0.7, 0.3)],
	["K. Arima", Color(0.12, 0.12, 0.14), Color(0.85, 0.85, 0.88)],
	["S. Duarte", Color(0.95, 0.45, 0.1), Color(0.15, 0.15, 0.17)],
	["A. Petrova", Color(0.55, 0.2, 0.7), Color(0.85, 0.85, 0.88)],
]

## Career being played (Vehicle.Mode), or -1 for Quick Race (D-030).
static var career_mode: int = -1
## Menu page to show when the menu scene opens: "title" or "setup" (back from a race).
static var menu_screen: String = "title"
## True while test driving a shop car: nothing is paid or recorded (M8).
static var test_drive: bool = false
static var _race_type_before_test := 0
## The mission being played ("" when none). Its car, track and race settings replace the player's
## choices while it runs; `restore_event()` puts them back (M9).
static var mission_id: String = ""
## The licence test being driven ("" when none, D-068); like a mission it lends its car and track.
static var licence_test: String = ""
## The story event being played ("" when none) and whether its field includes the rival (D-033).
static var story_event: String = ""
## Career races (D-063): the conditions rolled for each track (track id -> {"time", "weather",
## "hazards"}), shown in the menu and kept until the race is finished.
static var career_rolls: Dictionary = {}
static var rival: bool = false
static var _stash: Dictionary = {}


static func stash_event() -> void:
	_stash = {"track_id": track_id, "car_path": car_path, "race_type": race_type, "opponents": opponents,
		"laps": laps, "difficulty": difficulty, "mode": mode}


static func restore_event() -> void:
	if _stash.is_empty():
		return
	track_id = _stash["track_id"]
	car_path = _stash["car_path"]
	race_type = _stash["race_type"]
	opponents = _stash["opponents"]
	laps = _stash["laps"]
	difficulty = _stash["difficulty"]
	mode = _stash["mode"]
	_stash = {}
static var track_id: String = TEST_AREA
static var mode: Vehicle.Mode = Vehicle.Mode.REALISTIC
static var car_path: String = "res://data/cars/placeholder_coupe.tres"
static var race_type: RaceType = RaceType.TIME_TRIAL
static var opponents: int = 5
static var laps: int = 3
static var difficulty: int = 1

## Where settings are saved; the automated tests point it at their own file so they never
## change the player's settings.
static var settings_path := "user://settings.cfg"
## CRT television effect: separate from the picture presets and off by default (D-057).
static var crt_enabled: bool = true
## Picture (D-056, VISUAL_STYLE_GUIDE.md): a preset plus the separate options it sets.
## Period lighting (no film tone curve, depth fog, Gouraud surfaces); off only in the Modern preset.
static var ps1_look: bool = true
enum PicturePreset { ENHANCED, AUTHENTIC, MODERN, CUSTOM, CLASSIC_TV, PLAYSTATION }
const PICTURE_PRESET_NAMES := ["Enhanced", "Authentic", "Modern", "Custom", "Classic TV", "PlayStation"]
## Order the preset button and the benchmark's F2 step through (Custom is reached by changing an option).
const PRESET_CYCLE := [PicturePreset.ENHANCED, PicturePreset.PLAYSTATION, PicturePreset.CLASSIC_TV, PicturePreset.AUTHENTIC, PicturePreset.MODERN]
static var picture_preset: int = PicturePreset.ENHANCED
## 3D resolution in lines (0 = native); the HUD and menus always use the full resolution.
const RENDER_LINES := [0, 480, 360, 240]
static var render_lines: int = 0
static var dither: bool = false
static var color_15bit: bool = false
static var wobble: bool = false
static var swim: bool = false
## TV softness (D-059): the low-resolution picture blended like a period TV instead of hard pixels.
static var tv_soft: bool = false
## Art style of the world: false = v0.1 look, true = the M16 look. Since D-062 the whole game uses
## the HD console look (iteration 4) by default; the visual benchmark still switches between looks.
static var gt_style: bool = true
## Which iteration of the M16 look while gt_style is on: 1 = first benchmark, 2 = iteration 2 (D-057),
## 3 = PS1 render (D-060), 4 = HD console (D-061, the default since D-062).
static var gt_iter: int = 4


## Sets every picture option from a preset (Custom leaves them as they are).
static func apply_picture_preset(p: int) -> void:
	picture_preset = p
	match p:
		PicturePreset.ENHANCED:
			ps1_look = true
			render_lines = 0
			dither = false
			color_15bit = false
			wobble = false
			swim = false
			tv_soft = false
		PicturePreset.AUTHENTIC:
			ps1_look = true
			render_lines = 240
			dither = true
			color_15bit = true
			wobble = true
			swim = true
			tv_soft = false
		PicturePreset.CLASSIC_TV, PicturePreset.PLAYSTATION:
			ps1_look = true
			render_lines = 240
			dither = true
			color_15bit = true
			wobble = true
			swim = true
			tv_soft = true
		PicturePreset.MODERN:
			ps1_look = false
			render_lines = 0
			dither = false
			color_15bit = false
			wobble = false
			swim = false
			tv_soft = false


## PlayStation preset (D-060): picture in console pixels (240 lines, widescreen), vertices snapped to
## whole pixels, a light TV softness; with the PS1 render (PsxLook) colour depth and dither are done
## by each surface as it is drawn.
static func playstation_picture() -> bool:
	return picture_preset == PicturePreset.PLAYSTATION


## The preset after `p` in PRESET_CYCLE (from Custom: the first).
static func next_picture_preset(p: int) -> int:
	var i := PRESET_CYCLE.find(p)
	return PRESET_CYCLE[(i + 1) % PRESET_CYCLE.size()] if i >= 0 else PRESET_CYCLE[0]
## Realistic-mode driving guide line (D-026; off by default since D-067, a cleaner screen).
static var driving_line: bool = false
## Car damage on/off (M11, D-044; on by default).
static var damage: bool = true
## Driving assists for the player's car (M3-07): -1 = the car's own setting for the mode, 0 off, 1 on.
static var abs_assist: int = -1
static var tcs_assist: int = -1
## Quick races (M13, D-047): weather (-1 = the track's own, else Weather.Kind) and hazards.
static var weather: int = -1
## Time of day (TimeOfDay.Kind) chosen for a quick race, -1 = the track's own (M13, D-048).
static var time_of_day: int = -1
static var hazards: bool = false
## Controller (D-064): rumble on impacts and off-road, and how smooth analog stick steering is
## (0 = linear, 1 = smooth, 2 = very smooth; keys are always full lock).
static var vibration: bool = true
static var stick_response: int = 1
const STICK_RESPONSE_NAMES := ["Linear", "Smooth", "Very smooth"]
## Quick races (D-064): 1 player, or 2 players on a split screen.
static var players: int = 1
## Quick races (D-066): a single race, or a championship of CHAMPIONSHIP_ROUNDS races on different
## tracks with points by finishing position. `championship` holds the running series:
## {"tracks": [ids], "round": index, "points": {driver name: points}}; empty when none.
static var series: bool = false
## Quick races (D-066): drive the track the other way round.
static var reverse: bool = false
static var championship: Dictionary = {}
const CHAMPIONSHIP_ROUNDS := 4
const CHAMPIONSHIP_POINTS := [10, 8, 6, 5, 4, 3, 2, 1]


## Starts a championship from the current track: it opens the series, followed by other tracks
## suited to the chosen driving mode.
static func start_championship() -> void:
	var pool: Array = []
	for id: String in TRACKS:
		var path: String = TRACKS[id]["path"]
		if path == "" or id == track_id:
			continue
		var def: TrackDefinition = load(path)
		var want := TrackDefinition.IntendedMode.REALISTIC if mode == Vehicle.Mode.REALISTIC else TrackDefinition.IntendedMode.ARCADE
		if def.intended_mode == TrackDefinition.IntendedMode.ANY or def.intended_mode == want:
			pool.append(id)
	pool.shuffle()
	var tracks: Array = [track_id]
	tracks.append_array(pool.slice(0, CHAMPIONSHIP_ROUNDS - 1))
	championship = {"tracks": tracks, "round": 0, "points": {}}
## Volumes, 0..1 (D-027). Effects = engines, tyres, impacts, warnings; Music = the director's tracks.
static var master_volume: float = 0.8
static var sfx_volume: float = 1.0
static var music_volume: float = 0.8
## Custom main keys for driving actions (action name -> physical keycode); see InputSetup.
static var key_bindings: Dictionary = {}
## Custom gamepad inputs for driving actions (D-068): action name -> [0, button] or [1, axis, dir].
static var pad_bindings: Dictionary = {}
## Split screen, player 2's controls (D-068): 0 auto, 1 keyboard (arrow keys), 2 controller.
static var p2_input: int = 0
const P2_INPUT_NAMES := ["Auto", "Keyboard (arrows)", "Controller"]
## Split screen, player 2's car (D-068); "" = the same car as player 1 (painted yellow).
static var car2_path: String = ""
## Quick Race setup step (D-068): 0 Race (track and settings), 1 Car (cars and players).
static var quick_step: int = 0
## Quick Race paint, finish and decal per car (car path -> CarMods dictionary, looks only; D-071).
static var quick_looks: Dictionary = {}
## On-track braking guide (D-068): markers before corners where braking starts.
static var braking_guide: bool = false


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(settings_path) == OK:
		# D-063: CRT on by default (was off, D-057); settings saved before D-063 start with it on once.
		crt_enabled = cfg.get_value("video", "crt_filter", true) if cfg.has_section_key("video", "crt_v3") else true
		picture_preset = cfg.get_value("video", "picture_preset", PicturePreset.ENHANCED)
		apply_picture_preset(picture_preset)
		if picture_preset == PicturePreset.CUSTOM:
			ps1_look = cfg.get_value("video", "ps1_look", true)
			render_lines = cfg.get_value("video", "render_lines", 0)
			dither = cfg.get_value("video", "dither", false)
			color_15bit = cfg.get_value("video", "color_15bit", false)
			wobble = cfg.get_value("video", "wobble", false)
			swim = cfg.get_value("video", "swim", false)
			tv_soft = cfg.get_value("video", "tv_soft", false)
		driving_line = cfg.get_value("gameplay", "driving_line_v2", false)
		vibration = cfg.get_value("controls_pad", "vibration", true)
		stick_response = cfg.get_value("controls_pad", "stick_response", 1)
		damage = cfg.get_value("gameplay", "damage", true)
		abs_assist = cfg.get_value("gameplay", "abs", -1)
		tcs_assist = cfg.get_value("gameplay", "tcs", -1)
		master_volume = cfg.get_value("audio", "master", 0.8)
		sfx_volume = cfg.get_value("audio", "effects", 1.0)
		music_volume = cfg.get_value("audio", "music", 0.8)
		key_bindings = {}
		if cfg.has_section("controls"):
			for action_name in cfg.get_section_keys("controls"):
				key_bindings[action_name] = int(cfg.get_value("controls", action_name))
		pad_bindings = {}
		if cfg.has_section("controls_pad_map"):
			for action_name in cfg.get_section_keys("controls_pad_map"):
				var v = cfg.get_value("controls_pad_map", action_name)
				if v is Array and (v as Array).size() >= 2:
					pad_bindings[action_name] = v
		p2_input = cfg.get_value("controls_pad", "p2_input", 0)
		braking_guide = cfg.get_value("gameplay", "braking_guide", false)
	apply_audio()
	CarDamage.enabled = damage


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(settings_path)
	cfg.set_value("video", "crt_filter", crt_enabled)
	cfg.set_value("video", "crt_v3", true)
	cfg.set_value("controls_pad", "vibration", vibration)
	cfg.set_value("controls_pad", "stick_response", stick_response)
	cfg.set_value("video", "picture_preset", picture_preset)
	cfg.set_value("video", "ps1_look", ps1_look)
	cfg.set_value("video", "render_lines", render_lines)
	cfg.set_value("video", "dither", dither)
	cfg.set_value("video", "color_15bit", color_15bit)
	cfg.set_value("video", "wobble", wobble)
	cfg.set_value("video", "swim", swim)
	cfg.set_value("video", "tv_soft", tv_soft)
	cfg.set_value("gameplay", "driving_line_v2", driving_line)
	cfg.set_value("gameplay", "damage", damage)
	cfg.set_value("gameplay", "abs", abs_assist)
	cfg.set_value("gameplay", "tcs", tcs_assist)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "effects", sfx_volume)
	cfg.set_value("audio", "music", music_volume)
	if cfg.has_section("controls"):
		cfg.erase_section("controls")
	for action_name in key_bindings:
		cfg.set_value("controls", action_name, key_bindings[action_name])
	if cfg.has_section("controls_pad_map"):
		cfg.erase_section("controls_pad_map")
	for action_name in pad_bindings:
		cfg.set_value("controls_pad_map", action_name, pad_bindings[action_name])
	cfg.set_value("controls_pad", "p2_input", p2_input)
	cfg.set_value("gameplay", "braking_guide", braking_guide)
	cfg.save(settings_path)


## Creates the Effects and Music buses if needed and applies the volume settings.
static func apply_audio() -> void:
	for bus_name in ["SFX", "Music"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_set_bus("Master", master_volume)
	_set_bus("SFX", sfx_volume)
	_set_bus("Music", music_volume)


static func _set_bus(bus_name: String, volume: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(idx, volume <= 0.001)
