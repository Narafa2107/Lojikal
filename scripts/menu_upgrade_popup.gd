extends Control

signal closed

const GameStateScript = preload("res://scripts/game_state.gd")
const UIThemeScript = preload("res://scripts/ui_theme.gd")
const TABLE_ICON_TEX = preload("res://assets/sprites/final/areaDuduk_table.png")
const PROMO_ICON_TEX = preload("res://assets/sprites/final/menu_Board.png")
const TIP_ICON_TEX = preload("res://assets/ui/coin_icon.png")
const STAFF_ICON_TEX = preload("res://assets/sprites/final/Barista.png")

var simulation: Node = null
var _rows: Dictionary = {}
var _facility_rows: Dictionary = {}
var _icon_cache: Dictionary = {}
var _maker_icon_cache: Dictionary = {}
var _microwave_icon_cache: Dictionary = {}
var _table_icon_tex: AtlasTexture
var _promo_icon_tex: AtlasTexture
var _comfort_icon_tex: ImageTexture
var _staff_icon_tex: AtlasTexture
var _btn_coin_icon: ImageTexture
var _active_category: String = "drink"

var _card_style: StyleBoxFlat
var _slot_style: StyleBoxFlat
var _btn_green: StyleBoxFlat
var _btn_green_hover: StyleBoxFlat
var _btn_green_pressed: StyleBoxFlat
var _btn_disabled: StyleBoxFlat


func _ready() -> void:
	theme = UIThemeScript.create_theme()
	_init_styles()
	_table_icon_tex = _make_atlas(TABLE_ICON_TEX, Rect2(246, 346, 775, 590))
	_promo_icon_tex = _make_atlas(PROMO_ICON_TEX, Rect2(202, 135, 637, 637))
	_comfort_icon_tex = _make_comfort_icon()
	_staff_icon_tex = _make_atlas(STAFF_ICON_TEX, Rect2(190, 12, 210, 210))
	_btn_coin_icon = _make_small_coin_icon()
	for tier in GameStateScript.COFFEE_MAKER_TIERS:
		_maker_icon_cache[int(tier.level)] = _make_atlas(load(tier.icon), tier.region)
	for tier in GameStateScript.MICROWAVE_TIERS:
		_microwave_icon_cache[int(tier.level)] = _make_atlas(load(tier.icon), tier.region)

	$HeaderIconBox.add_theme_stylebox_override("panel", _slot_style)
	$HeaderIconBox/Icon.texture = UIThemeScript.icon_book()

	$Tutup.add_theme_stylebox_override("normal", _btn_green)
	$Tutup.add_theme_stylebox_override("hover", _btn_green_hover)
	$Tutup.add_theme_stylebox_override("pressed", _btn_green_pressed)

	_style_tab($Tabs/Minuman, UIThemeScript.icon_cup())
	_style_tab($Tabs/Makanan, UIThemeScript.icon_cookie())
	_style_tab($Tabs/Fasilitas, UIThemeScript.icon_gear())

	if not $Tutup.pressed.is_connected(_on_close_pressed):
		$Tutup.pressed.connect(_on_close_pressed)
	if not $Tabs/Minuman.pressed.is_connected(_select_category.bind("drink")):
		$Tabs/Minuman.pressed.connect(_select_category.bind("drink"))
	if not $Tabs/Makanan.pressed.is_connected(_select_category.bind("food")):
		$Tabs/Makanan.pressed.connect(_select_category.bind("food"))
	if not $Tabs/Fasilitas.pressed.is_connected(_select_category.bind("facility")):
		$Tabs/Fasilitas.pressed.connect(_select_category.bind("facility"))
	_build_rows()
	select_category("drink")


func _init_styles() -> void:
	_card_style = UIThemeScript.make_card_style()
	_slot_style = UIThemeScript.make_icon_slot()
	_btn_green = UIThemeScript.make_green_button(false, false)
	_btn_green_hover = UIThemeScript.make_green_button(true, false)
	_btn_green_pressed = UIThemeScript.make_green_button(false, true)
	_btn_disabled = UIThemeScript.make_disabled_button()


func _style_tab(tab: Button, icon_tex: Texture2D) -> void:
	tab.icon = icon_tex
	tab.add_theme_color_override("font_hover_pressed_color", Color(0.22, 0.118, 0.071, 1))
	tab.add_theme_stylebox_override("normal", UIThemeScript.make_cream_button(false, false))
	tab.add_theme_stylebox_override("hover", UIThemeScript.make_cream_button(true, false))
	tab.add_theme_stylebox_override("pressed", UIThemeScript.make_caramel_button(false, true))


