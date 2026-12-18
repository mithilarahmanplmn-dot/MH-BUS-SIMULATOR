extends RefCounted
class_name MHInteriorSystems

signal interior_updated(state: Dictionary)
signal passenger_count_changed(count: int)

const SEAT_COUNT := 40

# 1. Reclining passenger seats
var seat_recline: Array[float] = []

# 2. Adjustable leg rests
var leg_rest: Array[float] = []

# 3. Seat belts
var seat_belts: Array[bool] = []

# 4. USB charging
var usb_enabled: bool = true
var usb_powered: Array[bool] = []

# 5. Window curtains
var curtains: Array[float] = []

# 6. Reading lights
var reading_lights: Array[bool] = []

# 7. Air conditioning
var ac_enabled: bool = false

# 8. Cabin heater
var heater_enabled: bool = false

# 9. Ventilation
var ventilation_level: float = 0.0

# 10. Automatic luggage compartment
var luggage_door_open: bool = false

# 11. Luggage capacity
var luggage_capacity: float = 500.0
var luggage_load: float = 0.0

# 12. Passenger information display
var display_enabled: bool = true
var display_destination: String = "Not Set"
var display_next_stop: String = "Not Set"

# 13. Passenger stop requests
var stop_requested: bool = false
var requested_stop: String = ""

# 14. Public address system
var pa_enabled: bool = true
var pa_volume: float = 0.7
var last_announcement: String = ""

# 15. Radio and entertainment
var radio_enabled: bool = false
var radio_volume: float = 0.5
var radio_station: String = "MH Radio"

# 16. Cabin lighting
var cabin_lights: bool = false

# 17. Adjustable mirrors
var left_mirror_angle: float = 0.0
var right_mirror_angle: float = 0.0

# 18. Dashboard brightness
var dashboard_brightness: float = 0.8

# 19. Seat occupancy
var seat_occupied: Array[bool] = []
var passenger_count: int = 0

# 20. Cabin temperature control
var cabin_temperature: float = 24.0
var target_temperature: float = 24.0


func _init() -> void:
for i in range(SEAT_COUNT):
seat_recline.append(0.0)
leg_rest.append(0.0)
seat_belts.append(false)
usb_powered.append(false)
curtains.append(0.0)
reading_lights.append(false)
seat_occupied.append(false)


func _valid_seat(index: int) -> bool:
return index >= 0 and index < SEAT_COUNT


# 1. Reclining seats: 0-30 degrees
func set_seat_recline(index: int, angle: float) -> void:
if _valid_seat(index):
seat_recline[index] = clampf(angle, 0.0, 30.0)


# 2. Leg rests: 0-60 degrees
func set_leg_rest(index: int, angle: float) -> void:
if _valid_seat(index):
leg_rest[index] = clampf(angle, 0.0, 60.0)


# 3. Seat belts
func set_seat_belt(index: int, fastened: bool) -> void:
if _valid_seat(index):
seat_belts[index] = fastened


# 4. USB charging
func set_usb(index: int, enabled: bool) -> void:
if _valid_seat(index):
usb_powered[index] = enabled and usb_enabled


# 5. Curtains: 0=open, 1=closed
func set_curtain(index: int, amount: float) -> void:
if _valid_seat(index):
curtains[index] = clampf(amount, 0.0, 1.0)


# 6. Reading lights
func set_reading_light(index: int, enabled: bool) -> void:
if _valid_seat(index):
reading_lights[index] = enabled


# 7. Air conditioning
func set_ac(enabled: bool) -> void:
ac_enabled = enabled
if enabled:
heater_enabled = false


# 8. Heater
func set_heater(enabled: bool) -> void:
heater_enabled = enabled
if enabled:
ac_enabled = false


# 9. Ventilation
func set_ventilation(level: float) -> void:
ventilation_level = clampf(level, 0.0, 1.0)


# 10. Luggage compartment door
func set_luggage_door(open: bool) -> void:
luggage_door_open = open


# 11. Luggage loading and unloading
func load_luggage(weight: float) -> bool:
if not luggage_door_open or weight <= 0.0:
return false

if luggage_load + weight > luggage_capacity:
return false

luggage_load += weight
return true


func unload_luggage(weight: float) -> bool:
if not luggage_door_open or weight <= 0.0:
return false

if weight > luggage_load:
return false

luggage_load -= weight
return true


# 12. Passenger information display
func set_passenger_display(
destination: String,
next_stop: String
) -> void:
display_destination = destination.strip_edges()
display_next_stop = next_stop.strip_edges()


