extends SceneTree

const Interior = preload(
"res://scripts/features/interior/interior_systems.gd"
)


func _initialize() -> void:
var bus = Interior.new()

# 1. Reclining seat
bus.set_seat_recline(0, 25.0)
assert(bus.seat_recline[0] == 25.0)

# 2. Leg rest
bus.set_leg_rest(0, 45.0)
assert(bus.leg_rest[0] == 45.0)

# 3. Seat belt
bus.set_seat_belt(0, true)
assert(bus.seat_belts[0])

# 4. USB charging
bus.set_usb(0, true)
assert(bus.usb_powered[0])

# 5. Curtains
bus.set_curtain(0, 1.0)
assert(bus.curtains[0] == 1.0)

# 6. Reading light
bus.set_reading_light(0, true)
assert(bus.reading_lights[0])

# 7. Air conditioning
bus.set_ac(true)
assert(bus.ac_enabled)
assert(not bus.heater_enabled)

# 8. Heater
bus.set_heater(true)
assert(bus.heater_enabled)
assert(not bus.ac_enabled)

# 9. Ventilation
bus.set_ventilation(0.8)
assert(bus.ventilation_level == 0.8)

# 10. Luggage door
bus.set_luggage_door(true)
assert(bus.luggage_door_open)

# 11. Luggage loading
assert(bus.load_luggage(100.0))
assert(bus.luggage_load == 100.0)
assert(bus.unload_luggage(40.0))
assert(bus.luggage_load == 60.0)

# 12. Passenger display
bus.set_passenger_display("Dhaka", "Gazipur")
assert(bus.display_destination == "Dhaka")
assert(bus.display_next_stop == "Gazipur")

# 13. Stop request
bus.request_stop("Airport")
assert(bus.stop_requested)
assert(bus.requested_stop == "Airport")
bus.clear_stop_request()
assert(not bus.stop_requested)

# 14. Public announcement
assert(bus.make_announcement("Welcome aboard"))
assert(bus.last_announcement == "Welcome aboard")

# 15. Radio
bus.set_radio(true, "MH FM")
assert(bus.radio_enabled)
assert(bus.radio_station == "MH FM")

# 16. Cabin lighting
bus.set_cabin_lights(true)
assert(bus.cabin_lights)

# 17. Mirrors
bus.set_mirror_angles(10.0, -10.0)
assert(bus.left_mirror_angle == 10.0)
assert(bus.right_mirror_angle == -10.0)

# 18. Dashboard brightness
bus.set_dashboard_brightness(0.6)
assert(bus.dashboard_brightness == 0.6)

# 19. Passenger seating
assert(bus.board_passenger(1))
assert(bus.passenger_count == 1)
assert(not bus.board_passenger(1))
assert(bus.leave_passenger(1))
assert(bus.passenger_count == 0)

# 20. Cabin temperature
bus.set_target_temperature(18.0)
bus.simulate_step(2.0)
assert(bus.cabin_temperature < 24.0)

# State check
var state = bus.get_state()
assert(state.has("passenger_count"))
assert(state.has("cabin_temperature"))
assert(state.has("luggage_load"))

print("20 INTERIOR SYSTEMS TESTS: PASSED")
quit()
