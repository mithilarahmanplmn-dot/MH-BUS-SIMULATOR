extends RefCounted
class_name MHVehicleSystems

signal systems_updated(state: Dictionary)

# 1. Service brake
var brake_input: float = 0.0
var brake_force: float = 0.0

# 2. Parking brake
var parking_brake: bool = false

# 3. Air brake pressure
var air_pressure: float = 8.0
var air_pressure_max: float = 10.0

# 4. ABS
var abs_enabled: bool = true
var abs_active: bool = false

# 5. Traction control
var traction_control_enabled: bool = true
var traction_active: bool = false
var wheel_slip: float = 0.0

# 6. Suspension
var suspension_load: float = 0.0
var suspension_compression: float = 0.0

# 7. Tire wear
var tire_wear: Array[float] = [0.0, 0.0, 0.0, 0.0]

# 8. Tire pressure
var tire_pressure: Array[float] = [100.0, 100.0, 100.0, 100.0]

# 9. Fuel tank
var fuel_liters: float = 300.0
var fuel_capacity: float = 300.0

# 10. Fuel consumption
var fuel_consumption_rate: float = 0.0

# 11. Engine temperature
var engine_temperature: float = 80.0

# 12. Coolant
var coolant_level: float = 100.0

# 13. Engine oil
var oil_level: float = 100.0

# 14. Battery
var battery_charge: float = 100.0

# 15. Headlights
var headlights_on: bool = false

# 16. High beam
var high_beam_on: bool = false

# 17. Fog lights
var fog_lights_on: bool = false

# 18. Indicators and hazard
var left_indicator: bool = false
var right_indicator: bool = false
var hazard_lights: bool = false

# 19. Brake and reverse lights
var brake_lights_on: bool = false
var reverse_lights_on: bool = false

# 20. Rain-sensitive wipers
var wipers_on: bool = false
var rain_intensity: float = 0.0
var wiper_speed: float = 0.0

var throttle_input: float = 0.0
var vehicle_speed: float = 0.0
var reverse_gear: bool = false


func set_brake(value: float) -> void:
brake_input = clampf(value, 0.0, 1.0)


func set_throttle(value: float) -> void:
throttle_input = clampf(value, 0.0, 1.0)


func set_vehicle_speed(value: float) -> void:
vehicle_speed = value


func set_wheel_slip(value: float) -> void:
wheel_slip = clampf(value, 0.0, 1.0)


func set_suspension_load(value: float) -> void:
suspension_load = clampf(value, 0.0, 1.0)


func set_rain_intensity(value: float) -> void:
rain_intensity = clampf(value, 0.0, 1.0)


func set_reverse_gear(enabled: bool) -> void:
reverse_gear = enabled


func set_parking_brake(enabled: bool) -> void:
parking_brake = enabled


func set_headlights(enabled: bool) -> void:
headlights_on = enabled


func set_high_beam(enabled: bool) -> void:
high_beam_on = enabled


func set_fog_lights(enabled: bool) -> void:
fog_lights_on = enabled


func set_left_indicator(enabled: bool) -> void:
left_indicator = enabled
if enabled:
right_indicator = false
hazard_lights = false


func set_right_indicator(enabled: bool) -> void:
right_indicator = enabled
if enabled:
left_indicator = false
hazard_lights = false


func set_hazards(enabled: bool) -> void:
hazard_lights = enabled
if enabled:
left_indicator = false
right_indicator = false


func set_wipers(enabled: bool) -> void:
wipers_on = enabled


func set_tire_pressure(index: int, pressure: float) -> void:
if index >= 0 and index < tire_pressure.size():
tire_pressure[index] = clampf(pressure, 0.0, 150.0)


func repair_tire(index: int) -> void:
if index >= 0 and index < tire_wear.size():
tire_wear[index] = 0.0


func refill_fuel(amount: float) -> void:
fuel_liters = clampf(fuel_liters + maxf(amount, 0.0), 0.0, fuel_capacity)


func refill_coolant(amount: float) -> void:
coolant_level = clampf(coolant_level + maxf(amount, 0.0), 0.0, 100.0)


func refill_oil(amount: float) -> void:
oil_level = clampf(oil_level + maxf(amount, 0.0), 0.0, 100.0)


func recharge_battery(amount: float) -> void:
battery_charge = clampf(battery_charge + maxf(amount, 0.0), 0.0, 100.0)


func _update_brakes(delta: float) -> void:
brake_force = brake_input

if parking_brake:
brake_force = 1.0

if air_pressure <= 1.0:
brake_force *= 0.25

abs_active = (
abs_enabled
and brake_force > 0.7
and absf(vehicle_speed) > 2.0
)

