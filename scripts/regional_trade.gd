extends RefCounted

const RESOURCE_IDS := ["wood", "stone", "gold", "food", "iron"]
const BASE_PRICES := {"wood":1.0,"stone":1.25,"gold":1.0,"food":0.85,"iron":2.4}
const STORAGE_PER_LEVEL := {"storehouse":120,"granary":180,"market":45}
const CONTRACTS := {
	"timber_convoy":{"title":"Timber convoy","resource":"wood","quantity":45,"reward":62,"duration":75.0,"risk":0.08},
	"stone_masons":{"title":"Stone masons","resource":"stone","quantity":35,"reward":61,"duration":90.0,"risk":0.10},
	"grain_barge":{"title":"Grain barge","resource":"food","quantity":55,"reward":52,"duration":65.0,"risk":0.06},
	"iron_caravan":{"title":"Iron caravan","resource":"iron","quantity":18,"reward":78,"duration":110.0,"risk":0.18},
	"royal_tax":{"title":"Royal levy","resource":"gold","quantity":24,"reward":0,"duration":45.0,"risk":0.0},
	"mixed_supplies":{"title":"Mixed supplies","resource":"wood","quantity":20,"reward":38,"duration":80.0,"risk":0.12},
	"frontier_tools":{"title":"Frontier tools","resource":"iron","quantity":10,"reward":54,"duration":95.0,"risk":0.14},
	"winter_rations":{"title":"Winter rations","resource":"food","quantity":42,"reward":46,"duration":70.0,"risk":0.05}
}
const ROUTE_NAMES := ["Old King's Road","Ashen Track","River Causeway","Northwatch Pass","Broken Mile","Pilgrim's Way"]
const ALERT_THRESHOLDS := {"wood":18,"stone":14,"gold":8,"food":24,"iron":6}

var inventory: Dictionary = {"wood":0,"stone":0,"gold":0,"food":0,"iron":0}
var reserved: Dictionary = {"wood":0,"stone":0,"gold":0,"food":0,"iron":0}
var capacity := 500
var overflow_lost: Dictionary = {"wood":0,"stone":0,"gold":0,"food":0,"iron":0}
var spoilage_total := 0
var fractional_spoilage := 0.0
var market_index: Dictionary = {}
var market_history: Array[Dictionary] = []
var active_contracts: Array[Dictionary] = []
var completed_contracts: Array[Dictionary] = []
var failed_contracts: Array[Dictionary] = []
var caravans: Array[Dictionary] = []
var route_status: Dictionary = {}
var route_reputation := 50.0
var trade_xp := 0
var trade_level := 1
var trade_perks: Array[String] = []
var last_report := "Trade office ready."
var last_event := ""
var event_cooldown := 0.0
var simulation_time := 0.0
var route_condition_timer := 0.0
var caravan_sequence := 0
var contract_sequence := 0
var ledger: Array[Dictionary] = []
var daily_imports: Dictionary = {}
var daily_exports: Dictionary = {}
var daily_gold_delta := 0
var day_marker := 1
var rng := RandomNumberGenerator.new()
var seed_value := 0

func _init(seed_input: int = 0) -> void:
	if seed_input != 0:
		seed_value = seed_input
		rng.seed = seed_value
	else:
		rng.randomize()
		seed_value = int(rng.seed)
	_initialize_market()
	_initialize_routes()

func _initialize_market() -> void:
	market_index.clear()
	for resource_id in RESOURCE_IDS:
		market_index[resource_id] = float(BASE_PRICES[resource_id])
		daily_imports[resource_id] = 0
		daily_exports[resource_id] = 0

func _initialize_routes() -> void:
	route_status.clear()
	for route_name in ROUTE_NAMES:
		route_status[route_name] = {"open":true,"danger":0.12,"travel_modifier":1.0,"last_used":-999.0,"runs":0}

func sync_inventory(resources: Dictionary) -> void:
	for resource_id in RESOURCE_IDS:
		inventory[resource_id] = maxi(0, int(resources.get(resource_id, 0)))
		reserved[resource_id] = mini(int(reserved.get(resource_id, 0)), int(inventory[resource_id]))

func export_inventory() -> Dictionary:
	var result := {}
	for resource_id in RESOURCE_IDS:
		result[resource_id] = int(inventory.get(resource_id, 0))
	return result

func get_available(resource_id: String) -> int:
	if not RESOURCE_IDS.has(resource_id):
		return 0
	return maxi(0, int(inventory.get(resource_id, 0)) - int(reserved.get(resource_id, 0)))

func get_reserved(resource_id: String) -> int:
	return int(reserved.get(resource_id, 0))

func get_total_stock() -> int:
	var total := 0
	for resource_id in RESOURCE_IDS:
		total += int(inventory.get(resource_id, 0))
	return total

func get_free_capacity() -> int:
	return maxi(0, capacity - get_total_stock())

func set_capacity(value: int) -> void:
	capacity = clampi(value, 100, 5000)
	_trim_overflow()

func add_resource(resource_id: String, amount: int, reason: String = "production") -> int:
	if not RESOURCE_IDS.has(resource_id) or amount <= 0:
		return 0
	var accepted := mini(amount, get_free_capacity())
	inventory[resource_id] = int(inventory.get(resource_id, 0)) + accepted
	if accepted < amount:
		overflow_lost[resource_id] = int(overflow_lost.get(resource_id, 0)) + amount - accepted
	_record("in", resource_id, accepted, reason)
	return accepted

func remove_resource(resource_id: String, amount: int, reason: String = "consumption") -> bool:
	if not RESOURCE_IDS.has(resource_id) or amount < 0:
		return false
	if get_available(resource_id) < amount:
		return false
	inventory[resource_id] = int(inventory[resource_id]) - amount
	_record("out", resource_id, amount, reason)
	return true

func reserve_resource(resource_id: String, amount: int) -> bool:
	if not RESOURCE_IDS.has(resource_id) or amount <= 0 or get_available(resource_id) < amount:
		return false
	reserved[resource_id] = int(reserved.get(resource_id, 0)) + amount
	return true

func release_reservation(resource_id: String, amount: int) -> void:
	if not RESOURCE_IDS.has(resource_id):
		return
	reserved[resource_id] = maxi(0, int(reserved.get(resource_id, 0)) - maxi(0, amount))

func consume_reservation(resource_id: String, amount: int, reason: String = "reserved order") -> bool:
	if not RESOURCE_IDS.has(resource_id) or amount <= 0:
		return false
	var held := int(reserved.get(resource_id, 0))
	if held < amount or int(inventory.get(resource_id, 0)) < amount:
		return false
	reserved[resource_id] = held - amount
	inventory[resource_id] = int(inventory[resource_id]) - amount
	_record("out", resource_id, amount, reason)
	return true

