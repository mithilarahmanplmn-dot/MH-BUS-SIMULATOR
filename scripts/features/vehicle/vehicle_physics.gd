extends Node
class_name MHVehiclePhysics

signal physics_updated(speed_kmh, acceleration, steering_angle, heading)

@export var max_forward_speed: float = 55.56
@export var max_reverse_speed: float = 3.33
@export var acceleration_power: float = 2.4
@export var brake_power: float = 6.5
@export var rolling_resistance: float = 0.12
@export var wheelbase: float = 6.0
@export var max_steering_angle: float = 32.0
@export var steering_response: float = 3.0

var throttle: float = 0.0
var brake: float = 0.0
var steering: float = 0.0
var drive_direction: int = 1

var speed_mps: float = 0.0
var acceleration: float = 0.0
var steering_angle: float = 0.0
var heading_degrees: float = 0.0


func set_controls(new_throttle: float, new_brake: float, new_steering: float) -> void:
throttle = clampf(new_throttle, 0.0, 1.0)
brake = clampf(new_brake, 0.0, 1.0)
steering = clampf(new_steering, -1.0, 1.0)


func set_drive_direction(direction: int) -> void:
drive_direction = clampi(direction, -1, 1)


func simulate_step(delta: float) -> void:
if delta <= 0.0:
return

var previous_speed := speed_mps

# Engine acceleration
if drive_direction != 0 and brake < 0.01:
speed_mps += throttle * acceleration_power * float(drive_direction) * delta

# Service braking
if brake > 0.0:
var braking_force := brake * brake_power * delta
speed_mps = move_toward(speed_mps, 0.0, braking_force)

# Rolling resistance
if throttle < 0.01 and brake < 0.01:
speed_mps = move_toward(speed_mps, 0.0, rolling_resistance * delta)

# Speed limits
speed_mps = clampf(
speed_mps,
-max_reverse_speed,
max_forward_speed
)

acceleration = (speed_mps - previous_speed) / delta

# Steering response
var target_angle := steering * max_steering_angle
steering_angle = move_toward(
steering_angle,
target_angle,
steering_response * max_steering_angle * delta
)

# Speed-dependent turning
if absf(speed_mps) > 0.05:
var steering_radians := deg_to_rad(steering_angle)
var yaw_rate := (speed_mps / wheelbase) * tan(steering_radians)
heading_degrees += rad_to_deg(yaw_rate * delta)
heading_degrees = wrapf(heading_degrees, -180.0, 180.0)

physics_updated.emit(
get_speed_kmh(),
acceleration,
steering_angle,
heading_degrees
)


func _physics_process(delta: float) -> void:
simulate_step(delta)


func get_speed_kmh() -> float:
return speed_mps * 3.6


func get_state() -> Dictionary:
return {
"speed_kmh": get_speed_kmh(),
"speed_mps": speed_mps,
"acceleration": acceleration,
"steering_angle": steering_angle,
"heading": heading_degrees,
"throttle": throttle,
"brake": brake,
"direction": drive_direction
}


func reset_physics() -> void:
speed_mps = 0.0
acceleration = 0.0
steering_angle = 0.0
heading_degrees = 0.0
throttle = 0.0
brake = 0.0
steering = 0.0
drive_direction = 1
