class_name BodyShape
extends Resource
## A car's body silhouette for CarModel: twelve side-profile points (z, y; car faces -Z) in a fixed
## order so the texture painter knows which part is which:
##   0 front bottom · 1 front apron · 2 bumper top / headlights · 3 hood front · 4 cowl
##   5 roof front · 6 roof rear · 7 rear deck / base of rear glass · 8 tail top · 9 rear lip
##   10 tail bottom · 11 rear bottom
## Points must stay inside CarModel.SIDE_Z / SIDE_Y (the side texture's coverage).

const POINTS := 12

@export var profile: PackedVector2Array = PackedVector2Array([
	Vector2(-2.02, -0.04), Vector2(-2.10, 0.08), Vector2(-2.12, 0.30), Vector2(-2.02, 0.44),
	Vector2(-0.80, 0.58), Vector2(-0.12, 0.98), Vector2(0.62, 0.99), Vector2(1.38, 0.66),
	Vector2(2.02, 0.62), Vector2(2.10, 0.52), Vector2(2.08, 0.06), Vector2(2.00, -0.04)])
## Plan-view width factor per profile point (rounds off nose and tail).
@export var width_factor: PackedFloat32Array = PackedFloat32Array(
	[0.90, 0.93, 0.95, 0.96, 1.0, 1.0, 1.0, 1.0, 0.97, 0.95, 0.93, 0.90])
@export var half_width: float = 0.85
@export var roof_half_width: float = 0.66
@export var rear_wing: bool = true
## Rear wing type when rear_wing is on: 0 pedestal wing · 1 tall GT wing · 2 low ducktail lip.
@export var wing_style: int = 0
@export var hood_scoop: bool = false
## M16 car pass: when set, the visible body is lofted through cross-sections (CarLoft) instead of
## extruding the profile; the profile above still drives damage pivots, lamps and the shadow.
@export var loft: CarLoft


func half_width_at(i: int) -> float:
	if i == 5 or i == 6:
		return roof_half_width
	return half_width * width_factor[i]


## Cumulative arc length at each profile point along the wrapping strip (bottom excluded).
func strip_distances() -> PackedFloat32Array:
	var d := PackedFloat32Array([0.0])
	for i in profile.size() - 1:
		d.append(d[i] + (profile[i + 1] - profile[i]).length())
	return d


func front_z() -> float:
	return profile[2].x


func rear_z() -> float:
	return profile[9].x