func _make_atlas(atlas_tex: Texture2D, region: Rect2) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = atlas_tex
	tex.region = region
	tex.filter_clip = true
	return tex


func _make_comfort_icon() -> ImageTexture:
	var palette := {
		".": Color(0, 0, 0, 0),
		"O": Color("#452414"),
		"R": Color("#EE6A64"),
		"H": Color("#FFA7A2"),
		"S": Color("#C6423D"),
	}
	var rows := [
		"................",
		"..OOOO....OOOO..",
		".ORHHRO..ORRRRO.",
		"ORHHRRROORRRRRRO",
		"ORHRRRRRRRRRRRRO",
		"ORRRRRRRRRRRRRRO",
		"ORRRRRRRRRRRRRSO",
		".ORRRRRRRRRRRSO.",
		"..ORRRRRRRRRSO..",
		"...ORRRRRRRSO...",
		"....ORRRRRSO....",
		".....ORRRSO.....",
		"......ORSO......",
		".......OO.......",
		"................",
		"................",
	]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		var row: String = rows[y]
		for x in range(16):
			img.set_pixel(x, y, palette[row.substr(x, 1)])
	return ImageTexture.create_from_image(img)


func _make_small_coin_icon() -> ImageTexture:
	var src := TIP_ICON_TEX.get_image()
	if src == null or src.get_width() <= 0 or src.get_height() <= 0:
		return UIThemeScript.icon_coin()
	var copy := src.duplicate() as Image
	if copy.is_compressed():
		copy.decompress()
	if copy.get_format() != Image.FORMAT_RGBA8:
		copy.convert(Image.FORMAT_RGBA8)
	var scale_factor := minf(18.0 / float(copy.get_width()), 18.0 / float(copy.get_height()))
	var tw := maxi(1, roundi(float(copy.get_width()) * scale_factor))
	var th := maxi(1, roundi(float(copy.get_height()) * scale_factor))
	copy.resize(tw, th, Image.INTERPOLATE_BILINEAR)
	var canvas := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	var ox := int(floor(float(18 - tw) / 2.0))
	var oy := int(floor(float(18 - th) / 2.0))
	canvas.blit_rect(copy, Rect2i(0, 0, tw, th), Vector2i(ox, oy))
	return ImageTexture.create_from_image(canvas)


func _create_row_entry(row_name: String, icon_tex: Texture2D, callback: Callable, nearest: bool = false) -> Dictionary:
	var row := HBoxContainer.new()
	row.name = row_name
	row.custom_minimum_size = Vector2(592, 62)
	row.add_theme_constant_override("separation", 10)
	row.draw.connect(func(): row.draw_style_box(_card_style, Rect2(Vector2.ZERO, row.size)))

	var left_pad := Control.new()
	left_pad.custom_minimum_size = Vector2(2, 0)
	row.add_child(left_pad)

	var icon_frame := PanelContainer.new()
	icon_frame.name = "IconFrame"
	icon_frame.custom_minimum_size = Vector2(46, 46)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_frame.add_theme_stylebox_override("panel", _slot_style)

	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2(36, 36)
	if nearest:
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = icon_tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_frame.add_child(icon)
	row.add_child(icon_frame)

	var info := VBoxContainer.new()
	info.name = "Info"
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)

	var name_label := Label.new()
	name_label.name = "Nama"
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_color_override("font_color", Color("#381E12"))
	name_label.add_theme_font_size_override("font_size", 16)
	info.add_child(name_label)

	var price_label := Label.new()
	price_label.name = "Harga"
	price_label.clip_text = true
	price_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	price_label.add_theme_color_override("font_color", Color("#754B2E"))
	price_label.add_theme_font_size_override("font_size", 12)
	info.add_child(price_label)

	row.add_child(info)

	var level_label := Label.new()
	level_label.name = "Level"
	level_label.custom_minimum_size = Vector2(60, 0)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_label.add_theme_color_override("font_color", Color("#663E24"))
	level_label.add_theme_font_size_override("font_size", 13)
	row.add_child(level_label)

	var button := Button.new()
	button.name = "Upgrade"
	button.custom_minimum_size = Vector2(106, 38)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_constant_override("icon_max_width", 18)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(callback)
	row.add_child(button)

	var right_pad := Control.new()
	right_pad.custom_minimum_size = Vector2(2, 0)
	row.add_child(right_pad)

	$Daftar/Rows.add_child(row)
	return {
		"row": row,
		"icon": icon,
		"name_label": name_label,
		"price_label": price_label,
		"level_label": level_label,
		"button": button,
	}