func _trim_overflow() -> void:
	var excess := get_total_stock() - capacity
	if excess <= 0:
		return
	for resource_id in ["food","wood","stone","iron","gold"]:
		if excess <= 0:
			break
		var available := get_available(resource_id)
		var lost := mini(available, excess)
		inventory[resource_id] = int(inventory[resource_id]) - lost
		overflow_lost[resource_id] = int(overflow_lost.get(resource_id, 0)) + lost
		excess -= lost

func calculate_storage(buildings: Array) -> int:
	var result := 500
	for entry in buildings:
		var kind := str(entry.get("type", ""))
		var level := maxi(1, int(entry.get("level", 1)))
		if kind == "storehouse":
			result += 180 * level
		elif kind == "granary":
			result += 220 * level
		elif kind == "market":
			result += 35 * level
	set_capacity(result)
	return capacity

func get_market_price(resource_id: String) -> float:
	return float(market_index.get(resource_id, 1.0))

func get_market_price_text(resource_id: String) -> String:
	return "%.2f" % get_market_price(resource_id)

func get_market_value(resource_id: String, quantity: int) -> int:
	return maxi(0, int(round(get_market_price(resource_id) * float(quantity))))

func get_market_snapshot() -> Dictionary:
	return market_index.duplicate(true)

func update_market(delta: float, climate: RefCounted, council: RefCounted) -> void:
	var pressure := {}
	for resource_id in RESOURCE_IDS:
		var stock_ratio := float(get_available(resource_id)) / maxf(1.0, float(capacity))
		var demand := float(daily_exports.get(resource_id, 0)) * 0.018
		var supply := float(daily_imports.get(resource_id, 0)) * 0.014
		var scarcity := clampf(0.45 - stock_ratio, -0.3, 0.45)
		var target := float(BASE_PRICES[resource_id]) * (1.0 + scarcity + demand - supply)
		var climate_bias := 1.0
		if resource_id == "food":
			climate_bias = 1.0 / maxf(0.6, climate.get_modifier("food"))
		elif resource_id == "wood":
			climate_bias = 1.0 / maxf(0.6, climate.get_modifier("wood"))
		var civic_bias := 1.0
		if council.get_morale() < 25.0 and resource_id == "food":
			civic_bias = 1.12
		target *= climate_bias * civic_bias
		market_index[resource_id] = clampf(lerpf(float(market_index[resource_id]), target, clampf(delta * 0.006, 0.0, 0.12)), float(BASE_PRICES[resource_id]) * 0.45, float(BASE_PRICES[resource_id]) * 2.8)
		pressure[resource_id] = target
	if simulation_time > 0.0 and int(simulation_time / 60.0) > market_history.size():
		market_history.append(market_index.duplicate(true))
		while market_history.size() > 24:
			market_history.pop_front()

func update(delta: float, day: int, resources: Dictionary, climate: RefCounted, council: RefCounted) -> Dictionary:
	var result := {"caravan_arrived":[],"caravan_lost":[],"contract_completed":[],"contract_failed":[],"day_changed":false}
	if delta <= 0.0:
		return result
	simulation_time += delta
	event_cooldown = maxf(0.0, event_cooldown - delta)
	sync_inventory(resources)
	update_market(delta, climate, council)
	route_condition_timer += delta
	if route_condition_timer >= 20.0:
		route_condition_timer = 0.0
		_update_route_conditions(climate)
	_advance_caravans(delta, result)
	_advance_contracts(delta, result)
	if day != day_marker:
		_on_new_day(day)
		result.day_changed = true
	_apply_spoilage(delta, climate)
	return result

func _update_route_conditions(climate: RefCounted) -> void:
	var weather_risk: int = int(climate.get_weather_risk())
	var rainfall := float(climate.get("rainfall"))
	for route_name in ROUTE_NAMES:
		var route: Dictionary = route_status[route_name]
		var danger := float(route.get("danger", 0.12))
		if weather_risk >= 3:
			danger += 0.012
		elif rainfall >= 0.8:
			danger += 0.006
		else:
			danger -= 0.0015
		if trade_perks.has("escorts"):
			danger -= 0.001
		route.danger = clampf(danger, 0.02, 0.85)
		route_status[route_name] = route

func _on_new_day(day: int) -> void:
	day_marker = day
	daily_imports.clear()
	daily_exports.clear()
	for resource_id in RESOURCE_IDS:
		daily_imports[resource_id] = 0
		daily_exports[resource_id] = 0
	_update_trade_level()

func _apply_spoilage(delta: float, climate: RefCounted) -> void:
	var rate := 0.000018
	if climate.get_season_id() == "winter":
		rate *= 0.45
	if str(climate.get("weather_id")) == "heatwave":
		rate *= 2.5
	if trade_perks.has("preservation"):
		rate *= 0.55
	var food := int(inventory.get("food", 0))
	fractional_spoilage += float(food) * rate * delta
	var loss := mini(food, int(floor(fractional_spoilage)))
	if loss > 0:
		fractional_spoilage -= float(loss)
		inventory.food = food - loss
		spoilage_total += loss
		_record("loss", "food", loss, "spoilage")

func _advance_caravans(delta: float, result: Dictionary) -> void:
	for index in range(caravans.size() - 1, -1, -1):
		var caravan: Dictionary = caravans[index]
		if bool(caravan.get("cancelled", false)):
			caravans.remove_at(index)
			continue
		caravan.progress = float(caravan.get("progress", 0.0)) + delta
		if float(caravan.progress) < float(caravan.duration):
			caravans[index] = caravan
			continue
		if rng.randf() < float(caravan.get("risk", 0.0)):
			route_reputation = maxf(0.0, route_reputation - 3.0)
			failed_contracts.append({"title":str(caravan.title),"reason":"Ambushed on the road","time":simulation_time})
			result.caravan_lost.append(str(caravan.title))
		else:
			var resource_id := str(caravan.resource)
			var quantity := int(caravan.quantity)
			var accepted := add_resource(resource_id, quantity, "caravan arrival")
			var payment := int(caravan.get("gold_reward", 0))
			if payment > 0:
				add_resource("gold", payment, "caravan payment")
			daily_imports[resource_id] = int(daily_imports.get(resource_id, 0)) + accepted
			route_reputation = clampf(route_reputation + 1.5, 0.0, 100.0)
			trade_xp += 8
			result.caravan_arrived.append(str(caravan.title))
			_record("arrival", resource_id, accepted, str(caravan.title))
		caravans.remove_at(index)
	_update_trade_level()

func _advance_contracts(delta: float, result: Dictionary) -> void:
	for index in range(active_contracts.size() - 1, -1, -1):
		var contract: Dictionary = active_contracts[index]
		contract.elapsed = float(contract.get("elapsed", 0.0)) + delta
		if float(contract.elapsed) < float(contract.deadline):
			active_contracts[index] = contract
			continue
		if bool(contract.get("auto_deliver", false)):
			var resource_id := str(contract.resource)
			var quantity := int(contract.quantity)
			if remove_resource(resource_id, quantity, "trade contract"):
				add_resource("gold", int(contract.reward), "contract reward")
				completed_contracts.append(contract.duplicate(true))
				result.contract_completed.append(str(contract.title))
				trade_xp += 14
				route_reputation = clampf(route_reputation + 2.0, 0.0, 100.0)
			else:
				failed_contracts.append({"title":str(contract.title),"reason":"Insufficient stock","time":simulation_time})
				result.contract_failed.append(str(contract.title))
				route_reputation = maxf(0.0, route_reputation - 2.0)
		else:
			failed_contracts.append({"title":str(contract.title),"reason":"Deadline passed","time":simulation_time})
			result.contract_failed.append(str(contract.title))
		active_contracts.remove_at(index)
	_update_trade_level()

