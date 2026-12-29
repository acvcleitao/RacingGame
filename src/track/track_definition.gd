class_name TrackDefinition
extends Resource
## Data for one track. Control points are (x, elevation, z) in metres, forming a closed loop that
## starts and finishes at the first point. Banking is per control point in degrees; the outside of
## each corner is raised automatically.

enum IntendedMode { REALISTIC, ARCADE, ANY }

@export var display_name: String = "Track"
@export_multiline var description: String = ""
@export var intended_mode: IntendedMode = IntendedMode.ANY
## A Tribute track (D-053): an original layout made in the mood of the classic PS1-era racers;
## shown with the Tribute badge in the menus.
@export var tribute: bool = false
## The original a Tribute track is made after, or the real circuit a track reproduces (D-078,
## director): shown beside the badge and in the track facts.
@export var inspired_by: String = ""
@export var points: PackedVector3Array = PackedVector3Array()
## Set on a reversed copy (D-066): the course runs the other way (see reversed_copy()).
var reversed := false
## Road width multiplier at each control point (empty = constant width); the road, kerbs, shoulders
## and barriers narrow and widen smoothly between points.
@export var width_scale: PackedFloat32Array = PackedFloat32Array()
@export var banking_deg: PackedFloat32Array = PackedFloat32Array()
@export var road_width: float = 12.0
@export var kerb_width: float = 1.2
@export var shoulder_width: float = 8.0
@export var shoulder_surface: String = "grass"
## Surface of the road itself (Surface.TARMAC, or Surface.DIRT for a loose-surface rally track).
@export var road_surface: String = "tarmac"
@export var walls: bool = true
@export var wall_height: float = 1.0
@export var checkpoints: int = 8
@export var road_color: Color = Color(0.25, 0.25, 0.28)
@export var shoulder_color: Color = Color(0.33, 0.52, 0.22)
@export var wall_color: Color = Color(0.85, 0.85, 0.85)
@export var ground_color: Color = Color(0.36, 0.55, 0.25)
@export_enum("trees", "rocks", "coast", "alpine", "city", "town", "deep_forest", "azores") var scenery: String = "trees"
@export var scenery_color: Color = Color(0.15, 0.42, 0.18)

@export_group("Look")
## Painted 360° panorama of the surroundings, used only as the cars' reflection map (the visible sky is the gradient below).
@export_file("*.png") var sky_texture: String = "res://assets/env/sky_hillcrest.png"
## M16 look (D-056): painted panorama shown as the sky when the new look is on ("" = v0.1 sky).
@export_file("*.png") var gt_sky_texture: String = ""
## Visible sky: a coarse gradient from the zenith colour down to the horizon colour, with a few
## low-poly clouds (period style, D-026).
@export var sky_top_color: Color = Color(0.02, 0.14, 0.78)
@export var sky_horizon_color: Color = Color(0.9, 0.94, 1.0)
@export var cloud_count: int = 9
## Tiling detail textures (tinted by the colours above).
@export_file("*.png") var ground_texture: String = "res://assets/env/grass.png"
@export_file("*.png") var shoulder_texture: String = "res://assets/env/grass.png"
@export_file("*.png") var wall_texture: String = "res://assets/env/concrete.png"
## Road surface image and its tile size in metres (asphalt by default; cobbles for old streets).
@export_file("*.png") var road_texture: String = "res://assets/env/asphalt.png"
@export var road_tile: float = 6.0
## Old-town streets: a continuous row of houses stands right behind the barrier on both sides (the
## barrier is their ground floor), with stone kerbs and no painted edge lines (town scenery).
## Town scenery in the medieval style: old stone houses, weathered roofs, jettied upper floors,
## tower houses and arches with rooms over the street.
@export var medieval: bool = false
@export var town_edge: bool = false
## Chain-link catch fence on top of the barriers.
@export var catch_fence: bool = false
## Advertising boards along the straights.
@export var hoardings: bool = true
@export var sun_elevation_deg: float = 40.0
@export var sun_azimuth_deg: float = -35.0
@export var sun_color: Color = Color(1.0, 0.97, 0.9)
@export var sun_energy: float = 1.2
## Draws a low sun disc in the sky (sunset and sunrise tracks).
@export var sun_disc: bool = false
@export var ambient_energy: float = 0.8
@export var fog_color: Color = Color(0.82, 0.86, 0.9)
@export var fog_density: float = 0.0012
## Colour grade over the whole picture: GT-style muted, serious colours.
@export var grade_saturation: float = 0.7
@export var grade_brightness: float = 0.92
@export var grade_contrast: float = 1.1
## Gentle relief off the road (D-026): bumps on the grass beside the track and low hills beyond it.
@export var shoulder_bump: float = 0.45
@export var terrain_height: float = 5.0
## Painted-image scenery that fakes depth (D-026): grandstands full of spectators, and layered
## forest walls (tree tracks only).
@export var grandstands: int = 4
@export var tree_walls: bool = true
## Painted canyon cliffs in the distance (rocks scenery).
@export var cliff_walls: bool = true
## A rock tunnel through a mesa on the calmest straight.
@export var tunnel: bool = false
## Tunnel length in samples (3 m each) and where it starts as a fraction of the lap (-1 = pick the
## calmest stretch automatically).
@export var tunnel_samples: int = 26
@export var tunnel_at: float = -1.0
## A gallery instead of a bored tunnel: the valley-side wall is a row of pillars with open windows.
@export var tunnel_windows: bool = false
## Circuit landmarks: pit building along the main straight (side -1 left, +1 right) and a sponsor
## bridge across the track.
@export var pit_building: bool = true
@export var pit_side: float = -1.0
@export var sponsor_bridge: bool = true