# 13. Passenger stop request
func request_stop(stop_name: String) -> void:
var clean_name := stop_name.strip_edges()
if clean_name.is_empty():
return

stop_requested = true
requested_stop = clean_name


func clear_stop_request() -> void:
stop_requested = false
requested_stop = ""


# 14. Public address system
func set_pa_volume(value: float) -> void:
pa_volume = clampf(value, 0.0, 1.0)


func make_announcement(message: String) -> bool:
if not pa_enabled:
return false

var clean_message := message.strip_edges()
if clean_message.is_empty():
return false

last_announcement = clean_message
return true


# 15. Radio
func set_radio(enabled: bool, station: String = "") -> void:
radio_enabled = enabled

if not station.strip_edges().is_empty():
radio_station = station.strip_edges()


func set_radio_volume(value: float) -> void:
radio_volume = clampf(value, 0.0, 1.0)


# 16. Cabin lights
func set_cabin_lights(enabled: bool) -> void:
cabin_lights = enabled


# 17. Mirror adjustment
func set_mirror_angles(left: float, right: float) -> void:
left_mirror_angle = clampf(left, -30.0, 30.0)
right_mirror_angle = clampf(right, -30.0, 30.0)


# 18. Dashboard brightness
func set_dashboard_brightness(value: float) -> void:
dashboard_brightness = clampf(value, 0.05, 1.0)


# 19. Passenger seating
func board_passenger(index: int) -> bool:
if not _valid_seat(index):
return false

if seat_occupied[index]:
return false

seat_occupied[index] = true
passenger_count += 1
passenger_count_changed.emit(passenger_count)
return true


func leave_passenger(index: int) -> bool:
if not _valid_seat(index):
return false

if not seat_occupied[index]:
return false

seat_occupied[index] = false
seat_belts[index] = false
passenger_count = maxi(passenger_count - 1, 0)
passenger_count_changed.emit(passenger_count)
return true


# 20. Cabin temperature
func set_target_temperature(value: float) -> void:
target_temperature = clampf(value, 16.0, 30.0)


func simulate_step(delta: float) -> void:
if delta <= 0.0:
return

var temperature_rate := 0.15

if ac_enabled:
temperature_rate = 0.5
elif heater_enabled:
temperature_rate = 0.35
elif ventilation_level > 0.0:
temperature_rate = 0.1 + ventilation_level * 0.2

cabin_temperature = move_toward(
cabin_temperature,
target_temperature,
temperature_rate * delta
)

interior_updated.emit(get_state())


func get_state() -> Dictionary:
return {
"seat_recline": seat_recline.duplicate(),
"leg_rest": leg_rest.duplicate(),
"seat_belts": seat_belts.duplicate(),
"usb_powered": usb_powered.duplicate(),
"curtains": curtains.duplicate(),
"reading_lights": reading_lights.duplicate(),
"ac_enabled": ac_enabled,
"heater_enabled": heater_enabled,
"ventilation_level": ventilation_level,
"luggage_door_open": luggage_door_open,
"luggage_load": luggage_load,
"luggage_capacity": luggage_capacity,
"display_enabled": display_enabled,
"display_destination": display_destination,
"display_next_stop": display_next_stop,
"stop_requested": stop_requested,
"requested_stop": requested_stop,
"pa_enabled": pa_enabled,
"pa_volume": pa_volume,
"last_announcement": last_announcement,
"radio_enabled": radio_enabled,
"radio_volume": radio_volume,
"radio_station": radio_station,
"cabin_lights": cabin_lights,
"left_mirror_angle": left_mirror_angle,
"right_mirror_angle": right_mirror_angle,
"dashboard_brightness": dashboard_brightness,
"seat_occupied": seat_occupied.duplicate(),
"passenger_count": passenger_count,
"cabin_temperature": cabin_temperature,
"target_temperature": target_temperature
}


func reset_systems() -> void:
for i in range(SEAT_COUNT):
seat_recline[i] = 0.0
leg_rest[i] = 0.0
seat_belts[i] = false
usb_powered[i] = false
curtains[i] = 0.0
reading_lights[i] = false
seat_occupied[i] = false

passenger_count = 0
ac_enabled = false
heater_enabled = false
ventilation_level = 0.0
luggage_door_open = false
luggage_load = 0.0
stop_requested = false
requested_stop = ""
last_announcement = ""
radio_enabled = false
cabin_lights = false
cabin_temperature = 24.0
target_temperature = 24.0
