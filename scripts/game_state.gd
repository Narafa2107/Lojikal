extends Node

signal coins_earned(total: int)
signal coins_spent(total: int)
signal tips_changed(slot: int)
signal customer_left(id: int)
signal menus_changed()
signal facilities_changed()
signal brew_tapped(progress: float)
signal order_paid(menu_id: String, amount: int)
signal tip_dropped(slot: int, amount: int)
signal tip_claimed(slot: int, amount: int)
signal upgrade_purchased(kind: String)
signal day_closing_started(day: int)
signal day_ended(day: int, stats: Dictionary)
signal day_started(day: int)

@export var arrival_interval_min: float = 8.0
@export var arrival_interval_max: float = 11.0
@export var first_arrival_seconds: float = 2.5
@export var arrival_seconds: float = 2.8
@export var approach_seconds: float = 0.7
@export var seat_walk_seconds: float = 3.5
@export var drinking_seconds: float = 8.0
@export var patience_seconds: float = 18.0
@export var day_duration_seconds: float = 120.0
@export var operating_cost_rate: float = 0.15

const SEATS_PER_TABLE := 4
const MAX_TABLES := 3
const CAPACITY := SEATS_PER_TABLE * MAX_TABLES
const COFFEE_PRICE := 20
const MAX_MENU_LEVEL := 5
const MAX_COFFEE_MAKER_LEVEL := 5
const MAX_MICROWAVE_LEVEL := 5
const MAX_TIP_LEVEL := 5
const MAX_PROMO_LEVEL := 5
const MAX_COMFORT_LEVEL := 5
const MAX_STAFF_LEVEL := 3
const TOTAL_FACILITY_UPGRADES := 25
const STARTING_MENU_ID := "americano"
const TABLE_UNLOCK_COSTS: Array[int] = [0, 350, 1200]

const TIP_TIERS: Array[Dictionary] = [
	{"level": 1, "name": "Toples Tip", "happy_rate": 0.10, "neutral_rate": 0.05, "cost": 0},
	{"level": 2, "name": "Pelayanan Ramah", "happy_rate": 0.15, "neutral_rate": 0.075, "cost": 160},
	{"level": 3, "name": "Latte Art", "happy_rate": 0.20, "neutral_rate": 0.10, "cost": 480},
	{"level": 4, "name": "Layanan VIP", "happy_rate": 0.25, "neutral_rate": 0.125, "cost": 1300},
	{"level": 5, "name": "Barista Favorit", "happy_rate": 0.30, "neutral_rate": 0.15, "cost": 3200},
]

const PROMO_TIERS: Array[Dictionary] = [
	{"level": 1, "name": "Mulut ke Mulut", "min_sec": 8.0, "max_sec": 11.0, "cost": 0},
	{"level": 2, "name": "Poster Kampus", "min_sec": 6.5, "max_sec": 9.0, "cost": 240},
	{"level": 3, "name": "IG Story FILKOM", "min_sec": 5.0, "max_sec": 7.0, "cost": 700},
	{"level": 4, "name": "Promo Mahasiswa", "min_sec": 3.8, "max_sec": 5.2, "cost": 1800},
	{"level": 5, "name": "Viral TikTok", "min_sec": 2.6, "max_sec": 3.8, "cost": 4200},
]

const COMFORT_TIERS: Array[Dictionary] = [
	{"level": 1, "name": "Bangku Standar", "patience": 18.0, "cost": 0},
	{"level": 2, "name": "Kipas & Musik", "patience": 23.0, "cost": 320},
	{"level": 3, "name": "Wi-Fi Kencang", "patience": 28.0, "cost": 950},
	{"level": 4, "name": "AC & Stopkontak", "patience": 34.0, "cost": 2400},
	{"level": 5, "name": "Cozy Spot FILKOM", "patience": 42.0, "cost": 5500},
]

const STAFF_TIERS: Array[Dictionary] = [
	{"level": 1, "name": "Staf Magang", "auto_tip_interval": 6.0, "cost": 450},
	{"level": 2, "name": "Kasir Tetap", "auto_tip_interval": 3.0, "cost": 1200},
	{"level": 3, "name": "Tim Cepat", "auto_tip_interval": 1.2, "cost": 2800},
]

