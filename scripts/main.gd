extends Node2D

const WALK_FRAMES = preload("res://assets/animations/pelanggan.tres")
const SIT_FRAMES = preload("res://assets/animations/pelanggan_duduk.tres")
const TIP_COIN = preload("res://scenes/tip_coin.tscn")
const DISPLAY_CASE_EMPTY = preload("res://assets/sprites/final/etalaseKosong.png")
const DISPLAY_CASE_FULL = preload("res://assets/sprites/final/display_case.png")
const GameStateScript = preload("res://scripts/game_state.gd")
const UIThemeScript = preload("res://scripts/ui_theme.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")
const COUNTER_EXIT_FRACTION := 0.1

const TABLE_NODE_GROUPS: Array[Array] = [
	["Meja8", "BangkuDepan10", "BangkuDepan11"],
	["Meja7", "BangkuDepan8", "BangkuDepan9"],
	["Meja6", "BangkuDepan6", "BangkuDepan7"],
]

@onready var simulation = $Simulation
@onready var audio_manager = $AudioManager
var views: Array[Dictionary] = []
var tip_buttons: Dictionary[int, TextureButton] = {}
var _etalase_empty_tex: AtlasTexture
var _etalase_full_tex: AtlasTexture
var _menu_icons: Dictionary = {}
var _maker_textures: Dictionary = {}
var _microwave_textures: Dictionary = {}
var _mood_textures: Dictionary = {}
var _bubble_style: StyleBoxFlat
var _table_lock_badges: Array[Control] = []
var _lamp_glows: Array[Sprite2D] = []
var _kitchen_maker_base_scale: Vector2 = Vector2.ONE
var _kitchen_microwave_base_scale: Vector2 = Vector2.ONE
var _brew_tween: Tween
var save_path: String = SaveManagerScript.DEFAULT_SAVE_PATH
var persistence_enabled: bool = true
var _reset_armed: bool = false
var _audio_settings_dirty: bool = false


func _ready() -> void:
	_etalase_empty_tex = _make_etalase_texture(DISPLAY_CASE_EMPTY)
	_etalase_full_tex = _make_etalase_texture(DISPLAY_CASE_FULL)
	for def in GameStateScript.MENU_CATALOG:
		_menu_icons[def.id] = GameStateScript.make_icon_texture(def)
	for tier in GameStateScript.COFFEE_MAKER_TIERS:
		_maker_textures[int(tier.level)] = _make_atlas_texture(load(tier.icon), tier.region)
	for tier in GameStateScript.MICROWAVE_TIERS:
		_microwave_textures[int(tier.level)] = _make_atlas_texture(load(tier.icon), tier.region)
	_mood_textures = {
		"happy": _make_mood_texture("happy"),
		"neutral": _make_mood_texture("neutral"),
		"angry": _make_mood_texture("angry"),
	}
	_bubble_style = _make_bubble_style()

	var dining = $AreaDuduk/Landscape/DuniaLandscape
	for child_name in ["PelangganBelakang4", "PelangganDepan3", "PelangganJalan2"]:
		dining.get_node(child_name).hide()
		dining.get_node(child_name).set_process(false)
	dining.y_sort_enabled = true
	for child in dining.get_children():
		child.z_index = 0

	_setup_table_lock_badges()
	_setup_lamp_glows()
	_setup_hud_theme()
	_kitchen_maker_base_scale = $Dapur/Landscape/Konter_Landscape/MesinKopi.scale
	_kitchen_microwave_base_scale = $Dapur/Landscape/Konter_Landscape/Microwave.scale

	views = [
		{"dining": true, "world": dining, "actors": {},
			"markers": $AreaDuduk/Landscape/JalurPelanggan,
			"barista": $AreaDuduk/Landscape/BoothJauhLandscape/Barista2,
			"walk_scale": Vector2(0.62, 0.62), "queue_gap": 110.0, "bubble_scale": 0.95},
		{"dining": false, "world": $Dapur/Landscape/Dunia_Landscape, "actors": {},
			"markers": $Dapur/Landscape/JalurPelanggan,
			"barista": $Dapur/Landscape/Konter_Landscape/Barista,
			"walk_scale": Vector2(1.2, 1.2), "queue_gap": 70.0, "bubble_scale": 1.0}
	]
	simulation.coins_earned.connect(_on_coins_earned)
	simulation.coins_spent.connect(func(total: int): $HUD/CoinCounter.show_balance(total, false))
	simulation.menus_changed.connect(_on_menus_changed)
	simulation.facilities_changed.connect(_sync_facilities)
	simulation.brew_tapped.connect(_on_brew_tapped)
	simulation.order_paid.connect(_on_order_paid)
	simulation.tip_dropped.connect(func(_slot: int, _amount: int): _save_progress())
	simulation.tip_claimed.connect(_on_tip_claimed)
	simulation.upgrade_purchased.connect(_on_upgrade_purchased)
	simulation.day_ended.connect(_on_day_ended)
	simulation.day_started.connect(_on_day_started)
	simulation.tips_changed.connect(_sync_tip)
	simulation.customer_left.connect(_remove_customer)
	$HUD/MenuOverlay/MenuUpgrade.bind(simulation)
	$HUD/MenuOverlay/MenuUpgrade.closed.connect(_close_menu_popup)
	$HUD/MenuOverlay.gui_input.connect(_on_menu_overlay_input)
	$HUD/SettingsOverlay.gui_input.connect(_on_settings_overlay_input)
	$HUD/SettingsOverlay/SettingsPanel/Tutup.pressed.connect(_close_settings_popup)
	$HUD/SettingsOverlay/SettingsPanel/ResetProgressButton.pressed.connect(_on_reset_progress_button_pressed)
	var rows := $HUD/SettingsOverlay/SettingsPanel/Rows
	rows.get_node("MusicRow/MusicSlider").value_changed.connect(_on_music_slider_changed)
	rows.get_node("SfxRow/SfxSlider").value_changed.connect(_on_sfx_slider_changed)
	rows.get_node("AmbienceRow/AmbienceSlider").value_changed.connect(_on_ambience_slider_changed)
	rows.get_node("MusicRow/MusicSlider").drag_ended.connect(func(_changed: bool): _flush_audio_settings())
	rows.get_node("SfxRow/SfxSlider").drag_ended.connect(_on_sfx_slider_drag_ended)
	rows.get_node("AmbienceRow/AmbienceSlider").drag_ended.connect(func(_changed: bool): _flush_audio_settings())
	_sync_settings_sliders()
	$Dapur/Landscape/MenuDepanBoothLandscape/MenuBoardButton.pressed.connect(_open_menu_popup)
	_connect_ui_button_sounds()
	persistence_enabled = DisplayServer.get_name() != "headless"
	if persistence_enabled:
		SaveManagerScript.load_game(simulation, save_path)
	$HUD/CoinCounter.show_balance(simulation.coins, false)
	_on_menus_changed()
	_sync_facilities()
	_update_lighting()
	_update_views(0.0)
	_update_status()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_flush_audio_settings()
		_save_progress()


