shader_type spatial;
render_mode vertex_lighting;

// M16 iteration 2 (D-057): the car paint lit per vertex like the scenery, with simpler period
// reflections and tinted glass. See car_paint.gdshaderinc.
#define GT2
#include "res://src/vehicle/car_paint.gdshaderinc"