const COFFEE_MAKER_TIERS: Array[Dictionary] = [
	{"level": 1, "name": "Manual Press", "brew_reduction": 0.00, "tap_boost": 0.06, "cost": 0, "icon": "res://assets/sprites/final/coffeemaker1.png", "region": Rect2(396, 80, 521, 1017)},
	{"level": 2, "name": "Espresso Klasik", "brew_reduction": 0.15, "tap_boost": 0.08, "cost": 400, "icon": "res://assets/sprites/final/coffeemaker2.png", "region": Rect2(320, 156, 645, 901)},
	{"level": 3, "name": "Dual Boiler", "brew_reduction": 0.30, "tap_boost": 0.10, "cost": 1150, "icon": "res://assets/sprites/final/coffeemaker3.png", "region": Rect2(268, 156, 777, 897)},
	{"level": 4, "name": "Barista Pro", "brew_reduction": 0.45, "tap_boost": 0.12, "cost": 2800, "icon": "res://assets/sprites/final/coffeemaker4.png", "region": Rect2(356, 128, 601, 933)},
	{"level": 5, "name": "Auto Twin-Hopper", "brew_reduction": 0.60, "tap_boost": 0.15, "cost": 6200, "icon": "res://assets/sprites/final/coffeemaker5.png", "region": Rect2(284, 144, 745, 929)},
]

const MICROWAVE_TIERS: Array[Dictionary] = [
	{"level": 1, "name": "Microwave Manual", "brew_reduction": 0.00, "tap_boost": 0.06, "cost": 0, "icon": "res://assets/sprites/final/microwave1.png", "region": Rect2(286, 373, 740, 607)},
	{"level": 2, "name": "Oven Retro", "brew_reduction": 0.15, "tap_boost": 0.08, "cost": 400, "icon": "res://assets/sprites/final/microwave2.png", "region": Rect2(246, 277, 820, 703)},
	{"level": 3, "name": "Oven Konveksi", "brew_reduction": 0.30, "tap_boost": 0.10, "cost": 1150, "icon": "res://assets/sprites/final/microwave3.png", "region": Rect2(221, 199, 870, 781)},
	{"level": 4, "name": "Oven Digital", "brew_reduction": 0.45, "tap_boost": 0.12, "cost": 2800, "icon": "res://assets/sprites/final/microwave4.png", "region": Rect2(206, 291, 900, 689)},
	{"level": 5, "name": "Smart Bakery Pro", "brew_reduction": 0.60, "tap_boost": 0.15, "cost": 6200, "icon": "res://assets/sprites/final/microwave5.png", "region": Rect2(186, 198, 940, 782)},
]

