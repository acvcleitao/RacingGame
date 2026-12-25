class_name GameSettings
extends RefCounted
## Selection made in the menu, read by the driving scene.

const TEST_AREA := "test_area"
const TRACKS := {
	TEST_AREA: {"name": "Test Area", "path": ""},
	"hillcrest_circuit": {"name": "Hillcrest Circuit", "path": "res://data/tracks/hillcrest_circuit.tres"},
	"sunset_canyon_rush": {"name": "Sunset Canyon Rush", "path": "res://data/tracks/sunset_canyon_rush.tres"},
}

static var track_id: String = TEST_AREA
static var mode: Vehicle.Mode = Vehicle.Mode.REALISTIC
static var car_path: String = "res://data/cars/placeholder_coupe.tres"