func dispatch_caravan(route_name: String, resource_id: String, quantity: int, gold_reward: int = 0) -> Dictionary:
	if not route_status.has(route_name):
		return {"ok":false,"message":"Unknown trade route."}
	if not bool(route_status[route_name].open):
		return {"ok":false,"message":"This route is closed."}
	if not RESOURCE_IDS.has(resource_id) or quantity <= 0:
		return {"ok":false,"message":"Invalid cargo manifest."}
	if not remove_resource(resource_id, quantity, "caravan dispatch"):
		return {"ok":false,"message":"Not enough unreserved cargo."}
	caravan_sequence += 1
	var route: Dictionary = route_status[route_name]
	var duration := 48.0 * float(route.travel_modifier)
	var risk := clampf(float(route.danger) * (1.0 - route_reputation / 180.0), 0.02, 0.55)
	if trade_perks.has("escorts"):
		risk *= 0.65
	var caravan := {"id":caravan_sequence,"title":"Caravan #%d" % caravan_sequence,"route":route_name,"resource":resource_id,"quantity":quantity,"gold_reward":gold_reward,"progress":0.0,"duration":duration,"risk":risk}
	caravans.append(caravan)
	route.last_used = simulation_time
	route.runs = int(route.runs) + 1
	route_status[route_name] = route
	daily_exports[resource_id] = int(daily_exports.get(resource_id, 0)) + quantity
	return {"ok":true,"message":"Caravan dispatched along %s." % route_name,"caravan":caravan.duplicate(true)}

func buy_from_market(resource_id: String, quantity: int, resources: Dictionary) -> Dictionary:
	if not RESOURCE_IDS.has(resource_id) or quantity <= 0:
		return {"ok":false,"message":"Invalid market order."}
	var cost := get_market_value(resource_id, quantity)
	if int(resources.get("gold", 0)) < cost:
		return {"ok":false,"message":"Need %d gold for this order." % cost}
	if get_free_capacity() < quantity:
		return {"ok":false,"message":"Storage is full. Expand a storehouse first."}
	resources.gold = int(resources.gold) - cost
	add_resource(resource_id, quantity, "market purchase")
	daily_imports[resource_id] = int(daily_imports.get(resource_id, 0)) + quantity
	_record("trade", resource_id, quantity, "market purchase for %d gold" % cost)
	return {"ok":true,"message":"Bought %d %s for %d gold." % [quantity, resource_id, cost],"cost":cost}

func sell_to_market(resource_id: String, quantity: int, resources: Dictionary) -> Dictionary:
	if resource_id == "gold" or not RESOURCE_IDS.has(resource_id) or quantity <= 0:
		return {"ok":false,"message":"This market order is not available."}
	if not remove_resource(resource_id, quantity, "market sale"):
		return {"ok":false,"message":"Not enough unreserved stock."}
	var revenue := get_market_value(resource_id, quantity)
	resources.gold = int(resources.get("gold", 0)) + revenue
	daily_exports[resource_id] = int(daily_exports.get(resource_id, 0)) + quantity
	daily_gold_delta += revenue
	_record("trade", resource_id, quantity, "market sale for %d gold" % revenue)
	return {"ok":true,"message":"Sold %d %s for %d gold." % [quantity, resource_id, revenue],"revenue":revenue}

func accept_contract(contract_id: String) -> Dictionary:
	if not CONTRACTS.has(contract_id):
		return {"ok":false,"message":"Unknown contract."}
	if active_contracts.size() >= 3:
		return {"ok":false,"message":"The trade office can manage only three contracts."}
	for current in active_contracts:
		if str(current.id) == contract_id:
			return {"ok":false,"message":"This contract is already active."}
	var data: Dictionary = CONTRACTS[contract_id].duplicate(true)
	contract_sequence += 1
	data.id = contract_id
	data.uid = contract_sequence
	data.elapsed = 0.0
	data.deadline = float(data.duration)
	data.auto_deliver = true
	if trade_perks.has("negotiators"):
		data.reward = int(round(float(data.reward) * 1.12))
		data.deadline *= 1.12
	active_contracts.append(data)
	return {"ok":true,"message":"Contract accepted: %s." % str(data.title),"contract":data.duplicate(true)}

func cancel_contract(contract_uid: int) -> bool:
	for index in range(active_contracts.size()):
		if int(active_contracts[index].get("uid", -1)) == contract_uid:
			var contract: Dictionary = active_contracts[index]
			failed_contracts.append({"title":str(contract.title),"reason":"Cancelled","time":simulation_time})
			active_contracts.remove_at(index)
			route_reputation = maxf(0.0, route_reputation - 1.0)
			return true
	return false

func get_contract_catalog() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for contract_id in CONTRACTS.keys():
		var entry: Dictionary = CONTRACTS[contract_id].duplicate(true)
		entry.id = str(contract_id)
		result.append(entry)
	return result

func get_active_contracts() -> Array[Dictionary]:
	return active_contracts.duplicate(true)

func get_caravans() -> Array[Dictionary]:
	return caravans.duplicate(true)

func get_route_list() -> Array[String]:
	var result: Array[String] = []
	for route_name in ROUTE_NAMES:
		result.append(route_name)
	return result

func set_route_open(route_name: String, enabled: bool) -> bool:
	if not route_status.has(route_name):
		return false
	var route: Dictionary = route_status[route_name]
	route.open = enabled
	route_status[route_name] = route
	return true

func set_route_danger(route_name: String, danger: float) -> void:
	if not route_status.has(route_name):
		return
	var route: Dictionary = route_status[route_name]
	route.danger = clampf(danger, 0.0, 0.95)
	route_status[route_name] = route

func improve_route(route_name: String, timber_cost: int, stone_cost: int) -> Dictionary:
	if not route_status.has(route_name):
		return {"ok":false,"message":"Unknown route."}
	if get_available("wood") < timber_cost or get_available("stone") < stone_cost:
		return {"ok":false,"message":"Not enough materials to improve this road."}
	remove_resource("wood", timber_cost, "road improvement")
	remove_resource("stone", stone_cost, "road improvement")
	var route: Dictionary = route_status[route_name]
	route.danger = maxf(0.02, float(route.danger) - 0.08)
	route.travel_modifier = maxf(0.55, float(route.travel_modifier) - 0.08)
	route_status[route_name] = route
	trade_xp += 10
	_update_trade_level()
	return {"ok":true,"message":"Road improved: lower risk and faster caravans."}