const MENU_CATALOG: Array[Dictionary] = [
	{"id": "americano", "name": "Americano", "category": "drink", "base_price": 20, "unlock_cost": 0, "upgrade_cost": 60, "brew_time": 6.0, "req_id": "", "req_level": 0, "icon": "res://assets/sprites/final/Americano.png", "region": Rect2(384, 348, 612, 536)},
	{"id": "cookies_cokelat", "name": "Cookies Cokelat", "category": "food", "base_price": 26, "unlock_cost": 120, "upgrade_cost": 80, "brew_time": 6.5, "req_id": "", "req_level": 0, "icon": "res://assets/sprites/final/cookie_Cokelat.png", "region": Rect2(284, 288, 744, 688)},
	{"id": "cappuccino", "name": "Cappuccino", "category": "drink", "base_price": 30, "unlock_cost": 180, "upgrade_cost": 110, "brew_time": 7.5, "req_id": "americano", "req_level": 2, "icon": "res://assets/sprites/final/cappucino.png", "region": Rect2(376, 188, 848, 644)},
	{"id": "cookies_red_velvet", "name": "Cookies Red Velvet", "category": "food", "base_price": 40, "unlock_cost": 320, "upgrade_cost": 160, "brew_time": 8.0, "req_id": "cookies_cokelat", "req_level": 2, "icon": "res://assets/sprites/final/cookie_RedVelvet.png", "region": Rect2(272, 248, 768, 740)},
	{"id": "latte", "name": "Latte", "category": "drink", "base_price": 45, "unlock_cost": 420, "upgrade_cost": 220, "brew_time": 9.0, "req_id": "cappuccino", "req_level": 2, "icon": "res://assets/sprites/final/latte.png", "region": Rect2(380, 296, 648, 720)},
	{"id": "cookies_marshmallow", "name": "Cookies Marshmallow", "category": "food", "base_price": 60, "unlock_cost": 750, "upgrade_cost": 320, "brew_time": 9.5, "req_id": "cookies_red_velvet", "req_level": 2, "icon": "res://assets/sprites/final/cookies_Marshmallow.png", "region": Rect2(352, 240, 832, 596)},
	{"id": "matcha", "name": "Matcha", "category": "drink", "base_price": 68, "unlock_cost": 950, "upgrade_cost": 420, "brew_time": 10.5, "req_id": "latte", "req_level": 2, "icon": "res://assets/sprites/final/matcha.png", "region": Rect2(376, 288, 560, 716)},
	{"id": "sourdough_cokelat", "name": "Sourdough Cokelat", "category": "food", "base_price": 90, "unlock_cost": 1700, "upgrade_cost": 680, "brew_time": 11.0, "req_id": "cookies_marshmallow", "req_level": 2, "icon": "res://assets/sprites/final/sourdoughCokelat.png", "region": Rect2(100, 80, 1336, 868)},
	{"id": "red_velvet", "name": "Red Velvet", "category": "drink", "base_price": 100, "unlock_cost": 2100, "upgrade_cost": 820, "brew_time": 12.0, "req_id": "matcha", "req_level": 2, "icon": "res://assets/sprites/final/Redvelvet.png", "region": Rect2(388, 236, 536, 748)},
	{"id": "sourdough_cranberry", "name": "Sourdough Cranberry", "category": "food", "base_price": 135, "unlock_cost": 3800, "upgrade_cost": 1400, "brew_time": 12.5, "req_id": "sourdough_cokelat", "req_level": 2, "icon": "res://assets/sprites/final/sourdoughCranberry.png", "region": Rect2(136, 128, 1188, 816)},
	{"id": "hazelnut_cokelat", "name": "Hazelnut Cokelat", "category": "drink", "base_price": 150, "unlock_cost": 4500, "upgrade_cost": 1600, "brew_time": 13.5, "req_id": "red_velvet", "req_level": 2, "icon": "res://assets/sprites/final/hazelnutChoco.png", "region": Rect2(372, 256, 568, 772)},
]

var customers: Array[Dictionary] = []
var active_order_id: int = -1
var next_id: int = 1
var coins: int = 0
var arrival_countdown: float
var seat_owners: Array[int] = []
# Each seat keeps individual unclaimed tips, even after the next guest sits down.
var pending_tips: Dictionary = {}
var menu_levels: Dictionary = {}
var unlocked_tables: int = 1
var coffee_maker_level: int = 1
var microwave_level: int = 1
var tip_level: int = 1
var promo_level: int = 1
var comfort_level: int = 1
var staff_level: int = 0
var _staff_tip_timer: float = 0.0
var day_number: int = 1
var day_elapsed: float = 0.0
var day_closing: bool = false
var day_paused: bool = false
var day_stats: Dictionary = {}
var unpaid_operating_cost: int = 0


func _init() -> void:
	seat_owners.resize(CAPACITY)
	seat_owners.fill(0)
	arrival_countdown = first_arrival_seconds
	_reset_menus()
	_reset_day_stats()


func _reset_menus() -> void:
	menu_levels.clear()
	for def in MENU_CATALOG:
		menu_levels[def.id] = 1 if def.id == STARTING_MENU_ID else 0


func _reset_day_stats() -> void:
	day_stats = {
		"served": 0,
		"lost": 0,
		"order_income": 0,
		"tip_income": 0,
		"operating_cost": 0,
		"net_income": 0,
	}


static func make_icon_texture(def: Dictionary) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = load(def.icon)
	tex.region = def.region
	tex.filter_clip = true
	return tex


func menu_def(menu_id: String) -> Dictionary:
	for def in MENU_CATALOG:
		if def.id == menu_id:
			return def
	return {}


func menu_level(menu_id: String) -> int:
	return int(menu_levels.get(menu_id, 0))


func menu_price(menu_id: String, level: int = -1) -> int:
	var def := menu_def(menu_id)
	if def.is_empty():
		return COFFEE_PRICE
	var lv := maxi(1, menu_level(menu_id)) if level < 0 else maxi(1, level)
	return roundi(float(def.base_price) * (1.0 + 0.20 * float(lv - 1)))


