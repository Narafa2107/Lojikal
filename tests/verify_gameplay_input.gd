extends SceneTree
var game
var failed := false
func _initialize() -> void:
	call_deferred("_check")
func click(point: Vector2) -> void:
	point = root.get_final_transform() * point
	var motion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	Input.parse_input_event(motion)
	await process_frame
	for pressed in [true, false]:
		var e = InputEventMouseButton.new()
		e.position = point
		e.global_position = point
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(e)
		for i in 3:
			await process_frame
func touch(point: Vector2) -> void:
	point = root.get_final_transform() * point
	for down in [true, false]:
		var event = InputEventScreenTouch.new()
		event.index = 0
		event.position = point
		event.pressed = down
		Input.parse_input_event(event)
		for i in 3:
			await process_frame

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true
func _check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.simulation.drinking_seconds = 5.0
	game.simulation.patience_seconds = INF
	game.simulation.day_duration_seconds = INF
	game.simulation.coffee_maker_level = 3
	for i in 5:
		await process_frame
	await click(Vector2(1000, 540))
	check(game.simulation.customers.is_empty(), "Clicking the world does not spawn a customer")
	await click(Vector2(265, 605))
	check(game.get_node("Dapur").visible, "Navigation click switches to kitchen")
	check(game.simulation.customers.is_empty(), "Navigation click does not spawn a customer")
	await click(Vector2(1000, 540))
	await touch(Vector2(1000, 540))
	check(game.simulation.customers.is_empty(), "Kitchen click and touch do not spawn customers")
	while game.simulation.next_id < 3:
		game._process(0.1)
	game.simulation.arrival_countdown = INF
	var counter = game.get_node("HUD/CoinCounter")
	for i in 100:
		game._process(0.1)
		if game.simulation.coins == 20:
			break
	check(game.simulation.coins == 20 and counter.get_node("JumlahCoin").text == "20", "Coffee pays immediately in kitchen")
	var coffee_pulse: Tween = counter.pulse
	coffee_pulse.custom_step(0.08)
	check(counter.get_node("Icon").scale.x > 1.3, "Coffee reward enlarges the HUD coin")
	coffee_pulse.custom_step(0.2)
	check(counter.get_node("Icon").scale.is_equal_approx(Vector2.ONE), "HUD coin returns to original size")
	for i in 300:
		game._process(0.1)
		if game.tip_buttons.size() == 2:
			break
	check(game.simulation.coins == 40 and game.tip_buttons.size() == 2, "Two coffees paid, two tips waiting")
	await click(Vector2(80, 605))
	var next_id = game.simulation.next_id
	for slot in [0, 1]:
		var tip = game.tip_buttons[slot]
		var point: Vector2 = tip.get_global_transform_with_canvas() * (tip.size / 2)
		var amount: int = game.simulation.pending_tips[slot][0]
		var before: int = game.simulation.coins
		var last_pulse: Tween = counter.pulse
		if slot == 0:
			await click(point)
		else:
			await touch(point)
		check(game.simulation.coins == before + amount and not game.tip_buttons.has(slot), "Click or touch claims exactly one tip")
		check(game.simulation.next_id == next_id, "Claim does not spawn a customer")
		check(counter.pulse != last_pulse and counter.get_node("JumlahCoin").text == str(before + amount), "Claim refreshes the counter and pulses its coin")
	check(not game.has_node("HUD/Ulangi") and game.has_node("HUD/SettingsButton"), "HUD Ulangi removed and replaced with SettingsButton")
	var settings_btn: Control = game.get_node("HUD/SettingsButton")
	await click(settings_btn.get_global_transform_with_canvas() * (settings_btn.size / 2.0))
	check(game.get_node("HUD/SettingsOverlay").visible, "Clicking SettingsButton opens SettingsOverlay")
	check(game.simulation.next_id == next_id, "Clicking SettingsButton does not spawn a customer")
	var close_btn: Control = game.get_node("HUD/SettingsOverlay/SettingsPanel/Tutup")
	await click(close_btn.get_global_transform_with_canvas() * (close_btn.size / 2.0))
	check(not game.get_node("HUD/SettingsOverlay").visible, "Clicking Settings close button hides SettingsOverlay")
	game._on_ulangi_pressed()
	check(game.simulation.customers.is_empty(), "Reset clears all customers without spawning")
	check(game.simulation.coins == 0 and counter.get_node("Icon").scale == Vector2.ONE, "Reset cancels the coin pulse")
	if not failed:
		print("PASS: native input dispatch, automatic arrivals, world clicks ignored in both views, navigation excludes spawn, reset excludes spawn, mouse and touch tip claims, counter pulses")
	if is_instance_valid(game):
		game.free()
	quit(1 if failed else 0)