@export_group("Location")
## The ground rises to meet the road instead of embankments standing on a flat plain (mountain and
## hill roads).
@export var terrain_follows_road: bool = false
## A mountain the road is built on: summit position (x, z) and height (y), and how far its slopes
## reach. Ground beside the road rises towards the summit and falls away to a valley floor on the
## other side. mountain_radius 0 = no mountain.
@export var mountain_peak: Vector3 = Vector3.ZERO
@export var mountain_radius: float = 0.0
## Height of the distant rock walls around alpine tracks (0 = the standard height).
@export var backdrop_height: float = 0.0
## Picture for those rock walls (empty = the snowy mountain range).
@export_file("*.png") var backdrop_texture: String = ""
## A sea (or a big lake) beyond a beach on the +x side, from this x coordinate.
@export var sea: bool = false
@export var sea_shore_x: float = 60.0
## Night: street lights along the road with pools of light (city scenery).
@export var street_lights: bool = false
## A starry night sky (set by TimeOfDay for night races).
@export var stars: bool = false
## Volcanic crater (Azores): a flat floor out to crater_floor_radius, steep walls up to a rim
## crater_rim_height high at crater_radius, falling gently outside; centred on crater_center (x, z).
@export var crater_radius: float = 0.0
@export var crater_floor_radius: float = 0.0
@export var crater_rim_height: float = 0.0
@export var crater_center: Vector2 = Vector2.ZERO
## Lakes as circles (x, z, radius) with one water colour each; the ground is a basin under them.
@export var lakes: PackedVector3Array = PackedVector3Array()
@export var lake_colors: PackedColorArray = PackedColorArray()
## A stone bridge where the road crosses open water: centre (x, z) and half length in metres.
@export var bridge_at: Vector2 = Vector2.ZERO
@export var bridge_half_length: float = 0.0
## A village of white houses with dark basalt trim around this point (azores scenery).
@export var village_at: Vector2 = Vector2.ZERO
@export var village_radius: float = 0.0
## Wet weather: falling rain, a shiny wet road, headlights on and less tyre grip (wet_grip x).
@export var rain: bool = false
@export var wet_grip: float = 0.85
## A volcano on the horizon that can erupt when hazards are on (M13, D-047), in this direction
## (radians, from the track centre).
@export var volcano: bool = false
@export var volcano_bearing: float = 0.0

@export_group("Extras")
## More rock tunnels besides the main one: (start as a fraction of the lap, length in samples).
@export var extra_tunnels: PackedVector2Array = PackedVector2Array()
## Lamps along the tunnel walls and rock formations inside (cavern tracks).
@export var tunnel_lamps: bool = false
## Stretches of road carried on a bridge (no embankment under them): (x, z, half length in metres).
@export var road_bridges: PackedVector3Array = PackedVector3Array()
## Themed scenery set built by TrackExtras: "" (none), "caverns", "railway", "estuary", "skyway" or
## "beach_resort".
@export var extras: String = ""

@export_group("Real circuits")
## Landmark set of a real-circuit reproduction built by TrackCircuits: "" (none), "suzuka",
## "tsukuba", "fuji", "nords", "monaco", "bathurst", "brands", "sarthe", "silverstone", "interlagos",
## "daytona", "glen", "willow" or "rbr".
@export var circuit_set: String = ""
## Where that set's landmarks stand, as fractions of the lap (meaning depends on the set).
@export var circuit_marks: PackedFloat32Array = PackedFloat32Array()
## Figure-eight crossover (x, 0, z): near it the ground follows the lower road, not the bridge above.
@export var crossover: Vector3 = Vector3.ZERO


## Reverse layout (D-066): the same course driven the other way. The start stays where it is; the
## control points (with their width and banking) run backwards, and the pits stay on the same side
## of the road. Banking follows the corners by itself.
func reversed_copy() -> TrackDefinition:
	var d: TrackDefinition = duplicate()
	d.points = _reverse_keep_first(points)
	var w := PackedFloat32Array()
	var b := PackedFloat32Array()
	for i in points.size():
		var j := 0 if i == 0 else points.size() - i
		w.append(width_scale[j] if j < width_scale.size() else 1.0)
		b.append(banking_deg[j] if j < banking_deg.size() else 0.0)
	d.width_scale = w
	d.banking_deg = b
	d.pit_side = -pit_side
	d.reversed = true
	return d


static func _reverse_keep_first(a: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([a[0]])
	for i in range(a.size() - 1, 0, -1):
		out.append(a[i])
	return out