func get_route_report(route_name: String) -> String:
	if not route_status.has(route_name):
		return "Unknown route."
	var route: Dictionary = route_status[route_name]
	return "%s\n%s\nRisk %.0f%% • Travel ×%.2f\nRuns: %d" % [route_name,"OPEN" if route.open else "CLOSED",float(route.danger)*100.0,float(route.travel_modifier),int(route.runs)]

func get_route_risk(route_name: String) -> float:
	return float(route_status.get(route_name, {}).get("danger", 1.0))

func get_trade_level_progress() -> float:
	if trade_level >= 5:
		return 1.0
	return float(trade_xp % 100) / 100.0

func _update_trade_level() -> void:
	trade_level = clampi(1 + int(floor(float(trade_xp) / 100.0)), 1, 5)

func unlock_trade_perk(perk_id: String) -> bool:
	var requirements := {"preservation":2,"escorts":2,"negotiators":3,"warehouses":4}
	if not requirements.has(perk_id) or trade_perks.has(perk_id):
		return false
	if trade_level < int(requirements[perk_id]):
		return false
	trade_perks.append(perk_id)
	if perk_id == "warehouses":
		set_capacity(capacity + 250)
	return true

func get_trade_perks() -> Array[String]:
	return trade_perks.duplicate()

func get_perk_title(perk_id: String) -> String:
	var titles := {"preservation":"Food Preservation","escorts":"Caravan Escorts","negotiators":"Skilled Negotiators","warehouses":"Expanded Warehousing"}
	return str(titles.get(perk_id, "Unknown Trade Perk"))

func get_perk_description(perk_id: String) -> String:
	var descriptions := {"preservation":"Reduce food spoilage by 45%.","escorts":"Reduce caravan ambush risk by 35%.","negotiators":"Improve contract rewards and deadlines by 12%.","warehouses":"Increase storage capacity by 250."}
	return str(descriptions.get(perk_id, ""))

func get_low_stock_alerts() -> Array[String]:
	var alerts: Array[String] = []
	for resource_id in RESOURCE_IDS:
		var threshold := int(ALERT_THRESHOLDS[resource_id])
		if get_available(resource_id) <= threshold:
			alerts.append("%s stock is low (%d)." % [resource_id.capitalize(), get_available(resource_id)])
	if get_free_capacity() <= 20:
		alerts.append("Storage is almost full.")
	return alerts

func get_supply_status() -> String:
	var lines: Array[String] = []
	for resource_id in RESOURCE_IDS:
		lines.append("%s  %d  (held %d)" % [resource_id.capitalize(), int(inventory[resource_id]), int(reserved[resource_id])])
	lines.append("Storage %d / %d" % [get_total_stock(), capacity])
	return "\n".join(lines)

func get_trade_report() -> String:
	var alerts: PackedStringArray = PackedStringArray(get_low_stock_alerts().slice(0, 2))
	var alert_text: String = "\n".join(alerts)
	var report: String = "TRADE OFFICE • LEVEL %d\nReputation %.0f / 100 • XP %d\n%s\nContracts %d / 3 • Caravans %d\n%s" % [trade_level, route_reputation, trade_xp, get_supply_status(), active_contracts.size(), caravans.size(), alert_text]
	return report

func get_market_report() -> String:
	var market_lines: PackedStringArray = PackedStringArray(["MARKET INDEX"])
	for resource_id in RESOURCE_IDS:
		market_lines.append("%s  ×%.2f  •  %d available" % [resource_id.capitalize(), get_market_price(resource_id), get_available(resource_id)])
	return "\n".join(market_lines)

func get_ledger(limit: int = 12) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var start := maxi(0, ledger.size() - maxi(1, limit))
	for index in range(start, ledger.size()):
		result.append(ledger[index].duplicate(true))
	return result

func _record(direction: String, resource_id: String, amount: int, reason: String) -> void:
	if amount <= 0:
		return
	ledger.append({"time":simulation_time,"direction":direction,"resource":resource_id,"amount":amount,"reason":reason})
	while ledger.size() > 80:
		ledger.pop_front()

func get_daily_summary() -> Dictionary:
	return {"imports":daily_imports.duplicate(true),"exports":daily_exports.duplicate(true),"gold_delta":daily_gold_delta,"spoilage":spoilage_total}

func get_debug_snapshot() -> Dictionary:
	return {"inventory":inventory.duplicate(true),"reserved":reserved.duplicate(true),"capacity":capacity,"trade_level":trade_level,"trade_xp":trade_xp,"reputation":route_reputation,"contracts":active_contracts.size(),"caravans":caravans.size(),"market":market_index.duplicate(true)}

func reset() -> void:
	inventory = {"wood":0,"stone":0,"gold":0,"food":0,"iron":0}
	reserved = {"wood":0,"stone":0,"gold":0,"food":0,"iron":0}
	capacity = 500
	overflow_lost = {"wood":0,"stone":0,"gold":0,"food":0,"iron":0}
	spoilage_total = 0
	fractional_spoilage = 0.0
	active_contracts.clear()
	completed_contracts.clear()
	failed_contracts.clear()
	caravans.clear()
	route_reputation = 50.0
	trade_xp = 0
	trade_level = 1
	trade_perks.clear()
	last_report = "Trade office ready."
	last_event = ""
	event_cooldown = 0.0
	simulation_time = 0.0
	route_condition_timer = 0.0
	caravan_sequence = 0
	contract_sequence = 0
	ledger.clear()
	daily_gold_delta = 0
	day_marker = 1
	_initialize_market()
	_initialize_routes()

func save_state() -> Dictionary:
	return {"inventory":inventory.duplicate(true),"reserved":reserved.duplicate(true),"capacity":capacity,"overflow_lost":overflow_lost.duplicate(true),"spoilage_total":spoilage_total,"fractional_spoilage":fractional_spoilage,"market_index":market_index.duplicate(true),"market_history":market_history.duplicate(true),"active_contracts":active_contracts.duplicate(true),"completed_contracts":completed_contracts.duplicate(true),"failed_contracts":failed_contracts.duplicate(true),"caravans":caravans.duplicate(true),"route_status":route_status.duplicate(true),"route_reputation":route_reputation,"trade_xp":trade_xp,"trade_level":trade_level,"trade_perks":trade_perks.duplicate(),"simulation_time":simulation_time,"route_condition_timer":route_condition_timer,"caravan_sequence":caravan_sequence,"contract_sequence":contract_sequence,"ledger":ledger.duplicate(true),"daily_imports":daily_imports.duplicate(true),"daily_exports":daily_exports.duplicate(true),"daily_gold_delta":daily_gold_delta,"day_marker":day_marker,"seed_value":seed_value,"rng_state":rng.state}

