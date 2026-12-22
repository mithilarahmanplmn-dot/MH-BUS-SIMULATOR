extends SceneTree

const TrafficAI = preload("res://scripts/features/traffic/traffic_ai_systems.gd")


func _initialize() -> void:
var system = TrafficAI.new()

var car = system.spawn_vehicle("car", 1, 30.0)
var ambulance = system.spawn_vehicle("ambulance", 2, 40.0)
var police = system.spawn_vehicle("police", 0, 20.0)
assert(car > 0 and ambulance > 0 and police > 0)

assert(system.set_vehicle_route(car, ["Road A", "Road B"]))
assert(system.advance_vehicle_route(car) == "Road B")
assert(system.set_speed_limit(50.0))
system.set_weather_factor(0.7)
system.set_traffic_density(0.8)

assert(system.set_vehicle_signal(car, "left"))
assert(system.set_vehicle_braking(car, true))
assert(system.set_vehicle_parked(police, true))
assert(system.change_lane(car, 2, true))
assert(not system.change_lane(car, 3, false))
assert(system.set_following_distance(car, 20.0))
assert(system.update_vehicle_following(car, 5.0, 10.0))
assert(system.get_collision_warning(car, ambulance, 4.0))

assert(system.register_traffic_light("junction_1", "red"))
assert(not system.can_vehicle_proceed("junction_1", car))
assert(system.set_traffic_light("junction_1", "green"))
assert(system.can_vehicle_proceed("junction_1", car))
assert(system.cycle_traffic_light("junction_1") == "yellow")

assert(system.set_emergency_mode(ambulance, true))
assert(system.set_siren(ambulance, true))
assert(system.can_vehicle_proceed("junction_1", ambulance))
assert(system.report_police_signal("stop") == "stop")
assert(system.report_police_signal("invalid") == "invalid")

assert(system.register_crosswalk("cross_1"))
var pedestrian = system.add_pedestrian("cross_1")
assert(pedestrian > 0)
assert(system.start_pedestrian_crossing("cross_1"))
assert(system.should_vehicle_yield_to_pedestrians("cross_1"))
assert(system.finish_pedestrian_crossing("cross_1"))
assert(not system.should_vehicle_yield_to_pedestrians("cross_1"))

assert(system.set_vehicle_damage(car, true))
system.simulate_step(1.0)
assert(system.get_vehicle_state(car)["damaged"])

var report = system.get_traffic_report()
assert(report["vehicles"] == 3)
assert(report["pedestrians"] == 1)
assert(report["traffic_lights"] == 1)
assert(report["emergency_vehicles"] >= 1)
assert(report["parked_vehicles"] == 1)

assert(system.remove_vehicle(police))
assert(system.get_traffic_report()["vehicles"] == 2)

system.reset_system()
assert(system.get_traffic_report()["vehicles"] == 0)

print("TRAFFIC AI TESTS: PASSED")
quit()
