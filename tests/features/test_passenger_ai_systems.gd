extends SceneTree

const PassengerAI = preload("res://scripts/features/passenger/passenger_ai_systems.gd")


func _initialize() -> void:
var system = PassengerAI.new()
system.configure_route(["Dhaka", "Comilla", "Chattogram"])

var p1 = system.create_passenger("Passenger 1", "Comilla", 100.0, 20.0)
var p2 = system.create_passenger("Passenger 2", "Chattogram", 150.0, 10.0)

assert(system.get_queue_count() == 2)
assert(system.set_accessibility(p1, true))
assert(system.get_passenger_state(p1)["priority"])

var boarded = system.board_next_passenger()
assert(boarded == p1)
assert(system.get_occupancy() == 1)
assert(system.get_available_seats() == 39)

assert(system.issue_ticket(p1))
assert(system.get_ticket_status(p1) == "paid")
assert(system.collect_fare(p1) == 0.0)
assert(system.request_stop(p1))
assert(system.stop_request == "Comilla")

assert(system.set_passenger_activity(p1, "using_phone", true))
assert(system.get_passenger_state(p1)["using_phone"])
assert(system.set_passenger_activity(p1, "sleeping", true))
assert(not system.get_passenger_state(p1)["talking"])

assert(system.set_mood(p1, 90.0))
system.update_patience(2.0)
system.add_announcement("Welcome aboard")
assert(system.announcements.size() == 1)
assert(system.get_next_stop_announcement() == "Next stop: Comilla")

assert(system.advance_to_next_stop() == "Comilla")
var leaving = system.alight_due_passengers()
assert(leaving.has(p1))
assert(system.get_occupancy() == 0)

var boarded2 = system.board_next_passenger()
assert(boarded2 == p2)
assert(system.collect_fare(p2) == 150.0)
assert(system.get_finance_report()["tickets_issued"] == 2)

system.set_ticket_counter(false)
assert(not system.ticket_counter_enabled)
assert(system.alight_passenger(p2))
assert(system.get_occupancy() == 0)

system.reset_system()
assert(system.get_queue_count() == 0)
assert(system.get_occupancy() == 0)

print("PASSENGER AI TESTS: PASSED")
quit()
