extends SceneTree

const SaveManagerScript = preload("res://scripts/save_manager.gd")
const TEMP_SAVE_PATH := "user://test_lojikal_save.json"

var failed := false


func _initialize() -> void:
	call_deferred("_check")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _check() -> void:
	SaveManagerScript.delete_save(TEMP_SAVE_PATH)

	# 1. Build rich progress in first game instance and save it
	var game1 = load("res://scenes/main.tscn").instantiate()
	root.add_child(game1)
	game1.set_process(false)
	game1.save_path = TEMP_SAVE_PATH
	game1.persistence_enabled = true
	for i in 3:
		await process_frame

	var s1 = game1.simulation
	s1._credit(25000)
	check(s1.upgrade_menu("americano") and s1.upgrade_menu("americano"), "Upgrade Americano to Lv. 3")
	check(s1.upgrade_menu("cookies_cokelat") and s1.upgrade_menu("cookies_cokelat"), "Unlock & upgrade Cookies Cokelat to Lv. 2")
	check(s1.upgrade_menu("cappuccino"), "Unlock Cappuccino Lv. 1")
	check(s1.upgrade_coffee_maker() and s1.upgrade_coffee_maker() and s1.upgrade_coffee_maker(), "Upgrade Coffee Maker to Lv. 4")
	check(s1.upgrade_microwave() and s1.upgrade_microwave(), "Upgrade Microwave to Lv. 3")
	check(s1.unlock_next_table() and s1.unlock_next_table(), "Unlock all 3 tables")
	check(s1.upgrade_tip() and s1.upgrade_tip(), "Upgrade Tip to Lv. 3")
	check(s1.upgrade_promo() and s1.upgrade_promo() and s1.upgrade_promo(), "Upgrade Promo to Lv. 4")
	check(s1.upgrade_comfort() and s1.upgrade_comfort() and s1.upgrade_comfort(), "Upgrade Comfort to Lv. 4")
	check(s1.upgrade_staff() and s1.upgrade_staff(), "Upgrade Staff to Lv. 2")
	s1.day_number = 4
	s1.pending_tips[0] = [2, 4]
	s1.pending_tips[5] = [6]
	s1.unpaid_operating_cost = 18
	game1._save_progress()

	check(SaveManagerScript.has_save(TEMP_SAVE_PATH), "Save file created on disk")
	var expected_coins: int = s1.coins
	var raw_file := FileAccess.open(TEMP_SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(raw_file.get_as_text()) if raw_file else null
	if raw_file:
		raw_file.close()
	check(parsed is Dictionary and int(parsed.get("version", 0)) == 1, "Saved JSON is a valid version 1 Dictionary")

	# Verify quitting while day_paused = true saves next day number (5)
	s1.day_paused = true
	check(int(s1.to_save_dict().get("day_number", 0)) == 5, "Paused day-end summary saves next day_number")
	s1.day_paused = false

	# 2. Load into a fresh second game instance and verify state + visuals
	var game2 = load("res://scenes/main.tscn").instantiate()
	root.add_child(game2)
	game2.set_process(false)
	game2.save_path = TEMP_SAVE_PATH
	game2.persistence_enabled = true
	for i in 3:
		await process_frame

	check(SaveManagerScript.load_game(game2.simulation, TEMP_SAVE_PATH), "Load saved progress into second instance")
	game2.get_node("HUD/CoinCounter").show_balance(game2.simulation.coins, false)
	game2._update_status()

	var s2 = game2.simulation
	check(s2.coins == expected_coins, "Loaded coins match saved coins")
	check(s2.day_number == 4, "Loaded day_number is 4")
	check(s2.unpaid_operating_cost == 18, "Loaded unpaid_operating_cost matches saved value")
	check(s2.pending_tips.has(0) and s2.pending_tips[0] == [2, 4] and s2.pending_tips.has(5) and s2.pending_tips[5] == [6], "Loaded pending_tips preserves stacked tips per seat")
	check(game2.tip_buttons.has(0) and game2.tip_buttons.has(5) and game2.tip_buttons.size() == 2, "Loaded pending_tips spawns TipCoin buttons")
	check(s2.menu_level("americano") == 3, "Loaded Americano Lv. 3")
	check(s2.menu_level("cookies_cokelat") == 2, "Loaded Cookies Cokelat Lv. 2")
	check(s2.menu_level("cappuccino") == 1, "Loaded Cappuccino Lv. 1")
	check(s2.unlocked_count() == 3, "Loaded unlocked menu count is 3")
	check(s2.coffee_maker_level == 4 and s2.microwave_level == 3, "Loaded Coffee Maker Lv. 4 & Microwave Lv. 3")
	check(s2.unlocked_tables == 3 and s2.tip_level == 3 and s2.promo_level == 4 and s2.comfort_level == 4 and s2.staff_level == 2, "Loaded all facility levels")
	check(is_equal_approx(s2.arrival_interval_min, 3.8) and is_equal_approx(s2.arrival_interval_max, 5.2), "Loaded Promo tier updates arrival intervals")
	check(is_equal_approx(s2.patience_seconds, 34.0), "Loaded Comfort tier updates patience_seconds")
	check(game2.get_node("HUD/MenuButton").text == "Menu (3/11)", "Loaded HUD MenuButton shows 3/11")
	check(game2.get_node("HUD/CoinCounter/JumlahCoin").text == str(expected_coins), "Loaded CoinCounter shows restored coins")
	check(game2.get_node("Dapur/Landscape/Konter_Landscape/MesinKopi").texture.atlas.resource_path.ends_with("coffeemaker4.png"), "Loaded kitchen coffee maker sprite Lv. 4")
	check(game2.get_node("Dapur/Landscape/Konter_Landscape/Microwave").texture.atlas.resource_path.ends_with("microwave3.png"), "Loaded kitchen microwave sprite Lv. 3")
	check(game2.get_node("Dapur/Landscape/Konter_Landscape/Etalase").texture.atlas.resource_path.ends_with("display_case.png"), "Loaded kitchen display case full")
	check(not game2.get_node("AreaDuduk/Landscape/TableLockBadge_2").visible, "Loaded Table 3 lock badge hidden")

	# 3. Verify 2-step Reset Progress button in Settings popup
	var settings_overlay: ColorRect = game2.get_node("HUD/SettingsOverlay")
	var reset_btn: Button = game2.get_node("HUD/SettingsOverlay/SettingsPanel/ResetProgressButton")
	game2.get_node("HUD/SettingsButton").pressed.emit()
	check(settings_overlay.visible and reset_btn.text == "Reset Progress", "Settings opens with disarmed Reset Progress button")

	# First click arms confirmation without wiping save
	reset_btn.pressed.emit()
	check(game2._reset_armed and reset_btn.text != "Reset Progress", "First click arms confirmation")
	check(s2.coins == expected_coins and SaveManagerScript.has_save(TEMP_SAVE_PATH), "First click does NOT wipe coins or save file")

	# Closing Settings disarms confirmation
	game2.get_node("HUD/SettingsOverlay/SettingsPanel/Tutup").pressed.emit()
	check(not settings_overlay.visible and not game2._reset_armed and reset_btn.text == "Reset Progress", "Closing Settings disarms reset button")

	# Re-open and click twice to wipe progress from zero
	game2.get_node("HUD/SettingsButton").pressed.emit()
	reset_btn.pressed.emit()
	reset_btn.pressed.emit()
	check(not settings_overlay.visible, "Confirmed reset closes SettingsOverlay")
	check(s2.coins == 0 and s2.day_number == 1, "Confirmed reset clears coins to 0 and day to 1")
	check(s2.unlocked_tables == 1 and s2.coffee_maker_level == 1 and s2.microwave_level == 1 and s2.staff_level == 0, "Confirmed reset restores starter facilities")
	check(s2.unlocked_count() == 1 and s2.menu_level("americano") == 1 and not s2.has_unlocked_food(), "Confirmed reset restores starter menu")
	check(not SaveManagerScript.has_save(TEMP_SAVE_PATH), "Confirmed reset deletes local save database file")

	SaveManagerScript.delete_save(TEMP_SAVE_PATH)
	if not failed:
		print("PASS: local JSON save/load persistence, derived stats/sprites sync, 2-step Reset Progress confirmation & wipe")
	if is_instance_valid(game1):
		game1.free()
	if is_instance_valid(game2):
		game2.free()
	quit(1 if failed else 0)