func load_state(data: Dictionary) -> void:
	inventory = data.get("inventory", inventory).duplicate(true)
	reserved = data.get("reserved", reserved).duplicate(true)
	for resource_id in RESOURCE_IDS:
		inventory[resource_id] = maxi(0, int(inventory.get(resource_id, 0)))
		reserved[resource_id] = clampi(int(reserved.get(resource_id, 0)), 0, int(inventory[resource_id]))
	capacity = clampi(int(data.get("capacity", 500)), 100, 5000)
	overflow_lost = data.get("overflow_lost", overflow_lost).duplicate(true)
	spoilage_total = maxi(0, int(data.get("spoilage_total", 0)))
	fractional_spoilage = clampf(float(data.get("fractional_spoilage", 0.0)), 0.0, 1.0)
	market_index = data.get("market_index", market_index).duplicate(true)
	for resource_id in RESOURCE_IDS:
		market_index[resource_id] = clampf(float(market_index.get(resource_id, BASE_PRICES[resource_id])), float(BASE_PRICES[resource_id])*0.45, float(BASE_PRICES[resource_id])*2.8)
	# JSON.parse_string returns untyped Arrays. Restore each typed collection
	# entry-by-entry so malformed or legacy save data cannot break typed assignment.
	market_history.clear()
	for item in data.get("market_history", []):
		if item is Dictionary:
			market_history.append(item.duplicate(true))
	active_contracts.clear()
	for item in data.get("active_contracts", []):
		if item is Dictionary:
			active_contracts.append(item.duplicate(true))
	completed_contracts.clear()
	for item in data.get("completed_contracts", []):
		if item is Dictionary:
			completed_contracts.append(item.duplicate(true))
	failed_contracts.clear()
	for item in data.get("failed_contracts", []):
		if item is Dictionary:
			failed_contracts.append(item.duplicate(true))
	caravans.clear()
	for item in data.get("caravans", []):
		if item is Dictionary:
			caravans.append(item.duplicate(true))
	route_status = data.get("route_status", route_status).duplicate(true)
	for route_name in ROUTE_NAMES:
		if not route_status.has(route_name):
			route_status[route_name] = {"open":true,"danger":0.12,"travel_modifier":1.0,"last_used":-999.0,"runs":0}
	route_reputation = clampf(float(data.get("route_reputation", 50.0)), 0.0, 100.0)
	trade_xp = maxi(0, int(data.get("trade_xp", 0)))
	trade_level = clampi(int(data.get("trade_level", 1)), 1, 5)
	trade_perks = []
	for perk_id in data.get("trade_perks", []):
		if ["preservation","escorts","negotiators","warehouses"].has(str(perk_id)):
			trade_perks.append(str(perk_id))
	simulation_time = maxf(0.0, float(data.get("simulation_time", 0.0)))
	route_condition_timer = clampf(float(data.get("route_condition_timer", 0.0)), 0.0, 20.0)
	caravan_sequence = maxi(0, int(data.get("caravan_sequence", 0)))
	contract_sequence = maxi(0, int(data.get("contract_sequence", 0)))
	ledger.clear()
	for item in data.get("ledger", []):
		if item is Dictionary:
			ledger.append(item.duplicate(true))
	daily_imports = data.get("daily_imports", {}).duplicate(true)
	daily_exports = data.get("daily_exports", {}).duplicate(true)
	daily_gold_delta = int(data.get("daily_gold_delta", 0))
	day_marker = maxi(1, int(data.get("day_marker", 1)))
	seed_value = int(data.get("seed_value", seed_value))
	rng.seed = seed_value if seed_value != 0 else 10007
	rng.state = int(data.get("rng_state", rng.state))
	_trim_overflow()

func get_resource_wood() -> int:
	return get_available("wood")

func get_resource_stone() -> int:
	return get_available("stone")

func get_resource_gold() -> int:
	return get_available("gold")

func get_resource_food() -> int:
	return get_available("food")

func get_resource_iron() -> int:
	return get_available("iron")

func get_wood_price() -> float:
	return get_market_price("wood")

func get_stone_price() -> float:
	return get_market_price("stone")

func get_gold_price() -> float:
	return get_market_price("gold")

func get_food_price() -> float:
	return get_market_price("food")

func get_iron_price() -> float:
	return get_market_price("iron")

func get_wood_stock() -> int:
	return int(inventory.get("wood", 0))

func get_stone_stock() -> int:
	return int(inventory.get("stone", 0))

func get_gold_stock() -> int:
	return int(inventory.get("gold", 0))

func get_food_stock() -> int:
	return int(inventory.get("food", 0))

func get_iron_stock() -> int:
	return int(inventory.get("iron", 0))

func get_contract_count() -> int:
	return active_contracts.size()

func get_caravan_count() -> int:
	return caravans.size()

func get_completed_contract_count() -> int:
	return completed_contracts.size()

func get_failed_contract_count() -> int:
	return failed_contracts.size()

func get_total_imports(resource_id: String) -> int:
	return int(daily_imports.get(resource_id, 0))

func get_total_exports(resource_id: String) -> int:
	return int(daily_exports.get(resource_id, 0))

func get_trade_reputation() -> float:
	return route_reputation

func get_trade_experience() -> int:
	return trade_xp

func get_trade_rank() -> int:
	return trade_level

func get_storage_capacity() -> int:
	return capacity

func get_spoilage_total() -> int:
	return spoilage_total

func get_overflow_lost(resource_id: String) -> int:
	return int(overflow_lost.get(resource_id, 0))

func has_trade_perk(perk_id: String) -> bool:
	return trade_perks.has(perk_id)

func get_active_route_count() -> int:
	var count := 0
	for route in route_status.values():
		if bool(route.get("open", false)):
			count += 1
	return count

func get_average_route_risk() -> float:
	if route_status.is_empty():
		return 0.0
	var total := 0.0
	for route in route_status.values():
		total += float(route.get("danger", 0.0))
	return total / float(route_status.size())

func get_best_trade_route() -> String:
	var best := ""
	var best_score := -INF
	for route_name in ROUTE_NAMES:
		var route: Dictionary = route_status[route_name]
		var score := (1.0 - float(route.danger)) / maxf(0.1, float(route.travel_modifier))
		if bool(route.open) and score > best_score:
			best_score = score
			best = route_name
	return best

func get_trade_warning() -> String:
	var alerts := get_low_stock_alerts()
	if not alerts.is_empty():
		return alerts[0]
	if not caravans.is_empty():
		return "Caravans are traveling. Check their routes for danger."
	return "Trade routes are operating normally."

func get_route_count() -> int:
	return ROUTE_NAMES.size()

func get_contract_catalog_count() -> int:
	return CONTRACTS.size()

func get_market_trend(resource_id: String) -> String:
	var current := get_market_price(resource_id)
	var base := float(BASE_PRICES.get(resource_id, 1.0))
	if current > base * 1.12:
		return "RISING"
	if current < base * 0.88:
		return "FALLING"
	return "STABLE"

func get_market_trend_icon(resource_id: String) -> String:
	match get_market_trend(resource_id):
		"RISING": return "▲"
		"FALLING": return "▼"
	return "—"