if abs_active:
brake_force *= 0.85

brake_lights_on = brake_force > 0.05

if brake_force > 0.0:
air_pressure = maxf(air_pressure - brake_force * delta * 0.08, 0.0)
else:
air_pressure = minf(air_pressure + delta * 0.12, air_pressure_max)


func _update_traction() -> void:
traction_active = (
traction_control_enabled
and throttle_input > 0.5
and wheel_slip > 0.25
)

if traction_active:
throttle_input = minf(throttle_input, 0.45)


func _update_suspension(delta: float) -> void:
suspension_compression = move_toward(
suspension_compression,
suspension_load,
delta * 1.5
)


func _update_tires(delta: float) -> void:
for i in range(tire_wear.size()):
var wear_rate := absf(vehicle_speed) * delta * 0.000002
tire_wear[i] = clampf(tire_wear[i] + wear_rate, 0.0, 100.0)


func _update_fuel(delta: float) -> void:
fuel_consumption_rate = throttle_input * (
0.8 + absf(vehicle_speed) * 0.025
)

if fuel_liters > 0.0:
fuel_liters = maxf(
fuel_liters - fuel_consumption_rate * delta / 3600.0,
0.0
)


func _update_engine_temperature(delta: float) -> void:
var heat := throttle_input * 8.0
var cooling := 1.5

if coolant_level < 20.0:
cooling *= 0.25

engine_temperature = move_toward(
engine_temperature,
80.0 + heat,
(cooling + heat * 0.1) * delta
)


func _update_battery(delta: float) -> void:
if engine_running():
battery_charge = minf(battery_charge + delta * 0.03, 100.0)
else:
battery_charge = maxf(battery_charge - delta * 0.01, 0.0)


func engine_running() -> bool:
return fuel_liters > 0.0 and battery_charge > 5.0


func _update_lighting() -> void:
if not engine_running():
headlights_on = false
high_beam_on = false
fog_lights_on = false

reverse_lights_on = reverse_gear


func _update_wipers(delta: float) -> void:
if rain_intensity > 0.05:
wipers_on = true

if wipers_on:
wiper_speed = lerpf(0.5, 3.0, rain_intensity)
else:
wiper_speed = move_toward(wiper_speed, 0.0, delta * 3.0)


func simulate_step(delta: float) -> void:
if delta <= 0.0:
return

_update_brakes(delta)
_update_traction()
_update_suspension(delta)
_update_tires(delta)
_update_fuel(delta)
_update_engine_temperature(delta)
_update_battery(delta)
_update_lighting()
_update_wipers(delta)

systems_updated.emit(get_state())


func get_state() -> Dictionary:
return {
"brake_input": brake_input,
"brake_force": brake_force,
"parking_brake": parking_brake,
"air_pressure": air_pressure,
"abs_active": abs_active,
"traction_active": traction_active,
"suspension_compression": suspension_compression,
"tire_wear": tire_wear.duplicate(),
"tire_pressure": tire_pressure.duplicate(),
"fuel_liters": fuel_liters,
"fuel_consumption_rate": fuel_consumption_rate,
"engine_temperature": engine_temperature,
"coolant_level": coolant_level,
"oil_level": oil_level,
"battery_charge": battery_charge,
"headlights_on": headlights_on,
"high_beam_on": high_beam_on,
"fog_lights_on": fog_lights_on,
"left_indicator": left_indicator,
"right_indicator": right_indicator,
"hazard_lights": hazard_lights,
"brake_lights_on": brake_lights_on,
"reverse_lights_on": reverse_lights_on,
"wipers_on": wipers_on,
"wiper_speed": wiper_speed
}


func reset_systems() -> void:
brake_input = 0.0
brake_force = 0.0
parking_brake = false
air_pressure = air_pressure_max
abs_active = false
traction_active = false
wheel_slip = 0.0
suspension_load = 0.0
suspension_compression = 0.0
tire_wear = [0.0, 0.0, 0.0, 0.0]
tire_pressure = [100.0, 100.0, 100.0, 100.0]
fuel_liters = fuel_capacity
fuel_consumption_rate = 0.0
engine_temperature = 80.0
coolant_level = 100.0
oil_level = 100.0
battery_charge = 100.0
headlights_on = false
high_beam_on = false
fog_lights_on = false
left_indicator = false
right_indicator = false
hazard_lights = false
brake_lights_on = false
reverse_lights_on = false
wipers_on = false
rain_intensity = 0.0
wiper_speed = 0.0
throttle_input = 0.0
vehicle_speed = 0.0
reverse_gear = false
