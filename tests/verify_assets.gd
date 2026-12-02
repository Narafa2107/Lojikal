extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(game.get_node("AreaDuduk").visible)
	assert(not game.get_node("Dapur").visible)
	assert(game.get_node("AreaDuduk/Landscape/DuniaLandscape").y_sort_enabled)
	for file in ["barista", "pelanggan_duduk", "pelanggan"]:
		var frames = load("res://assets/animations/" + file + ".tres") as SpriteFrames
		for animation in frames.get_animation_names():
			for i in frames.get_frame_count(animation):
				var texture = frames.get_frame_texture(animation, i)
				assert(texture.get_width() > 0 and texture.get_height() > 0)
	var seats = game.get_node("AreaDuduk/Landscape/JalurPelanggan")
	for table in range(1, 4):
		for seat in range(1, 5):
			assert(seats.has_node("Meja%dKursi%d" % [table, seat]))
	game.get_node("HUD/Navigasi/Dapur").pressed.emit()
	assert(game.get_node("Dapur").visible and not game.get_node("AreaDuduk").visible)
	game.get_node("HUD/Navigasi/AreaDuduk").pressed.emit()
	assert(game.get_node("AreaDuduk").visible and not game.get_node("Dapur").visible)
	print("PASS: landscape scenes, animation resources, 12 seat markers, depth sorting, navigation")
	if is_instance_valid(game):
		game.free()
	quit()
