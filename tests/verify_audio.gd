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


func _check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	for i in 3:
		await process_frame

	var state = game.simulation
	var audio = game.audio_manager
	state.arrival_countdown = INF
	state.patience_seconds = INF
	state.day_duration_seconds = INF

	# 1. Verify all 6 WAV streams are loaded and loop modes are configured
	var streams := [
		audio.BGM_CAFE,
		audio.AMB_DAPUR_KOPI,
		audio.AMB_AREA_DUDUK,
		audio.SFX_KASIR,
		audio.SFX_UI_CLICK,
		audio.SFX_TAP_DAPUR,
		audio.SFX_UPGRADE,
		audio.SFX_KOIN_TIP,
	]
	for s in streams:
		check(s != null and s is AudioStreamWAV and s.get_length() > 0.0, "AudioStreamWAV stream loaded with positive duration")

	check(audio.bgm_player != null and audio.bgm_player.playing, "BGMPlayer starts playing on launch")
	check(audio.BGM_CAFE.loop_mode == AudioStreamWAV.LOOP_FORWARD, "BGM WAV uses LOOP_FORWARD")
	check(audio.AMB_DAPUR_KOPI.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Dapur ambience WAV uses LOOP_FORWARD")
	check(audio.AMB_AREA_DUDUK.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Area Duduk ambience WAV uses LOOP_FORWARD")
	check(not audio.is_kitchen_ambience_active(), "Kitchen ambience starts inactive")
	check(audio.is_dining_ambience_active() and audio.dining_amb_player.playing, "Dining ambience starts active in AreaDuduk")

	# 2. Drink order: inactive in AreaDuduk, active in Dapur, tap SFX, cashier SFX on completion, tip does NOT fire cashier
	check(state.spawn_customer(), "Spawn customer ordering Americano")
	tick_until_phase(0, "coffee", 5.0)
	check(state.customers[0].phase == "coffee", "Customer reaches coffee phase")
	check(not audio.is_kitchen_ambience_active(), "Kitchen ambience stays inactive while in AreaDuduk")

	game._on_dapur_pressed()
	check(audio.is_kitchen_ambience_active() and audio.amb_player.playing, "Kitchen ambience activates when entering Dapur while brewing drink")
	check(not audio.is_dining_ambience_active(), "Dining ambience deactivates when switching to Dapur")

	var tap_before: int = int(audio.play_counts["tap"])
	check(state.tap_brew(), "Tap brew succeeds in coffee phase")
	check(int(audio.play_counts["tap"]) == tap_before + 1, "Tap brew plays Tap Dapur SFX")

	var cashier_before: int = int(audio.play_counts["cashier"])
	tick_until_phase(0, "to_seat", 8.0)
	check(int(audio.play_counts["cashier"]) == cashier_before + 1, "Completing drink order plays cashier SFX once")
	check(not audio.is_kitchen_ambience_active(), "Kitchen ambience deactivates after drink order finishes")

	# Wait until seated -> tip drops, claiming tip must NOT play cashier SFX
	tick_until_phase(0, "seated", 5.0)
	for i in 100:
		if state.pending_tips.has(0):
			break
		game._process(0.1)
	check(state.pending_tips.has(0), "Customer dropped a tip")
	var cashier_before_tip: int = int(audio.play_counts["cashier"])
	var coin_tip_before: int = int(audio.play_counts["coin_tip"])
	check(state.claim_tip(0) > 0, "Claim tip succeeds")
	check(int(audio.play_counts["coin_tip"]) == coin_tip_before + 1, "Claiming tip plays coin tip SFX once")
	check(int(audio.play_counts["cashier"]) == cashier_before_tip, "Claiming tip does NOT play cashier SFX")

	# Wait for customer to leave
	for i in 50:
		if state.customers.is_empty():
			break
		game._process(0.1)

	# 3. Upgrades trigger upgrade SFX, reset does NOT
	state._credit(2000)
	var upgrade_before: int = int(audio.play_counts["upgrade"])
	check(state.upgrade_menu("cookies_cokelat"), "Unlock Cookies Cokelat")
	check(state.upgrade_coffee_maker(), "Upgrade coffee maker")
	check(state.unlock_next_table(), "Unlock table 2")
	check(int(audio.play_counts["upgrade"]) == upgrade_before + 3, "Menu and facility upgrades play upgrade SFX")

	# 4. Food order in Dapur keeps coffee ambience inactive, still plays cashier SFX when finished
	game.get_node("HUD/Navigasi/Dapur").pressed.emit()
	state.menu_levels["americano"] = 0
	check(state.spawn_customer(), "Spawn customer ordering Cookies Cokelat")
	tick_until_phase(0, "coffee", 5.0)
	check(state.customers[0].menu_id == "cookies_cokelat", "Customer ordered food item")
	check(not audio.is_kitchen_ambience_active(), "Kitchen ambience stays inactive for food orders")
	var cashier_before_food: int = int(audio.play_counts["cashier"])
	tick_until_phase(0, "to_seat", 8.0)
	check(int(audio.play_counts["cashier"]) == cashier_before_food + 1, "Completing food order also plays cashier SFX")

	# 5. UI buttons trigger ui_click SFX, and programmatic reset does NOT trigger upgrade SFX
	var ui_before: int = int(audio.play_counts["ui_click"])
	var upgrade_before_reset: int = int(audio.play_counts["upgrade"])
	game.get_node("HUD/Navigasi/AreaDuduk").pressed.emit()
	game.get_node("HUD/Navigasi/Dapur").pressed.emit()
	game.get_node("HUD/MenuButton").pressed.emit()
	game.get_node("Dapur/Landscape/MenuDepanBoothLandscape/MenuBoardButton").pressed.emit()
	game.get_node("HUD/MenuOverlay/MenuUpgrade/Tabs/Makanan").pressed.emit()
	game.get_node("HUD/MenuOverlay/MenuUpgrade/Tutup").pressed.emit()
	game.get_node("HUD/SettingsButton").pressed.emit()
	check(game.get_node("HUD/SettingsOverlay").visible, "SettingsButton opens SettingsOverlay")
	game.get_node("HUD/SettingsOverlay/SettingsPanel/Tutup").pressed.emit()
	check(not game.get_node("HUD/SettingsOverlay").visible, "Settings Tutup closes SettingsOverlay")
	game._on_ulangi_pressed()
	check(int(audio.play_counts["ui_click"]) == ui_before + 8, "All 8 tested UI buttons play ui_click SFX")
	check(int(audio.play_counts["upgrade"]) == upgrade_before_reset, "Programmatic reset does NOT play upgrade SFX")

	# 6. Settings sliders adjust Music, SFX, and Ambience volumes independently
	game._on_area_duduk_pressed()
	check(audio.is_dining_ambience_active(), "Dining ambience reactivates in AreaDuduk")
	var rows: Node = game.get_node("HUD/SettingsOverlay/SettingsPanel/Rows")
	var music_slider: HSlider = rows.get_node("MusicRow/MusicSlider")
	var sfx_slider: HSlider = rows.get_node("SfxRow/SfxSlider")
	var amb_slider: HSlider = rows.get_node("AmbienceRow/AmbienceSlider")

	music_slider.value = 50.0
	sfx_slider.value = 0.0
	amb_slider.value = 50.0
	check(is_equal_approx(audio.music_volume, 0.5), "Music volume updated to 50%")
	check(is_equal_approx(audio.bgm_player.volume_db, audio.BGM_VOLUME_DB + linear_to_db(0.5)), "BGM player volume_db scales with Music slider")
	check(is_equal_approx(audio.sfx_volume, 0.0), "SFX volume updated to 0%")
	check(is_equal_approx(audio.ambience_volume, 0.5), "Ambience volume updated to 50%")
	check(is_equal_approx(audio.dining_amb_player.volume_db, audio.DINING_AMB_VOLUME_DB + linear_to_db(0.5)), "Dining ambience volume_db scales with Ambience slider")

	music_slider.value = 0.0
	amb_slider.value = 0.0
	sfx_slider.value = 100.0
	check(is_equal_approx(audio.bgm_player.volume_db, audio.MUTE_DB), "Music at 0% mutes BGM to -80 dB")
	check(is_equal_approx(audio.dining_amb_player.volume_db, audio.MUTE_DB), "Ambience at 0% mutes dining ambience to -80 dB")
	check(not audio.dining_amb_player.playing, "Muted dining ambience stops playing")
	check(is_equal_approx(audio.sfx_volume, 1.0), "SFX volume restored to 100%")

	# 7. Muted ambience must stay silent when switching views or brewing coffee
	state.day_paused = false
	state.menu_levels["americano"] = 1
	state.customers.clear()
	state.seat_owners.fill(0)
	state.active_order_id = -1
	check(state.spawn_customer(), "Spawn customer for muted ambience check")
	tick_until_phase(0, "coffee", 5.0)
	game._on_dapur_pressed()
	check(not audio.amb_player.playing and is_equal_approx(audio.amb_player.volume_db, audio.MUTE_DB), "Muted kitchen ambience does not play or leak above -80 dB")
	game._on_area_duduk_pressed()
	check(not audio.dining_amb_player.playing and is_equal_approx(audio.dining_amb_player.volume_db, audio.MUTE_DB), "Muted dining ambience does not play or leak on view switch")
	amb_slider.value = 100.0
	check(audio.dining_amb_player.playing, "Restoring ambience slider to 100% resumes dining ambience")

	# 8. Scroll-wheel / value_changed without drag_ended persists when Settings closes
	var temp_cfg := "user://test_audio_settings.cfg"
	if FileAccess.file_exists(temp_cfg):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_cfg))
	audio.settings_path = temp_cfg
	audio.persistence_enabled = true
	game.get_node("HUD/SettingsButton").pressed.emit()
	music_slider.value = 35.0
	sfx_slider.value = 60.0
	amb_slider.value = 45.0
	game.get_node("HUD/SettingsOverlay/SettingsPanel/Tutup").pressed.emit()
	check(FileAccess.file_exists(temp_cfg), "Closing Settings saves slider value_changed edits even without drag_ended")
	audio.music_volume = 1.0
	audio.sfx_volume = 1.0
	audio.ambience_volume = 1.0
	audio.load_settings()
	check(is_equal_approx(audio.music_volume, 0.35) and is_equal_approx(audio.sfx_volume, 0.60) and is_equal_approx(audio.ambience_volume, 0.45), "Reloaded audio settings match saved slider values")
	if FileAccess.file_exists(temp_cfg):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_cfg))

	music_slider.value = 100.0
	amb_slider.value = 100.0
	state.day_paused = true
	game._update_status()
	check(not audio.is_dining_ambience_active(), "Dining ambience pauses when day_paused is true")

	if not failed:
		print("PASS: all 7 WAV streams, loop modes, BGM, dining ambience, kitchen coffee ambience, cashier SFX, coin tip SFX, UI click SFX, tap SFX, upgrade SFX, settings sliders, mute leak fix, settings persist on close")
	if is_instance_valid(game):
		game.free()
	quit(1 if failed else 0)
