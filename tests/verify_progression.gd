extends SceneTree

var game
var failed := false


func _initialize() -> void:
	call_deferred("_check")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func tick(seconds: float) -> void:
	for i in range(roundi(seconds * 10)):
		game._process(0.1)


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


func _check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	for i in 3:
		await process_frame

	var state = game.simulation
	state.arrival_countdown = INF
	var dining_maker: Sprite2D = game.get_node("AreaDuduk/Landscape/BoothJauhLandscape/MesinKopi2")
	var kitchen_maker: Sprite2D = game.get_node("Dapur/Landscape/Konter_Landscape/MesinKopi")
	var dining_mw: Sprite2D = game.get_node("AreaDuduk/Landscape/BoothJauhLandscape/Microwave2")
	var kitchen_mw: Sprite2D = game.get_node("Dapur/Landscape/Konter_Landscape/Microwave")
	var dining_world: Node2D = game.get_node("AreaDuduk/Landscape/DuniaLandscape")

	# 1. Initial bottleneck: 1 table (4 seats), coffeemaker1, microwave1, 8s drink
	check(state.unlocked_tables == 1 and state.current_capacity() == 4, "Starts with 1 unlocked table (4 seats)")
	check(state.coffee_maker_level == 1, "Starts with Coffee Maker Lv. 1")
	check(state.microwave_level == 1, "Starts with Microwave Lv. 1")
	check(is_equal_approx(state.drinking_seconds, 8.0), "Drinking duration starts at 8.0 seconds")
	check(dining_maker.texture.atlas.resource_path.ends_with("coffeemaker1.png"), "Dining starts with coffeemaker1.png")
	check(kitchen_maker.texture.atlas.resource_path.ends_with("coffeemaker1.png"), "Kitchen starts with coffeemaker1.png")
	check(dining_mw.texture.atlas.resource_path.ends_with("microwave1.png"), "Dining starts with microwave1.png")
	check(kitchen_mw.texture.atlas.resource_path.ends_with("microwave1.png"), "Kitchen starts with microwave1.png")
	check(dining_world.get_node("Meja8").modulate == Color.WHITE, "Table 1 is normal brightness")
	check(dining_world.get_node("Meja7").modulate.a < 0.5, "Table 2 is visually dimmed/locked")
	check(dining_world.get_node("Meja6").modulate.a < 0.5, "Table 3 is visually dimmed/locked")
	var dining_landscape: Node2D = game.get_node("AreaDuduk/Landscape")
	check(not dining_landscape.get_node("TableLockBadge_0").visible, "Table 1 lock badge starts hidden")
	check(dining_landscape.get_node("TableLockBadge_1").visible and dining_landscape.get_node("TableLockBadge_1/Icon").texture != null, "Table 2 shows padlock icon badge")
	check(dining_landscape.get_node("TableLockBadge_2").visible and dining_landscape.get_node("TableLockBadge_2/Icon").texture != null, "Table 3 shows padlock icon badge")
	for i in 4:
		check(state.spawn_customer(), "First 4 seats can be reserved")
	check(not state.spawn_customer(), "5th customer blocked when only 1 table (4 seats) is unlocked")

	# 2. Tap-to-brew in Dapur speeds up coffee without spawning customers
	game._on_dapur_pressed()
	check(not state.tap_brew(), "Tap-to-brew returns false while barista is not making coffee")
	while state.customers[0].phase != "coffee":
		tick(0.1)
	check(game.get_node("HUD/TapHint").visible, "TapHint visible in Dapur while brewing")
	var progress_before: float = state.customers[0].progress
	await click(Vector2(600, 360))
	check(state.customers[0].progress >= progress_before + 0.055, "Clicking Dapur screen boosts brew progress")
	for t in 20:
		if state.customers[0].phase != "coffee":
			break
		state.tap_brew()
	check(state.customers[0].phase == "to_seat" and state.coins == 20, "Repeated taps finish coffee early and pay")
	check(state.customers.size() == 4, "Tapping Dapur never spawns extra customers")

	# 3. Per-item brew durations & Coffee maker upgrade Lv. 1 -> 5 (-60% max, drink-only)
	check(is_equal_approx(state.order_brew_seconds("americano"), 6.0), "Lv.1 Americano takes 6.0s")
	check(is_equal_approx(state.order_brew_seconds("hazelnut_cokelat"), 13.5), "Lv.1 Hazelnut Cokelat takes 13.5s")
	check(is_equal_approx(state.order_brew_seconds("cookies_cokelat"), 6.5), "Lv.1 Cookies Cokelat takes 6.5s")
	check(is_equal_approx(state.order_brew_seconds("sourdough_cranberry"), 12.5), "Lv.1 Sourdough Cranberry takes 12.5s")
	var brew_lv1: float = state.order_brew_seconds("americano")
	state._credit(30000)
	var expected_maker_costs := [400, 1150, 2800, 6200]
	for target_lv in range(2, 6):
		check(state.coffee_maker_upgrade_cost() == expected_maker_costs[target_lv - 2], "Coffee maker Lv. %d cost matches tier" % target_lv)
		check(state.upgrade_coffee_maker(), "Upgrade coffee maker to Lv. %d" % target_lv)
		var expected_png := "coffeemaker%d.png" % target_lv
		check(dining_maker.texture.atlas.resource_path.ends_with(expected_png), "Dining uses " + expected_png)
		check(kitchen_maker.texture.atlas.resource_path.ends_with(expected_png), "Kitchen uses " + expected_png)
	check(not state.upgrade_coffee_maker(), "Coffee maker caps at Lv. 5")
	check(state.order_brew_seconds("americano") < brew_lv1, "Coffee maker Lv. 5 brews faster than Lv. 1")
	check(is_equal_approx(state.order_brew_seconds("americano"), 2.4), "Lv.5 reduces Americano by 60% to 2.4s")
	check(is_equal_approx(state.order_brew_seconds("hazelnut_cokelat"), 5.4), "Lv.5 reduces Hazelnut Cokelat by 60% to 5.4s")
	check(is_equal_approx(state.order_brew_seconds("cookies_cokelat"), 6.5), "Lv.5 Coffee Maker leaves Cookies Cokelat unchanged at 6.5s")
	check(is_equal_approx(state.order_brew_seconds("sourdough_cranberry"), 12.5), "Lv.5 Coffee Maker leaves Sourdough Cranberry unchanged at 12.5s")

	# 3b. Microwave upgrade Lv. 1 -> 5 swaps sprites & reduces food duration (-60% max, food-only)
	for target_lv in range(2, 6):
		check(state.microwave_upgrade_cost() == expected_maker_costs[target_lv - 2], "Microwave Lv. %d cost matches tier" % target_lv)
		check(state.upgrade_microwave(), "Upgrade microwave to Lv. %d" % target_lv)
		var expected_mw_png := "microwave%d.png" % target_lv
		check(dining_mw.texture.atlas.resource_path.ends_with(expected_mw_png), "Dining uses " + expected_mw_png)
		check(kitchen_mw.texture.atlas.resource_path.ends_with(expected_mw_png), "Kitchen uses " + expected_mw_png)
	check(not state.upgrade_microwave(), "Microwave caps at Lv. 5")
	check(is_equal_approx(state.order_brew_seconds("cookies_cokelat"), 2.6), "Lv.5 Microwave reduces Cookies Cokelat by 60% to 2.6s")
	check(is_equal_approx(state.order_brew_seconds("sourdough_cranberry"), 5.0), "Lv.5 Microwave reduces Sourdough Cranberry by 60% to 5.0s")
	check(is_equal_approx(state.order_brew_seconds("americano"), 2.4), "Lv.5 Microwave leaves Americano unchanged at 2.4s")

	# 4. Table expansion 1 -> 2 -> 3
	check(state.unlock_next_table(), "Unlock Table 2 (cost 350)")
	check(state.current_capacity() == 8 and dining_world.get_node("Meja7").modulate == Color.WHITE, "Table 2 unlocked & restored to normal tint")
	check(not dining_landscape.get_node("TableLockBadge_1").visible, "Table 2 lock badge hides once unlocked")
	check(state.unlock_next_table(), "Unlock Table 3 (cost 1200)")
	check(state.current_capacity() == 12 and dining_world.get_node("Meja6").modulate == Color.WHITE, "Table 3 unlocked & restored to normal tint")
	check(not dining_landscape.get_node("TableLockBadge_2").visible, "Table 3 lock badge hides once unlocked")
	check(not state.unlock_next_table(), "Max 3 tables")

	# 5. Soft gating sequential unlock
	check(not state.upgrade_menu("cappuccino"), "Cappuccino blocked while Americano is Lv. 1")
	check(state.upgrade_menu("americano"), "Upgrade Americano to Lv. 2")
	check(state.upgrade_menu("cappuccino"), "Cappuccino unlocks once Americano is Lv. 2")

	# 6. Patience & 3 moods + angry leave frees seat without payment
	game._on_ulangi_pressed()
	check(state.microwave_level == 1 and dining_mw.texture.atlas.resource_path.ends_with("microwave1.png") and kitchen_mw.texture.atlas.resource_path.ends_with("microwave1.png"), "Reset restores Microwave Lv. 1 sprites")
	state.arrival_countdown = INF
	state.day_duration_seconds = INF
	state.patience_seconds = 10.0
	check(state.spawn_customer(), "Spawn customer A")
	check(state.spawn_customer(), "Spawn customer B")
	game._update_views(0.0)
	while state.customers[0].phase != "coffee":
		tick(0.1)
	# Customer B is still in queue while A is in coffee; deplete B's patience to test neutral -> angry
	state.customers[1].phase = "queue"
	state.customers[1].patience = 3.5 # 35% -> neutral
	tick(0.1)
	check(state.customers[1].mood == "neutral", "Patience between 25% and 55% sets neutral mood")
	state.customers[1].patience = 0.05
	tick(0.2)
	check(state.customers[1].phase == "leaving_angry" and state.customers[1].mood == "angry", "Depleted queue patience triggers leaving_angry")
	check(state.day_stats.lost == 1, "Lost customer increments day_stats.lost")
	check(state.reserved_count() == 1, "Leaving angry customer immediately frees its seat")
	var b_bubble: Panel = game.views[0].actors[2].get_node("OrderBubble")
	check(b_bubble.visible and b_bubble.get_node("Icon").texture == game._mood_textures["angry"], "Angry mood bubble shown while leaving_angry")

	# 7. Soft closing: stop new arrivals at closing time, wait for remaining customers, then summary -> next day
	game._on_ulangi_pressed()
	state.arrival_countdown = 1.0
	state.day_duration_seconds = 20.0
	state.coffee_maker_level = 5
	state.drinking_seconds = 3.0
	check(state.spawn_customer(), "Spawn customer before closing time")
	tick(19.0)
	check(game.get_node("WorldModulate").color != Color.WHITE, "Evening/night modulates WorldModulate color")
	tick(1.5) # passes 20.0s while customers are still inside
	check(state.day_closing and not state.day_paused, "At closing time, cafe enters day_closing without hard-pausing active guests")
	check(not game.get_node("HUD/DaySummaryOverlay").visible, "DaySummaryOverlay waits while guests are still inside")
	check("Tutup" in game.get_node("HUD/Status").text, "HUD Status shows closing indicator")
	var id_at_closing: int = state.next_id
	state.arrival_countdown = 0.05
	tick(3.0)
	check(state.next_id == id_at_closing, "No new customers spawn after closing time")
	for step in 250:
		if state.day_paused:
			break
		game._process(0.1)
	check(state.customers.is_empty() and state.day_paused, "Day pauses and ends once all remaining customers have left")
	check(game.get_node("HUD/DaySummaryOverlay").visible, "DaySummaryOverlay appears after last customer leaves")
	var expected_cost: int = roundi(float(state.day_stats.order_income + state.day_stats.tip_income) * state.operating_cost_rate)
	check(state.day_stats.operating_cost == expected_cost, "Operating cost (15%) deducted after all closing guests finish")
	await click(game.get_node("HUD/DaySummaryOverlay/DaySummaryPanel/LanjutButton").get_global_transform_with_canvas() * Vector2(110, 22))
	check(not state.day_paused and not state.day_closing and state.day_number == 2, "Clicking LanjutButton starts Day 2 cleanly")
	check(not game.get_node("HUD/DaySummaryOverlay").visible, "DaySummaryOverlay hides on Day 2")
	check(game.get_node("WorldModulate").color == Color.WHITE, "Day 2 morning resets WorldModulate to white")

	# 8. Percentage tips + upgrade Lv. 1-5, Promo Lv. 1-5, Comfort Lv. 1-5, and Staff Auto-Tip Lv. 0-3
	game._on_ulangi_pressed()
	state.arrival_countdown = INF
	state.day_duration_seconds = INF
	check(state.calculate_tip("americano", "happy", 20) == 2, "Base tip (10%) for 20-coin Americano when happy is 2")
	check(state.calculate_tip("americano", "neutral", 20) == 1, "Base tip (5%) for 20-coin Americano when neutral is 1")
	check(state.calculate_tip("americano", "angry", 20) == 0, "Tip when angry is 0")

	state._credit(50000)
	for lv in range(2, 6):
		check(state.upgrade_tip(), "Upgrade tip to Lv. %d" % lv)
	check(not state.upgrade_tip(), "Tip caps at Lv. 5")
	check(state.calculate_tip("americano", "happy", 20) == 6, "Max Lv. 5 tip (30%) for 20-coin Americano is 6")

	check(is_equal_approx(state.arrival_interval_min, 8.0) and is_equal_approx(state.arrival_interval_max, 11.0), "Default arrival rate is 8-11s")
	for lv in range(2, 6):
		check(state.upgrade_promo(), "Upgrade promo to Lv. %d" % lv)
	check(not state.upgrade_promo(), "Promo caps at Lv. 5")
	check(is_equal_approx(state.arrival_interval_min, 2.6) and is_equal_approx(state.arrival_interval_max, 3.8), "Lv. 5 promo lowers arrival rate to 2.6-3.8s")

	check(is_equal_approx(state.patience_seconds, 18.0), "Default patience starts tight at 18s")
	var expected_comfort_costs := [320, 950, 2400, 5500]
	for idx in expected_comfort_costs.size():
		check(state.comfort_upgrade_cost() == expected_comfort_costs[idx], "Comfort cost matches tier")
		check(state.upgrade_comfort(), "Upgrade comfort")
	check(not state.upgrade_comfort(), "Comfort caps at Lv. 5")
	check(is_equal_approx(state.patience_seconds, 42.0), "Lv. 5 comfort raises patience to 42s")

	# Staff Auto-Tip
	game._on_ulangi_pressed()
	state.arrival_countdown = INF
	state.day_duration_seconds = INF
	state.pending_tips[0] = [5]
	state.tips_changed.emit(0)
	tick(7.0)
	check(state.pending_tips.has(0) and state.coins == 0, "With staff Lv. 0, tip is not auto-claimed")
	state._credit(450)
	check(state.upgrade_staff(), "Hire Staff Lv. 1 (cost 450)")
	check(state.coins == 0, "Hiring staff Lv. 1 deducts 450 coins")
	tick(6.1)
	check(not state.pending_tips.has(0) and state.coins == 5 and state.day_stats.tip_income == 5, "Staff Lv. 1 auto-claims tip after 6s")
	state._credit(5000)
	check(state.upgrade_staff() and state.upgrade_staff() and not state.upgrade_staff(), "Staff upgrades up to Lv. 3 max")

	# 9. SettingsOverlay freezes simulation without shifting day_number
	game._on_ulangi_pressed()
	state.arrival_countdown = 2.0
	state.day_duration_seconds = 30.0
	check(state.spawn_customer(), "Spawn customer before opening SettingsOverlay")
	tick(3.5) # customer reaches queue
	var day_before_settings: float = state.day_elapsed
	var countdown_before_settings: float = state.arrival_countdown
	var patience_before_settings: float = state.customers[0].patience
	game.get_node("HUD/SettingsButton").pressed.emit()
	check(game.get_node("HUD/SettingsOverlay").visible, "SettingsOverlay opens")
	tick(5.0)
	check(is_equal_approx(state.day_elapsed, day_before_settings), "SettingsOverlay freezes day_elapsed")
	check(is_equal_approx(state.arrival_countdown, countdown_before_settings), "SettingsOverlay freezes arrival_countdown")
	check(is_equal_approx(state.customers[0].patience, patience_before_settings), "SettingsOverlay freezes customer patience")
	check(int(state.to_save_dict().get("day_number", 0)) == 1, "SettingsOverlay pause does not advance saved day_number")
	game.get_node("HUD/SettingsOverlay/SettingsPanel/Tutup").pressed.emit()
	tick(1.0)
	check(state.day_elapsed > day_before_settings, "Closing SettingsOverlay resumes simulation")

	# 10. Operating cost exploit fix: spending all coins before closing carries unpaid debt to next earnings
	game._on_ulangi_pressed()
	state.arrival_countdown = INF
	state.day_duration_seconds = 15.0
	state.coffee_maker_level = 5
	state.drinking_seconds = 1.0
	check(state.spawn_customer(), "Spawn customer for operating debt test")
	tick(10.0) # order finishes and pays 20
	check(state.coins == 20, "Earned 20 coins from order")
	state.coins = 0 # simulate spending all coins before closing
	tick(6.0)
	check(state.day_paused and state.coins == 0, "Day ends cleanly with 0 coins when broke")
	check(state.day_stats.operating_cost == 3 and state.unpaid_operating_cost == 3, "Unpaid 15% operating cost (3) recorded as debt")
	state._credit(10)
	check(state.unpaid_operating_cost == 0 and state.coins == 7, "Next income settles unpaid operating cost first (10 - 3 = 7)")

	if not failed:
		print("PASS: initial bottleneck, tap-to-brew, coffee maker 1-5, table expansion 1-3, soft gating, patience & 3 moods, soft closing, pct tips, promo, comfort, staff, settings pause, operating debt")
	if is_instance_valid(game):
		game.free()
	quit(1 if failed else 0)