func _build_rows() -> void:
	var rows_box: VBoxContainer = $Daftar/Rows
	for child in rows_box.get_children():
		child.queue_free()
	_rows.clear()
	_facility_rows.clear()

	for def in GameStateScript.MENU_CATALOG:
		var menu_id: String = def.id
		if not _icon_cache.has(menu_id):
			_icon_cache[menu_id] = GameStateScript.make_icon_texture(def)
		_rows[menu_id] = _create_row_entry(menu_id, _icon_cache[menu_id], _on_upgrade_pressed.bind(menu_id))

	_facility_rows["coffee_maker"] = _create_row_entry("facility_coffee_maker", _maker_icon_cache[1], _on_coffee_maker_pressed)
	_facility_rows["microwave"] = _create_row_entry("facility_microwave", _microwave_icon_cache[1], _on_microwave_pressed)
	_facility_rows["tables"] = _create_row_entry("facility_tables", _table_icon_tex, _on_tables_pressed)
	_facility_rows["promo"] = _create_row_entry("facility_promo", _promo_icon_tex, _on_promo_pressed)
	_facility_rows["tips"] = _create_row_entry("facility_tips", TIP_ICON_TEX, _on_tips_pressed)
	_facility_rows["comfort"] = _create_row_entry("facility_comfort", _comfort_icon_tex, _on_comfort_pressed, true)
	_facility_rows["staff"] = _create_row_entry("facility_staff", _staff_icon_tex, _on_staff_pressed)


func bind(sim: Node) -> void:
	simulation = sim
	if simulation:
		if not simulation.coins_earned.is_connected(_on_state_changed):
			simulation.coins_earned.connect(_on_state_changed)
		if not simulation.coins_spent.is_connected(_on_state_changed):
			simulation.coins_spent.connect(_on_state_changed)
		if not simulation.menus_changed.is_connected(_on_data_changed):
			simulation.menus_changed.connect(_on_data_changed)
		if not simulation.facilities_changed.is_connected(_on_data_changed):
			simulation.facilities_changed.connect(_on_data_changed)
	refresh()


func select_category(category: String) -> void:
	_active_category = category
	$Tabs/Minuman.button_pressed = (category == "drink")
	$Tabs/Makanan.button_pressed = (category == "food")
	$Tabs/Fasilitas.button_pressed = (category == "facility")
	$Daftar.scroll_vertical = 0
	refresh()


func _select_category(category: String) -> void:
	select_category(category)


func _style_action_button(btn: Button, mode: String, text_str: String, btn_icon: Texture2D = null) -> void:
	btn.text = text_str
	btn.icon = btn_icon
	if mode == "buy":
		btn.disabled = false
		btn.add_theme_color_override("font_color", Color("#FFF9EC"))
		btn.add_theme_color_override("font_hover_color", Color("#FFF9EC"))
		btn.add_theme_color_override("font_pressed_color", Color("#FFF9EC"))
		btn.add_theme_stylebox_override("normal", _btn_green)
		btn.add_theme_stylebox_override("hover", _btn_green_hover)
		btn.add_theme_stylebox_override("pressed", _btn_green_pressed)
	else:
		btn.disabled = true
		btn.add_theme_color_override("font_disabled_color", Color("#6B5B47"))
		btn.add_theme_stylebox_override("disabled", _btn_disabled)


