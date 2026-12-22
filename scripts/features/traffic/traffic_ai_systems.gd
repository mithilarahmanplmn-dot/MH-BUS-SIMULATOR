extends RefCounted
class_name MHTrafficAISystems

signal vehicle_spawned(vehicle_id)
signal vehicle_removed(vehicle_id)
signal traffic_light_changed(light_id, state)
signal pedestrian_crossing_started(crossing_id)
signal emergency_vehicle_alert(vehicle_id)

var vehicles: Dictionary = {}
var traffic_lights: Dictionary = {}
var pedestrians: Dictionary = {}
var crosswalks: Dictionary = {}
var event_log: Array[String] = []
var next_vehicle_id: int = 1
var next_pedestrian_id: int = 1
var traffic_density: float = 0.5
var weather_factor: float = 1.0
var default_speed_limit: float = 60.0
var collision_warning_distance: float = 8.0
var emergency_priority: bool = true


func spawn_vehicle(kind: String = "car", lane: int = 0, speed: float = 30.0) -> int:
var allowed := ["car", "bus", "truck", "motorcycle", "ambulance", "fire_engine", "police"]
if not allowed.has(kind):
return -1

var vehicle_id := next_vehicle_id
next_vehicle_id += 1
vehicles[vehicle_id] = {
"kind": kind,
"lane": lane,
"speed": clampf(speed, 0.0, default_speed_limit),
"position": 0.0,
"target_speed": default_speed_limit,
"signal": "none",
"braking": false,
"damaged": false,
"parked": false,
"route": [],
"route_index": 0,
"following_distance": 15.0,
"emergency_mode": kind == "ambulance" or kind == "fire_engine" or kind == "police",
"siren": false,
"horn_cooldown": 0.0
}
vehicle_spawned.emit(vehicle_id)
return vehicle_id


func remove_vehicle(vehicle_id: int) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles.erase(vehicle_id)
vehicle_removed.emit(vehicle_id)
return true


func set_vehicle_route(vehicle_id: int, route: Array) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles[vehicle_id]["route"] = route.duplicate()
vehicles[vehicle_id]["route_index"] = 0
return true


func advance_vehicle_route(vehicle_id: int) -> String:
if not vehicles.has(vehicle_id):
return ""
var route: Array = vehicles[vehicle_id]["route"]
if route.is_empty():
return ""
var index := int(vehicles[vehicle_id]["route_index"])
index = (index + 1) % route.size()
vehicles[vehicle_id]["route_index"] = index
return str(route[index])


func set_speed_limit(limit_kmh: float) -> void:
default_speed_limit = clampf(limit_kmh, 10.0, 130.0)
for vehicle_id in vehicles:
vehicles[vehicle_id]["target_speed"] = minf(
float(vehicles[vehicle_id]["target_speed"]),
default_speed_limit
)


func set_weather_factor(factor: float) -> void:
weather_factor = clampf(factor, 0.2, 1.0)


func set_traffic_density(value: float) -> void:
traffic_density = clampf(value, 0.0, 1.0)


func set_vehicle_signal(vehicle_id: int, signal_type: String) -> bool:
if not vehicles.has(vehicle_id):
return false
if not ["none", "left", "right", "hazard"].has(signal_type):
return false
vehicles[vehicle_id]["signal"] = signal_type
return true


func set_vehicle_braking(vehicle_id: int, enabled: bool) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles[vehicle_id]["braking"] = enabled
if enabled:
vehicles[vehicle_id]["speed"] = maxf(0.0, float(vehicles[vehicle_id]["speed"]) - 5.0)
return true


func set_vehicle_parked(vehicle_id: int, enabled: bool) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles[vehicle_id]["parked"] = enabled
if enabled:
vehicles[vehicle_id]["speed"] = 0.0
return true


func change_lane(vehicle_id: int, new_lane: int, lane_is_clear: bool) -> bool:
if not vehicles.has(vehicle_id) or not lane_is_clear:
return false
vehicles[vehicle_id]["lane"] = new_lane
return true


func set_following_distance(vehicle_id: int, distance: float) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles[vehicle_id]["following_distance"] = clampf(distance, 3.0, 100.0)
return true


func update_vehicle_following(vehicle_id: int, lead_distance: float, lead_speed: float) -> bool:
if not vehicles.has(vehicle_id):
return false
var vehicle: Dictionary = vehicles[vehicle_id]
var safe_distance := float(vehicle["following_distance"])
if lead_distance < safe_distance:
vehicle["speed"] = minf(float(vehicle["speed"]), maxf(0.0, lead_speed))
vehicle["braking"] = true
return true
vehicle["braking"] = false
vehicle["speed"] = move_toward(
float(vehicle["speed"]),
minf(float(vehicle["target_speed"]), default_speed_limit * weather_factor),
2.0
)
return false


func get_collision_warning(vehicle_a: int, vehicle_b: int, distance: float) -> bool:
if not vehicles.has(vehicle_a) or not vehicles.has(vehicle_b):
return false
return distance <= collision_warning_distance


func register_traffic_light(light_id: String, initial_state: String = "red") -> bool:
if light_id.is_empty() or not ["red", "yellow", "green"].has(initial_state):
return false
traffic_lights[light_id] = {
"state": initial_state,
"timer": 0.0,
"durations": {"red": 15.0, "yellow": 3.0, "green": 12.0}
}
return true


