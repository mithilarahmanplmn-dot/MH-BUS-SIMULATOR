extends Node
class_name VehicleFeatureController

signal speed_changed(value: float)
signal fuel_changed(value: float)
signal damage_changed(value: float)
signal gear_changed(value: int)
signal engine_state_changed(running: bool)

const VehiclePhysics = preload("res://scripts/features/vehicle/vehicle_physics.gd")
const EngineGearbox = preload("res://scripts/features/vehicle/engine_gearbox.gd")
const VehicleSystems = preload("res://scripts/features/vehicle/vehicle_systems.gd")

var physics
var engine
var systems

var engine_running := false
var throttle := 0.0
var steering := 0.0
var brake := 0.0
var damage_percent := 0.0
var suspension_height := 1.0
var rain_intensity := 0.0
var wipers_enabled := false
var headlights_enabled := false
var high_beam := false
var indicators_left := false
var indicators_right := false
var hazard_enabled := false

func _ready() -> void:
physics = VehiclePhysics.new()
engine = EngineGearbox.new()
systems = VehicleSystems.new()

add_child(physics)
add_child(engine)
add_child(systems)

func start_engine() -> void:
if damage_percent >= 100.0:
return
engine_running = true
engine_state_changed.emit(true)

func stop_engine() -> void:
engine_running = false
throttle = 0.0
engine_state_changed.emit(false)

func set_driver_controls(
throttle_value: float,
steering_value: float,
brake_value: float
) -> void:
throttle = clampf(throttle_value, 0.0, 1.0)
steering = clampf(steering_value, -1.0, 1.0)
brake = clampf(brake_value, 0.0, 1.0)

func shift_up() -> void:
if engine != null and engine.gear < 6:
engine.gear += 1
gear_changed.emit(engine.gear)

func shift_down() -> void:
if engine != null and engine.gear > -1:
engine.gear -= 1
gear_changed.emit(engine.gear)

func set_automatic_gearbox(enabled: bool) -> void:
if engine != null:
engine.automatic = enabled

func set_parking_brake(enabled: bool) -> void:
if systems != null:
systems.parking_brake = enabled

func set_rain_intensity(value: float) -> void:
rain_intensity = clampf(value, 0.0, 1.0)
wipers_enabled = rain_intensity > 0.05
if systems != null:
systems.wipers_on = wipers_enabled

func set_air_suspension_height(value: float) -> void:
suspension_height = clampf(value, 0.7, 1.5)

func apply_collision_damage(amount: float) -> void:
damage_percent = clampf(damage_percent + amount, 0.0, 100.0)
damage_changed.emit(damage_percent)
if damage_percent >= 100.0:
stop_engine()

func repair_vehicle(amount: float) -> void:
damage_percent = clampf(damage_percent - amount, 0.0, 100.0)
damage_changed.emit(damage_percent)

func refuel(amount: float) -> void:
if systems == null:
return
systems.fuel_liters = minf(
systems.fuel_capacity,
systems.fuel_liters + maxf(amount, 0.0)
)
fuel_changed.emit(systems.fuel_liters)

func set_headlights(enabled: bool) -> void:
headlights_enabled = enabled

func set_high_beam(enabled: bool) -> void:
high_beam = enabled and headlights_enabled

func set_left_indicator(enabled: bool) -> void:
indicators_left = enabled
if enabled:
indicators_right = false

func set_right_indicator(enabled: bool) -> void:
indicators_right = enabled
if enabled:
indicators_left = false

func set_hazard(enabled: bool) -> void:
hazard_enabled = enabled
if enabled:
indicators_left = false
indicators_right = false

func _physics_process(delta: float) -> void:
if not engine_running:
return
if physics == null or engine == null:
return

if systems != null and systems.fuel_liters <= 0.0:
stop_engine()
return

physics.set_throttle(throttle)
physics.set_steering(steering)
physics.set_brake(brake)

physics._physics_process(delta)

speed_changed.emit(physics.get_speed_kmh())
if systems != null:
fuel_changed.emit(systems.fuel_liters)
