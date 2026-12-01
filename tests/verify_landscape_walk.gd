extends SceneTree

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	var area = load("res://scenes/area_duduk.tscn").instantiate()
	root.add_child(area)
	var walker = area.get_node("Landscape/DuniaLandscape/PelangganJalan2")
	var background = area.get_node("Landscape/BgLandscapeAreaDuduk")
	walker.set_process(false)
	var rect: Rect2 = background.get_rect()
	var ground_y: float = walker.position.y
	for scale_value in [0.68, 0.5, 1.0]:
		area.get_node("Landscape").scale = Vector2.ONE * scale_value
		for step in range(6):
			walker._process(100.0)
			for frame in range(walker.sprite_frames.get_frame_count("walk_right")):
				walker.frame = frame
				var texture = walker.sprite_frames.get_frame_texture("walk_right", frame)
				var body := Rect2(walker.offset, texture.get_size())
				for corner in [body.position, body.end, Vector2(body.position.x, body.end.y), Vector2(body.end.x, body.position.y)]:
					var point: Vector2 = background.to_local(walker.to_global(corner))
					if not rect.has_point(point):
						push_error("Walker outside landscape background: local X=" + str(walker.position.x))
						quit(1)
						return
			if not is_equal_approx(walker.position.y, ground_y):
				quit(1)
				return
	print("PASS: all walking frames stay inside landscape at both endpoints, repeated turns, and 3 group scales")
	quit()
