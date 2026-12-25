class_name TrackDefinition
extends Resource
## Data for one track. Control points are (x, elevation, z) in metres, forming a closed loop that
## starts and finishes at the first point. Banking is per control point in degrees; the outside of
## each corner is raised automatically.

enum IntendedMode { REALISTIC, ARCADE, ANY }

@export var display_name: String = "Track"
@export_multiline var description: String = ""
@export var intended_mode: IntendedMode = IntendedMode.ANY
@export var points: PackedVector3Array = PackedVector3Array()
@export var banking_deg: PackedFloat32Array = PackedFloat32Array()
@export var road_width: float = 12.0
@export var kerb_width: float = 1.2
@export var shoulder_width: float = 8.0
@export var shoulder_surface: String = "grass"
@export var walls: bool = true
@export var wall_height: float = 1.0
@export var checkpoints: int = 8
@export var road_color: Color = Color(0.25, 0.25, 0.28)
@export var shoulder_color: Color = Color(0.33, 0.52, 0.22)
@export var wall_color: Color = Color(0.85, 0.85, 0.85)
@export var ground_color: Color = Color(0.36, 0.55, 0.25)
@export_enum("trees", "rocks") var scenery: String = "trees"
@export var scenery_color: Color = Color(0.15, 0.42, 0.18)