func get_contract_status_text(contract: Dictionary) -> String:
	var remaining := maxf(0.0, float(contract.get("deadline", 0.0)) - float(contract.get("elapsed", 0.0)))
	return "%s • %d %s • %d gold • %.0fs" % [str(contract.get("title", "Contract")), int(contract.get("quantity", 0)), str(contract.get("resource", "")), int(contract.get("reward", 0)), remaining]

func get_caravan_status_text(caravan: Dictionary) -> String:
	var duration := maxf(0.1, float(caravan.get("duration", 1.0)))
	var progress := clampf(float(caravan.get("progress", 0.0)) / duration, 0.0, 1.0)
	return "%s • %s • %d%%" % [str(caravan.get("title", "Caravan")), str(caravan.get("route", "Road")), int(round(progress * 100.0))]

func get_caravan_eta(caravan: Dictionary) -> float:
	return maxf(0.0, float(caravan.get("duration", 0.0)) - float(caravan.get("progress", 0.0)))

func get_storage_pressure() -> float:
	return clampf(float(get_total_stock()) / maxf(1.0, float(capacity)), 0.0, 1.0)

func get_storage_pressure_title() -> String:
	var pressure := get_storage_pressure()
	if pressure >= 0.95:
		return "CRITICAL"
	if pressure >= 0.8:
		return "HIGH"
	if pressure >= 0.55:
		return "MODERATE"
	return "LOW"

func get_export_capacity(resource_id: String) -> int:
	return get_available(resource_id)

func get_import_capacity() -> int:
	return get_free_capacity()

func get_contract_deadline(uid: int) -> float:
	for contract in active_contracts:
		if int(contract.get("uid", -1)) == uid:
			return maxf(0.0, float(contract.deadline) - float(contract.elapsed))
	return -1.0

func get_contract_reward(uid: int) -> int:
	for contract in active_contracts:
		if int(contract.get("uid", -1)) == uid:
			return int(contract.reward)
	return 0

func get_contract_resource(uid: int) -> String:
	for contract in active_contracts:
		if int(contract.get("uid", -1)) == uid:
			return str(contract.resource)
	return ""

func get_contract_quantity(uid: int) -> int:
	for contract in active_contracts:
		if int(contract.get("uid", -1)) == uid:
			return int(contract.quantity)
	return 0

func get_caravan_by_id(caravan_id: int) -> Dictionary:
	for caravan in caravans:
		if int(caravan.get("id", -1)) == caravan_id:
			return caravan.duplicate(true)
	return {}

func get_route_is_open(route_name: String) -> bool:
	return bool(route_status.get(route_name, {}).get("open", false))

func get_route_runs(route_name: String) -> int:
	return int(route_status.get(route_name, {}).get("runs", 0))

func get_route_travel_modifier(route_name: String) -> float:
	return float(route_status.get(route_name, {}).get("travel_modifier", 1.0))

func get_resource_shortage(resource_id: String) -> bool:
	return get_available(resource_id) <= int(ALERT_THRESHOLDS.get(resource_id, 0))

func get_resource_surplus(resource_id: String) -> bool:
	return get_available(resource_id) >= int(float(capacity) * 0.22)

func get_resource_balance(resource_id: String) -> int:
	return get_available(resource_id) - int(ALERT_THRESHOLDS.get(resource_id, 0))

func get_net_trade_balance(resource_id: String) -> int:
	return int(daily_imports.get(resource_id, 0)) - int(daily_exports.get(resource_id, 0))

func get_economy_grade() -> String:
	var score := route_reputation * 0.45 + float(trade_level) * 10.0 + minf(float(get_total_stock()) / maxf(1.0, float(capacity)), 1.0) * 15.0
	if score >= 80.0:
		return "PROSPEROUS"
	if score >= 60.0:
		return "HEALTHY"
	if score >= 40.0:
		return "STRAINED"
	return "FRAGILE"

func get_economy_score() -> float:
	return route_reputation * 0.45 + float(trade_level) * 10.0 + minf(float(get_total_stock()) / maxf(1.0, float(capacity)), 1.0) * 15.0

func get_route_recommendation() -> String:
	var best := get_best_trade_route()
	if best.is_empty():
		return "No safe trade route is open."
	return "Recommended route: %s (risk %.0f%%)." % [best, get_route_risk(best) * 100.0]

func get_resource_tooltip(resource_id: String) -> String:
	return "%s: %d available, %d reserved. Market ×%.2f. %s" % [resource_id.capitalize(),get_available(resource_id),get_reserved(resource_id),get_market_price(resource_id),get_market_trend(resource_id)]

func get_full_report() -> String:
	return "%s\n\n%s\n\n%s\n\n%s" % [get_trade_report(),get_market_report(),get_route_recommendation(),get_economy_grade()]

func validate_state() -> Array[String]:
	var issues: Array[String] = []
	for resource_id in RESOURCE_IDS:
		if int(inventory.get(resource_id, -1)) < 0:
			issues.append("Negative stock: " + resource_id)
		if int(reserved.get(resource_id, -1)) > int(inventory.get(resource_id, 0)):
			issues.append("Reservation exceeds stock: " + resource_id)
	if get_total_stock() > capacity:
		issues.append("Storage capacity exceeded.")
	if trade_level != clampi(1 + int(floor(float(trade_xp) / 100.0)), 1, 5):
		issues.append("Trade rank is out of sync with experience.")
	return issues


func get_route_rankings_text() -> String:
	var lines: Array[String] = ["TRADE ROUTE RANKINGS"]
	for index in range(get_route_rankings().size()):
		var entry: Dictionary = get_route_rankings()[index]
		lines.append("%d. %s • efficiency %.2f • risk %.0f%%" % [index + 1,str(entry.name),float(entry.efficiency),float(entry.danger) * 100.0])
	return "\n".join(lines)

func get_contract_board_text() -> String:
	var lines: Array[String] = ["AVAILABLE CONTRACTS"]
	for entry in get_contract_catalog():
		lines.append("%s — %d %s → %d gold / %.0fs" % [str(entry.title),int(entry.quantity),str(entry.resource),int(entry.reward),float(entry.duration)])
	return "\n".join(lines)

func get_active_contract_report() -> String:
	if active_contracts.is_empty():
		return "No active trade contracts."
	var lines: Array[String] = ["ACTIVE CONTRACTS"]
	for contract in active_contracts:
		lines.append(get_contract_status_text(contract))
	return "\n".join(lines)

func get_caravan_report() -> String:
	if caravans.is_empty():
		return "No caravans on the road."
	var lines: Array[String] = ["CARAVAN REGISTER"]
	for caravan in caravans:
		lines.append("%s • %s • ETA %.0fs • risk %.0f%%" % [str(caravan.title),str(caravan.route),get_caravan_eta(caravan),float(caravan.risk)*100.0])
	return "\n".join(lines)

