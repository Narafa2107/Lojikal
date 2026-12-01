extends Node

signal coins_earned(total: int)
signal tips_changed(slot: int)
signal customer_left(id: int)

@export var arrival_interval_min: float = 5.0
@export var arrival_interval_max: float = 7.0
@export var arrival_seconds: float = 2.8
@export var approach_seconds: float = 0.7
@export var coffee_seconds: float = 3.0
@export var seat_walk_seconds: float = 3.5
@export var drinking_seconds: float = 5.0

const CAPACITY := 12
const COFFEE_PRICE := 20
var customers: Array[Dictionary] = []
var active_order_id: int = -1
var next_id: int = 1
var coins: int = 0
var arrival_countdown: float
var seat_owners: Array[int] = []
# Each seat keeps individual unclaimed tips, even after the next guest sits down.
var pending_tips: Dictionary = {}


func _init() -> void:
	seat_owners.resize(CAPACITY)
	seat_owners.fill(0)
	arrival_countdown = randf_range(arrival_interval_min, arrival_interval_max)


func reserved_count() -> int:
	return CAPACITY - seat_owners.count(0)


func spawn_customer() -> bool:
	var seat := seat_owners.find(0)
	if seat == -1:
		return false
	seat_owners[seat] = next_id
	customers.append({"id": next_id, "table": int(seat / 4), "seat": seat % 4,
		"phase": "arriving", "progress": 0.0})
	next_id += 1
	return true


func advance(delta: float) -> void:
	for index in range(customers.size() - 1, -1, -1):
		var customer := customers[index]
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
					var slot: int = customer.table * 4 + customer.seat
					seat_owners[slot] = 0
					customer.phase = "leaving"
					customer.progress = 0.0
					if not pending_tips.has(slot):
						pending_tips[slot] = []
					pending_tips[slot].append(randi_range(5, 10))
					tips_changed.emit(slot)
			"leaving":
				customer.progress = minf(1.0, customer.progress + delta / seat_walk_seconds)
				if customer.progress >= 1.0:
					customers.remove_at(index)
					customer_left.emit(customer.id)
	if active_order_id != -1:
		var active = customer_by_id(active_order_id)
		var duration = approach_seconds if active.phase == "approaching" else coffee_seconds
		active.progress = minf(1.0, active.progress + delta / duration)
		if active.progress >= 1.0:
			active.progress = 0.0
			if active.phase == "approaching":
				active.phase = "coffee"
			else:
				active.phase = "to_seat"
				active_order_id = -1
				_credit(COFFEE_PRICE)
	if active_order_id == -1:
		for customer in customers:
			if customer.phase == "queue":
				active_order_id = customer.id
				customer.phase = "approaching"
				customer.progress = 0.0
				break

	arrival_countdown -= delta
	while arrival_countdown <= 0.0:
		spawn_customer()
		arrival_countdown += randf_range(arrival_interval_min, arrival_interval_max)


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
	_credit(amount)
	return amount


func _credit(amount: int) -> void:
	coins += amount
	coins_earned.emit(coins)


func reset() -> void:
	arrival_countdown = randf_range(arrival_interval_min, arrival_interval_max)
	customers.clear()
	seat_owners.fill(0)
	pending_tips.clear()
	coins = 0
	active_order_id = -1
	next_id = 1