func menu_action_cost(menu_id: String) -> int:
	var def := menu_def(menu_id)
	if def.is_empty():
		return 0
	var lv := menu_level(menu_id)
	if lv == 0:
		return int(def.unlock_cost)
	if lv >= MAX_MENU_LEVEL:
		return 0
	return int(round((float(def.upgrade_cost) * pow(2.2, lv - 1)) / 5.0)) * 5


func menu_requirement_met(menu_id: String) -> bool:
	if menu_level(menu_id) > 0:
		return true
	var def := menu_def(menu_id)
	if def.is_empty():
		return false
	var req_id: String = def.get("req_id", "")
	if req_id.is_empty():
		return true
	return menu_level(req_id) >= int(def.get("req_level", 0))


func menu_requirement_text(menu_id: String) -> String:
	if menu_requirement_met(menu_id):
		return ""
	var def := menu_def(menu_id)
	var req_def := menu_def(def.get("req_id", ""))
	if req_def.is_empty():
		return ""
	return "Butuh %s Lv. %d" % [req_def.name, int(def.get("req_level", 1))]


func can_upgrade_menu(menu_id: String) -> bool:
	var def := menu_def(menu_id)
	if def.is_empty():
		return false
	var lv := menu_level(menu_id)
	if lv >= MAX_MENU_LEVEL:
		return false
	if not menu_requirement_met(menu_id):
		return false
	return coins >= menu_action_cost(menu_id)


func upgrade_menu(menu_id: String) -> bool:
	if not can_upgrade_menu(menu_id):
		return false
	var cost := menu_action_cost(menu_id)
	coins -= cost
	menu_levels[menu_id] = menu_level(menu_id) + 1
	coins_spent.emit(coins)
	menus_changed.emit()
	upgrade_purchased.emit("menu:" + menu_id)
	return true


func unlocked_menu_ids() -> Array[String]:
	var result: Array[String] = []
	for def in MENU_CATALOG:
		if menu_level(def.id) > 0:
			result.append(def.id)
	return result


func unlocked_count() -> int:
	return unlocked_menu_ids().size()


func has_unlocked_food() -> bool:
	for def in MENU_CATALOG:
		if def.category == "food" and menu_level(def.id) > 0:
			return true
	return false


func current_capacity() -> int:
	return unlocked_tables * SEATS_PER_TABLE


func reserved_count() -> int:
	var count := 0
	for i in range(current_capacity()):
		if seat_owners[i] != 0:
			count += 1
	return count


func coffee_maker_def(level: int = -1) -> Dictionary:
	var lv := coffee_maker_level if level < 0 else level
	lv = clampi(lv, 1, MAX_COFFEE_MAKER_LEVEL)
	return COFFEE_MAKER_TIERS[lv - 1]


func coffee_maker_upgrade_cost() -> int:
	if coffee_maker_level >= MAX_COFFEE_MAKER_LEVEL:
		return 0
	return int(COFFEE_MAKER_TIERS[coffee_maker_level].cost)


func can_upgrade_coffee_maker() -> bool:
	return coffee_maker_level < MAX_COFFEE_MAKER_LEVEL and coins >= coffee_maker_upgrade_cost()


func upgrade_coffee_maker() -> bool:
	if not can_upgrade_coffee_maker():
		return false
	coins -= coffee_maker_upgrade_cost()
	coffee_maker_level += 1
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("coffee_maker")
	return true


func microwave_def(level: int = -1) -> Dictionary:
	var lv := microwave_level if level < 0 else level
	lv = clampi(lv, 1, MAX_MICROWAVE_LEVEL)
	return MICROWAVE_TIERS[lv - 1]


func microwave_upgrade_cost() -> int:
	if microwave_level >= MAX_MICROWAVE_LEVEL:
		return 0
	return int(MICROWAVE_TIERS[microwave_level].cost)


func can_upgrade_microwave() -> bool:
	return microwave_level < MAX_MICROWAVE_LEVEL and coins >= microwave_upgrade_cost()


func upgrade_microwave() -> bool:
	if not can_upgrade_microwave():
		return false
	coins -= microwave_upgrade_cost()
	microwave_level += 1
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("microwave")
	return true


