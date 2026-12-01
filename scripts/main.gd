extends Node2D

const WALK_FRAMES = preload("res://assets/animations/pelanggan.tres")
const SIT_FRAMES = preload("res://assets/animations/pelanggan_duduk.tres")
const TIP_COIN = preload("res://scenes/tip_coin.tscn")
const COUNTER_EXIT_FRACTION := 0.1

@onready var simulation = $Simulation
var views: Array[Dictionary] = []
var tip_buttons: Dictionary[int, TextureButton] = {}


func _ready() -> void:
	# Keep the user's portrait layouts and sample sprites available in the editor.
	for path in ["AreaDuduk/Background", "AreaDuduk/BoothJauh", "AreaDuduk/Dunia",
			"Dapur/CashierMainBg", "Dapur/PapanMenu", "Dapur/Konter", "Dapur/Dunia"]:
		get_node(path).hide()
	var dining = $AreaDuduk/Landscape/DuniaLandscape
	for name in ["PelangganBelakang4", "PelangganDepan3", "PelangganJalan2"]:
		dining.get_node(name).hide()
		dining.get_node(name).set_process(false)
	dining.y_sort_enabled = true
	for child in dining.get_children():
		child.z_index = 0
	views = [
		{"dining": true, "world": dining, "actors": {},
			"markers": $AreaDuduk/Landscape/JalurPelanggan,
			"barista": $AreaDuduk/Landscape/BoothJauhLandscape/Barista2,
			"walk_scale": Vector2(0.7965609, 0.7965609), "queue_gap": 110.0},
		{"dining": false, "world": $Dapur/Landscape/Dunia_Landscape, "actors": {},
			"markers": $Dapur/Landscape/JalurPelanggan,
			"barista": $Dapur/Landscape/Konter_Landscape/Barista,
			"walk_scale": Vector2(1.2, 1.2), "queue_gap": 70.0}
	]
	simulation.coins_earned.connect($HUD/CoinCounter.show_balance)
	simulation.tips_changed.connect(_sync_tip)
	simulation.customer_left.connect(_remove_customer)
	$HUD/CoinCounter.show_balance(simulation.coins, false)
	_update_views(0.0)
	_update_status()


func _process(delta: float) -> void:
	simulation.advance(delta)
	_update_views(delta)
	_update_status()


func _point(view: Dictionary, name: String) -> Vector2:
	return view.world.to_local(view.markers.get_node(name).global_position)


func _dining_seat_path(view: Dictionary, customer: Dictionary, aisle_y: float) -> Array[Vector2]:
	var seat = _point(view, "Meja%dKursi%d" % [customer.table + 1, customer.seat + 1])
	var gap_x = _point(view, "Meja%dCelah" % [customer.table + 1]).x
	return [Vector2(gap_x, aisle_y), Vector2(gap_x, seat.y), seat]


func _path_point(points: Array[Vector2], progress: float) -> Vector2:
	var length = 0.0
	for i in range(points.size() - 1):
		length += points[i].distance_to(points[i + 1])
	var remaining = length * progress
	for i in range(points.size() - 1):
		var segment = points[i].distance_to(points[i + 1])
		if remaining <= segment:
			return points[i].lerp(points[i + 1], remaining / maxf(segment, 0.001))
		remaining -= segment
	return points.back()


func _new_actor(view: Dictionary, customer: Dictionary) -> AnimatedSprite2D:
	var actor = AnimatedSprite2D.new()
	actor.name = "Customer_%d" % customer.id
	actor.centered = false
	actor.sprite_frames = WALK_FRAMES
	actor.offset = Vector2(-105, -270)
	actor.scale = view.walk_scale
	actor.position = _point(view, "Masuk")
	view.world.add_child(actor)
	view.actors[customer.id] = actor
	return actor


func _remove_customer(id: int) -> void:
	for view in views:
		var actor: AnimatedSprite2D = view.actors.get(id)
		if actor:
			view.actors.erase(id)
			actor.hide()
			actor.queue_free()


func _sync_tip(slot: int) -> void:
	if not simulation.pending_tips.has(slot):
		var collected := tip_buttons[slot]
		tip_buttons.erase(slot)
		collected.hide()
		collected.queue_free()
		return
	if tip_buttons.has(slot):
		return
	var marker = views[0].markers.get_node("Meja%dKursi%d" % [int(slot / 4) + 1, slot % 4 + 1])
	var button: TextureButton = TIP_COIN.instantiate()
	marker.add_child(button)
	tip_buttons[slot] = button
	button.pressed.connect(simulation.claim_tip.bind(slot))
	button.show()
	var bob := button.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(button.get_node("Coin"), "position:y", 24.0, 0.45)
	bob.tween_property(button.get_node("Coin"), "position:y", 33.0, 0.45)


