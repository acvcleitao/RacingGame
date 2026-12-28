class_name CarSpec
extends Resource
## Data definition of a car. Shared by both driving modes; mode-specific handling lives in the tunings.

enum Drivetrain { FF, FR, MR, AWD }

@export var display_name: String = "Car"

@export_group("Chassis")
@export var mass: float = 1200.0
@export var wheelbase: float = 2.5
@export var track_width: float = 1.62
@export var wheel_radius: float = 0.32
@export var weight_front: float = 0.53
@export var cg_height: float = 0.25
@export var body_size: Vector3 = Vector3(1.7, 0.6, 4.2)
@export var body_color: Color = Color(0.62, 0.04, 0.07)

@export_group("Appearance")
@export_file("*.png") var texture_path: String = "res://assets/cars/coupe_atlas.png"
@export var trim_color: Color = Color(0.85, 0.85, 0.88)
## Painted details that give each car its own face (see tools/generate_car_texture.gd):
## headlights 0 twin round · 1 rectangular · 2 pop-up (closed) · 3 slim slit;
## tail lights 0 twin round · 1 full-width bar · 2 quad blocks · 3 tall split blocks;
## rims 0 five-spoke · 1 mesh · 2 dish · 3 steel with hubcap · 4 ten-spoke · 5 wide bright five-spoke;
## livery 0 plain · 1 twin stripes · 2 side stripe · 3 two-tone · 4 roundel · 5 side flash.
@export var headlight_style: int = 0
@export var taillight_style: int = 0
@export var rim_style: int = 0
@export var livery: int = 0
@export var livery_color: Color = Color(0.95, 0.95, 0.95)
## Body silhouette; empty means the default coupe shape.
@export var body_shape: BodyShape
@export var maker: String = ""
@export_multiline var description: String = ""
## Shop price in career money (M8).
@export var price: int = 10000

@export_group("Suspension")
@export var mount_height: float = 0.35
@export var rest_length: float = 0.3
@export var spring_front: float = 30000.0
@export var spring_rear: float = 28000.0
@export var damper: float = 2400.0
@export var anti_roll_front: float = 9000.0
@export var anti_roll_rear: float = 6000.0

@export_group("Engine")
@export var torque_curve: PackedVector2Array = PackedVector2Array([
	Vector2(1000, 180), Vector2(3000, 240), Vector2(5000, 280), Vector2(6500, 265), Vector2(7500, 230)])
@export var idle_rpm: float = 900.0
@export var redline_rpm: float = 7500.0
@export var engine_braking: float = 0.12
## Electric motor: the car sounds like a motor whine instead of an engine.
@export var electric: bool = false
## Film-car extras (D-076): voice, lights, horns and effects by id (see CarSignature).
@export var signature: String = ""
## The car's own racing number on both doors (-1 none), drawn by the paint so it reads right on
## each side: style 0 roundel (disc colour), 1 big outlined digits (digit colour).
@export var number: int = -1
@export var number_style: int = 0
@export var number_color: Color = Color(0.95, 0.95, 0.95)

@export_group("Gearbox")
@export var gear_ratios: PackedFloat32Array = PackedFloat32Array([3.3, 2.1, 1.5, 1.15, 0.92])
@export var reverse_ratio: float = 3.2
@export var final_drive: float = 4.1
@export var shift_time: float = 0.25
@export var drivetrain: Drivetrain = Drivetrain.FR
@export var awd_front_split: float = 0.4
@export var drivetrain_efficiency: float = 0.85

@export_group("Brakes")
@export var brake_force: float = 16000.0
@export var brake_bias_front: float = 0.65
@export var handbrake_force: float = 7000.0

@export_group("Aero")
@export var drag: float = 0.38
@export var rolling_resistance: float = 0.015
## Change of horizontal speed (m/s within ~25 ms) that counts as a big crash and throws the car.
@export var crash_threshold: float = 7.0

@export_group("Wonky")
## Wonky car (M12, D-045): absurd on purpose; Arcade quick races only.
@export var wonky: bool = false
## Special ability on the "Wonky ability" key (WonkyAbility.Kind).
@export_enum("None", "Rocket", "Hop", "Kaboom") var ability: int = 0
@export var ability_cooldown: float = 3.0
## Cosmetic chariot spikes on the wheels.
@export var wheel_spikes: bool = false

@export_group("Handling")
@export var realistic: HandlingTuning
@export var arcade: HandlingTuning


func torque_at(rpm: float) -> float:
	var pts := torque_curve
	if pts.is_empty():
		return 0.0
	if rpm <= pts[0].x:
		return pts[0].y
	for i in range(1, pts.size()):
		if rpm <= pts[i].x:
			var a := pts[i - 1]
			var b := pts[i]
			return lerpf(a.y, b.y, (rpm - a.x) / (b.x - a.x))
	return pts[pts.size() - 1].y


func front_drive_share() -> float:
	match drivetrain:
		Drivetrain.FF:
			return 1.0
		Drivetrain.AWD:
			return awd_front_split
		_:
			return 0.0


func shape() -> BodyShape:
	if body_shape == null:
		body_shape = BodyShape.new()
	return body_shape


## Peak engine power in horsepower, from the torque curve (for menus).
func peak_power_hp() -> float:
	var best := 0.0
	for p in torque_curve:
		best = maxf(best, p.x * p.y / 7121.0)
	return best


## Performance rating (D-066): one number to compare cars and match race fields: power to weight
## first, then drivetrain traction and drag. Roughly 250 (small hatch) to 600 (supercar).
func performance_rating() -> int:
	var per_tonne := peak_power_hp() * 1000.0 / maxf(mass, 400.0)
	var traction: float = [0.94, 1.0, 1.04, 1.08][drivetrain]
	return int(round((per_tonne * 1.9 + 60.0) * traction * (1.12 - drag * 0.3)))


func summary() -> String:
	var layout: String = ["Front-wheel drive", "Rear-wheel drive", "Mid-engine", "Four-wheel drive"][drivetrain]
	return "%s  ·  %d hp  ·  %d kg  ·  PR %d" % [layout, int(round(peak_power_hp())), int(mass), performance_rating()]