func next_table_cost() -> int:
	if unlocked_tables >= MAX_TABLES:
		return 0
	return TABLE_UNLOCK_COSTS[unlocked_tables]


func can_unlock_table() -> bool:
	return unlocked_tables < MAX_TABLES and coins >= next_table_cost()


func unlock_next_table() -> bool:
	if not can_unlock_table():
		return false
	coins -= next_table_cost()
	unlocked_tables += 1
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("table")
	return true


func tip_def(level: int = -1) -> Dictionary:
	var lv := tip_level if level < 0 else level
	lv = clampi(lv, 1, MAX_TIP_LEVEL)
	return TIP_TIERS[lv - 1]


func tip_upgrade_cost() -> int:
	if tip_level >= MAX_TIP_LEVEL:
		return 0
	return int(TIP_TIERS[tip_level].cost)


func can_upgrade_tip() -> bool:
	return tip_level < MAX_TIP_LEVEL and coins >= tip_upgrade_cost()


func upgrade_tip() -> bool:
	if not can_upgrade_tip():
		return false
	coins -= tip_upgrade_cost()
	tip_level += 1
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("tip")
	return true


func calculate_tip(menu_id: String, mood: String, order_price: int = -1) -> int:
	var price := menu_price(menu_id) if order_price < 0 else order_price
	var tier := tip_def()
	match mood:
		"happy":
			return maxi(1, roundi(float(price) * float(tier.happy_rate)))
		"neutral":
			return maxi(1, roundi(float(price) * float(tier.neutral_rate)))
		_:
			return 0


func promo_def(level: int = -1) -> Dictionary:
	var lv := promo_level if level < 0 else level
	lv = clampi(lv, 1, MAX_PROMO_LEVEL)
	return PROMO_TIERS[lv - 1]


func promo_upgrade_cost() -> int:
	if promo_level >= MAX_PROMO_LEVEL:
		return 0
	return int(PROMO_TIERS[promo_level].cost)


func can_upgrade_promo() -> bool:
	return promo_level < MAX_PROMO_LEVEL and coins >= promo_upgrade_cost()


func upgrade_promo() -> bool:
	if not can_upgrade_promo():
		return false
	coins -= promo_upgrade_cost()
	promo_level += 1
	var tier := promo_def()
	arrival_interval_min = float(tier.min_sec)
	arrival_interval_max = float(tier.max_sec)
	arrival_countdown = minf(arrival_countdown, arrival_interval_max)
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("promo")
	return true


func comfort_def(level: int = -1) -> Dictionary:
	var lv := comfort_level if level < 0 else level
	lv = clampi(lv, 1, MAX_COMFORT_LEVEL)
	return COMFORT_TIERS[lv - 1]


func comfort_upgrade_cost() -> int:
	if comfort_level >= MAX_COMFORT_LEVEL:
		return 0
	return int(COMFORT_TIERS[comfort_level].cost)


func can_upgrade_comfort() -> bool:
	return comfort_level < MAX_COMFORT_LEVEL and coins >= comfort_upgrade_cost()


func upgrade_comfort() -> bool:
	if not can_upgrade_comfort():
		return false
	coins -= comfort_upgrade_cost()
	comfort_level += 1
	patience_seconds = float(comfort_def().patience)
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("comfort")
	return true


func staff_def(level: int = -1) -> Dictionary:
	var lv := staff_level if level < 0 else level
	if lv <= 0:
		return {}
	lv = clampi(lv, 1, MAX_STAFF_LEVEL)
	return STAFF_TIERS[lv - 1]


func staff_upgrade_cost() -> int:
	if staff_level >= MAX_STAFF_LEVEL:
		return 0
	return int(STAFF_TIERS[staff_level].cost)


func can_upgrade_staff() -> bool:
	return staff_level < MAX_STAFF_LEVEL and coins >= staff_upgrade_cost()


func upgrade_staff() -> bool:
	if not can_upgrade_staff():
		return false
	coins -= staff_upgrade_cost()
	staff_level += 1
	_staff_tip_timer = 0.0
	coins_spent.emit(coins)
	facilities_changed.emit()
	upgrade_purchased.emit("staff")
	return true


func facility_upgrades_bought() -> int:
	return (coffee_maker_level - 1) + (microwave_level - 1) + (unlocked_tables - 1) + (promo_level - 1) + (tip_level - 1) + (comfort_level - 1) + staff_level