func _update_views(delta: float) -> void:
	for view in views:
		var making = simulation.active_order_id != -1 and simulation.customer_by_id(simulation.active_order_id).phase == "coffee"
		view.barista.play("make_drink" if making else "idle")
		for customer in simulation.customers:
			var actor = view.actors.get(customer.id)
			if actor == null:
				actor = _new_actor(view, customer)
			var previous: Vector2 = actor.position
			if actor.get_meta("phase", "") != customer.phase:
				actor.set_meta("phase", customer.phase)
				actor.set_meta("start", previous)
				if customer.phase == "leaving" and view.dining:
					actor.sprite_frames = WALK_FRAMES
					actor.scale = view.walk_scale
					actor.offset = Vector2(-105, -270)
			actor.visible = view.dining or customer.phase not in ["seated", "leaving"]
			if not actor.visible:
				continue
			if customer.phase == "seated":
				actor.sprite_frames = SIT_FRAMES
				actor.scale = Vector2.ONE * 0.279
				actor.offset = Vector2(-140, -530)
				actor.flip_h = false
				actor.position = _point(view, "Meja%dKursi%d" % [customer.table + 1, customer.seat + 1])
				actor.z_index = 0
				actor.play("sit_front" if customer.seat < 2 else "sit_back")
				continue
			actor.z_index = 30
			var booth = _point(view, "Booth")
			var counter_turn = Vector2(booth.x, _point(view, "Lorong").y)
			var queue = counter_turn + Vector2(view.queue_gap * simulation.queue_index(customer.id), 0)
			# The tail waits beyond the right edge until there is room in the visible queue.
			queue.x = minf(queue.x, _point(view, "Masuk").x)
			match customer.phase:
				"arriving":
					actor.position = _point(view, "Masuk").lerp(queue, customer.progress)
				"queue":
					actor.position = actor.position.move_toward(queue, 220.0 * delta)
				"approaching":
					var approach: Array[Vector2] = [actor.get_meta("start"), counter_turn, booth]
					actor.position = _path_point(approach, customer.progress)
				"coffee":
					actor.position = booth
					actor.flip_h = false
					actor.play("idle_back")
					continue
				"to_seat":
					if customer.progress < COUNTER_EXIT_FRACTION:
						actor.position = booth.lerp(counter_turn, customer.progress / COUNTER_EXIT_FRACTION)
						actor.flip_h = false
						actor.play("walk_front")
						continue
					var path: Array[Vector2] = [counter_turn]
					if view.dining:
						path.append_array(_dining_seat_path(view, customer, counter_turn.y))
					else:
						path.append(_point(view, "KeMeja"))
					actor.position = _path_point(path, inverse_lerp(COUNTER_EXIT_FRACTION, 1.0, customer.progress))
				"leaving":
					var path := _dining_seat_path(view, customer, counter_turn.y)
					path.reverse()
					var entrance := _point(view, "Masuk")
					path.append(Vector2(entrance.x, counter_turn.y))
					path.append(entrance)
					actor.position = _path_point(path, customer.progress)
			# Share the furniture's Y-sort layer once the guest enters the seating area.
			if view.dining and customer.phase in ["to_seat", "leaving"] and (
					actor.position.y < counter_turn.y and actor.position.x < counter_turn.x):
				actor.z_index = 0
			var movement: Vector2 = actor.position - previous
			if movement.length_squared() < 0.01:
				actor.flip_h = true
				actor.play("idle_right")
			elif absf(movement.y) > absf(movement.x):
				actor.flip_h = false
				actor.play("walk_front" if movement.y > 0 else "walk_back")
			else:
				actor.flip_h = movement.x < 0
				actor.play("walk_right")


func _update_status() -> void:
	$HUD/Status.text = "Pelanggan otomatis 5–7 dtk  |  Duduk %d/12  |  Kursi %d/12" % [simulation.seated_count(), simulation.reserved_count()]
	if simulation.reserved_count() == simulation.CAPACITY:
		$HUD/Status.text = "Semua kursi sudah dipesan. Tunggu pelanggan selesai minum."
	$HUD/Kopi.value = 0.0
	$HUD/Keterangan.text = "Barista siap"
	if simulation.active_order_id != -1:
		var active = simulation.customer_by_id(simulation.active_order_id)
		if active.phase == "coffee":
			$HUD/Keterangan.text = "Membuat kopi"
			$HUD/Kopi.value = active.progress * 100.0


func _on_area_duduk_pressed() -> void:
	$AreaDuduk.show()
	$Dapur.hide()
	$HUD/Navigasi/AreaDuduk.button_pressed = true
	$HUD/Navigasi/Dapur.button_pressed = false


func _on_dapur_pressed() -> void:
	$AreaDuduk.hide()
	$Dapur.show()
	$HUD/Navigasi/AreaDuduk.button_pressed = false
	$HUD/Navigasi/Dapur.button_pressed = true


func _on_ulangi_pressed() -> void:
	simulation.reset()
	for slot in tip_buttons.keys():
		_sync_tip(slot)
	$HUD/CoinCounter.show_balance(simulation.coins, false)
	for view in views:
		for actor in view.actors.values():
			actor.queue_free()
		view.actors.clear()
	_update_views(0.0)
	_update_status()
