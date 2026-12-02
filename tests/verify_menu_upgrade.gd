extends SceneTree

var game
var failed := false


func _initialize() -> void:
	call_deferred("_check")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func tick_until_phase(customer_idx: int, target_phase: String, max_seconds: float = 12.0) -> void:
	for i in range(roundi(max_seconds * 10)):
		if customer_idx < game.simulation.customers.size() and game.simulation.customers[customer_idx].phase == target_phase:
			return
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


func control_center(ctrl: Control) -> Vector2:
	return ctrl.get_global_transform_with_canvas() * (ctrl.size / 2.0)


func _check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	for i in 3:
		await process_frame

	var state = game.simulation
	state.arrival_countdown = INF
	state.patience_seconds = INF
	state.day_duration_seconds = INF
	var etalase_dining: Sprite2D = game.get_node("AreaDuduk/Landscape/BoothJauhLandscape/Etalase2")
	var etalase_kitchen: Sprite2D = game.get_node("Dapur/Landscape/Konter_Landscape/Etalase")

	# 1. Initial menu state & empty display cases
	check(state.unlocked_count() == 1 and state.menu_level("americano") == 1, "Starts with only Americano Lv. 1")
	check(state.menu_price("americano") == 20, "Americano Lv. 1 sells for 20 coins")
	check(state.menu_level("cookies_cokelat") == 0, "Other menus start locked")
	check(not state.has_unlocked_food(), "No food unlocked at start")
	check(etalase_dining.texture.atlas.resource_path.ends_with("etalaseKosong.png"), "Dining display case starts empty")
	check(etalase_kitchen.texture.atlas.resource_path.ends_with("etalaseKosong.png"), "Kitchen display case starts empty")
	check(game.get_node("HUD/MenuButton").text == "Menu (1/11)", "HUD menu button shows 1/11")

	# 2. First customer OrderBubble lifecycle:
	#    arriving/queue: hidden -> approaching/coffee: menu icon -> to_seat: hidden -> seated: happy mood -> leaving: hidden
	check(state.spawn_customer(), "Spawn first customer")
	game._update_views(0.0)
	check(state.customers[0].menu_id == "americano", "First customer orders Americano")
	var actor0: AnimatedSprite2D = game.views[0].actors[1]
	var bubble0: Panel = actor0.get_node("OrderBubble")
	var bubble_icon0: TextureRect = bubble0.get_node("Icon")
	check(not bubble0.visible, "OrderBubble hidden while arriving")

	tick_until_phase(0, "approaching", 5.0)
	check(state.customers[0].phase == "approaching" and bubble0.visible, "OrderBubble visible while approaching")
	check(bubble_icon0.texture == game._menu_icons["americano"], "OrderBubble shows menu icon while approaching")
	tick_until_phase(0, "coffee", 3.0)
	check(state.customers[0].phase == "coffee" and bubble0.visible, "OrderBubble visible during coffee")
	check(bubble_icon0.texture == game._menu_icons["americano"], "OrderBubble shows menu icon during coffee")
	check("Americano" in game.get_node("HUD/Keterangan").text, "HUD status shows menu name during coffee")
	tick_until_phase(0, "to_seat", 8.0)
	check(state.customers[0].phase == "to_seat" and not bubble0.visible, "OrderBubble hidden while walking to seat")
	check(state.coins == 20, "First Americano pays 20 coins")
	tick_until_phase(0, "seated", 5.0)
	check(state.customers[0].phase == "seated" and bubble0.visible, "OrderBubble visible while seated")
	check(bubble_icon0.texture == game._mood_textures["happy"], "OrderBubble shows happy mood icon while seated")
	tick_until_phase(0, "leaving", 10.0)
	check(state.customers[0].phase == "leaving" and not bubble0.visible, "OrderBubble hidden while leaving")
	for i in 40:
		if state.customers.is_empty():
			break
		game._process(0.1)
	check(state.customers.is_empty(), "Customer leaves cleanly")

	# 3. Upgrade rules, soft gating & Lv. 5 cap
	check(not state.upgrade_menu("americano"), "Cannot upgrade Americano with only 20 coins (needs 60)")
	state._credit(500) # 520 coins
	check(not state.upgrade_menu("cappuccino"), "Cannot unlock Cappuccino while Americano is Lv. 1")
	check(state.upgrade_menu("americano"), "Upgrading Americano from Lv. 1 -> 2 succeeds at 60 coins")
	check(state.coins == 460 and state.menu_level("americano") == 2, "Coins deducted (60) and level incremented")
	check(state.menu_price("americano") == 24, "Americano Lv. 2 price scales +20% to 24")
	check(game.get_node("HUD/CoinCounter/JumlahCoin").text == "460", "CoinCounter updates on spend")
	check(state.can_upgrade_menu("cappuccino"), "Cappuccino requirement met once Americano reaches Lv. 2")

	# Give enough coins to reach max level 5
	state._credit(3000)
	while state.menu_level("americano") < 5:
		check(state.upgrade_menu("americano"), "Upgrade towards Lv. 5 succeeds")
	check(not state.can_upgrade_menu("americano") and not state.upgrade_menu("americano"), "Cannot upgrade past Lv. 5")

	# 4. Popup UI open/close & 3 separated tabs (Minuman / Makanan / Fasilitas)
	var overlay: ColorRect = game.get_node("HUD/MenuOverlay")
	var popup: Control = game.get_node("HUD/MenuOverlay/MenuUpgrade")
	check(not overlay.visible, "Menu overlay starts hidden")

	await click(control_center(game.get_node("HUD/MenuButton")))
	check(overlay.visible, "Clicking HUD MenuButton opens popup")

	var tab_drink: Button = popup.get_node("Tabs/Minuman")
	var tab_food: Button = popup.get_node("Tabs/Makanan")
	var tab_facility: Button = popup.get_node("Tabs/Fasilitas")
	check(tab_drink.text == "Minuman (1/6)" and tab_food.text == "Makanan (0/5)" and tab_facility.text == "Fasilitas (0/25)", "All 3 category tabs show initial counts")
	for drink_id in ["americano", "cappuccino", "latte", "matcha", "red_velvet", "hazelnut_cokelat"]:
		check(popup.get_node("Daftar/Rows/" + drink_id).visible, "Drink row visible in Minuman tab: " + drink_id)
	for food_id in ["cookies_cokelat", "cookies_red_velvet", "cookies_marshmallow", "sourdough_cokelat", "sourdough_cranberry"]:
		check(not popup.get_node("Daftar/Rows/" + food_id).visible, "Food row hidden in Minuman tab: " + food_id)
	check(not popup.get_node("Daftar/Rows/facility_coffee_maker").visible, "Facility row hidden in Minuman tab")

	await click(control_center(tab_food))
	for drink_id in ["americano", "cappuccino", "latte", "matcha", "red_velvet", "hazelnut_cokelat"]:
		check(not popup.get_node("Daftar/Rows/" + drink_id).visible, "Drink row hidden in Makanan tab: " + drink_id)
	for food_id in ["cookies_cokelat", "cookies_red_velvet", "cookies_marshmallow", "sourdough_cokelat", "sourdough_cranberry"]:
		check(popup.get_node("Daftar/Rows/" + food_id).visible, "Food row visible in Makanan tab: " + food_id)

	var cookies_btn: Button = popup.get_node("Daftar/Rows/cookies_cokelat/Upgrade")
	var coins_before: int = state.coins
	await click(control_center(cookies_btn))
	check(state.menu_level("cookies_cokelat") == 1, "Clicking Upgrade unlocks Cookies Cokelat")
	check(state.coins == coins_before - 120, "Unlock deducts 120 coins")
	check(tab_food.text == "Makanan (1/5)", "Makanan tab updates to 1/5")
	check(state.has_unlocked_food(), "Food unlocked flag becomes true")
	check(etalase_dining.texture.atlas.resource_path.ends_with("display_case.png"), "Dining display case switches to full")
	check(etalase_kitchen.texture.atlas.resource_path.ends_with("display_case.png"), "Kitchen display case switches to full")
	check(game.get_node("HUD/MenuButton").text == "Menu (2/11)", "HUD menu button updates to 2/11")

	await click(control_center(tab_facility))
	for fac_id in ["facility_coffee_maker", "facility_microwave", "facility_tables", "facility_promo", "facility_tips", "facility_comfort", "facility_staff"]:
		check(popup.get_node("Daftar/Rows/" + fac_id).visible, "Facility row visible in Fasilitas tab: " + fac_id)
	check(not popup.get_node("Daftar/Rows/cookies_cokelat").visible, "Food rows hidden in Fasilitas tab")

	await click(control_center(tab_drink))
	check(popup.get_node("Daftar/Rows/americano").visible and not popup.get_node("Daftar/Rows/cookies_cokelat").visible, "Switching back to Minuman shows only drinks")

	# Outside click closes overlay
	await click(Vector2(50, 50))
	check(not overlay.visible, "Clicking outside popup closes overlay")

	# Open via Dapur MenuBoardButton
	await click(control_center(game.get_node("HUD/Navigasi/Dapur")))
	check(game.get_node("Dapur").visible, "Switched to Dapur")
	var board_btn: Button = game.get_node("Dapur/Landscape/MenuDepanBoothLandscape/MenuBoardButton")
	await click(control_center(board_btn))
	check(overlay.visible, "Clicking Dapur MenuBoardButton opens popup")
	await click(control_center(popup.get_node("Tutup")))
	check(not overlay.visible, "Clicking Tutup closes popup")

	# 5. Customers now order both unlocked menus (americano & cookies_cokelat)
	var seen_menus := {}
	for i in 24:
		state.spawn_customer()
		seen_menus[state.customers.back().menu_id] = true
		if seen_menus.size() == 2:
			break
		if state.reserved_count() == state.current_capacity():
			state.reset()
			state.arrival_countdown = INF
			state.patience_seconds = INF
			state.day_duration_seconds = INF
			state._credit(120)
			state.upgrade_menu("cookies_cokelat")
	check(seen_menus.has("americano") and seen_menus.has("cookies_cokelat"), "Unlocked food and drink are ordered by customers")

	# 6. Reset restores menus, empty display cases, and closes popup
	await click(control_center(game.get_node("HUD/MenuButton")))
	check(overlay.visible, "Popup open before programmatic reset")
	game._on_ulangi_pressed()
	check(not overlay.visible, "Reset closes menu popup")
	check(state.unlocked_count() == 1 and state.menu_level("americano") == 1, "Reset restores Americano Lv. 1")
	check(state.menu_level("cookies_cokelat") == 0 and not state.has_unlocked_food(), "Reset locks food again")
	check(etalase_dining.texture.atlas.resource_path.ends_with("etalaseKosong.png"), "Dining display case resets to empty")
	check(etalase_kitchen.texture.atlas.resource_path.ends_with("etalaseKosong.png"), "Kitchen display case resets to empty")
	check(game.get_node("HUD/MenuButton").text == "Menu (1/11)", "HUD menu button resets to 1/11")

	if not failed:
		print("PASS: bubble phases (menu order / hidden walk / happy mood), 3 separated tabs, soft gating, dynamic etalase, reset")
	if is_instance_valid(game):
		game.free()
	quit(1 if failed else 0)
