extends SceneTree

var game
var failed := false

func _initialize() -> void:
	call_deferred("_check")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true

func _check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var state = game.simulation
	check(state.arrival_countdown >= 5.0 and state.arrival_countdown <= 7.0, "Initial arrival waits 5–7 seconds")
	var elapsed := 0.0
	var last_arrival := 0.0
	var seen_intervals = {}
	for arrival in 30:
		var next_id: int = state.next_id
		for step in 141:
			elapsed += 0.05
			game._process(0.05)
			if state.next_id > next_id:
				break
		check(state.next_id == next_id + 1, "One customer arrives automatically")
		var interval := elapsed - last_arrival
		check(interval >= 4.99 and interval <= 7.06, "Each interval stays between 5 and 7 seconds")
		seen_intervals[roundi(interval * 10)] = true
		last_arrival = elapsed
		check(game.views[0].actors.size() == game.views[1].actors.size(), "Both views share automatically arriving customers")
		game._on_dapur_pressed() if arrival % 2 == 0 else game._on_area_duduk_pressed()
	check(seen_intervals.size() > 1, "Arrival intervals vary")
	check(state.coins > 0 and not state.pending_tips.is_empty(), "Coffee payments, drinking and tips still run automatically")

	game._on_ulangi_pressed()
	check(state.next_id == 1 and state.customers.is_empty(), "Reset clears customers")
	check(state.arrival_countdown >= 5.0 and state.arrival_countdown <= 7.0, "Reset schedules a fresh interval")
	state.arrival_seconds = 1000.0
	for i in 12:
		check(state.spawn_customer(), "Reserve all seats")
	for step in 600:
		game._process(0.05)
	check(state.next_id == 13 and state.reserved_count() == 12, "Full tables skip arrivals without overbooking")
	check(state.arrival_countdown > 0.0 and state.arrival_countdown <= 7.0, "Full tables continue to schedule fresh intervals")
	state.customers[0].phase = "seated"
	state.customers[0].progress = state.drinking_seconds - 0.01
	game._process(0.02)
	check(state.reserved_count() == 11, "Finished guest frees a seat")
	for step in 141:
		game._process(0.05)
		if state.next_id == 14:
			break
	check(state.next_id == 14 and state.reserved_count() == 12, "Automatic arrivals resume at the next interval when a seat is available")
	if not failed:
		print("PASS: random 5–7 second arrivals, shared views, coffee and tips, reset, full tables, resume")
	quit(1 if failed else 0)
