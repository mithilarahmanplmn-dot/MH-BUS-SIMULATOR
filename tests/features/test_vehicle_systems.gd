extends SceneTree

const Systems = preload(
"res://scripts/features/vehicle/vehicle_systems.gd"
)


func _initialize() -> void:
var v = Systems.new()

# 1. Service brake
v.set_brake(1.0)
v.simulate_step(0.1)
assert(v.brake_force > 0.0)

# 2. Parking brake
v.set_parking_brake(true)
v.simulate_step(0.1)
assert(v.brake_force > 0.0)

# 3. Air brake pressure
assert(v.air_pressure <= v.air_pressure_max)

# 4. ABS
v.set_vehicle_speed(10.0)
v.set_brake(1.0)
v.simulate_step(0.1)
assert(v.abs_active)

# 5. Traction control
v.set_throttle(1.0)
v.set_wheel_slip(0.8)
v.simulate_step(0.1)
assert(v.traction_active)

# 6. Suspension
v.set_suspension_load(1.0)
v.simulate_step(1.0)
assert(v.suspension_compression > 0.0)

# 7. Tire wear
v.simulate_step(10.0)
assert(v.tire_wear.size() == 4)

# 8. Tire pressure
v.set_tire_pressure(0, 80.0)
assert(v.tire_pressure[0] == 80.0)

# 9. Fuel tank
v.refill_fuel(10.0)
assert(v.fuel_liters <= v.fuel_capacity)

# 10. Fuel consumption
var old_fuel = v.fuel_liters
v.simulate_step(60.0)
assert(v.fuel_liters < old_fuel)

# 11. Engine temperature
assert(v.engine_temperature >= 0.0)

# 12. Coolant
v.refill_coolant(10.0)
assert(v.coolant_level <= 100.0)

# 13. Engine oil
v.refill_oil(10.0)
assert(v.oil_level <= 100.0)

# 14. Battery
v.recharge_battery(10.0)
assert(v.battery_charge <= 100.0)

# 15. Headlights
v.set_headlights(true)
assert(v.headlights_on)

# 16. High beam
v.set_high_beam(true)
assert(v.high_beam_on)

# 17. Fog lights
v.set_fog_lights(true)
assert(v.fog_lights_on)

# 18. Indicators and hazards
v.set_left_indicator(true)
assert(v.left_indicator)
v.set_hazards(true)
assert(v.hazard_lights)

# 19. Brake and reverse lights
v.set_reverse_gear(true)
v.simulate_step(0.1)
assert(v.reverse_lights_on)

# 20. Rain wipers
v.set_rain_intensity(1.0)
v.simulate_step(0.1)
assert(v.wipers_on)
assert(v.wiper_speed > 0.0)

# State integrity
var state = v.get_state()
assert(state.has("fuel_liters"))
assert(state.has("air_pressure"))
assert(state.has("tire_wear"))

print("20 VEHICLE SYSTEMS TESTS: PASSED")
quit()
