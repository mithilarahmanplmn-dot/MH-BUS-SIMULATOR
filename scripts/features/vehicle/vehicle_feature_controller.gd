extends Node
class_name MHVehicleFeatureController

signal vehicle_state_updated(state: Dictionary)
signal damage_changed(damage_percent: float)
signal warning_raised(message: String)

const PHYSICS_SCRIPT = preload("res://scripts/features/vehicle/vehicle_physics.gd")
const ENGINE_SCRIPT = preload("res://scripts/features/vehicle/engine_gearbox.gd")
const SYSTEMS_SCRIPT = preload("res://scripts/features/vehicle/vehicle_systems.gd")

@export var damage_enabled := true
@export_range(0.0, 100.0, 0.1) var damage_percent := 0.0
@export var air_suspension_enabled := true
@export_range(0.1, 2.0, 0.05) var suspension_height := 1.0
@export_range(0.0, 1.0, 0.01) var wiper_rain_threshold := 0.12

var physics: Node
var engine: Node
var systems: RefCounted
var _warning_cooldown := 0.0


func _ready() -> void:
    physics = PHYSICS_SCRIPT.new()
    engine = ENGINE_SCRIPT.new()
    systems = SYSTEMS_SCRIPT.new()


func set_driver_controls(throttle: float, brake: float, steering: float) -> void:
    var safe_throttle := clampf(throttle, 0.0, 1.0)
    var safe_brake := clampf(brake, 0.0, 1.0)
    var safe_steering := clampf(steering, -1.0, 1.0)
    if damage_percent >= 95.0:
        safe_throttle = minf(safe_throttle, 0.15)
    if systems.fuel_liters <= 0.0 or not engine.engine_running:
        safe_throttle = 0.0
    physics.set_controls(safe_throttle, safe_brake, safe_steering)
    engine.set_throttle(safe_throttle)
    systems.set_throttle(safe_throttle)
    systems.set_brake(safe_brake)


func set_drive_direction(direction: int) -> void:
    physics.set_drive_direction(direction)


func set_automatic_gearbox(enabled: bool) -> void:
    engine.set_automatic(enabled)


func shift_up() -> void:
    engine.shift_up()


func shift_down() -> void:
    engine.shift_down()


func select_neutral() -> void:
    engine.set_neutral()
    physics.set_drive_direction(0)


func select_reverse() -> void:
    engine.set_vehicle_speed(physics.speed_mps)
    engine.set_reverse()
    if engine.gear == -1:
        physics.set_drive_direction(-1)


func set_parking_brake(enabled: bool) -> void:
    systems.set_parking_brake(enabled)


func set_rain_intensity(value: float) -> void:
    systems.set_rain_intensity(value)
    if value >= wiper_rain_threshold:
        systems.set_wipers(true)


func set_air_suspension_height(value: float) -> void:
    if not air_suspension_enabled:
        return
    suspension_height = clampf(value, 0.75, 1.25)


func apply_collision_damage(amount: float) -> void:
    if not damage_enabled or amount <= 0.0:
        return
    damage_percent = clampf(damage_percent + amount, 0.0, 100.0)
    damage_changed.emit(damage_percent)
    if damage_percent >= 70.0:
        warning_raised.emit("গাড়ির ক্ষতি বেশি—সার্ভিসিং প্রয়োজন।")


func repair_vehicle(amount: float = 100.0) -> void:
    damage_percent = clampf(damage_percent - maxf(amount, 0.0), 0.0, 100.0)
    damage_changed.emit(damage_percent)


func refuel(liters: float) -> void:
    systems.refill_fuel(liters)


func service_engine(coolant: float, oil: float) -> void:
    systems.refill_coolant(coolant)
    systems.refill_oil(oil)


func _physics_process(delta: float) -> void:
    if delta <= 0.0:
        return

    _warning_cooldown = maxf(_warning_cooldown - delta, 0.0)
    systems.set_vehicle_speed(physics.speed_mps)
    systems.set_reverse_gear(engine.gear == -1)
    systems.set_wheel_slip(absf(physics.steering) * absf(physics.speed_mps) * 0.02)

    systems.simulate_step(delta)
    engine.set_vehicle_speed(physics.speed_mps)
    engine.simulate_step(delta)

    var effective_throttle: float = physics.throttle
    if systems.fuel_liters <= 0.0 or not engine.engine_running:
        effective_throttle = 0.0
    if systems.parking_brake:
        effective_throttle = 0.0

    physics.set_controls(
        effective_throttle,
        maxf(systems.brake_force, 1.0 if systems.parking_brake else 0.0),
        physics.steering
    )
    physics.simulate_step(delta)

    if systems.engine_temperature >= 110.0 and _warning_cooldown <= 0.0:
        warning_raised.emit("ইঞ্জিন অতিরিক্ত গরম—গতি কমিয়ে পরীক্ষা করুন।")
        _warning_cooldown = 5.0
    elif systems.fuel_liters <= 5.0 and _warning_cooldown <= 0.0:
        warning_raised.emit("জ্বালানি কম—রিফুয়েল করুন।")
        _warning_cooldown = 5.0

    vehicle_state_updated.emit(get_state())


func get_state() -> Dictionary:
    return {
        "physics": physics.get_state(),
        "engine": engine.get_state(),
        "systems": systems.get_state(),
        "damage_percent": damage_percent,
        "suspension_height": suspension_height,
        "air_suspension_enabled": air_suspension_enabled
    }


func reset_vehicle() -> void:
    physics.reset_physics()
    engine.reset_system()
    systems.reset_systems()
    damage_percent = 0.0
    suspension_height = 1.0
    _warning_cooldown = 0.0
    damage_changed.emit(damage_percent)