func get_storage_report() -> String:
	var lines: Array[String] = ["WAREHOUSE REGISTER"]
	for resource_id in RESOURCE_IDS:
		lines.append("%s: %d / %d reserved" % [resource_id.capitalize(),int(inventory[resource_id]),int(reserved[resource_id])])
	lines.append("Capacity: %d / %d (%d%%)" % [get_total_stock(),capacity,get_inventory_fill_percent()])
	lines.append("Overflow lost: %d" % _get_total_overflow())
	lines.append("Spoiled food: %d" % spoilage_total)
	return "\n".join(lines)

func _get_total_overflow() -> int:
	var total := 0
	for resource_id in RESOURCE_IDS:
		total += int(overflow_lost.get(resource_id, 0))
	return total

func get_economy_dashboard() -> Dictionary:
	return {
		"grade":get_economy_grade(),
		"score":get_economy_score(),
		"reputation":route_reputation,
		"level":trade_level,
		"experience":trade_xp,
		"storage":get_total_stock(),
		"capacity":capacity,
		"storage_ratio":get_storage_pressure(),
		"active_contracts":active_contracts.size(),
		"caravans":caravans.size(),
		"success_rate":get_contract_completion_rate(),
		"daily_volume":get_daily_trade_volume(),
		"daily_gold":daily_gold_delta
	}

func get_resource_flow_report() -> String:
	var lines: Array[String] = ["DAILY RESOURCE FLOW"]
	for resource_id in RESOURCE_IDS:
		lines.append("%s  +%d / -%d / net %+d" % [resource_id.capitalize(),int(daily_imports.get(resource_id,0)),int(daily_exports.get(resource_id,0)),get_net_trade_balance(resource_id)])
	return "\n".join(lines)

func get_resource_balance_report() -> String:
	var lines: Array[String] = ["STOCK BALANCE"]
	for resource_id in RESOURCE_IDS:
		var stock := int(inventory.get(resource_id,0))
		var held := int(reserved.get(resource_id,0))
		var threshold := int(ALERT_THRESHOLDS.get(resource_id,0))
		var state := "LOW" if stock - held <= threshold else "OK"
		lines.append("%s %d available • %s" % [resource_id.capitalize(),stock-held,state])
	return "\n".join(lines)

func get_trade_history_report() -> String:
	var lines: Array[String] = ["RECENT LEDGER"]
	for entry in get_ledger(8):
		lines.append("%s %s %d %s • %s" % [str(entry.direction).to_upper(),str(entry.resource),int(entry.amount),str(entry.reason),str(int(entry.time))])
	return "\n".join(lines)

func get_contract_board_entry(contract_id: String) -> Dictionary:
	if not CONTRACTS.has(contract_id):
		return {}
	var entry: Dictionary = CONTRACTS[contract_id].duplicate(true)
	entry.id = contract_id
	entry.accepted = false
	for active in active_contracts:
		if str(active.get("id","")) == contract_id:
			entry.accepted = true
	return entry

func get_contract_available(contract_id: String) -> bool:
	if not CONTRACTS.has(contract_id) or active_contracts.size() >= 3:
		return false
	for active in active_contracts:
		if str(active.get("id","")) == contract_id:
			return false
	return true

func get_contract_affordability(contract_id: String) -> bool:
	if not CONTRACTS.has(contract_id):
		return false
	var contract: Dictionary = CONTRACTS[contract_id]
	return get_available(str(contract.resource)) >= int(contract.quantity)

func get_contract_acceptance_report(contract_id: String) -> String:
	var entry := get_contract_board_entry(contract_id)
	if entry.is_empty():
		return "Contract not found."
	if not get_contract_available(contract_id):
		return "Contract unavailable or trade office is full."
	var resource_id := str(entry.resource)
	var enough := get_contract_affordability(contract_id)
	return "%s • %d %s required • %d gold reward • %s" % [str(entry.title),int(entry.quantity),resource_id,int(entry.reward),"stock ready" if enough else "stock short"]

func get_caravan_manifest(caravan_id: int) -> Dictionary:
	var caravan := get_caravan_by_id(caravan_id)
	if caravan.is_empty():
		return {}
	return {"id":caravan_id,"route":caravan.route,"cargo":caravan.resource,"quantity":caravan.quantity,"risk":caravan.risk,"eta":get_caravan_eta(caravan)}

func get_route_availability_report() -> String:
	var lines: Array[String] = ["ROAD AVAILABILITY"]
	for route_name in ROUTE_NAMES:
		var route: Dictionary = route_status[route_name]
		lines.append("%s • %s • %s" % [route_name,"OPEN" if route.open else "CLOSED",get_route_danger_title(route_name)])
	return "\n".join(lines)

func get_route_safety_bonus(route_name: String) -> float:
	if not route_status.has(route_name):
		return 0.0
	return clampf(route_reputation / 200.0 + (0.08 if trade_perks.has("escorts") else 0.0),0.0,0.65)

func get_effective_route_risk(route_name: String) -> float:
	return clampf(get_route_risk(route_name) - get_route_safety_bonus(route_name),0.01,0.95)

func get_route_travel_time(route_name: String) -> float:
	return 48.0 * get_route_travel_modifier(route_name)

func get_trade_office_status() -> String:
	return "%s • Level %d • Reputation %.0f • %d XP" % [get_trade_level_title(),trade_level,route_reputation,trade_xp]

func get_trade_office_capacity_text() -> String:
	return "%d / %d storage • %d active contracts • %d caravans" % [get_total_stock(),capacity,active_contracts.size(),caravans.size()]

func get_market_price_change(resource_id: String) -> float:
	return get_market_price(resource_id) - float(BASE_PRICES.get(resource_id,1.0))

func get_market_price_change_percent(resource_id: String) -> float:
	var base := float(BASE_PRICES.get(resource_id,1.0))
	return get_market_price_change(resource_id) / maxf(0.01,base) * 100.0

func get_market_price_description(resource_id: String) -> String:
	var change := get_market_price_change_percent(resource_id)
	if change >= 15.0:
		return "High demand"
	if change <= -15.0:
		return "Oversupplied"
	return "Balanced market"

func get_market_price_report() -> String:
	var lines: Array[String] = ["MARKET PRICE REPORT"]
	for resource_id in RESOURCE_IDS:
		lines.append("%s ×%.2f • %+0.1f%% • %s" % [resource_id.capitalize(),get_market_price(resource_id),get_market_price_change_percent(resource_id),get_market_price_description(resource_id)])
	return "\n".join(lines)

func get_resource_export_advice(resource_id: String) -> String:
	if not RESOURCE_IDS.has(resource_id):
		return "Unknown resource."
	var stock := get_available(resource_id)
	var threshold := int(ALERT_THRESHOLDS[resource_id])
	if stock <= threshold:
		return "Do not export: reserves are below the safety threshold."
	if stock >= int(float(capacity) * 0.25):
		return "Surplus available: exports can be considered."
	return "Maintain current reserves before exporting."

func get_resource_import_advice(resource_id: String) -> String:
	if not RESOURCE_IDS.has(resource_id):
		return "Unknown resource."
	if get_resource_shortage(resource_id):
		return "Priority import recommended."
	if get_resource_surplus(resource_id):
		return "No urgent import required."
	return "Import only if a contract or construction project requires it."

