extends Node
class_name MHEngineGearbox

signal engine_updated(rpm, torque, gear, mode)
signal gear_changed(old_gear, new_gear)

const GEAR_RATIOS := [
0.0,
4.50, 2.70, 1.80, 1.35, 1.05,
0.85, 0.70, 0.58, 0.48, 0.40
]

@export var idle_rpm: float = 650.0
@export var max_rpm: float = 2400.0
@export var peak_torque: float = 1800.0
@export var final_drive: float = 3.7
@export var wheel_radius: float = 0.52
@export var automatic_upshift_rpm: float = 2100.0
@export var automatic_downshift_rpm: float = 950.0
@export var clutch_response: float = 2.5

var engine_rpm: float = 650.0
var engine_torque: float = 0.0
var gear: int = 1
var automatic_mode: bool = true
var clutch: float = 1.0
var clutch_input: float = 0.0
var throttle: float = 0.0
var engine_running: bool = true
var vehicle_speed_mps: float = 0.0
var shift_timer: float = 0.0


func set_throttle(value: float) -> void:
throttle = clampf(value, 0.0, 1.0)


func set_clutch(value: float) -> void:
clutch_input = clampf(value, 0.0, 1.0)


func set_vehicle_speed(speed_mps: float) -> void:
vehicle_speed_mps = speed_mps


func set_automatic(enabled: bool) -> void:
automatic_mode = enabled


func shift_up() -> void:
if automatic_mode:
return

if gear < 10:
_change_gear(gear + 1)


func shift_down() -> void:
if automatic_mode:
return

if gear > -1:
_change_gear(gear - 1)


func set_neutral() -> void:
_change_gear(0)


func set_reverse() -> void:
if absf(vehicle_speed_mps) < 0.5:
_change_gear(-1)


func start_engine() -> void:
engine_running = true
engine_rpm = idle_rpm


func stop_engine() -> void:
engine_running = false
engine_rpm = 0.0
engine_torque = 0.0


func _change_gear(new_gear: int) -> void:
var selected := clampi(new_gear, -1, 10)

if selected == gear:
return

if absf(vehicle_speed_mps) > 1.0:
if selected == -1 or gear == -1:
return

var old_gear := gear
gear = selected
shift_timer = 0.35
gear_changed.emit(old_gear, gear)


func get_gear_ratio() -> float:
if gear == -1:
return -4.0

if gear == 0:
return 0.0

return GEAR_RATIOS[gear]


func get_torque_at_rpm(rpm: float) -> float:
var normalized := clampf(rpm / max_rpm, 0.0, 1.0)

# Smooth diesel-engine torque curve.
var low_rpm_factor := lerpf(0.65, 1.0, minf(normalized * 2.0, 1.0))
var high_rpm_factor := lerpf(1.0, 0.72, maxf((normalized - 0.65) / 0.35, 0.0))

return peak_torque * low_rpm_factor * high_rpm_factor


func get_wheel_torque() -> float:
if not engine_running or gear == 0:
return 0.0

return engine_torque * absf(get_gear_ratio()) * final_drive * clutch


func get_drive_force() -> float:
if wheel_radius <= 0.0:
return 0.0

return get_wheel_torque() / wheel_radius


func _update_automatic_gear() -> void:
if not automatic_mode or shift_timer > 0.0:
return

if gear == -1:
return

if engine_rpm >= automatic_upshift_rpm and gear < 10:
_change_gear(gear + 1)
elif engine_rpm <= automatic_downshift_rpm and gear > 1:
_change_gear(gear - 1)


func simulate_step(delta: float) -> void:
if delta <= 0.0:
return

shift_timer = maxf(shift_timer - delta, 0.0)

clutch = move_toward(
clutch,
1.0 - clutch_input,
clutch_response * delta
)

if not engine_running:
engine_rpm = 0.0
engine_torque = 0.0
engine_updated.emit(engine_rpm, engine_torque, gear, automatic_mode)
return

var ratio := absf(get_gear_ratio())
var wheel_rpm := 0.0

if wheel_radius > 0.0:
wheel_rpm = absf(vehicle_speed_mps) * 60.0 / (TAU * wheel_radius)

var coupled_rpm := wheel_rpm * ratio * final_drive
var free_rpm := idle_rpm + throttle * (max_rpm - idle_rpm) * 0.85

if gear != 0 and clutch > 0.05:
var coupling := clutch * 0.8
var target_rpm := lerpf(free_rpm, maxf(coupled_rpm, idle_rpm), coupling)
engine_rpm = move_toward(engine_rpm, target_rpm, 1800.0 * delta)
else:
engine_rpm = move_toward(engine_rpm, free_rpm, 1200.0 * delta)

engine_rpm = clampf(engine_rpm, idle_rpm, max_rpm)
engine_torque = get_torque_at_rpm(engine_rpm) * throttle

_update_automatic_gear()

engine_updated.emit(
engine_rpm,
engine_torque,
gear,
automatic_mode
)


func _physics_process(delta: float) -> void:
simulate_step(delta)


func get_state() -> Dictionary:
return {
"rpm": engine_rpm,
"torque": engine_torque,
"gear": gear,
"gear_ratio": get_gear_ratio(),
"automatic": automatic_mode,
"clutch": clutch,
"running": engine_running,
"wheel_torque": get_wheel_torque(),
"drive_force": get_drive_force()
}


func reset_system() -> void:
engine_rpm = idle_rpm
engine_torque = 0.0
gear = 1
automatic_mode = true
clutch = 1.0
clutch_input = 0.0
throttle = 0.0
vehicle_speed_mps = 0.0
engine_running = true
shift_timer = 0.0