func order_brew_seconds(menu_id: String) -> float:
	var def := menu_def(menu_id)
	var base_time := float(def.get("brew_time", 6.0))
	var tier := coffee_maker_def() if str(def.get("category", "drink")) == "drink" else microwave_def()
	var reduction := float(tier.get("brew_reduction", 0.0))
	return maxf(0.8, base_time * (1.0 - reduction))


func tap_brew() -> bool:
	if day_paused or active_order_id == -1:
		return false
	var active := customer_by_id(active_order_id)
	if active.is_empty() or active.phase != "coffee":
		return false
	var def := menu_def(str(active.get("menu_id", STARTING_MENU_ID)))
	var tier := coffee_maker_def() if str(def.get("category", "drink")) == "drink" else microwave_def()
	var boost := float(tier.tap_boost)
	active.progress = minf(1.0, active.progress + boost)
	brew_tapped.emit(active.progress)
	if active.progress >= 1.0:
		_complete_active_order(active)
	return true


func _mood_for_customer(customer: Dictionary) -> String:
	var max_p: float = float(customer.get("max_patience", patience_seconds))
	if is_inf(max_p):
		return "happy"
	var ratio: float = float(customer.get("patience", max_p)) / maxf(max_p, 0.001)
	if ratio >= 0.55:
		return "happy"
	if ratio >= 0.25:
		return "neutral"
	return "angry"


func _complete_active_order(active: Dictionary) -> void:
	active.phase = "to_seat"
	active.progress = 0.0
	active_order_id = -1
	active.mood = _mood_for_customer(active)
	var price := menu_price(active.menu_id)
	active["order_price"] = price
	day_stats.served += 1
	day_stats.order_income += price
	_credit(price)
	order_paid.emit(str(active.menu_id), price)


func spawn_customer() -> bool:
	var cap := current_capacity()
	var seat := -1
	for i in range(cap):
		if seat_owners[i] == 0:
			seat = i
			break
	if seat == -1:
		return false
	seat_owners[seat] = next_id
	var unlocked := unlocked_menu_ids()
	var chosen_menu: String = unlocked[randi() % unlocked.size()]
	customers.append({
		"id": next_id,
		"table": int(floor(float(seat) / float(SEATS_PER_TABLE))),
		"seat": seat % SEATS_PER_TABLE,
		"phase": "arriving",
		"progress": 0.0,
		"menu_id": chosen_menu,
		"patience": patience_seconds,
		"max_patience": patience_seconds,
		"mood": "happy",
	})
	next_id += 1
	return true