func get_best_export_resource() -> String:
	var best := ""
	var best_value := 0.0
	for resource_id in RESOURCE_IDS:
		if resource_id == "gold":
			continue
		var surplus := get_available(resource_id) - int(ALERT_THRESHOLDS[resource_id])
		var value := float(surplus) * get_market_price(resource_id)
		if surplus > 0 and value > best_value:
			best = resource_id
			best_value = value
	return best

func get_best_import_resource() -> String:
	var best := ""
	var worst_ratio := INF
	for resource_id in RESOURCE_IDS:
		var ratio := float(get_available(resource_id)) / maxf(1.0,float(ALERT_THRESHOLDS[resource_id]))
		if ratio < worst_ratio:
			worst_ratio = ratio
			best = resource_id
	return best

func get_trade_recommendations() -> Array[String]:
	var recommendations: Array[String] = []
	var import_target := get_best_import_resource()
	var export_target := get_best_export_resource()
	if not import_target.is_empty():
		recommendations.append(get_resource_import_advice(import_target))
	if not export_target.is_empty():
		recommendations.append(get_resource_export_advice(export_target))
	recommendations.append(get_route_recommendation())
	if get_storage_pressure() > 0.85:
		recommendations.append("Storage pressure is high; upgrade warehouses.")
	return recommendations

func get_trade_recommendation_text() -> String:
	return "\n".join(get_trade_recommendations())

func get_trade_achievement_progress() -> Dictionary:
	return {
		"first_contract":completed_contracts.size() >= 1,
		"five_contracts":completed_contracts.size() >= 5,
		"ten_caravans":caravan_sequence >= 10,
		"trusted_routes":route_reputation >= 75.0,
		"master_merchant":trade_level >= 5,
		"full_warehouse":get_storage_pressure() >= 0.95
	}

func get_trade_achievement_count() -> int:
	var count := 0
	for achieved in get_trade_achievement_progress().values():
		if bool(achieved):
			count += 1
	return count

func get_trade_statistics_text() -> String:
	var stats: Dictionary = get_all_statistics()
	return "Trade rank %d • Reputation %.0f\nContracts %.0f%% • Volume %d\nSpoilage %d • Overflow %d" % [trade_level,route_reputation,float(stats.contract_success)*100.0,int(stats.volume),spoilage_total,_get_total_overflow()]

func get_trade_save_version() -> int:
	return 1

func migrate_legacy_state(data: Dictionary) -> Dictionary:
	var migrated := data.duplicate(true)
	if not migrated.has("capacity"):
		migrated.capacity = 500
	if not migrated.has("market_index"):
		migrated.market_index = BASE_PRICES.duplicate(true)
	if not migrated.has("route_status"):
		migrated.route_status = {}
	if not migrated.has("trade_level"):
		migrated.trade_level = 1
	return migrated

func get_trade_snapshot_for_ui() -> Dictionary:
	return {
		"office":get_trade_office_status(),
		"storage":get_trade_office_capacity_text(),
		"market":get_market_snapshot(),
		"routes":get_all_route_status(),
		"contracts":get_active_contracts(),
		"caravans":get_all_caravans(),
		"alerts":get_all_warnings(),
		"recommendations":get_trade_recommendations()
	}


func get_caravan_risk_summary() -> String:
	if caravans.is_empty():
		return "No caravans on the road."
	var high_risk := 0
	for caravan in caravans:
		if float(caravan.get("risk", 0.0)) >= 0.2:
			high_risk += 1
	return "%d caravan(s) traveling • %d high-risk" % [caravans.size(), high_risk]


func get_route_rankings() -> Array[Dictionary]:
	var rankings: Array[Dictionary] = []
	for route_name in ROUTE_NAMES:
		var route: Dictionary = route_status.get(route_name, {})
		if route.is_empty():
			continue
		var danger: float = float(route.get("danger", 1.0))
		var travel: float = maxf(0.1, float(route.get("travel_modifier", 1.0)))
		var efficiency: float = (1.0 - danger) / travel
		rankings.append({"name":route_name,"danger":danger,"efficiency":efficiency,"open":bool(route.get("open", false))})
	rankings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a.open) != bool(b.open):
			return bool(a.open)
		return float(a.efficiency) > float(b.efficiency)
	)
	return rankings

func get_inventory_fill_percent() -> int:
	if capacity <= 0:
		return 0
	return clampi(int(round(float(get_total_stock()) / float(capacity) * 100.0)), 0, 100)

func get_contract_completion_rate() -> float:
	var total: int = completed_contracts.size() + failed_contracts.size()
	if total <= 0:
		return 0.0
	return float(completed_contracts.size()) / float(total)

func get_daily_trade_volume() -> int:
	var total: int = 0
	for resource_id in RESOURCE_IDS:
		total += int(daily_imports.get(resource_id, 0))
		total += int(daily_exports.get(resource_id, 0))
	return total

func get_route_danger_title(route_name: String) -> String:
	var risk: float = get_route_risk(route_name)
	if risk >= 0.35:
		return "Deadly"
	if risk >= 0.22:
		return "Dangerous"
	if risk >= 0.12:
		return "Risky"
	return "Safe"

func get_trade_level_title() -> String:
	match trade_level:
		1: return "Peddler"
		2: return "Trader"
		3: return "Merchant"
		4: return "Magnate"
		_: return "Trade Master"

func get_all_statistics() -> Dictionary:
	return {
		"contract_success": get_contract_completion_rate(),
		"volume": get_daily_trade_volume(),
		"completed_contracts": completed_contracts.size(),
		"failed_contracts": failed_contracts.size(),
		"caravans_sent": caravan_sequence,
		"reputation": route_reputation,
		"spoilage": spoilage_total,
		"overflow": _get_total_overflow()
	}

func get_all_route_status() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for route_name in ROUTE_NAMES:
		var route: Dictionary = route_status.get(route_name, {})
		if route.is_empty():
			continue
		var entry: Dictionary = route.duplicate(true)
		entry["name"] = route_name
		entry["risk_title"] = get_route_danger_title(route_name)
		result.append(entry)
	return result

func get_all_caravans() -> Array[Dictionary]:
	return caravans.duplicate(true)

func get_all_warnings() -> Array[String]:
	var warnings: Array[String] = get_low_stock_alerts()
	if get_storage_pressure() >= 0.9:
		warnings.append("Warehouse capacity is nearly exhausted.")
	for caravan in caravans:
		if float(caravan.get("risk", 0.0)) >= 0.25:
			warnings.append("High risk: " + str(caravan.get("title", "Caravan")))
	for contract in active_contracts:
		var remaining: float = float(contract.get("deadline", 0.0)) - float(contract.get("elapsed", 0.0))
		if remaining <= 15.0:
			warnings.append("Contract deadline approaching: " + str(contract.get("title", "Contract")))
	return warnings
