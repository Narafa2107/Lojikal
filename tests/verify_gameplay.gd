extends SceneTree

var game
var failed := false

func _initialize() -> void:
	call_deferred("_check")

func check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true

func tick(seconds: float) -> void:
	for i in range(roundi(seconds * 10)):
		game._process(0.1)

func add_customer() -> void:
	game.simulation.spawn_customer()
	game._update_views(0.0)

func _check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	var state = game.get_node("Simulation")
	state.arrival_countdown = INF
	state.unlocked_tables = 3
	state.coffee_maker_level = 3
	state.drinking_seconds = 5.0
	state.patience_seconds = INF
	state.day_duration_seconds = INF
	check(state.customers.is_empty(), "Game should start empty")
	check(game.views[0].barista.animation == &"idle", "Dining barista starts idle")
	add_customer()
	var walked_toward_counter := [false, false]
	for frame in 36:
		tick(0.1)
		for view_index in 2:
			var guest: AnimatedSprite2D = game.views[view_index].actors[1]
			if state.customers[0].phase == "approaching" and guest.animation == &"walk_back":
				walked_toward_counter[view_index] = true
	check(walked_toward_counter == [true, true], "Guests walk facing the counter in both views")
	check(state.coins == 0, "No payment before coffee finishes")
	check(state.customers[0].phase == "coffee", "First arrival reaches booth and orders coffee")
	for view in game.views:
		check(view.actors[1].animation == &"idle_back" and not view.actors[1].flip_h, "Guest faces the barista while coffee is made")
	check(game.views[0].barista.animation == &"make_drink", "Dining barista makes coffee")
	check(game.views[1].barista.animation == &"make_drink", "Kitchen barista shares the same order")
	var emulated = InputEventMouseButton.new()
	emulated.button_index = MOUSE_BUTTON_LEFT
	emulated.pressed = true
	emulated.device = -1
	root.push_input(emulated)
	check(state.customers.size() == 1, "Emulated touch mouse events do not double-spawn")
	add_customer()
	add_customer()
	check(state.customers[1].phase == "arriving" and state.customers[0].phase == "coffee", "Arrivals and coffee proceed in parallel")
	var progress: float = state.customers[0].progress
	game.get_node("HUD/Navigasi/Dapur").pressed.emit()
	tick(1.0)
	check(state.customers[0].progress > progress, "Switching view does not reset coffee")
	check(game.get_node("Dapur").visible and not game.get_node("AreaDuduk").visible, "Kitchen view switched")
	check(game.views[1].actors[1].animation == &"idle_back", "Guest still faces the barista after switching views")
	game.get_node("HUD/Navigasi/AreaDuduk").pressed.emit()
	var walked_forward := [false, false]
	var turned_toward_tables := [false, false]
	for frame in 38:
		tick(0.1)
		if state.customers[0].phase != "to_seat":
			continue
		for view_index in 2:
			var guest: AnimatedSprite2D = game.views[view_index].actors[1]
			if guest.animation == &"walk_front":
				walked_forward[view_index] = true
			if walked_forward[view_index] and guest.animation == &"walk_right" and guest.flip_h:
				turned_toward_tables[view_index] = true
	check(turned_toward_tables == [true, true], "Served guests face forward before turning toward tables in both views")
	check(state.coins == 20, "First completed coffee pays exactly once across both views")
	check(state.customers[0].phase == "to_seat", "Served customer walks to reserved seat")
	check(state.active_order_id == 2, "Next customer is served while previous walks to seat")
	for i in 9:
		add_customer()
	add_customer()
	check(state.customers.size() == 12, "Capacity is limited to 12 including incoming customers")
	var reservations = {}
	for customer in state.customers:
		var key = Vector2i(customer.table, customer.seat)
		check(not reservations.has(key), "Seats cannot be reserved twice")
		reservations[key] = true
	check(reservations.size() == 12, "Exactly 3 tables times 4 seats")
	var order_ids = []
	var seated_ids = {}
	var gap_passes := {"to_seat": {}, "leaving": {}}
	var dining_world: Node2D = game.views[0].world
	var table_bounds: Array[Rect2] = []
	for table_name in ["Meja8", "Meja7", "Meja6"]:
		var table: Sprite2D = dining_world.get_node(table_name)
		var bounds: Rect2 = table.transform * table.get_rect()
		# The rear seat row is visually behind the tabletop. Check the strip between rows.
		bounds.size.y = bounds.end.y - 605.0
		bounds.position.y = 605.0
		table_bounds.append(bounds)
	var crossed_table := false
	var wrong_depth := false
	for i in 700:
		game._process(0.1)
		var coffee_count = 0
		for customer in state.customers:
			if customer.phase in gap_passes:
				var walker: AnimatedSprite2D = game.views[0].actors[customer.id]
				for bounds in table_bounds:
					if bounds.has_point(walker.position):
						crossed_table = true
				if walker.position.y > 690.0 and walker.position.y < 805.0 and (
						(walker.position.x > table_bounds[0].end.x and walker.position.x < table_bounds[1].position.x)
						or (walker.position.x > table_bounds[1].end.x and walker.position.x < table_bounds[2].position.x)):
					gap_passes[customer.phase][customer.id] = true
					if walker.z_index != dining_world.get_node("Meja7").z_index:
						wrong_depth = true
			if customer.phase == "seated" and not seated_ids.has(customer.id):
				seated_ids[customer.id] = true
				var diner = game.views[0].actors[customer.id]
				check(diner.visible and diner.animation in [&"sit_front", &"sit_back"], "Guests sit in the dining view")
				check(not game.views[1].actors[customer.id].visible, "Seated guest has left kitchen view")
			if customer.phase == "coffee":
				coffee_count += 1
				if customer.id not in order_ids:
					order_ids.append(customer.id)
		check(coffee_count <= 1, "Single barista cannot prepare two coffees at once")
	check(not crossed_table, "Walking guests stay out of the table footprints")
	check(gap_passes.to_seat.size() == 12 and gap_passes.leaving.size() == 12, "Every seat is reached and cleared through a real gap between tables")
	check(dining_world.y_sort_enabled and not wrong_depth, "Guests and tables share the same depth layer in the gaps")
	check(order_ids == range(2, 13), "Coffee service stays FIFO for all queued customers")
	check(seated_ids.size() == 12, "Every customer reached a seat")
	check(state.active_order_id == -1 and state.customers.is_empty(), "All customers finished drinking and left")
	check(state.coins == 240 and state.pending_tips.size() == 12, "Only the twelve coffees have been credited")
	check(game.views[0].barista.animation == &"idle", "Barista returns idle")
	check(game.views[0].actors.is_empty() and game.views[1].actors.is_empty(), "Departed sprites removed in both views")
	check(state.reserved_count() == 0, "Unclaimed tips do not occupy seats")

	add_customer()
	check(state.customers[0].table == 0 and state.customers[0].seat == 0, "Reuse a seat with an unclaimed tip")
	for i in 150:
		game._process(0.1)
		if state.seated_count() == 1:
			break
	check(state.seated_count() == 1 and state.coins == 260, "Next guest paid for coffee and sat down")
	game._on_dapur_pressed()
	game._process(4.99)
	check(state.seated_count() == 1 and state.pending_tips[0].size() == 1, "Tip does not drop early")
	game._process(0.01)
	check(state.seated_count() == 0 and state.pending_tips[0].size() == 2, "A second tip drops at five seconds in either view")
	add_customer()
	check(state.reserved_count() == 1 and state.customers.back().table == 0 and state.customers.back().seat == 0, "A new guest may reserve a seat while its previous guest exits")
	check(game.tip_buttons.size() == 12 and not game.tip_buttons[0].is_visible_in_tree(), "Unclaimed tips stay at the tables while kitchen is visible")
	game._on_area_duduk_pressed()
	var expected_balance = state.coins
	for i in 2:
		var amount = state.claim_tip(0)
		check(amount == 2, "Happy guest tips 10% of 20 coins (2 coins)")
		expected_balance += amount
		check(state.coins == expected_balance, "Each click credits one tip")
	check(not game.tip_buttons.has(0) and state.claim_tip(0) == 0, "An empty tip cannot pay again")
	check(game.get_node("HUD/CoinCounter/JumlahCoin").text == str(expected_balance), "HUD shows both kinds of credit")
	game._on_ulangi_pressed()
	check(state.customers.is_empty() and game.views[0].actors.is_empty(), "Reset clears reservations and sprites")
	check(state.coins == 0 and state.pending_tips.is_empty() and game.tip_buttons.is_empty(), "Reset clears wallet and tips")
	add_customer()
	check(state.customers.size() == 1 and state.customers[0].id == 1, "New session works after reset")
	if not failed:
		print("PASS: customer lifecycle, touch deduplication, parallel states, shared views, FIFO service, capacity, unique seats, 5-second drinks, seat reuse, coffee payments, unclaimed tips, individual claims, reset")
	if is_instance_valid(game):
		game.free()
	quit(1 if failed else 0)
