class_name HandlingTuning
extends Resource
## Per-mode handling parameters. Each car has one for Realistic and one for Arcade.

@export_group("Tyres")
@export var grip: float = 1.0
@export var rear_grip_mult: float = 1.0
@export var peak_slip_angle_deg: float = 7.0
@export var slide_grip: float = 0.75
@export var load_sensitivity: float = 0.15
@export var cornering_load_sensitivity: float = 0.5
@export var kinetic_grip: float = 0.8
@export var abs_enabled: bool = true
@export var tcs_enabled: bool = false

@export_group("Steering")
@export var max_steer_deg: float = 30.0
@export var steer_rate_deg: float = 120.0
@export var high_speed_steer_factor: float = 0.4
@export var steer_grip_limit: float = 1.15

@export_group("Power")
@export var power_mult: float = 1.0
@export var final_drive_mult: float = 1.0
@export var drag_mult: float = 1.0
@export_range(0.0, 1.0) var offroad_penalty: float = 1.0
## Extra drag on grass and gravel, per off-road wheel, proportional to speed (1/s at four wheels).
@export var grass_drag: float = 0.0
@export var downforce: float = 0.0
@export var extra_gravity: float = 0.0

@export_group("Body")
@export var spring_mult: float = 1.0
## Scales the body's rotational inertia: above 1 the car turns in and settles more slowly (feels heavier).
@export var inertia_mult: float = 1.0
@export_range(0.0, 1.0) var roll_reduction: float = 0.0
@export var stability_assist: float = 0.0
## Straight-line help: with the wheel centred for a moment and no slide, leftover yaw dies away at
## this rate (1/s), so the car runs straight. 0 = off.
@export var straight_assist: float = 4.0
## Big impacts throw the car: 0 = off, 1 = full (arcade).
@export var crash_launch: float = 1.0

@export_group("Drift")
@export var drift_enabled: bool = false
@export var drift_min_speed: float = 10.0
## Drift is held with the drift (handbrake) button: press while steering, release to end it.
@export var drift_rear_grip: float = 0.3
@export var drift_yaw_assist: float = 2.5
@export var drift_max_angle_deg: float = 40.0
@export var drift_min_angle_deg: float = 18.0
## Turn radius while drifting with the stick pushed into the drift (tight) or away from it (wide).
@export var drift_tight_radius: float = 18.0
@export var drift_wide_radius: float = 60.0
## Speed boost (m/s) after a full-length drift, scaled by how long the drift lasted.
@export var drift_boost: float = 3.0
@export var drift_speed_retention: float = 0.6

@export_group("Air")
@export var air_control: float = 0.0
## Arcade: on touchdown after a jump, vertical speed into the ground is capped to this (m/s). 0 = off.
@export var landing_assist: float = 0.0
