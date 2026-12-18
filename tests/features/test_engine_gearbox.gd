extends SceneTree

const EngineGearbox = preload(
"res://scripts/features/vehicle/engine_gearbox.gd"
)


func _initialize() -> void:
var engine = EngineGearbox.new()

# Engine starts at idle.
assert(engine.engine_running)
assert(engine.engine_rpm == engine.idle_rpm)

# Throttle increases engine RPM.
engine.set_throttle(1.0)
engine.set_neutral()
engine.simulate_step(1.0)
assert(engine.engine_rpm > engine.idle_rpm)

# Engine produces torque.
assert(engine.get_torque_at_rpm(engine.engine_rpm) > 0.0)

# Manual gearbox.
engine.set_automatic(false)
engine.shift_up()
assert(engine.gear == 2)

engine.shift_down()
assert(engine.gear == 1)

# Neutral and reverse.
engine.set_neutral()
assert(engine.gear == 0)

engine.set_reverse()
assert(engine.gear == -1)

# Reverse must not engage while moving fast.
engine.set_vehicle_speed(10.0)
engine.set_neutral()
engine.set_reverse()
assert(engine.gear == 0)

# Engine stop and start.
engine.stop_engine()
assert(not engine.engine_running)
assert(engine.engine_rpm == 0.0)

engine.start_engine()
assert(engine.engine_running)

# State output.
var state = engine.get_state()
assert(state.has("rpm"))
assert(state.has("drive_force"))

print("ENGINE & GEARBOX TESTS: PASSED")
quit()
