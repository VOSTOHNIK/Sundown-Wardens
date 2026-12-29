extends RefCounted

const ORDERS := [
	{"id":"industry","title":"Frontier Industry","description":"Construct 2 economic buildings.","event":"economy_build","target":2,"rewards":{"wood":35,"stone":20,"gold":8}},
	{"id":"garrison","title":"Reinforce the Garrison","description":"Recruit 3 soldiers.","event":"recruit","target":3,"rewards":{"food":35,"iron":5,"gold":15}},
	{"id":"patrol","title":"Clear the Approach","description":"Defeat 12 enemies.","event":"kill","target":12,"rewards":{"gold":25,"iron":8,"wood":20}},
	{"id":"fortify","title":"Fortify the Frontier","description":"Upgrade 2 buildings.","event":"upgrade","target":2,"rewards":{"stone":35,"wood":30,"gold":12}},
	{"id":"victory","title":"Hold the Line","description":"Defeat one complete enemy wave.","event":"wave_clear","target":1,"rewards":{"gold":30,"food":25,"iron":6}},
	{"id":"repairs","title":"Keep the Walls Standing","description":"Complete 2 defensive repairs.","event":"repair","target":2,"rewards":{"wood":25,"stone":35,"gold":10}}
]

var order_index := 0
var progress := 0
var completed_orders := 0
var total_orders := 0
var current_order: Dictionary = {}
var history: Array[String] = []

func _init() -> void:
	_select_order()

func _select_order() -> void:
	current_order = ORDERS[posmod(order_index, ORDERS.size())].duplicate(true)
	progress = 0

func register_event(event_id: String, amount: int = 1) -> Dictionary:
	if amount <= 0 or current_order.is_empty():
		return {}
	if str(current_order.get("event", "")) != event_id:
		return {}
	progress = mini(int(current_order.get("target", 1)), progress + amount)
	if progress < int(current_order.get("target", 1)):
		return {"progressed":true,"completed":false}
	var finished: Dictionary = current_order.duplicate(true)
	completed_orders += 1
	total_orders += 1
	history.append(str(finished.get("title", "Order")))
	if history.size() > 8:
		history.pop_front()
	order_index += 1
	_select_order()
	return {"progressed":true,"completed":true,"order":finished,"next_order":current_order.duplicate(true)}

func get_summary() -> String:
	if current_order.is_empty():
		return "FRONTIER ORDERS  •  No active order"
	return "⚑ %s  %d/%d  •  %s" % [str(current_order.get("title", "Frontier Order")), progress, int(current_order.get("target", 1)), str(current_order.get("description", ""))]

func get_report() -> String:
	var recent := "No orders completed yet."
	if not history.is_empty():
		recent = "Recent: " + " → ".join(history)
	return "ORDERS COMPLETED: %d\n%s\n%s" % [completed_orders, get_summary(), recent]

func save_state() -> Dictionary:
	return {"order_index":order_index,"progress":progress,"completed_orders":completed_orders,"total_orders":total_orders,"history":history.duplicate()}

func load_state(data: Dictionary) -> void:
	order_index = maxi(0, int(data.get("order_index", 0)))
	_select_order()
	progress = clampi(int(data.get("progress", 0)), 0, int(current_order.get("target", 1)))
	completed_orders = maxi(0, int(data.get("completed_orders", 0)))
	total_orders = maxi(completed_orders, int(data.get("total_orders", completed_orders)))
	history.clear()
	for item in data.get("history", []):
		history.append(str(item))
	if history.size() > 8:
		history = history.slice(history.size() - 8)