func _make_atlas_texture(atlas_tex: Texture2D, region: Rect2) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = atlas_tex
	tex.region = region
	tex.filter_clip = true
	return tex


func _make_etalase_texture(atlas_tex: Texture2D) -> AtlasTexture:
	return _make_atlas_texture(atlas_tex, Rect2(313, 300, 687, 618))


func _make_bubble_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.94, 0.84, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.38, 0.25, 0.15, 1)
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	return sb


func _make_mood_texture(mood: String) -> ImageTexture:
	var palette := {
		".": Color(0, 0, 0, 0),
		"O": Color("#452414"),
		"Y": Color("#FFD449"),
		"L": Color("#FFF1A8"),
		"S": Color("#F0AE2C"),
		"P": Color("#F48C8C"),
		"N": Color("#F6DF87"),
		"M": Color("#DFBF58"),
		"R": Color("#F26D52"),
		"D": Color("#C94432"),
		"H": Color("#FFA084"),
	}
	var rows: Array[String] = []
	match mood:
		"neutral":
			rows = [
				".....OOOOOO.....",
				"...OONNNNNNOO...",
				"..ONNLLNNNNNNO..",
				".ONNLNNNNNNNNNO.",
				".ONNNNNNNNNNNNO.",
				"ONNNNNNNNNNNNNNO",
				"ONNNOONNNNOONNNO",
				"ONNNOONNNNOONNNO",
				"ONNNNNNNNNNNNNNO",
				"ONNNNNNNNNNNNNNO",
				"ONNNNOOOOOONNNNO",
				".ONNNNNNNNNNNNO.",
				".ONNNNNNNNNMMNO.",
				"..ONNNNNNMMMMO..",
				"...OONMMMMMOO...",
				".....OOOOOO.....",
			]
		"angry":
			rows = [
				".....OOOOOO.....",
				"...OORRRRRROO...",
				"..ORRHHHRRRRRO..",
				".ORRHHRRRRRRRRO.",
				".ORROORRRROORRO.",
				"ORRRRROOORRRRRRO",
				"ORRRROORROORRRRO",
				"ORRRROORROORRRRO",
				"ORRRRRRRRRRRRRRO",
				"ORRRRRRRRRRRRRRO",
				"ORRRRROOOORRRRRO",
				".ORRROORROORRRO.",
				".ORRRRRRRRRDDRO.",
				"..ORRRRRRDDDDO..",
				"...OORDDDDDOO...",
				".....OOOOOO.....",
			]
		_:
			rows = [
				".....OOOOOO.....",
				"...OOYYYYYYOO...",
				"..OYYLLYYYYYYO..",
				".OYYLYYYYYYYYYO.",
				".OYYYYYYYYYYYYO.",
				"OYYYYYYYYYYYYYYO",
				"OYYYOOYYYYOOYYYO",
				"OYYOYYOYYOYYOYYO",
				"OYYYYYYYYYYYYYYO",
				"OYYPPYYYYYYPPYYO",
				"OYYYYOYYYYOYYYYO",
				".OYYYYOOOOYYYYO.",
				".OYYYYYYYYYSSYO.",
				"..OYYYYYYSSSSO..",
				"...OOYSSSSSOO...",
				".....OOOOOO.....",
			]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		var row: String = rows[y]
		for x in range(16):
			img.set_pixel(x, y, palette[row.substr(x, 1)])
	return ImageTexture.create_from_image(img)


