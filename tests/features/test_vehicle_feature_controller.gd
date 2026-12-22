extends SceneTree

const Controller = preload("res://scripts/features/vehicle/vehicle_feature_controller.gd")


func _initialize() -> void:
    var vehicle = Controller.new()
    root.add_child(vehicle)
    await process_frame

    vehicle.set_driver_controls(1.0, 0.0, 0.0)
    vehicle._physics_process(0.5)
    assert(vehicle.physics.get_speed_kmh() > 0.0)

    vehicle.set_automatic_gearbox(false)
    vehicle.shift_up()
    assert(vehicle.engine.gear == 2)

    vehicle.set_parking_brake(true)
    vehicle._physics_process(0.1)
    assert(vehicle.systems.parking_brake)

    vehicle.set_rain_intensity(0.8)
    assert(vehicle.systems.wipers_on)

    vehicle.apply_collision_damage(25.0)
    assert(is_equal_approx(vehicle.damage_percent, 25.0))
    vehicle.repair_vehicle(10.0)
    assert(is_equal_approx(vehicle.damage_percent, 15.0))

    vehicle.set_air_suspension_height(1.2)
    assert(is_equal_approx(vehicle.suspension_height, 1.2))

    vehicle.refuel(10.0)
    assert(vehicle.systems.fuel_liters <= vehicle.systems.fuel_capacity)

    print("CODE 1 PACKAGE 01 TESTS: PASSED")
    quit()