func set_traffic_light(light_id: String, state: String) -> bool:
if not traffic_lights.has(light_id):
return false
if not ["red", "yellow", "green"].has(state):
return false
traffic_lights[light_id]["state"] = state
traffic_lights[light_id]["timer"] = 0.0
traffic_light_changed.emit(light_id, state)
return true


func cycle_traffic_light(light_id: String) -> String:
if not traffic_lights.has(light_id):
return ""
var current := str(traffic_lights[light_id]["state"])
var next_state := "green"
if current == "green":
next_state = "yellow"
elif current == "yellow":
next_state = "red"
set_traffic_light(light_id, next_state)
return next_state


func can_vehicle_proceed(light_id: String, vehicle_id: int) -> bool:
if not traffic_lights.has(light_id) or not vehicles.has(vehicle_id):
return false
var vehicle: Dictionary = vehicles[vehicle_id]
if emergency_priority and vehicle["emergency_mode"]:
return true
return traffic_lights[light_id]["state"] == "green"


func set_emergency_mode(vehicle_id: int, enabled: bool) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles[vehicle_id]["emergency_mode"] = enabled
vehicles[vehicle_id]["siren"] = enabled
if enabled:
emergency_vehicle_alert.emit(vehicle_id)
return true


func set_siren(vehicle_id: int, enabled: bool) -> bool:
if not vehicles.has(vehicle_id):
return false
if not vehicles[vehicle_id]["emergency_mode"] and enabled:
return false
vehicles[vehicle_id]["siren"] = enabled
return true


func report_police_signal(signal_type: String) -> String:
var allowed := ["stop", "go", "slow", "turn_left", "turn_right"]
if not allowed.has(signal_type):
return "invalid"
event_log.append("Police signal: " + signal_type)
return signal_type


func add_pedestrian(crossing_id: String, position: float = 0.0) -> int:
var pedestrian_id := next_pedestrian_id
next_pedestrian_id += 1
pedestrians[pedestrian_id] = {
"crossing": crossing_id,
"position": position,
"state": "waiting",
"safe": true
}
return pedestrian_id


func register_crosswalk(crossing_id: String) -> bool:
if crossing_id.is_empty():
return false
crosswalks[crossing_id] = {"active": false, "timer": 0.0}
return true


func start_pedestrian_crossing(crossing_id: String) -> bool:
if not crosswalks.has(crossing_id):
return false
crosswalks[crossing_id]["active"] = true
crosswalks[crossing_id]["timer"] = 0.0
for pid in pedestrians:
if pedestrians[pid]["crossing"] == crossing_id:
pedestrians[pid]["state"] = "crossing"
pedestrian_crossing_started.emit(crossing_id)
return true


func finish_pedestrian_crossing(crossing_id: String) -> bool:
if not crosswalks.has(crossing_id):
return false
crosswalks[crossing_id]["active"] = false
for pid in pedestrians:
if pedestrians[pid]["crossing"] == crossing_id:
pedestrians[pid]["state"] = "waiting"
return true


func should_vehicle_yield_to_pedestrians(crossing_id: String) -> bool:
return crosswalks.has(crossing_id) and bool(crosswalks[crossing_id]["active"])


func set_vehicle_damage(vehicle_id: int, damaged: bool) -> bool:
if not vehicles.has(vehicle_id):
return false
vehicles[vehicle_id]["damaged"] = damaged
return true


func get_traffic_report() -> Dictionary:
var emergency_count := 0
var parked_count := 0
for vehicle_id in vehicles:
var vehicle: Dictionary = vehicles[vehicle_id]
if vehicle["emergency_mode"]:
emergency_count += 1
if vehicle["parked"]:
parked_count += 1
return {
"vehicles": vehicles.size(),
"pedestrians": pedestrians.size(),
"traffic_lights": traffic_lights.size(),
"emergency_vehicles": emergency_count,
"parked_vehicles": parked_count,
"density": traffic_density
}


func simulate_step(delta: float) -> void:
if delta <= 0.0:
return
for light_id in traffic_lights:
var light: Dictionary = traffic_lights[light_id]
light["timer"] = float(light["timer"]) + delta
var state := str(light["state"])
var duration := float(light["durations"][state])
if float(light["timer"]) >= duration:
cycle_traffic_light(light_id)
for vehicle_id in vehicles:
var vehicle: Dictionary = vehicles[vehicle_id]
vehicle["horn_cooldown"] = maxf(0.0, float(vehicle["horn_cooldown"]) - delta)
if not vehicle["parked"] and not vehicle["braking"]:
var target := minf(float(vehicle["target_speed"]), default_speed_limit * weather_factor)
vehicle["speed"] = move_toward(float(vehicle["speed"]), target, delta * 2.0)
vehicle["position"] = float(vehicle["position"]) + float(vehicle["speed"]) * delta / 3.6


func get_vehicle_state(vehicle_id: int) -> Dictionary:
if not vehicles.has(vehicle_id):
return {}
return vehicles[vehicle_id].duplicate(true)


func reset_system() -> void:
vehicles.clear()
traffic_lights.clear()
pedestrians.clear()
crosswalks.clear()
event_log.clear()
next_vehicle_id = 1
next_pedestrian_id = 1
