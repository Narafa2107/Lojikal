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
	state.unlocked_tables = 3
	state.patience_seconds = INF
	state.day_duration_seconds = INF
	check(is_equal_approx(state.arrival_countdown, state.first_arrival_seconds), "First arrival uses quick first_arrival_seconds (2.5s)")
	var elapsed := 0.0
	for step in 60:
		elapsed += 0.05
		game._process(0.05)
		if state.next_id > 1:
			break
	check(state.next_id == 2 and elapsed <= 2.6, "First customer arrives within 2.6 seconds")

	var last_arrival := elapsed
	var seen_intervals = {}
	for arrival in 30:
		var next_id: int = state.next_id
		for step in 230:
			elapsed += 0.05
			game._process(0.05)
			if state.next_id > next_id:
				break
		check(state.next_id == next_id + 1, "One customer arrives automatically")
		var interval := elapsed - last_arrival
		check(interval >= 7.99 and interval <= 11.06, "Each interval stays between 8 and 11 seconds")
		seen_intervals[roundi(interval * 10)] = true
		last_arrival = elapsed
		check(game.views[0].actors.size() == game.views[1].actors.size(), "Both views share automatically arriving customers")
		game._on_dapur_pressed() if arrival % 2 == 0 else game._on_area_duduk_pressed()
	check(seen_intervals.size() > 1, "Arrival intervals vary")
	check(state.coins > 0 and not state.pending_tips.is_empty(), "Coffee payments, drinking and tips still run automatically")

	game._on_ulangi_pressed()
	state.unlocked_tables = 3
	state.patience_seconds = INF
	state.day_duration_seconds = INF
	check(state.next_id == 1 and state.customers.is_empty(), "Reset clears customers")
	check(is_equal_approx(state.arrival_countdown, state.first_arrival_seconds), "Reset schedules quick first arrival")
	state.arrival_seconds = 1000.0
	for i in 12:
		check(state.spawn_customer(), "Reserve all seats")
	for step in 600:
		game._process(0.05)
	check(state.next_id == 13 and state.reserved_count() == 12, "Full tables skip arrivals without overbooking")
	check(state.arrival_countdown > 0.0 and state.arrival_countdown <= 11.0, "Full tables continue to schedule fresh intervals")
	state.customers[0].phase = "seated"
	state.customers[0].progress = state.drinking_seconds - 0.01
	game._process(0.02)
	check(state.reserved_count() == 11, "Finished guest frees a seat")
	for step in 230:
		game._process(0.05)
		if state.next_id == 14:
			break
	check(state.next_id == 14 and state.reserved_count() == 12, "Automatic arrivals resume at the next interval when a seat is available")
	if not failed:
		print("PASS: quick first arrival, random 8–11 second arrivals, shared views, coffee and tips, reset, full tables, resume")
	if is_instance_valid(game):
		game.free()
	quit(1 if failed else 0)
