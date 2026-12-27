class_name TimeOfDay
extends RefCounted
## Time of day for a race (M13, D-048): day, dusk or night on any track. Like the weather, it
## reshapes a copy of the track's look before the track is built: dusk brings a low orange sun and
## a purple sky; night a dark blue starry sky, faint moonlight and street lamps along the road
## (with their pools of light and glints on the cars). Cars run with lights on at dusk and night.

enum Kind { DAY, DUSK, NIGHT }
const NAMES := ["Day", "Dusk", "Night"]


## The time of day the track was made for.
static func default_for(def: TrackDefinition) -> Kind:
	if def.street_lights:
		return Kind.NIGHT
	if def.sun_elevation_deg < 16.0:
		return Kind.DUSK
	return Kind.DAY


## A copy of the track definition lit for this time of day (unchanged when it is the track's own).
static func apply(def: TrackDefinition, k: Kind) -> TrackDefinition:
	if k == default_for(def):
		return def
	var d: TrackDefinition = def.duplicate()
	match k:
		Kind.DAY:
			d.street_lights = false
			d.stars = false
			d.sky_top_color = Color(0.02, 0.14, 0.78)
			d.sky_horizon_color = Color(0.9, 0.94, 1.0)
			d.sun_elevation_deg = 40.0
			d.sun_color = Color(1.0, 0.97, 0.9)
			d.sun_energy = 1.2
			d.sun_disc = false
			d.ambient_energy = 0.8
			d.fog_color = Color(0.82, 0.86, 0.9)
			d.fog_density = minf(def.fog_density, 0.0012)
			d.grade_saturation = 0.75
			d.grade_brightness = 0.95
			d.cloud_count = maxi(def.cloud_count, 7)
			if def.street_lights or def.sun_elevation_deg < 16.0:
				d.sky_texture = "res://assets/env/sky_hillcrest.png"
		Kind.DUSK:
			d.street_lights = false
			d.stars = false
			d.sky_top_color = Color(0.16, 0.12, 0.4)
			d.sky_horizon_color = Color(1.0, 0.6, 0.36)
			d.sun_elevation_deg = 9.0
			d.sun_color = Color(1.0, 0.64, 0.38)
			d.sun_energy = 1.35
			d.sun_disc = true
			d.ambient_energy = def.ambient_energy * 0.85
			d.fog_color = Color(0.92, 0.62, 0.5)
			d.fog_density = maxf(def.fog_density, 0.0009)
			d.grade_saturation = 0.95
			d.grade_brightness = 0.95
			d.sky_texture = "res://assets/env/sky_sunset.png"
		Kind.NIGHT:
			d.street_lights = true
			d.stars = true
			d.sky_top_color = Color(0.01, 0.015, 0.06)
			d.sky_horizon_color = Color(0.08, 0.1, 0.22)
			d.sun_elevation_deg = 40.0
			d.sun_color = Color(0.5, 0.6, 0.95)
			d.sun_energy = 0.3
			d.sun_disc = false
			d.ambient_energy = 0.45
			d.fog_color = Color(0.06, 0.07, 0.17)
			d.fog_density = maxf(def.fog_density, 0.0014)
			d.grade_saturation = 0.95
			d.grade_brightness = 1.0
			d.cloud_count = 0
			d.sky_texture = "res://assets/env/sky_city.png"
	return d


## Lights on at dusk and at night.
static func needs_lights(k: Kind) -> bool:
	return k != Kind.DAY