func _setup_table_lock_badges() -> void:
	_table_lock_badges.clear()
	var dining_landscape := $AreaDuduk/Landscape
	var slot_style := UIThemeScript.make_icon_slot()
	var lock_tex := UIThemeScript.icon_lock()
	for table_idx in range(GameStateScript.MAX_TABLES):
		var table_node: Sprite2D = $AreaDuduk/Landscape/DuniaLandscape.get_node(TABLE_NODE_GROUPS[table_idx][0])
		var badge := PanelContainer.new()
		badge.name = "TableLockBadge_%d" % table_idx
		badge.z_index = 20
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		badge.custom_minimum_size = Vector2(44, 44)
		badge.size = Vector2(44, 44)
		badge.position = table_node.position + Vector2(-22.0, -64.0)
		badge.add_theme_stylebox_override("panel", slot_style)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.texture = lock_tex
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(32, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(icon)
		badge.visible = false
		dining_landscape.add_child(badge)
		_table_lock_badges.append(badge)


func _setup_hud_theme() -> void:
	var hud_theme := UIThemeScript.create_theme()
	for child in $HUD.get_children():
		if child is Control and child.name != "MenuOverlay":
			child.theme = hud_theme
	$HUD/DaySummaryOverlay/DaySummaryPanel.theme = hud_theme
	$HUD/SettingsOverlay/SettingsPanel.theme = hud_theme

	$HUD/BrewPanel/IconSlot.add_theme_stylebox_override("panel", UIThemeScript.make_icon_slot())
	$HUD/Kopi.add_theme_stylebox_override("background", UIThemeScript.make_progress_bg())
	$HUD/Kopi.add_theme_stylebox_override("fill", UIThemeScript.make_progress_fill())
	$HUD/TapHint.add_theme_stylebox_override("panel", UIThemeScript.make_caramel_button())
	$HUD/TapHint/Row/TapIcon.texture = UIThemeScript.icon_tap()

	$HUD/SeatPill/SeatIcon.texture = UIThemeScript.icon_chair_light()
	$HUD/ClockPill/TimeIcon.texture = UIThemeScript.icon_sun()

	var settings_btn: Button = $HUD/SettingsButton
	settings_btn.icon = UIThemeScript.icon_gear()
	settings_btn.add_theme_stylebox_override("normal", UIThemeScript.make_espresso_button(false, false))
	settings_btn.add_theme_stylebox_override("hover", UIThemeScript.make_espresso_button(true, false))
	settings_btn.add_theme_stylebox_override("pressed", UIThemeScript.make_espresso_button(true, true))

	var settings := $HUD/SettingsOverlay/SettingsPanel
	settings.get_node("HeaderIconBox").add_theme_stylebox_override("panel", UIThemeScript.make_icon_slot())
	settings.get_node("HeaderIconBox/Icon").texture = UIThemeScript.icon_gear()
	settings.get_node("Card").add_theme_stylebox_override("panel", UIThemeScript.make_card_style())
	var settings_close: Button = settings.get_node("Tutup")
	settings_close.add_theme_stylebox_override("normal", UIThemeScript.make_green_button(false, false))
	settings_close.add_theme_stylebox_override("hover", UIThemeScript.make_green_button(true, false))
	settings_close.add_theme_stylebox_override("pressed", UIThemeScript.make_green_button(false, true))
	UIThemeScript.style_audio_slider(settings.get_node("Rows/MusicRow/MusicSlider"))
	UIThemeScript.style_audio_slider(settings.get_node("Rows/SfxRow/SfxSlider"))
	UIThemeScript.style_audio_slider(settings.get_node("Rows/AmbienceRow/AmbienceSlider"))
	var reset_progress_btn: Button = settings.get_node("ResetProgressButton")
	reset_progress_btn.icon = UIThemeScript.icon_reset()
	reset_progress_btn.add_theme_stylebox_override("normal", UIThemeScript.make_danger_button(false, false))
	reset_progress_btn.add_theme_stylebox_override("hover", UIThemeScript.make_danger_button(true, false))
	reset_progress_btn.add_theme_stylebox_override("pressed", UIThemeScript.make_danger_button(false, true))

	_style_nav_button($HUD/Navigasi/Dapur, UIThemeScript.icon_cup())
	_style_nav_button($HUD/Navigasi/AreaDuduk, UIThemeScript.icon_chair())
	_style_nav_button($HUD/MenuButton, UIThemeScript.icon_book())

	var summary := $HUD/DaySummaryOverlay/DaySummaryPanel
	summary.get_node("HeaderIconBox").add_theme_stylebox_override("panel", UIThemeScript.make_icon_slot())
	summary.get_node("HeaderIconBox/Icon").texture = UIThemeScript.icon_calendar()
	summary.get_node("Card").add_theme_stylebox_override("panel", UIThemeScript.make_card_style())
	var next_btn: Button = summary.get_node("LanjutButton")
	next_btn.add_theme_stylebox_override("normal", UIThemeScript.make_green_button(false, false))
	next_btn.add_theme_stylebox_override("hover", UIThemeScript.make_green_button(true, false))
	next_btn.add_theme_stylebox_override("pressed", UIThemeScript.make_green_button(true, true))


func _style_nav_button(btn: Button, icon_tex: Texture2D) -> void:
	btn.icon = icon_tex
	var nav_font := Color(0.23, 0.14, 0.08, 1)
	btn.add_theme_color_override("font_color", nav_font)
	btn.add_theme_color_override("font_hover_color", nav_font)
	btn.add_theme_color_override("font_pressed_color", nav_font)
	btn.add_theme_color_override("font_hover_pressed_color", nav_font)
	btn.add_theme_stylebox_override("normal", UIThemeScript.make_cream_button(false, false))
	btn.add_theme_stylebox_override("hover", UIThemeScript.make_cream_button(true, false))
	btn.add_theme_stylebox_override("pressed", UIThemeScript.make_caramel_button(false, true))


func _setup_lamp_glows() -> void:
	_lamp_glows.clear()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1.0, 0.78, 0.35, 0.75), Color(1.0, 0.65, 0.2, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var placements := [
		{"parent": $AreaDuduk/Landscape/BoothJauhLandscape, "pos": Vector2(1708, 440), "scale": 2.4},
		{"parent": $AreaDuduk/Landscape/BoothJauhLandscape, "pos": Vector2(1826, 440), "scale": 2.4},
		{"parent": $Dapur/Landscape/Konter_Landscape, "pos": Vector2(1505, 360), "scale": 3.4},
		{"parent": $Dapur/Landscape/Konter_Landscape, "pos": Vector2(1725, 360), "scale": 3.4},
	]
	for item in placements:
		var glow := Sprite2D.new()
		glow.texture = tex
		glow.material = mat
		glow.z_index = 25
		glow.position = item.pos
		glow.scale = Vector2.ONE * float(item.scale)
		glow.modulate = Color(1, 1, 1, 0.0)
		item.parent.add_child(glow)
		_lamp_glows.append(glow)


func _is_settings_paused() -> bool:
	return $HUD/SettingsOverlay.visible


func _set_world_animations_paused(paused: bool) -> void:
	for view in views:
		if is_instance_valid(view.barista):
			if paused:
				view.barista.pause()
			else:
				view.barista.play()
		for actor in view.actors.values():
			if is_instance_valid(actor):
				if paused:
					actor.pause()
				else:
					actor.play()


func _process(delta: float) -> void:
	if _is_settings_paused():
		_update_kitchen_ambience()
		return
	simulation.advance(delta)
	_update_lighting()
	_update_views(delta)
	_update_status()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if $HUD/SettingsOverlay.visible:
			_close_settings_popup()
			get_viewport().set_input_as_handled()
			return
		if $HUD/MenuOverlay.visible:
			_close_menu_popup()
			get_viewport().set_input_as_handled()
			return
	if $Dapur.visible and not $HUD/MenuOverlay.visible and not $HUD/SettingsOverlay.visible and not $HUD/DaySummaryOverlay.visible and not simulation.day_paused:
		var is_mouse_tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1
		var is_touch_tap: bool = event is InputEventScreenTouch and event.pressed
		if is_mouse_tap or is_touch_tap:
			if simulation.tap_brew():
				get_viewport().set_input_as_handled()


func _point(view: Dictionary, marker_name: String) -> Vector2:
	return view.world.to_local(view.markers.get_node(marker_name).global_position)


func _dining_seat_path(view: Dictionary, customer: Dictionary, aisle_y: float) -> Array[Vector2]:
	var seat = _point(view, "Meja%dKursi%d" % [customer.table + 1, customer.seat + 1])
	var gap_x = _point(view, "Meja%dCelah" % [customer.table + 1]).x
	var approach_y := 582.0 if customer.seat < 2 else 702.0
	return [Vector2(gap_x, aisle_y), Vector2(gap_x, approach_y), Vector2(seat.x, approach_y), seat]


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

	var bubble := Panel.new()
	bubble.name = "OrderBubble"
	bubble.z_index = 40
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.size = Vector2(56, 56)
	bubble.visible = false
	bubble.add_theme_stylebox_override("panel", _bubble_style)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.offset_left = 6.0
	icon.offset_top = 6.0
	icon.offset_right = 50.0
	icon.offset_bottom = 50.0
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _menu_icons.get(customer.get("menu_id", GameStateScript.STARTING_MENU_ID))
	bubble.add_child(icon)
	actor.add_child(bubble)

	var patience_bar := ColorRect.new()
	patience_bar.name = "PatienceBar"
	patience_bar.z_index = 41
	patience_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patience_bar.size = Vector2(44, 6)
	patience_bar.color = Color(0.16, 0.10, 0.06, 0.85)
	patience_bar.visible = false

	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.position = Vector2(1, 1)
	fill.size = Vector2(42, 4)
	fill.color = Color(0.32, 0.82, 0.35, 1)
	patience_bar.add_child(fill)
	actor.add_child(patience_bar)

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
		if not tip_buttons.has(slot):
			return
		var collected := tip_buttons[slot]
		tip_buttons.erase(slot)
		collected.hide()
		collected.queue_free()
		return
	if tip_buttons.has(slot):
		return
	var marker = views[0].markers.get_node("Meja%dKursi%d" % [int(floor(float(slot) / 4.0)) + 1, slot % 4 + 1])
	var button: TextureButton = TIP_COIN.instantiate()
	var is_back_row := (slot % GameStateScript.SEATS_PER_TABLE) < 2
	if is_back_row:
		button.offset_top = -44.0
		button.offset_bottom = 0.0
	else:
		button.offset_top = -78.0
		button.offset_bottom = -34.0
	marker.add_child(button)
	tip_buttons[slot] = button
	button.pressed.connect(simulation.claim_tip.bind(slot))
	button.show()
	var bob := button.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(button.get_node("Coin"), "position:y", 18.0, 0.45)
	bob.tween_property(button.get_node("Coin"), "position:y", 25.0, 0.45)


func _update_views(delta: float) -> void:
	for view in views:
		var making = simulation.active_order_id != -1 and simulation.customer_by_id(simulation.active_order_id).phase == "coffee"
		view.barista.play("make_drink" if making else "idle")
		for customer in simulation.customers:
			var actor = view.actors.get(customer.id)
			if actor == null:
				actor = _new_actor(view, customer)
			_update_customer_actor(view, actor, customer, delta)
			_update_order_bubble(actor, customer, view)
			_update_patience_bar(actor, customer, view)


func _update_customer_actor(view: Dictionary, actor: AnimatedSprite2D, customer: Dictionary, delta: float) -> void:
	var previous: Vector2 = actor.position
	if actor.get_meta("phase", "") != customer.phase:
		actor.set_meta("phase", customer.phase)
		actor.set_meta("start", previous)
		if customer.phase in ["leaving", "leaving_angry"] and view.dining:
			actor.sprite_frames = WALK_FRAMES
			actor.scale = view.walk_scale
			actor.offset = Vector2(-105, -270)
	actor.visible = view.dining or customer.phase not in ["seated", "leaving"]
	if not actor.visible:
		return
	if customer.phase == "seated":
		actor.sprite_frames = SIT_FRAMES
		actor.scale = Vector2.ONE * 0.279
		actor.offset = Vector2(-140, -530)
		actor.flip_h = false
		actor.position = _point(view, "Meja%dKursi%d" % [customer.table + 1, customer.seat + 1])
		actor.z_index = 0
		actor.play("sit_front" if customer.seat < 2 else "sit_back")
		return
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
			return
		"to_seat":
			if customer.progress < COUNTER_EXIT_FRACTION:
				actor.position = booth.lerp(counter_turn, customer.progress / COUNTER_EXIT_FRACTION)
				actor.flip_h = false
				actor.play("walk_front")
				return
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
		"leaving_angry":
			actor.position = Vector2(actor.get_meta("start")).lerp(_point(view, "Masuk"), customer.progress)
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


func _update_order_bubble(actor: AnimatedSprite2D, customer: Dictionary, view: Dictionary) -> void:
	var bubble: Panel = actor.get_node_or_null("OrderBubble")
	if bubble == null:
		return
	var show_bubble: bool = actor.visible and customer.phase in ["approaching", "coffee", "seated", "leaving_angry"]
	bubble.visible = show_bubble
	if not show_bubble:
		return
	var icon: TextureRect = bubble.get_node("Icon")
	if customer.phase in ["seated", "leaving_angry"]:
		icon.texture = _mood_textures.get(customer.get("mood", "happy"), _mood_textures["happy"])
	else:
		icon.texture = _menu_icons.get(customer.get("menu_id", GameStateScript.STARTING_MENU_ID))
	var inv_scale: float = float(view.bubble_scale) / maxf(actor.scale.x, 0.001)
	bubble.scale = Vector2.ONE * inv_scale
	var head_y := -545.0 if customer.phase == "seated" else -260.0
	bubble.position = Vector2(-28.0 * inv_scale, head_y - 60.0 * inv_scale)


func _update_patience_bar(actor: AnimatedSprite2D, customer: Dictionary, view: Dictionary) -> void:
	var bar: ColorRect = actor.get_node_or_null("PatienceBar")
	if bar == null:
		return
	var max_p: float = float(customer.get("max_patience", simulation.patience_seconds))
	if not actor.visible or customer.phase != "queue" or is_inf(max_p):
		bar.visible = false
		return
	var ratio: float = clampf(float(customer.get("patience", max_p)) / maxf(max_p, 0.001), 0.0, 1.0)
	bar.visible = ratio < 0.70
	if not bar.visible:
		return
	var inv_scale: float = float(view.bubble_scale) / maxf(actor.scale.x, 0.001)
	bar.scale = Vector2.ONE * inv_scale
	bar.position = Vector2(-22.0 * inv_scale, -276.0)
	var fill: ColorRect = bar.get_node("Fill")
	fill.size.x = 42.0 * ratio
	if ratio >= 0.55:
		fill.color = Color(0.32, 0.82, 0.35, 1)
	elif ratio >= 0.25:
		fill.color = Color(0.95, 0.75, 0.22, 1)
	else:
		fill.color = Color(0.90, 0.25, 0.20, 1)


func _update_lighting() -> void:
	var p: float = simulation.day_progress()
	var mod := Color.WHITE
	var glow_alpha := 0.0
	if p >= 0.45 and p < 0.72:
		var t := inverse_lerp(0.45, 0.72, p)
		mod = Color.WHITE.lerp(Color(1.0, 0.84, 0.66, 1.0), t)
		glow_alpha = lerpf(0.0, 0.30, t)
	elif p >= 0.72:
		var t := inverse_lerp(0.72, 1.0, p)
		mod = Color(1.0, 0.84, 0.66, 1.0).lerp(Color(0.58, 0.64, 0.86, 1.0), t)
		glow_alpha = lerpf(0.30, 0.55, t)
	$WorldModulate.color = mod
	for glow in _lamp_glows:
		glow.modulate.a = glow_alpha


func _update_status() -> void:
	$HUD/SeatPill/SeatCount.text = "%d/%d" % [simulation.reserved_count(), simulation.current_capacity()]
	var p: float = simulation.day_progress()
	$HUD/ClockPill/TimeIcon.texture = UIThemeScript.icon_moon() if (simulation.day_closing or p >= 0.72) else UIThemeScript.icon_sun()
	if simulation.day_closing and not simulation.day_paused:
		$HUD/Status.text = "21:00 · Tutup (%d)" % simulation.customers.size()
	else:
		var total_minutes := roundi(8.0 * 60.0 + p * 13.0 * 60.0)
		var hour := int(floor(float(total_minutes) / 60.0))
		var minute := int(floor(float(total_minutes % 60) / 10.0)) * 10
		$HUD/Status.text = "%02d:%02d · H%d" % [hour, minute, simulation.day_number]

	$HUD/Kopi.value = 0.0
	$HUD/Keterangan.text = "Barista siap"
	var making := false
	if simulation.active_order_id != -1:
		var active = simulation.customer_by_id(simulation.active_order_id)
		if active.phase == "coffee":
			making = true
			var def: Dictionary = simulation.menu_def(active.menu_id)
			$HUD/BrewPanel/IconSlot/BrewIcon.texture = _menu_icons.get(active.menu_id)
			$HUD/Keterangan.text = "%s  +%d" % [def.name, simulation.menu_price(active.menu_id)]
			$HUD/Kopi.value = active.progress * 100.0
	$HUD/BrewPanel.visible = making
	$HUD/Keterangan.visible = making
	$HUD/Kopi.visible = making
	$HUD/TapHint.visible = $Dapur.visible and making
	_update_kitchen_ambience()


func _connect_ui_button_sounds() -> void:
	var ui_buttons: Array[Node] = [
		$HUD/Navigasi/AreaDuduk,
		$HUD/Navigasi/Dapur,
		$HUD/MenuButton,
		$HUD/SettingsButton,
		$HUD/SettingsOverlay/SettingsPanel/Tutup,
		$HUD/SettingsOverlay/SettingsPanel/ResetProgressButton,
		$HUD/DaySummaryOverlay/DaySummaryPanel/LanjutButton,
		$Dapur/Landscape/MenuDepanBoothLandscape/MenuBoardButton,
		$HUD/MenuOverlay/MenuUpgrade/Tutup,
		$HUD/MenuOverlay/MenuUpgrade/Tabs/Minuman,
		$HUD/MenuOverlay/MenuUpgrade/Tabs/Makanan,
		$HUD/MenuOverlay/MenuUpgrade/Tabs/Fasilitas,
	]
	for node in ui_buttons:
		if node is BaseButton and not node.pressed.is_connected(audio_manager.play_ui_click):
			node.pressed.connect(audio_manager.play_ui_click)


func _on_coins_earned(total: int) -> void:
	$HUD/CoinCounter.show_balance(total)
	_save_progress()


func _on_order_paid(_menu_id: String, _amount: int) -> void:
	audio_manager.play_cashier()


func _on_tip_claimed(_slot: int, _amount: int) -> void:
	audio_manager.play_coin_tip()


func _on_upgrade_purchased(_kind: String) -> void:
	audio_manager.play_upgrade()
	_save_progress()


func _save_progress() -> void:
	if persistence_enabled:
		SaveManagerScript.save_game(simulation, save_path)


func _update_kitchen_ambience() -> void:
	var brewing_coffee := false
	if $Dapur.visible and not simulation.day_paused and simulation.active_order_id != -1:
		var active = simulation.customer_by_id(simulation.active_order_id)
		if not active.is_empty() and active.phase == "coffee":
			var def: Dictionary = simulation.menu_def(str(active.get("menu_id", GameStateScript.STARTING_MENU_ID)))
			if str(def.get("category", "drink")) == "drink":
				brewing_coffee = true
	audio_manager.set_kitchen_brew_ambience(brewing_coffee)
	audio_manager.set_dining_ambience($AreaDuduk.visible and not simulation.day_paused)


func _on_brew_tapped(_progress: float) -> void:
	audio_manager.play_tap()
	var maker: Sprite2D = $Dapur/Landscape/Konter_Landscape/MesinKopi
	var microwave: Sprite2D = $Dapur/Landscape/Konter_Landscape/Microwave
	if _brew_tween:
		_brew_tween.kill()
	maker.scale = _kitchen_maker_base_scale
	microwave.scale = _kitchen_microwave_base_scale
	var target: Sprite2D = maker
	var base_scale := _kitchen_maker_base_scale
	if simulation.active_order_id != -1:
		var active = simulation.customer_by_id(simulation.active_order_id)
		if not active.is_empty():
			var def: Dictionary = simulation.menu_def(str(active.get("menu_id", GameStateScript.STARTING_MENU_ID)))
			if str(def.get("category", "drink")) == "food":
				target = microwave
				base_scale = _kitchen_microwave_base_scale
	_brew_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	_brew_tween.tween_property(target, "scale", Vector2(base_scale.x * 1.12, base_scale.y * 0.90), 0.05).set_ease(Tween.EASE_OUT)
	_brew_tween.tween_property(target, "scale", base_scale, 0.10).set_ease(Tween.EASE_IN_OUT)


func _on_menus_changed() -> void:
	$HUD/MenuButton.text = "Menu (%d/%d)" % [simulation.unlocked_count(), GameStateScript.MENU_CATALOG.size()]
	_sync_display_cases()


func _sync_display_cases() -> void:
	var tex := _etalase_full_tex if simulation.has_unlocked_food() else _etalase_empty_tex
	$AreaDuduk/Landscape/BoothJauhLandscape/Etalase2.texture = tex
	$Dapur/Landscape/Konter_Landscape/Etalase.texture = tex


func _sync_facilities() -> void:
	var tier: Dictionary = simulation.coffee_maker_def()
	var tex: AtlasTexture = _maker_textures[int(tier.level)]
	var offset_vec := Vector2(-float(tier.region.size.x) * 0.5, -float(tier.region.size.y))
	var maker_dining: Sprite2D = $AreaDuduk/Landscape/BoothJauhLandscape/MesinKopi2
	var maker_kitchen: Sprite2D = $Dapur/Landscape/Konter_Landscape/MesinKopi
	maker_dining.texture = tex
	maker_dining.offset = offset_vec
	maker_kitchen.texture = tex
	maker_kitchen.offset = offset_vec

	var mw_tier: Dictionary = simulation.microwave_def()
	var mw_tex: AtlasTexture = _microwave_textures[int(mw_tier.level)]
	var mw_offset := Vector2(-float(mw_tier.region.size.x) * 0.5, -float(mw_tier.region.size.y))
	var mw_dining: Sprite2D = $AreaDuduk/Landscape/BoothJauhLandscape/Microwave2
	var mw_kitchen: Sprite2D = $Dapur/Landscape/Konter_Landscape/Microwave
	mw_dining.texture = mw_tex
	mw_dining.offset = mw_offset
	mw_kitchen.texture = mw_tex
	mw_kitchen.offset = mw_offset

	var dining_world := $AreaDuduk/Landscape/DuniaLandscape
	for table_idx in range(GameStateScript.MAX_TABLES):
		var unlocked: bool = table_idx < simulation.unlocked_tables
		var tint := Color.WHITE if unlocked else Color(0.55, 0.50, 0.45, 0.35)
		for node_name in TABLE_NODE_GROUPS[table_idx]:
			dining_world.get_node(node_name).modulate = tint
		if table_idx < _table_lock_badges.size():
			_table_lock_badges[table_idx].visible = not unlocked


func _on_day_ended(day: int, stats: Dictionary) -> void:
	_close_menu_popup()
	_close_settings_popup()
	var panel := $HUD/DaySummaryOverlay/DaySummaryPanel
	panel.get_node("Judul").text = "Ringkasan Hari %d" % day
	var list := panel.get_node("RincianList")
	list.get_node("TerlayaniRow/Value").text = "%d" % int(stats.served)
	list.get_node("LostRow/Value").text = "%d" % int(stats.lost)
	list.get_node("OrderRow/Value").text = "+%d" % int(stats.order_income)
	list.get_node("TipRow/Value").text = "+%d" % int(stats.tip_income)
	var unpaid_op := int(stats.get("unpaid_operating_cost", 0))
	if unpaid_op > 0:
		list.get_node("OpCostRow/Value").text = "-%d (utang %d)" % [int(stats.operating_cost), unpaid_op]
	else:
		list.get_node("OpCostRow/Value").text = "-%d" % int(stats.operating_cost)
	list.get_node("NetRow/Value").text = "%d" % int(stats.net_income)
	panel.get_node("LanjutButton").text = "Hari ke-%d →" % (day + 1)
	$HUD/DaySummaryOverlay.show()
	_update_kitchen_ambience()
	_save_progress()


func _on_day_started(_day: int) -> void:
	$HUD/DaySummaryOverlay.hide()
	_update_lighting()
	_update_status()
	_save_progress()


func _on_next_day_pressed() -> void:
	simulation.start_next_day()


func _open_menu_popup() -> void:
	if $HUD/DaySummaryOverlay.visible:
		return
	_close_settings_popup()
	$HUD/MenuOverlay/MenuUpgrade.refresh()
	$HUD/MenuOverlay/MenuUpgrade.show()
	$HUD/MenuOverlay.show()


func _close_menu_popup() -> void:
	$HUD/MenuOverlay.hide()


func _open_settings_popup() -> void:
	if $HUD/DaySummaryOverlay.visible:
		return
	_close_menu_popup()
	_disarm_reset_button()
	_sync_settings_sliders()
	$HUD/SettingsOverlay.show()
	_set_world_animations_paused(true)


func _close_settings_popup() -> void:
	var was_open: bool = $HUD/SettingsOverlay.visible
	_disarm_reset_button()
	$HUD/SettingsOverlay.hide()
	_flush_audio_settings()
	if was_open:
		_set_world_animations_paused(false)


func _disarm_reset_button() -> void:
	_reset_armed = false
	$HUD/SettingsOverlay/SettingsPanel/ResetProgressButton.text = "Reset Progress"


func _on_reset_progress_button_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		$HUD/SettingsOverlay/SettingsPanel/ResetProgressButton.text = "Yakin hapus semua? Klik lagi"
		return
	reset_progress_from_zero()


func reset_progress_from_zero() -> void:
	_disarm_reset_button()
	if persistence_enabled:
		SaveManagerScript.delete_save(save_path)
	_on_ulangi_pressed()
	$HUD/MenuOverlay/MenuUpgrade.refresh()


func _on_settings_button_pressed() -> void:
	if $HUD/SettingsOverlay.visible:
		_close_settings_popup()
	else:
		_open_settings_popup()


func _on_settings_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var popup_rect: Rect2 = $HUD/SettingsOverlay/SettingsPanel.get_rect()
		if not popup_rect.has_point(event.position):
			_close_settings_popup()


func _sync_settings_sliders() -> void:
	var rows := $HUD/SettingsOverlay/SettingsPanel/Rows
	var music_pct := roundi(audio_manager.music_volume * 100.0)
	var sfx_pct := roundi(audio_manager.sfx_volume * 100.0)
	var amb_pct := roundi(audio_manager.ambience_volume * 100.0)
	rows.get_node("MusicRow/MusicSlider").set_value_no_signal(music_pct)
	rows.get_node("MusicRow/Header/Value").text = "%d%%" % music_pct
	rows.get_node("SfxRow/SfxSlider").set_value_no_signal(sfx_pct)
	rows.get_node("SfxRow/Header/Value").text = "%d%%" % sfx_pct
	rows.get_node("AmbienceRow/AmbienceSlider").set_value_no_signal(amb_pct)
	rows.get_node("AmbienceRow/Header/Value").text = "%d%%" % amb_pct


func _flush_audio_settings() -> void:
	if _audio_settings_dirty:
		_audio_settings_dirty = false
		audio_manager.save_settings()


func _on_music_slider_changed(val: float) -> void:
	audio_manager.set_music_volume(val / 100.0)
	_audio_settings_dirty = true
	$HUD/SettingsOverlay/SettingsPanel/Rows/MusicRow/Header/Value.text = "%d%%" % roundi(val)


func _on_sfx_slider_changed(val: float) -> void:
	audio_manager.set_sfx_volume(val / 100.0)
	_audio_settings_dirty = true
	$HUD/SettingsOverlay/SettingsPanel/Rows/SfxRow/Header/Value.text = "%d%%" % roundi(val)


func _on_sfx_slider_drag_ended(_changed: bool) -> void:
	_flush_audio_settings()
	if audio_manager.sfx_volume > 0.001:
		audio_manager.play_ui_click()


func _on_ambience_slider_changed(val: float) -> void:
	audio_manager.set_ambience_volume(val / 100.0)
	_audio_settings_dirty = true
	$HUD/SettingsOverlay/SettingsPanel/Rows/AmbienceRow/Header/Value.text = "%d%%" % roundi(val)


func _on_menu_button_pressed() -> void:
	if $HUD/MenuOverlay.visible:
		_close_menu_popup()
	else:
		_open_menu_popup()


func _on_menu_overlay_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var popup_rect: Rect2 = $HUD/MenuOverlay/MenuUpgrade.get_rect()
		if not popup_rect.has_point(event.position):
			_close_menu_popup()


func _on_area_duduk_pressed() -> void:
	$AreaDuduk.show()
	$Dapur.hide()
	$HUD/Navigasi/AreaDuduk.button_pressed = true
	$HUD/Navigasi/Dapur.button_pressed = false
	_update_kitchen_ambience()


func _on_dapur_pressed() -> void:
	$AreaDuduk.hide()
	$Dapur.show()
	$HUD/Navigasi/AreaDuduk.button_pressed = false
	$HUD/Navigasi/Dapur.button_pressed = true
	_update_kitchen_ambience()


func _on_ulangi_pressed() -> void:
	_close_menu_popup()
	_close_settings_popup()
	$HUD/DaySummaryOverlay.hide()
	simulation.reset()
	for slot in tip_buttons.keys():
		_sync_tip(slot)
	$HUD/CoinCounter.show_balance(simulation.coins, false)
	for view in views:
		for actor in view.actors.values():
			actor.queue_free()
		view.actors.clear()
	_update_lighting()
	_update_views(0.0)
	_update_status()
	_update_kitchen_ambience()
