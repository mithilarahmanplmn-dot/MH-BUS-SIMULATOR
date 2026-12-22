extends RefCounted
class_name MHPassengerAISystems

signal passenger_boarded(passenger_id)
signal passenger_left(passenger_id)
signal ticket_issued(passenger_id, amount)
signal stop_requested(stop_name)

var passengers: Dictionary = {}
var waiting_queue: Array[int] = []
var seat_occupants: Dictionary = {}
var tickets: Dictionary = {}
var announcements: Array[String] = []
var route_stops: Array[String] = []
var current_stop_index: int = 0
var next_id: int = 1
var total_fares: float = 0.0
var conductor_cash: float = 0.0
var max_seats: int = 40
var luggage_capacity: float = 1000.0
var luggage_loaded: float = 0.0
var stop_request: String = ""
var pa_enabled: bool = true
var ticket_counter_enabled: bool = true


func configure_route(stops: Array) -> void:
route_stops.clear()
for stop in stops:
route_stops.append(str(stop))
current_stop_index = 0


func create_passenger(name: String, destination: String, fare: float = 50.0, luggage: float = 0.0) -> int:
var passenger_id := next_id
next_id += 1
passengers[passenger_id] = {
"name": name,
"destination": destination,
"fare": maxf(fare, 0.0),
"luggage": maxf(luggage, 0.0),
"state": "waiting",
"seat": -1,
"mood": 75.0,
"patience": 100.0,
"talking": false,
"using_phone": false,
"sleeping": false,
"stop_requested": false,
"accessible": false,
"priority": false,
"paid": false,
"journey_progress": 0.0
}
waiting_queue.append(passenger_id)
return passenger_id


func set_accessibility(passenger_id: int, enabled: bool) -> bool:
if not passengers.has(passenger_id):
return false
passengers[passenger_id]["accessible"] = enabled
passengers[passenger_id]["priority"] = enabled
return true


func set_priority_boarding(passenger_id: int, enabled: bool) -> bool:
if not passengers.has(passenger_id):
return false
passengers[passenger_id]["priority"] = enabled
return true


func board_next_passenger(seat_id: int = -1) -> int:
if waiting_queue.is_empty():
return -1

var selected_index := 0
for i in range(waiting_queue.size()):
var pid: int = waiting_queue[i]
if passengers.has(pid) and passengers[pid]["priority"]:
selected_index = i
break

var passenger_id: int = waiting_queue[selected_index]
var passenger: Dictionary = passengers[passenger_id]

if seat_id < 0:
seat_id = _find_free_seat()
if seat_id < 0 or seat_id >= max_seats or seat_occupants.has(seat_id):
return -1

if luggage_loaded + float(passenger["luggage"]) > luggage_capacity:
return -1

waiting_queue.remove_at(selected_index)
seat_occupants[seat_id] = passenger_id
passenger["seat"] = seat_id
passenger["state"] = "onboard"
luggage_loaded += float(passenger["luggage"])
passenger_boarded.emit(passenger_id)
return passenger_id


func _find_free_seat() -> int:
for seat_id in range(max_seats):
if not seat_occupants.has(seat_id):
return seat_id
return -1


func issue_ticket(passenger_id: int, amount: float = -1.0) -> bool:
if not ticket_counter_enabled:
return false
if not passengers.has(passenger_id):
return false
var passenger: Dictionary = passengers[passenger_id]
if passenger["state"] != "onboard":
return false

var fare := float(passenger["fare"]) if amount < 0.0 else maxf(amount, 0.0)
tickets[passenger_id] = {
"amount": fare,
"destination": passenger["destination"],
"issued": true
}
passenger["paid"] = true
total_fares += fare
conductor_cash += fare
ticket_issued.emit(passenger_id, fare)
return true


func collect_fare(passenger_id: int) -> float:
if not passengers.has(passenger_id):
return 0.0
if passengers[passenger_id]["paid"]:
return 0.0
if not issue_ticket(passenger_id):
return 0.0
return float(tickets[passenger_id]["amount"])