func advance(delta: float) -> void:
	if day_paused:
		return
	for index in range(customers.size() - 1, -1, -1):
		var customer := customers[index]
		if customer.phase in ["queue", "approaching", "coffee"]:
			if not is_inf(customer.max_patience):
				customer.patience = maxf(0.0, customer.patience - delta)
			customer.mood = _mood_for_customer(customer)
			if customer.phase == "queue" and customer.patience <= 0.0:
				var lost_slot: int = int(customer.table) * SEATS_PER_TABLE + int(customer.seat)
				seat_owners[lost_slot] = 0
				customer.phase = "leaving_angry"
				customer.progress = 0.0
				customer.mood = "angry"
				day_stats.lost += 1
				continue
		match customer.phase:
			"arriving":
				customer.progress = minf(1.0, customer.progress + delta / arrival_seconds)
				if customer.progress >= 1.0:
					customer.phase = "queue"
					customer.progress = 0.0
			"to_seat":
				customer.progress = minf(1.0, customer.progress + delta / seat_walk_seconds)
				if customer.progress >= 1.0:
					customer.phase = "seated"
					customer.progress = 0.0
			"seated":
				customer.progress += delta
				if customer.progress >= drinking_seconds or is_equal_approx(customer.progress, drinking_seconds):
					var slot: int = int(customer.table) * SEATS_PER_TABLE + int(customer.seat)
					seat_owners[slot] = 0
					customer.phase = "leaving"
					customer.progress = 0.0
					var tip := calculate_tip(customer.menu_id, customer.mood, int(customer.get("order_price", -1)))
					if tip > 0:
						if not pending_tips.has(slot):
							pending_tips[slot] = []
						pending_tips[slot].append(tip)
						tips_changed.emit(slot)
						tip_dropped.emit(slot, tip)
			"leaving", "leaving_angry":
				var leave_duration := seat_walk_seconds if customer.phase == "leaving" else arrival_seconds
				customer.progress = minf(1.0, customer.progress + delta / leave_duration)
				if customer.progress >= 1.0:
					customers.remove_at(index)
					customer_left.emit(customer.id)

	if active_order_id != -1:
		var active := customer_by_id(active_order_id)
		var duration := approach_seconds if active.phase == "approaching" else order_brew_seconds(active.menu_id)
		active.progress = minf(1.0, active.progress + delta / duration)
		if active.progress >= 1.0:
			active.progress = 0.0
			if active.phase == "approaching":
				active.phase = "coffee"
			else:
				_complete_active_order(active)

	if active_order_id == -1:
		for customer in customers:
			if customer.phase == "queue":
				active_order_id = customer.id
				customer.phase = "approaching"
				customer.progress = 0.0
				break

	if staff_level > 0:
		if pending_tips.is_empty():
			_staff_tip_timer = 0.0
		else:
			var interval := float(staff_def().auto_tip_interval)
			_staff_tip_timer += delta
			while _staff_tip_timer >= interval and not pending_tips.is_empty():
				_staff_tip_timer -= interval
				claim_tip(int(pending_tips.keys()[0]))

	if not day_closing:
		arrival_countdown -= delta
		while arrival_countdown <= 0.0:
			spawn_customer()
			arrival_countdown += randf_range(arrival_interval_min, arrival_interval_max)

	if not is_inf(day_duration_seconds):
		if not day_closing:
			day_elapsed += delta
			if day_elapsed >= day_duration_seconds:
				day_elapsed = day_duration_seconds
				day_closing = true
				day_closing_started.emit(day_number)
		if day_closing and customers.is_empty():
			var gross := int(day_stats.order_income) + int(day_stats.tip_income)
			var full_op_cost := roundi(float(gross) * operating_cost_rate)
			var total_due := full_op_cost + unpaid_operating_cost
			var paid_now := mini(coins, total_due)
			unpaid_operating_cost = total_due - paid_now
			coins -= paid_now
			if paid_now > 0:
				coins_spent.emit(coins)
			day_stats.operating_cost = full_op_cost
			day_stats.net_income = gross - full_op_cost
			day_stats["unpaid_operating_cost"] = unpaid_operating_cost
			day_paused = true
			day_ended.emit(day_number, day_stats.duplicate())


func start_next_day() -> void:
	day_number += 1
	day_elapsed = 0.0
	day_closing = false
	_reset_day_stats()
	day_paused = false
	arrival_countdown = first_arrival_seconds
	day_started.emit(day_number)


func day_progress() -> float:
	if is_inf(day_duration_seconds) or day_duration_seconds <= 0.0:
		return 0.0
	return clampf(day_elapsed / day_duration_seconds, 0.0, 1.0)


func customer_by_id(id: int) -> Dictionary:
	for customer in customers:
		if customer.id == id:
			return customer
	return {}


func queue_index(id: int) -> int:
	var index = 1
	for customer in customers:
		if customer.id == id:
			return index
		if customer.phase in ["arriving", "queue"]:
			index += 1
	return index


func seated_count() -> int:
	var count = 0
	for customer in customers:
		if customer.phase == "seated":
			count += 1
	return count


func claim_tip(slot: int) -> int:
	if not pending_tips.has(slot):
		return 0
	var amount: int = pending_tips[slot].pop_front()
	if pending_tips[slot].is_empty():
		pending_tips.erase(slot)
	tips_changed.emit(slot)
	day_stats.tip_income += amount
	_credit(amount)
	tip_claimed.emit(slot, amount)
	return amount


func _credit(amount: int) -> void:
	if unpaid_operating_cost > 0 and amount > 0:
		var settled := mini(amount, unpaid_operating_cost)
		unpaid_operating_cost -= settled
		amount -= settled
	coins += amount
	coins_earned.emit(coins)