func refresh() -> void:
	if _rows.is_empty():
		return
	var total_count := GameStateScript.MENU_CATALOG.size()
	var unlocked := 1
	var coins := 0
	if simulation:
		unlocked = simulation.unlocked_count()
		coins = simulation.coins
	$Judul.text = "Upgrade Menu (%d/%d)" % [unlocked, total_count]

	var drink_unlocked := 0
	var drink_total := 0
	var food_unlocked := 0
	var food_total := 0

	for def in GameStateScript.MENU_CATALOG:
		var menu_id: String = def.id
		var entry: Dictionary = _rows[menu_id]
		entry.name_label.text = def.name
		entry.row.visible = (def.category == _active_category)

		var lv := 1 if menu_id == GameStateScript.STARTING_MENU_ID else 0
		var current_price := int(def.base_price)
		var next_price := roundi(float(def.base_price) * 1.20)
		var cost := int(def.unlock_cost) if lv == 0 else int(def.upgrade_cost)
		var req_met: bool = str(def.get("req_id", "")) == ""
		var req_text := ""
		var brew_sec := float(def.get("brew_time", 6.0)) if simulation == null else float(simulation.order_brew_seconds(menu_id))

		if simulation:
			lv = simulation.menu_level(menu_id)
			current_price = simulation.menu_price(menu_id, maxi(1, lv))
			next_price = simulation.menu_price(menu_id, mini(GameStateScript.MAX_MENU_LEVEL, lv + 1))
			cost = simulation.menu_action_cost(menu_id)
			req_met = simulation.menu_requirement_met(menu_id)
			req_text = simulation.menu_requirement_text(menu_id)

		if def.category == "drink":
			drink_total += 1
			if lv > 0:
				drink_unlocked += 1
		else:
			food_total += 1
			if lv > 0:
				food_unlocked += 1

		if lv == 0:
			entry.icon.modulate = Color(0.55, 0.55, 0.55, 0.8)
			if not req_met and not req_text.is_empty():
				entry.price_label.text = "%s • %d • %.1fs" % [req_text, int(def.base_price), brew_sec]
				entry.level_label.text = "Kunci"
				_style_action_button(entry.button, "disabled", "Lv.%d" % int(def.get("req_level", 2)), UIThemeScript.icon_lock())
			else:
				entry.price_label.text = "Dasar %d • %.1fs" % [int(def.base_price), brew_sec]
				entry.level_label.text = "Kunci"
				var mode := "buy" if (simulation != null and coins >= cost) else "disabled"
				_style_action_button(entry.button, mode, str(cost), _btn_coin_icon)
		elif lv >= GameStateScript.MAX_MENU_LEVEL:
			entry.icon.modulate = Color.WHITE
			entry.price_label.text = "Maks %d • %.1fs" % [current_price, brew_sec]
			entry.level_label.text = "MAX"
			_style_action_button(entry.button, "disabled", "MAX", null)
		else:
			entry.icon.modulate = Color.WHITE
			entry.price_label.text = "%d → %d • %.1fs" % [current_price, next_price, brew_sec]
			entry.level_label.text = "Lv.%d/%d" % [lv, GameStateScript.MAX_MENU_LEVEL]
			var mode := "buy" if (simulation != null and coins >= cost) else "disabled"
			_style_action_button(entry.button, mode, str(cost), _btn_coin_icon)

	_refresh_facilities(coins)

	$Tabs/Minuman.text = "Minuman (%d/%d)" % [drink_unlocked, drink_total]
	$Tabs/Makanan.text = "Makanan (%d/%d)" % [food_unlocked, food_total]
	var bought := 0 if simulation == null else int(simulation.facility_upgrades_bought())
	$Tabs/Fasilitas.text = "Fasilitas (%d/%d)" % [bought, GameStateScript.TOTAL_FACILITY_UPGRADES]


func _apply_tier_row(entry: Dictionary, visible_flag: bool, lv: int, max_lv: int, cost: int, coins: int, title: String, detail: String) -> void:
	entry.row.visible = visible_flag
	entry.name_label.text = title
	entry.price_label.text = detail
	if lv >= max_lv:
		entry.level_label.text = "MAX"
		_style_action_button(entry.button, "disabled", "MAX", null)
	else:
		entry.level_label.text = "Kosong" if lv == 0 else "Lv.%d/%d" % [lv, max_lv]
		var mode := "buy" if (simulation != null and coins >= cost) else "disabled"
		_style_action_button(entry.button, mode, str(cost), _btn_coin_icon)