func request_stop(passenger_id: int) -> bool:
if not passengers.has(passenger_id):
return false
if passengers[passenger_id]["state"] != "onboard":
return false
var destination := str(passengers[passenger_id]["destination"])
passengers[passenger_id]["stop_requested"] = true
stop_request = destination
stop_requested.emit(destination)
return true


func advance_to_next_stop() -> String:
if route_stops.is_empty():
return ""
current_stop_index = (current_stop_index + 1) % route_stops.size()
return route_stops[current_stop_index]


func get_current_stop() -> String:
if route_stops.is_empty():
return ""
return route_stops[current_stop_index]


func alight_passenger(passenger_id: int) -> bool:
if not passengers.has(passenger_id):
return false
var passenger: Dictionary = passengers[passenger_id]
if passenger["state"] != "onboard":
return false

var seat_id := int(passenger["seat"])
seat_occupants.erase(seat_id)
luggage_loaded = maxf(0.0, luggage_loaded - float(passenger["luggage"]))
passenger["state"] = "left"
passenger["seat"] = -1
passenger_left.emit(passenger_id)
return true


func alight_due_passengers() -> Array[int]:
var leaving: Array[int] = []
for pid in passengers:
var passenger: Dictionary = passengers[pid]
if passenger["state"] == "onboard":
if passenger["destination"] == get_current_stop():
leaving.append(pid)
for pid in leaving:
alight_passenger(pid)
return leaving


func set_mood(passenger_id: int, value: float) -> bool:
if not passengers.has(passenger_id):
return false
passengers[passenger_id]["mood"] = clampf(value, 0.0, 100.0)
return true


func update_patience(delta: float, waiting_rate: float = 2.0) -> void:
for pid in waiting_queue:
if passengers.has(pid):
var p: Dictionary = passengers[pid]
p["patience"] = maxf(0.0, float(p["patience"]) - waiting_rate * delta)
if float(p["patience"]) < 25.0:
p["mood"] = maxf(0.0, float(p["mood"]) - delta)


func set_passenger_activity(passenger_id: int, activity: String, enabled: bool) -> bool:
if not passengers.has(passenger_id):
return false
if passengers[passenger_id]["state"] != "onboard":
return false
if not ["talking", "using_phone", "sleeping"].has(activity):
return false
passengers[passenger_id][activity] = enabled
if activity == "sleeping" and enabled:
passengers[passenger_id]["talking"] = false
return true


func add_announcement(message: String) -> void:
if pa_enabled and not message.strip_edges().is_empty():
announcements.append(message)


func get_next_stop_announcement() -> String:
if route_stops.is_empty():
return "No route configured."
var next_index := (current_stop_index + 1) % route_stops.size()
return "Next stop: " + route_stops[next_index]


func set_ticket_counter(enabled: bool) -> void:
ticket_counter_enabled = enabled


func get_ticket_status(passenger_id: int) -> String:
if not passengers.has(passenger_id):
return "unknown"
return "paid" if passengers[passenger_id]["paid"] else "unpaid"


func get_occupancy() -> int:
return seat_occupants.size()


func get_available_seats() -> int:
return maxi(0, max_seats - seat_occupants.size())


func get_queue_count() -> int:
return waiting_queue.size()


func get_passenger_state(passenger_id: int) -> Dictionary:
if not passengers.has(passenger_id):
return {}
return passengers[passenger_id].duplicate(true)


func get_finance_report() -> Dictionary:
return {
"total_fares": total_fares,
"conductor_cash": conductor_cash,
"tickets_issued": tickets.size()
}


func reset_system() -> void:
passengers.clear()
waiting_queue.clear()
seat_occupants.clear()
tickets.clear()
announcements.clear()
luggage_loaded = 0.0
total_fares = 0.0
conductor_cash = 0.0
stop_request = ""
next_id = 1
current_stop_index = 0
