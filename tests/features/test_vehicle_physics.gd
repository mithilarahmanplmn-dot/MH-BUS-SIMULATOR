extends SceneTree

const VehiclePhysics = preload("res://scripts/features/vehicle/vehicle_physics.gd")


func _initialize() -> void:
    var vehicle = VehiclePhysics.new()

    # Forward acceleration
    vehicle.set_drive_direction(1)
    vehicle.set_controls(1.0, 0.0, 0.0)
    vehicle.simulate_step(1.0)
    assert(vehicle.get_speed_kmh() > 0.0)

    # Braking
    var previous_speed = vehicle.get_speed_kmh()
    vehicle.set_controls(0.0, 1.0, 0.0)
    vehicle.simulate_step(1.0)
    assert(vehicle.get_speed_kmh() < previous_speed)

    # Reverse
    vehicle.reset_physics()
    vehicle.set_drive_direction(-1)
    vehicle.set_controls(1.0, 0.0, 0.0)
    vehicle.simulate_step(1.0)
    assert(vehicle.get_speed_kmh() < 0.0)

    # Steering
    vehicle.set_controls(0.0, 0.0, 1.0)
    vehicle.simulate_step(1.0)
    assert(vehicle.steering_angle > 0.0)

    print("VEHICLE PHYSICS TESTS: PASSED")
    quit()
