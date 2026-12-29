class_name Surface
extends RefCounted
## Ground surface types. Colliders carry a "surface" meta value; anything without one is tarmac.

const TARMAC := "tarmac"
const KERB := "kerb"
const GRASS := "grass"
const GRAVEL := "gravel"
## Packed earth: the road surface of loose-surface (rally) tracks.
const DIRT := "dirt"
## Packed snow and ice: the road surface of winter tracks.
const SNOW := "snow"

const TABLE := {
	TARMAC: {"grip": 1.0, "rolling": 0.015},
	KERB: {"grip": 0.92, "rolling": 0.02},
	GRASS: {"grip": 0.6, "rolling": 0.08},
	GRAVEL: {"grip": 0.45, "rolling": 0.2},
	DIRT: {"grip": 0.74, "rolling": 0.035},
	SNOW: {"grip": 0.58, "rolling": 0.04},
}


static func of_collider(collider: Object) -> String:
	if collider != null and collider.has_meta("surface"):
		return collider.get_meta("surface")
	return TARMAC


static func grip(surface: String) -> float:
	return TABLE.get(surface, TABLE[TARMAC])["grip"]


static func rolling(surface: String) -> float:
	return TABLE.get(surface, TABLE[TARMAC])["rolling"]


static func is_offroad(surface: String) -> bool:
	return surface == GRASS or surface == GRAVEL