func reset() -> void:
	unlocked_tables = 1
	coffee_maker_level = 1
	microwave_level = 1
	tip_level = 1
	promo_level = 1
	comfort_level = 1
	staff_level = 0
	_staff_tip_timer = 0.0
	arrival_interval_min = float(PROMO_TIERS[0].min_sec)
	arrival_interval_max = float(PROMO_TIERS[0].max_sec)
	patience_seconds = float(COMFORT_TIERS[0].patience)
	arrival_countdown = first_arrival_seconds
	customers.clear()
	seat_owners.fill(0)
	pending_tips.clear()
	coins = 0
	active_order_id = -1
	next_id = 1
	day_number = 1
	day_elapsed = 0.0
	day_closing = false
	day_paused = false
	unpaid_operating_cost = 0
	_reset_day_stats()
	_reset_menus()
	menus_changed.emit()
	facilities_changed.emit()


func to_save_dict() -> Dictionary:
	var serialized_tips: Dictionary = {}
	for slot_key in pending_tips.keys():
		var amounts: Array = pending_tips[slot_key]
		if not amounts.is_empty():
			serialized_tips[str(slot_key)] = amounts.duplicate()
	var saved_unpaid_op := unpaid_operating_cost
	if not day_paused:
		var day_gross := int(day_stats.get("order_income", 0)) + int(day_stats.get("tip_income", 0))
		saved_unpaid_op += roundi(float(day_gross) * operating_cost_rate)
	return {
		"version": 1,
		"coins": coins,
		"day_number": day_number + 1 if day_paused else day_number,
		"unlocked_tables": unlocked_tables,
		"coffee_maker_level": coffee_maker_level,
		"microwave_level": microwave_level,
		"tip_level": tip_level,
		"promo_level": promo_level,
		"comfort_level": comfort_level,
		"staff_level": staff_level,
		"menu_levels": menu_levels.duplicate(),
		"pending_tips": serialized_tips,
		"unpaid_operating_cost": saved_unpaid_op,
	}


func load_save_dict(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	reset()
	coins = maxi(0, int(data.get("coins", 0)))
	day_number = maxi(1, int(data.get("day_number", 1)))
	unlocked_tables = clampi(int(data.get("unlocked_tables", 1)), 1, MAX_TABLES)
	coffee_maker_level = clampi(int(data.get("coffee_maker_level", 1)), 1, MAX_COFFEE_MAKER_LEVEL)
	microwave_level = clampi(int(data.get("microwave_level", 1)), 1, MAX_MICROWAVE_LEVEL)
	tip_level = clampi(int(data.get("tip_level", 1)), 1, MAX_TIP_LEVEL)
	promo_level = clampi(int(data.get("promo_level", 1)), 1, MAX_PROMO_LEVEL)
	comfort_level = clampi(int(data.get("comfort_level", 1)), 1, MAX_COMFORT_LEVEL)
	staff_level = clampi(int(data.get("staff_level", 0)), 0, MAX_STAFF_LEVEL)
	unpaid_operating_cost = maxi(0, int(data.get("unpaid_operating_cost", 0)))

	var promo := promo_def()
	arrival_interval_min = float(promo.min_sec)
	arrival_interval_max = float(promo.max_sec)
	patience_seconds = float(comfort_def().patience)
	arrival_countdown = first_arrival_seconds

	var saved_menus: Variant = data.get("menu_levels", {})
	if saved_menus is Dictionary:
		for def in MENU_CATALOG:
			var menu_id: String = def.id
			if saved_menus.has(menu_id):
				menu_levels[menu_id] = clampi(int(saved_menus[menu_id]), 0, MAX_MENU_LEVEL)
	menu_levels[STARTING_MENU_ID] = maxi(1, menu_level(STARTING_MENU_ID))

	var saved_tips: Variant = data.get("pending_tips", {})
	if saved_tips is Dictionary:
		for slot_str in saved_tips.keys():
			var slot := int(slot_str)
			if slot < 0 or slot >= CAPACITY:
				continue
			var raw_list: Variant = saved_tips[slot_str]
			if raw_list is Array:
				var cleaned: Array = []
				for raw_amt in raw_list:
					var amt := int(raw_amt)
					if amt > 0:
						cleaned.append(amt)
				if not cleaned.is_empty():
					pending_tips[slot] = cleaned

	menus_changed.emit()
	facilities_changed.emit()
	for slot in range(CAPACITY):
		tips_changed.emit(slot)
	return true