func _refresh_facilities(coins: int) -> void:
	var show_fac := (_active_category == "facility")

	var maker_lv := 1 if simulation == null else int(simulation.coffee_maker_level)
	var maker_entry: Dictionary = _facility_rows["coffee_maker"]
	var cur_maker: Dictionary = GameStateScript.COFFEE_MAKER_TIERS[maker_lv - 1]
	if maker_lv >= GameStateScript.MAX_COFFEE_MAKER_LEVEL:
		maker_entry.icon.texture = _maker_icon_cache[maker_lv]
		_apply_tier_row(maker_entry, show_fac, maker_lv, GameStateScript.MAX_COFFEE_MAKER_LEVEL, 0, coins,
			cur_maker.name,
			"Minuman -%d%% • Tap +%d%%" % [roundi(float(cur_maker.brew_reduction) * 100.0), roundi(float(cur_maker.tap_boost) * 100.0)])
	else:
		var next_maker: Dictionary = GameStateScript.COFFEE_MAKER_TIERS[maker_lv]
		maker_entry.icon.texture = _maker_icon_cache[maker_lv + 1]
		_apply_tier_row(maker_entry, show_fac, maker_lv, GameStateScript.MAX_COFFEE_MAKER_LEVEL, int(next_maker.cost), coins,
			"Mesin: %s" % next_maker.name,
			"Minuman -%d%%→-%d%% • Tap %d→%d%%" % [
				roundi(float(cur_maker.brew_reduction) * 100.0), roundi(float(next_maker.brew_reduction) * 100.0),
				roundi(float(cur_maker.tap_boost) * 100.0), roundi(float(next_maker.tap_boost) * 100.0)])

	var mw_lv := 1 if simulation == null else int(simulation.microwave_level)
	var mw_entry: Dictionary = _facility_rows["microwave"]
	var cur_mw: Dictionary = GameStateScript.MICROWAVE_TIERS[mw_lv - 1]
	if mw_lv >= GameStateScript.MAX_MICROWAVE_LEVEL:
		mw_entry.icon.texture = _microwave_icon_cache[mw_lv]
		_apply_tier_row(mw_entry, show_fac, mw_lv, GameStateScript.MAX_MICROWAVE_LEVEL, 0, coins,
			cur_mw.name,
			"Makanan -%d%% • Tap +%d%%" % [roundi(float(cur_mw.brew_reduction) * 100.0), roundi(float(cur_mw.tap_boost) * 100.0)])
	else:
		var next_mw: Dictionary = GameStateScript.MICROWAVE_TIERS[mw_lv]
		mw_entry.icon.texture = _microwave_icon_cache[mw_lv + 1]
		_apply_tier_row(mw_entry, show_fac, mw_lv, GameStateScript.MAX_MICROWAVE_LEVEL, int(next_mw.cost), coins,
			"Microwave: %s" % next_mw.name,
			"Makanan -%d%%→-%d%% • Tap %d→%d%%" % [
				roundi(float(cur_mw.brew_reduction) * 100.0), roundi(float(next_mw.brew_reduction) * 100.0),
				roundi(float(cur_mw.tap_boost) * 100.0), roundi(float(next_mw.tap_boost) * 100.0)])

	var tables := 1 if simulation == null else int(simulation.unlocked_tables)
	var table_entry: Dictionary = _facility_rows["tables"]
	if tables >= GameStateScript.MAX_TABLES:
		_apply_tier_row(table_entry, show_fac, tables, GameStateScript.MAX_TABLES, 0, coins,
			"Area Duduk",
			"Maks %d kursi" % GameStateScript.CAPACITY)
	else:
		_apply_tier_row(table_entry, show_fac, tables, GameStateScript.MAX_TABLES, GameStateScript.TABLE_UNLOCK_COSTS[tables], coins,
			"Tambah Meja (+1)",
			"%d → %d kursi" % [tables * 4, (tables + 1) * 4])
		table_entry.level_label.text = "%d/3" % tables

	var promo_lv := 1 if simulation == null else int(simulation.promo_level)
	var cur_promo: Dictionary = GameStateScript.PROMO_TIERS[promo_lv - 1]
	if promo_lv >= GameStateScript.MAX_PROMO_LEVEL:
		_apply_tier_row(_facility_rows["promo"], show_fac, promo_lv, GameStateScript.MAX_PROMO_LEVEL, 0, coins,
			cur_promo.name,
			"Datang tiap %.1f–%.1fs" % [float(cur_promo.min_sec), float(cur_promo.max_sec)])
	else:
		var next_promo: Dictionary = GameStateScript.PROMO_TIERS[promo_lv]
		_apply_tier_row(_facility_rows["promo"], show_fac, promo_lv, GameStateScript.MAX_PROMO_LEVEL, int(next_promo.cost), coins,
			"Promo: %s" % next_promo.name,
			"Datang %.1f–%.1f → %.1f–%.1fs" % [
				float(cur_promo.min_sec), float(cur_promo.max_sec), float(next_promo.min_sec), float(next_promo.max_sec)])

	var tip_lv := 1 if simulation == null else int(simulation.tip_level)
	var cur_tip: Dictionary = GameStateScript.TIP_TIERS[tip_lv - 1]
	if tip_lv >= GameStateScript.MAX_TIP_LEVEL:
		_apply_tier_row(_facility_rows["tips"], show_fac, tip_lv, GameStateScript.MAX_TIP_LEVEL, 0, coins,
			cur_tip.name,
			"Tip %d%% / %d%%" % [roundi(float(cur_tip.happy_rate) * 100.0), roundi(float(cur_tip.neutral_rate) * 100.0)])
	else:
		var next_tip: Dictionary = GameStateScript.TIP_TIERS[tip_lv]
		_apply_tier_row(_facility_rows["tips"], show_fac, tip_lv, GameStateScript.MAX_TIP_LEVEL, int(next_tip.cost), coins,
			"Tip: %s" % next_tip.name,
			"Tip %d%% → %d%%" % [roundi(float(cur_tip.happy_rate) * 100.0), roundi(float(next_tip.happy_rate) * 100.0)])

	var comfort_lv := 1 if simulation == null else int(simulation.comfort_level)
	var cur_comfort: Dictionary = GameStateScript.COMFORT_TIERS[comfort_lv - 1]
	if comfort_lv >= GameStateScript.MAX_COMFORT_LEVEL:
		_apply_tier_row(_facility_rows["comfort"], show_fac, comfort_lv, GameStateScript.MAX_COMFORT_LEVEL, 0, coins,
			cur_comfort.name,
			"Sabar %ds" % roundi(float(cur_comfort.patience)))
	else:
		var next_comfort: Dictionary = GameStateScript.COMFORT_TIERS[comfort_lv]
		_apply_tier_row(_facility_rows["comfort"], show_fac, comfort_lv, GameStateScript.MAX_COMFORT_LEVEL, int(next_comfort.cost), coins,
			"Nyaman: %s" % next_comfort.name,
			"Sabar %d → %ds" % [roundi(float(cur_comfort.patience)), roundi(float(next_comfort.patience))])

	var staff_lv := 0 if simulation == null else int(simulation.staff_level)
	if staff_lv >= GameStateScript.MAX_STAFF_LEVEL:
		var cur_staff: Dictionary = GameStateScript.STAFF_TIERS[staff_lv - 1]
		_apply_tier_row(_facility_rows["staff"], show_fac, staff_lv, GameStateScript.MAX_STAFF_LEVEL, 0, coins,
			cur_staff.name,
			"Auto tip %.1fs" % float(cur_staff.auto_tip_interval))
	else:
		var next_staff: Dictionary = GameStateScript.STAFF_TIERS[staff_lv]
		var detail := "Auto tip %.1fs" % float(next_staff.auto_tip_interval)
		if staff_lv > 0:
			var cur_staff: Dictionary = GameStateScript.STAFF_TIERS[staff_lv - 1]
			detail = "Auto %.1f → %.1fs" % [float(cur_staff.auto_tip_interval), float(next_staff.auto_tip_interval)]
		_apply_tier_row(_facility_rows["staff"], show_fac, staff_lv, GameStateScript.MAX_STAFF_LEVEL, int(next_staff.cost), coins,
			"Staf: %s" % next_staff.name, detail)


func _on_upgrade_pressed(menu_id: String) -> void:
	if simulation:
		simulation.upgrade_menu(menu_id)


func _on_coffee_maker_pressed() -> void:
	if simulation:
		simulation.upgrade_coffee_maker()


func _on_microwave_pressed() -> void:
	if simulation:
		simulation.upgrade_microwave()


func _on_tables_pressed() -> void:
	if simulation:
		simulation.unlock_next_table()


func _on_promo_pressed() -> void:
	if simulation:
		simulation.upgrade_promo()


func _on_tips_pressed() -> void:
	if simulation:
		simulation.upgrade_tip()


func _on_comfort_pressed() -> void:
	if simulation:
		simulation.upgrade_comfort()


func _on_staff_pressed() -> void:
	if simulation:
		simulation.upgrade_staff()


func _on_state_changed(_total: int) -> void:
	refresh()


func _on_data_changed() -> void:
	refresh()


func _on_close_pressed() -> void:
	hide()
	closed.emit()
