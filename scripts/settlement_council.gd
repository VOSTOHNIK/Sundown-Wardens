extends RefCounted

const POLICY_DATA := {
	"none":{"title":"No active edict","description":"The council has issued no special order.","duration":0.0,"cost":{},"effects":{}},
	"rationing":{"title":"Strict Rationing","description":"Reduce food consumption. Morale slowly declines while the order remains active.","duration":95.0,"cost":{},"effects":{"food_upkeep":0.78,"morale_per_minute":-1.2,"stability_per_minute":-0.2}},
	"festival":{"title":"Harvest Festival","description":"Spend gold and food to lift morale and encourage population growth.","duration":70.0,"cost":{"gold":12,"food":18},"effects":{"growth":1.35,"morale_per_minute":2.4,"food_upkeep":1.12}},
	"militia":{"title":"Militia Drills","description":"Improve garrison damage and recruit discipline at the cost of supplies.","duration":110.0,"cost":{"food":12,"gold":8},"effects":{"army_damage":1.16,"upkeep":1.08,"morale_per_minute":0.4}},
	"fortification":{"title":"Fortification Works","description":"Direct labor to defensive works. Towers hit harder and repairs are cheaper.","duration":105.0,"cost":{"wood":18,"stone":16},"effects":{"tower_damage":1.14,"repair_discount":0.22,"wood":0.92,"stone":0.92}},
	"open_market":{"title":"Open Market","description":"Encourage trade and crafts. Gold income rises while other industry slows.","duration":120.0,"cost":{"gold":5},"effects":{"gold":1.55,"wood":0.92,"stone":0.92,"iron":0.92,"morale_per_minute":0.5}},
	"emergency_farms":{"title":"Emergency Planting","description":"Prioritize food above all else. Other production is sacrificed.","duration":100.0,"cost":{"wood":10},"effects":{"food":1.65,"wood":0.72,"stone":0.82,"iron":0.82,"growth":1.1}},
	"iron_quota":{"title":"Iron Quota","description":"Force the mine to work longer shifts. Iron production rises and morale falls.","duration":90.0,"cost":{"food":10},"effects":{"iron":1.7,"food_upkeep":1.12,"morale_per_minute":-0.8}},
	"night_watch":{"title":"Night Watch","description":"Extend patrols and improve readiness against the next assault.","duration":85.0,"cost":{"gold":8,"food":8},"effects":{"army_damage":1.08,"tower_damage":1.08,"enemy_speed":0.94,"morale_per_minute":0.3}},
	"public_works":{"title":"Public Works","description":"Organize builders and craftsmen. Construction materials are produced faster.","duration":100.0,"cost":{"wood":8,"gold":5},"effects":{"wood":1.25,"stone":1.25,"iron":1.1,"growth":0.9}},
	"healers":{"title":"Field Hospitals","description":"Medical tents improve recovery and reduce losses from harsh weather.","duration":115.0,"cost":{"food":15,"gold":10},"effects":{"food_upkeep":1.08,"morale_per_minute":1.1,"stability_per_minute":0.6,"army_damage":1.03}},
	"trade_embargo":{"title":"Trade Embargo","description":"Stop luxury imports and preserve gold. Public confidence slowly suffers.","duration":100.0,"cost":{},"effects":{"gold":0.78,"food_upkeep":0.92,"morale_per_minute":-0.5,"stability_per_minute":0.5}},
	"scout_network":{"title":"Scout Network","description":"Send rangers into the valley. Enemy movement slows and warnings arrive earlier.","duration":100.0,"cost":{"gold":10,"wood":8},"effects":{"enemy_speed":0.86,"tower_damage":1.04,"morale_per_minute":0.3}}
}

const EVENT_DATA := {
	"lost_patrol":{"title":"LOST PATROL","description":"A patrol has returned late and exhausted. Their captain reports an ambush in the ravine.","category":"military","weight":1.0,"choices":[{"title":"Search for survivors","description":"Spend supplies to recover the patrol and restore confidence.","cost":{"food":8,"gold":4},"gain":{"iron":3},"morale":5,"stability":3},{"title":"Secure the road","description":"Abandon the search and reinforce the approach.","cost":{"wood":8},"gain":{"stone":8},"morale":-2,"stability":5}]},
	"grain_mold":{"title":"MOULD IN THE GRANARIES","description":"Damp sacks are spoiling. The quartermaster asks for an immediate decision.","category":"economy","weight":1.2,"choices":[{"title":"Burn spoiled stores","description":"Lose some food but prevent a wider outbreak.","cost":{"food":12},"gain":{},"morale":-1,"stability":3},{"title":"Mix the grain","description":"Stretch the reserves. It may keep everyone fed, but confidence suffers.","cost":{},"gain":{"food":8},"morale":-5,"stability":-4}]},
	"craftsmen_guild":{"title":"THE CRAFTSMEN'S GUILD","description":"Skilled masons offer to organize a guild in exchange for tools and fair wages.","category":"industry","weight":0.9,"choices":[{"title":"Fund the guild","description":"Invest in the craft and improve future construction.","cost":{"wood":12,"gold":8},"gain":{"stone":8},"morale":4,"stability":4},{"title":"Decline the request","description":"Keep the stores for the garrison.","cost":{},"gain":{"gold":5},"morale":-2,"stability":0}]},
	"wolf_tracks":{"title":"WOLVES NEAR THE FARMS","description":"Fresh tracks surround the fields. Hunters can drive the pack away or protect the livestock.","category":"food","weight":1.1,"choices":[{"title":"Send the hunters","description":"Spend food and gold to protect the harvest.","cost":{"food":6,"gold":3},"gain":{"food":12},"morale":3,"stability":2},{"title":"Fortify the pens","description":"Use timber to protect the animals.","cost":{"wood":9},"gain":{},"morale":0,"stability":4}]},
	"merchant_debt":{"title":"MERCHANT DEBT","description":"A traveling trader claims the settlement owes an old road toll. The claim is disputed.","category":"trade","weight":0.9,"choices":[{"title":"Pay the toll","description":"Avoid a feud with the trade route.","cost":{"gold":10},"gain":{"wood":12},"morale":1,"stability":4},{"title":"Challenge the claim","description":"Risk the route, but keep the treasury intact.","cost":{},"gain":{"gold":6},"morale":-2,"stability":-3}]},
	"stone_vein":{"title":"A NEW STONE VEIN","description":"Quarry workers have found a clean seam beneath the old excavation.","category":"industry","weight":0.8,"choices":[{"title":"Expand the tunnel","description":"Invest in supports and extract the seam.","cost":{"wood":8},"gain":{"stone":24},"morale":3,"stability":2},{"title":"Mark it for later","description":"Leave the seam untouched until the next supply run.","cost":{},"gain":{"stone":8},"morale":0,"stability":0}]},
	"blacksmith_offer":{"title":"THE MASTER BLACKSMITH","description":"A master smith seeks a permanent forge contract and offers to train local apprentices.","category":"industry","weight":0.8,"choices":[{"title":"Hire the smith","description":"Pay for instruction and receive finished tools.","cost":{"gold":12,"iron":5},"gain":{"iron":12},"morale":5,"stability":3},{"title":"Buy only the tools","description":"Make a one-time purchase without a long contract.","cost":{"gold":5},"gain":{"iron":6},"morale":1,"stability":0}]},
	"pilgrim_train":{"title":"PILGRIMS ON THE OLD ROAD","description":"A small group of pilgrims asks to rest within the walls. Their stories lift the spirits.","category":"culture","weight":0.7,"choices":[{"title":"Welcome them","description":"Share food and offer shelter for the night.","cost":{"food":8},"gain":{"gold":3},"morale":7,"stability":2,"population":1},{"title":"Keep the gates closed","description":"The ward is not ready to host travelers.","cost":{},"gain":{},"morale":-2,"stability":1}]},
	"bridge_damage":{"title":"THE OLD BRIDGE IS CRACKED","description":"A supply bridge has shifted after heavy rain. Repair crews need materials.","category":"infrastructure","weight":1.0,"choices":[{"title":"Repair the bridge","description":"Restore the route before the next caravan.","cost":{"wood":12,"stone":8},"gain":{"gold":8},"morale":3,"stability":5},{"title":"Use the ford","description":"Avoid the expense, but accept slower trade.","cost":{},"gain":{},"morale":-1,"stability":-2}]},
	"herbalists":{"title":"HERBALISTS AT THE GATE","description":"Traveling herbalists offer remedies for the garrison and the settlement.","category":"health","weight":0.9,"choices":[{"title":"Purchase remedies","description":"Pay for medicine and improve public confidence.","cost":{"gold":8,"food":4},"gain":{},"morale":6,"stability":4,"disease":-3},{"title":"Ask for instruction","description":"Trade timber for practical medical knowledge.","cost":{"wood":6},"gain":{"food":5},"morale":2,"stability":2,"disease":-1}]},
	"night_lights":{"title":"LIGHTS IN THE WOODS","description":"Unfamiliar lights move beyond the outer road. The watch requests reinforcements.","category":"military","weight":1.0,"choices":[{"title":"Raise the alarm","description":"Spend gold to put every patrol on alert.","cost":{"gold":6},"gain":{},"morale":2,"stability":5},{"title":"Ignore the lights","description":"Save resources and trust the outer sentries.","cost":{},"gain":{"food":4},"morale":-3,"stability":-4}]},
	"flooded_cellar":{"title":"FLOODED CELLARS","description":"Rainwater has entered several store rooms. Workers can salvage supplies or rebuild drainage.","category":"infrastructure","weight":1.0,"choices":[{"title":"Build drainage","description":"Use stone to protect future stores.","cost":{"stone":10},"gain":{"food":6},"morale":2,"stability":5},{"title":"Salvage everything","description":"Recover what can be carried before the water rises.","cost":{},"gain":{"wood":6,"food":4},"morale":0,"stability":-2}]},
	"young_recruits":{"title":"EAGER RECRUITS","description":"Several young residents want to join the garrison. They need basic equipment.","category":"military","weight":0.8,"choices":[{"title":"Train two recruits","description":"Spend food and iron to strengthen the watch.","cost":{"food":10,"iron":4},"gain":{},"morale":5,"stability":3,"recruitment":2},{"title":"Send them to the fields","description":"Keep the workforce focused on harvest and repairs.","cost":{},"gain":{"food":8},"morale":-1,"stability":1}]},
	"tax_petition":{"title":"PETITION FOR LOWER TAXES","description":"Merchants and craftspeople ask the council to ease local levies.","category":"politics","weight":0.9,"choices":[{"title":"Grant a tax holiday","description":"Reduce revenue now to restore public trust.","cost":{"gold":8},"gain":{},"morale":7,"stability":5},{"title":"Keep the levy","description":"Protect the treasury and reject the petition.","cost":{},"gain":{"gold":10},"morale":-5,"stability":-3}]},
	"old_relic":{"title":"A RELIC IN THE RUINS","description":"Scavengers have found a sealed reliquary beyond the old road.","category":"exploration","weight":0.7,"choices":[{"title":"Open it carefully","description":"Spend tools and time to recover its contents.","cost":{"iron":3},"gain":{"gold":14,"stone":6},"morale":4,"stability":2},{"title":"Sell the sealed relic","description":"Avoid the risk and sell it to a passing collector.","cost":{},"gain":{"gold":9},"morale":1,"stability":0}]},
	"animal_migration":{"title":"HERDS CROSS THE VALLEY","description":"Wild herds are moving through the valley. The farms can gather forage or protect the fields.","category":"food","weight":0.8,"choices":[{"title":"Gather forage","description":"Send workers to collect wild food.","cost":{},"gain":{"food":18},"morale":3,"stability":0},{"title":"Protect the fields","description":"Drive the animals away from planted ground.","cost":{"wood":5},"gain":{},"morale":0,"stability":3}]},
	"watch_captain":{"title":"THE WATCH CAPTAIN'S REQUEST","description":"The captain asks for better equipment and a formal rotation schedule.","category":"military","weight":0.8,"choices":[{"title":"Fund the watch","description":"Invest in equipment and improve garrison readiness.","cost":{"iron":5,"gold":6},"gain":{},"morale":5,"stability":4,"army_bonus":0.04},{"title":"Keep current rotations","description":"The garrison remains on its current schedule.","cost":{},"gain":{"food":5},"morale":-2,"stability":-1}]},
	"charcoal_burners":{"title":"CHARCOAL BURNERS","description":"A family of charcoal burners offers fuel and timber in exchange for food.","category":"industry","weight":0.9,"choices":[{"title":"Make the exchange","description":"Trade food for industrial supplies.","cost":{"food":8},"gain":{"wood":10,"iron":2},"morale":1,"stability":1},{"title":"Decline the trade","description":"Keep food for the coming winter.","cost":{},"gain":{},"morale":0,"stability":0}]},
	"waystone":{"title":"THE BROKEN WAYSTONE","description":"An old road marker has fallen. Restoring it may improve travel and local trade.","category":"infrastructure","weight":0.7,"choices":[{"title":"Restore the marker","description":"Spend stone and gold on the old road.","cost":{"stone":8,"gold":4},"gain":{"gold":12},"morale":3,"stability":4},{"title":"Leave it broken","description":"The road remains difficult to navigate.","cost":{},"gain":{"wood":4},"morale":-1,"stability":-1}]},
	"council_dispute":{"title":"A DISPUTE IN THE COUNCIL","description":"Two ward leaders disagree over where the next storehouse should be built.","category":"politics","weight":0.8,"choices":[{"title":"Call a public vote","description":"Spend time and gold to settle the dispute fairly.","cost":{"gold":5},"gain":{},"morale":5,"stability":5},{"title":"Issue a direct order","description":"End the argument quickly, but anger one faction.","cost":{},"gain":{"wood":6},"morale":-3,"stability":-2}]},
	"winter_store":{"title":"WINTER STORE INSPECTION","description":"The quartermaster discovers that the winter stores are unevenly distributed.","category":"food","weight":1.0,"choices":[{"title":"Redistribute the stores","description":"Spend food to prevent isolated shortages.","cost":{"food":6},"gain":{},"morale":4,"stability":4},{"title":"Leave the stores as they are","description":"Avoid moving supplies during the cold.","cost":{},"gain":{"gold":4},"morale":-3,"stability":-2}]},
	"foundry_fire":{"title":"FIRE AT THE FOUNDRY","description":"A furnace accident has damaged equipment and frightened the workers.","category":"industry","weight":0.8,"choices":[{"title":"Rebuild the furnace","description":"Use timber and stone to restore the workshop.","cost":{"wood":10,"stone":8},"gain":{"iron":5},"morale":2,"stability":4},{"title":"Close the foundry","description":"Stop production until the next season.","cost":{},"gain":{"gold":5},"morale":-3,"stability":-2}]},
	"healer_shortage":{"title":"SHORTAGE OF HEALERS","description":"The infirmary is short on bandages and trained hands.","category":"health","weight":0.9,"choices":[{"title":"Buy medical supplies","description":"Spend gold to restore the infirmary.","cost":{"gold":7,"food":5},"gain":{},"morale":4,"stability":4,"disease":-2},{"title":"Train volunteers","description":"Use food and timber to organize local helpers.","cost":{"food":8,"wood":4},"gain":{},"morale":2,"stability":2,"disease":-1}]},
	"roadside_cache":{"title":"ROADSIDE SUPPLY CACHE","description":"Scouts have found a hidden cache beneath a fallen cart.","category":"exploration","weight":1.0,"choices":[{"title":"Recover the cache","description":"Send a small party to bring the supplies home.","cost":{},"gain":{"wood":8,"stone":5,"food":7},"morale":2,"stability":1},{"title":"Leave it untouched","description":"The cache may belong to a nearby settlement.","cost":{},"gain":{},"morale":1,"stability":2}]},
	"labor_shortage":{"title":"LABOR SHORTAGE","description":"Several workers are exhausted and ask for shorter shifts.","category":"industry","weight":0.9,"choices":[{"title":"Grant a rest day","description":"Lose a little output to restore morale.","cost":{"food":6},"gain":{},"morale":7,"stability":2},{"title":"Maintain the schedule","description":"Keep production running at full capacity.","cost":{},"gain":{"iron":3},"morale":-4,"stability":-2}]},
	"border_envoy":{"title":"ENVOY FROM THE BORDER","description":"A neighboring ward offers a modest pact of mutual aid.","category":"politics","weight":0.7,"choices":[{"title":"Sign the pact","description":"Pay a diplomatic gift and secure a supply promise.","cost":{"gold":9},"gain":{"food":8,"wood":6},"morale":4,"stability":6},{"title":"Remain independent","description":"Keep the treasury and avoid obligations.","cost":{},"gain":{"gold":3},"morale":0,"stability":-1}]},
	"broken_cart":{"title":"BROKEN SUPPLY CART","description":"A cart has overturned on the road. Its cargo is exposed to the weather.","category":"trade","weight":0.9,"choices":[{"title":"Send a recovery crew","description":"Use timber to repair the cart and recover its cargo.","cost":{"wood":5},"gain":{"food":8,"iron":3},"morale":2,"stability":1},{"title":"Buy the cargo","description":"Pay the driver for the remaining supplies.","cost":{"gold":5},"gain":{"food":10},"morale":1,"stability":0}]},
	"shrine_keeper":{"title":"THE SHRINE KEEPER","description":"A keeper offers to restore the old roadside shrine and host a gathering.","category":"culture","weight":0.6,"choices":[{"title":"Restore the shrine","description":"Spend stone and gold on a place of refuge.","cost":{"stone":7,"gold":5},"gain":{},"morale":8,"stability":5},{"title":"Decline the work","description":"Keep resources for practical defenses.","cost":{},"gain":{"wood":4},"morale":-1,"stability":0}]},
	"river_fish":{"title":"FISH RUN IN THE RIVER","description":"A seasonal fish run brings food close to the settlement.","category":"food","weight":0.9,"choices":[{"title":"Organize fishing crews","description":"Spend timber on nets and bring in a large catch.","cost":{"wood":4},"gain":{"food":22},"morale":4,"stability":1},{"title":"Trade the catch","description":"Sell the opportunity to traveling merchants.","cost":{},"gain":{"gold":8,"food":5},"morale":1,"stability":0}]},
	"scout_map":{"title":"A SCOUT'S MAP","description":"A ranger has mapped a hidden trail around the enemy camps.","category":"exploration","weight":0.7,"choices":[{"title":"Reward the ranger","description":"Pay for the map and improve tactical awareness.","cost":{"gold":6},"gain":{},"morale":3,"stability":3,"scout_bonus":0.06},{"title":"Copy it later","description":"Ask the ranger to return after the next patrol.","cost":{},"gain":{"food":3},"morale":0,"stability":0}]},
	"stonecutters":{"title":"STONECUTTERS ARRIVE","description":"A crew of stonecutters offers to reinforce the wall for a fee.","category":"infrastructure","weight":0.8,"choices":[{"title":"Hire the crew","description":"Pay them and receive masonry materials.","cost":{"gold":10,"wood":6},"gain":{"stone":18},"morale":4,"stability":4},{"title":"Use local labor","description":"Keep the fee and organize the work yourself.","cost":{"food":8},"gain":{"stone":7},"morale":0,"stability":1}]},
	"market_day":{"title":"MARKET DAY","description":"A market day brings merchants, travelers and unexpected bargains.","category":"trade","weight":1.0,"choices":[{"title":"Host the market","description":"Spend food to attract traders and improve confidence.","cost":{"food":7},"gain":{"gold":14},"morale":5,"stability":3},{"title":"Collect stall fees","description":"Take a small fee from every merchant.","cost":{},"gain":{"gold":8},"morale":-1,"stability":1}]},
	"old_soldier":{"title":"THE OLD SOLDIER","description":"A veteran offers to train the garrison in exchange for a pension.","category":"military","weight":0.7,"choices":[{"title":"Hire the veteran","description":"Spend gold and food to improve the army's discipline.","cost":{"gold":8,"food":8},"gain":{},"morale":5,"stability":3,"army_bonus":0.05},{"title":"Thank him and decline","description":"Keep the treasury for equipment.","cost":{},"gain":{"iron":3},"morale":-1,"stability":0}]}
}

var rng := RandomNumberGenerator.new()
var random_seed := 0
var morale := 65.0
var stability := 72.0
var disease := 0.0
var unrest := 0.0
var event_cooldown := 55.0
var active_policy := "none"
var policy_timer := 0.0
var policy_cooldown := 0.0
var completed_events := 0
var declined_events := 0
var last_event_id := ""
var event_history: Array[String] = []
var policy_history: Array[String] = []
var temporary_army_bonus := 0.0
var temporary_scout_bonus := 0.0
var army_bonus_timer := 0.0
var scout_bonus_timer := 0.0
var emergency_repair_timer := 0.0
var public_order_timer := 0.0
var last_resolution := ""
var crisis_flags: Dictionary = {}
var council_level := 1
var council_experience := 0
var council_perks: Array[String] = []
var event_chain_id := ""
var event_chain_step := 0
var event_chain_timer := 0.0
var tax_rate := 1.0
var ration_level := 1.0
var active_edict_days := 0
var lifetime_gold_earned := 0
var lifetime_food_spent := 0
var lifetime_events := 0
var lifetime_policies := 0

func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		random_seed = seed_value
		rng.seed = random_seed
	else:
		rng.randomize()
		random_seed = int(rng.seed)

func advance(delta: float, climate: WorldClimate, snapshot: Dictionary) -> Dictionary:
	var result := {"event_id":"","policy_expired":false,"crisis_changed":false,"morale_changed":false}
	if delta <= 0.0:
		return result
	if str(snapshot.get("pending_event", "")).is_empty():
		event_cooldown = maxf(0.0, event_cooldown - delta)
	policy_cooldown = maxf(0.0, policy_cooldown - delta)
	policy_timer = maxf(0.0, policy_timer - delta)
	army_bonus_timer = maxf(0.0, army_bonus_timer - delta)
	scout_bonus_timer = maxf(0.0, scout_bonus_timer - delta)
	if army_bonus_timer <= 0.0:
		temporary_army_bonus = 0.0
	if scout_bonus_timer <= 0.0:
		temporary_scout_bonus = 0.0
	emergency_repair_timer = maxf(0.0, emergency_repair_timer - delta)
	public_order_timer = maxf(0.0, public_order_timer - delta)
	event_chain_timer = maxf(0.0, event_chain_timer - delta)
	if active_policy != "none" and policy_timer <= 0.0:
		active_policy = "none"
		result.policy_expired = true
	var policy: Dictionary = POLICY_DATA.get(active_policy, POLICY_DATA.none)
	var effects: Dictionary = policy.get("effects", {})
	morale = clampf(morale + float(effects.get("morale_per_minute", 0.0)) * delta / 60.0, 0.0, 100.0)
	stability = clampf(stability + float(effects.get("stability_per_minute", 0.0)) * delta / 60.0, 0.0, 100.0)
	if disease > 0.0:
		var disease_recovery := 0.004
		if active_policy == "healers":
			disease_recovery = 0.012
		if has_perk("medicine"):
			disease_recovery *= 1.4
		if bool(crisis_flags.get("volunteer_healers", false)):
			disease_recovery *= 1.2
		disease = maxf(0.0, disease - delta * disease_recovery)
		if disease >= 75.0:
			morale = maxf(0.0, morale - delta * 0.012)
			stability = maxf(0.0, stability - delta * 0.008)
	if morale < 25.0:
		unrest = clampf(unrest + delta * 0.025, 0.0, 100.0)
	elif morale > 60.0:
		unrest = maxf(0.0, unrest - delta * 0.018)
	if stability < 30.0:
		result.crisis_changed = true
	if event_cooldown <= 0.0 and str(snapshot.get("pending_event", "")).is_empty():
		result.event_id = _choose_event(snapshot, climate)
		if not str(result.event_id).is_empty():
			event_cooldown = rng.randf_range(88.0, 118.0)
			last_event_id = str(result.event_id)
			lifetime_events += 1
	return result

func _choose_event(snapshot: Dictionary, climate: WorldClimate) -> String:
	var ids: Array[String] = []
	var weights: Array[float] = []
	for event_id in EVENT_DATA.keys():
		var data: Dictionary = EVENT_DATA[event_id]
		var weight := float(data.get("weight", 1.0))
		var category := str(data.get("category", ""))
		if category == "food" and int(snapshot.get("food", 0)) > 120:
			weight *= 0.55
		if category == "industry" and int(snapshot.get("iron", 0)) < 10:
			weight *= 1.25
		if category == "military" and int(snapshot.get("wave", 0)) >= 5:
			weight *= 1.2
		if category == "health" and disease >= 20.0:
			weight *= 1.8
		if category == "politics" and stability < 45.0:
			weight *= 1.5
		if climate.get_season_id() == "winter" and event_id in ["winter_store","grain_mold","labor_shortage"]:
			weight *= 1.8
		if climate.get_weather_risk() >= 2 and event_id in ["flooded_cellar","bridge_damage","lost_patrol"]:
			weight *= 1.5
		ids.append(str(event_id))
		weights.append(weight)
	if ids.is_empty():
		return ""
	if ids.size() > 1 and ids.has(last_event_id):
		var repeat_index := ids.find(last_event_id)
		weights[repeat_index] *= 0.12
	return _weighted_pick(ids, weights)

func _weighted_pick(ids: Array[String], weights: Array[float]) -> String:
	var total := 0.0
	for weight in weights:
		total += maxf(0.0, weight)
	if total <= 0.0:
		return ""
	var roll := rng.randf() * total
	for index in range(ids.size()):
		roll -= maxf(0.0, weights[index])
		if roll <= 0.0:
			return ids[index]
	return ids.back()

func get_event(event_id: String) -> Dictionary:
	return EVENT_DATA.get(event_id, {}).duplicate(true)

func get_event_title(event_id: String) -> String:
	var data: Dictionary = EVENT_DATA.get(event_id, {})
	return str(data.get("title", "SETTLEMENT EVENT"))

func get_event_description(event_id: String) -> String:
	var data: Dictionary = EVENT_DATA.get(event_id, {})
	return str(data.get("description", "A situation requires the council's attention."))

func get_event_choice(event_id: String, choice: int) -> Dictionary:
	var data: Dictionary = EVENT_DATA.get(event_id, {})
	var choices: Array = data.get("choices", [])
	if choice < 0 or choice >= choices.size():
		return {}
	return choices[choice].duplicate(true)

func resolve_event(event_id: String, choice: int, state: Dictionary) -> Dictionary:
	var option := get_event_choice(event_id, choice)
	if option.is_empty():
		declined_events += 1
		return {"ok":false,"message":"The council could not resolve this event."}
	var resources: Dictionary = state.get("resources", {})
	var costs: Dictionary = option.get("cost", {})
	var recruit_count := int(option.get("recruitment", 0))
	if recruit_count > 0 and int(state.get("soldier_count", 0)) + recruit_count > 32:
		return {"ok":false,"message":"The garrison has no room for all volunteers."}
	var population_change := int(option.get("population", 0))
	var population := int(state.get("population", 0))
	var housing := int(state.get("housing", 999))
	if population_change > 0 and population + population_change > housing:
		return {"ok":false,"message":"There is not enough housing for this decision."}
	for resource_id in costs.keys():
		if int(resources.get(resource_id, 0)) < int(costs[resource_id]):
			return {"ok":false,"message":"Not enough %s for this decision." % str(resource_id)}
	for resource_id in costs.keys():
		resources[resource_id] = int(resources.get(resource_id, 0)) - int(costs[resource_id])
	var gains: Dictionary = option.get("gain", {})
	for resource_id in gains.keys():
		resources[resource_id] = int(resources.get(resource_id, 0)) + int(gains[resource_id])
	state.population = maxi(0, population + population_change)
	morale = clampf(morale + float(option.get("morale", 0.0)), 0.0, 100.0)
	stability = clampf(stability + float(option.get("stability", 0.0)), 0.0, 100.0)
	disease = clampf(disease + float(option.get("disease", 0.0)), 0.0, 100.0)
	temporary_army_bonus = maxf(temporary_army_bonus, float(option.get("army_bonus", 0.0)))
	temporary_scout_bonus = maxf(temporary_scout_bonus, float(option.get("scout_bonus", 0.0)))
	if float(option.get("army_bonus", 0.0)) > 0.0:
		army_bonus_timer = 180.0
	if float(option.get("scout_bonus", 0.0)) > 0.0:
		scout_bonus_timer = 180.0
	if event_id == "foundry_fire" and choice == 1:
		crisis_flags.foundry_closed = true
	if event_id == "bridge_damage" and choice == 1:
		crisis_flags.bridge_damaged = true
	if event_id == "flooded_cellar" and choice == 1:
		crisis_flags.cellar_damp = true
	if event_id == "healer_shortage" and choice == 1:
		crisis_flags.volunteer_healers = true
	completed_events += 1
	council_experience += 10 + int(round(morale * 0.05))
	_update_council_level()
	event_history.append("%s: %s" % [event_id, str(option.get("title", "Resolved"))])
	while event_history.size() > 12:
		event_history.pop_front()
	last_resolution = str(option.get("title", "Decision"))
	return {"ok":true,"message":str(option.get("description", "Decision resolved.")),"option":option,"population":state.population,"morale":morale,"stability":stability}

func _update_council_level() -> void:
	var next_level := clampi(1 + int(floor(float(council_experience) / 80.0)), 1, 5)
	if next_level > council_level:
		council_level = next_level
		morale = clampf(morale + 4.0, 0.0, 100.0)
		stability = clampf(stability + 3.0, 0.0, 100.0)

func activate_policy(policy_id: String, state: Dictionary) -> Dictionary:
	if not POLICY_DATA.has(policy_id) or policy_id == "none":
		return {"ok":false,"message":"Unknown council edict."}
	if policy_cooldown > 0.0:
		return {"ok":false,"message":"The council must wait %.0f seconds before another edict." % policy_cooldown}
	var data: Dictionary = POLICY_DATA[policy_id]
	var costs: Dictionary = data.get("cost", {})
	var resources: Dictionary = state.get("resources", {})
	for resource_id in costs.keys():
		if int(resources.get(resource_id, 0)) < int(costs[resource_id]):
			return {"ok":false,"message":"Not enough %s to issue this edict." % str(resource_id)}
	for resource_id in costs.keys():
		resources[resource_id] = int(resources[resource_id]) - int(costs[resource_id])
	active_policy = policy_id
	policy_timer = float(data.get("duration", 60.0))
	policy_cooldown = 30.0
	lifetime_policies += 1
	if policy_id == "healers":
		disease = maxf(0.0, disease - 12.0)
		crisis_flags["volunteer_healers"] = true
	if policy_id == "fortification":
		crisis_flags.erase("bridge_damaged")
	if policy_id == "emergency_farms":
		crisis_flags.erase("cellar_damp")
	if policy_id == "public_works":
		crisis_flags.erase("foundry_closed")
		crisis_flags.erase("bridge_damaged")
	policy_history.append(policy_id)
	while policy_history.size() > 8:
		policy_history.pop_front()
	return {"ok":true,"message":"Edict issued: %s." % str(data.title),"duration":policy_timer}

func get_policy_ids() -> Array[String]:
	var result: Array[String] = []
	for policy_id in POLICY_DATA.keys():
		if str(policy_id) != "none":
			result.append(str(policy_id))
	return result

func get_policy_title(policy_id: String) -> String:
	var data: Dictionary = POLICY_DATA.get(policy_id, POLICY_DATA.none)
	return str(data.get("title", "No active edict"))

func get_policy_description(policy_id: String) -> String:
	var data: Dictionary = POLICY_DATA.get(policy_id, POLICY_DATA.none)
	return str(data.get("description", ""))

func get_policy_cost_text(policy_id: String) -> String:
	var data: Dictionary = POLICY_DATA.get(policy_id, POLICY_DATA.none)
	var costs: Dictionary = data.get("cost", {})
	var parts: Array[String] = []
	for resource_id in costs.keys():
		parts.append("%s %d" % [str(resource_id).capitalize(), int(costs[resource_id])])
	return " • ".join(parts) if not parts.is_empty() else "No upfront cost"

func get_policy_duration(policy_id: String) -> float:
	return float(POLICY_DATA.get(policy_id, POLICY_DATA.none).get("duration", 0.0))

func get_policy_effects(policy_id: String = "") -> Dictionary:
	var selected := policy_id if not policy_id.is_empty() else active_policy
	return POLICY_DATA.get(selected, POLICY_DATA.none).get("effects", {}).duplicate(true)

func get_active_policy_text() -> String:
	if active_policy == "none":
		return "No active council edict."
	return "%s  •  %.0fs remaining" % [get_policy_title(active_policy), policy_timer]

func get_policy_cooldown_text() -> String:
	if policy_cooldown <= 0.0:
		return "Council ready"
	return "Council ready in %.0fs" % policy_cooldown

func get_policy_modifier(key: String) -> float:
	var effects := get_policy_effects()
	return float(effects.get(key, 1.0))

func get_modifier(key: String) -> float:
	var result := get_policy_modifier(key)
	if key == "army_damage":
		result *= 1.0 + temporary_army_bonus
	if key == "enemy_speed":
		result *= 1.0 - temporary_scout_bonus
	if key == "food_upkeep":
		result *= 1.0
	if key == "growth":
		result *= 1.0
	if morale < 25.0 and key in ["army_damage","tower_damage"]:
		result *= 0.90
	if morale >= 80.0 and key == "army_damage":
		result *= 1.05
	if stability < 20.0 and key in ["wood","stone","iron","gold"]:
		result *= 0.88
	if unrest >= 65.0 and key == "growth":
		result *= 0.65
	return result

func get_resource_modifier(resource_id: String) -> float:
	var result := get_modifier(resource_id) * get_perk_modifier(resource_id)
	if morale < 25.0:
		result *= 0.86
	elif morale >= 80.0:
		result *= 1.05
	if resource_id == "iron" and bool(crisis_flags.get("foundry_closed", false)):
		result *= 0.78
	if resource_id == "gold" and bool(crisis_flags.get("bridge_damaged", false)):
		result *= 0.88
	if resource_id == "food" and bool(crisis_flags.get("cellar_damp", false)):
		result *= 0.92
	return result

func get_upkeep_modifier() -> float:
	var result := get_modifier("food_upkeep") * get_modifier("upkeep") * get_perk_modifier("food_upkeep")
	if disease >= 50.0:
		result *= 1.08
	return result

func get_combat_modifier(kind: String) -> float:
	if kind == "army":
		return get_modifier("army_damage") * get_perk_modifier("army_damage")
	if kind == "tower":
		return get_modifier("tower_damage")
	if kind == "enemy":
		return get_modifier("enemy_speed")
	return 1.0

func get_repair_discount() -> float:
	return clampf(get_modifier("repair_discount"), 0.0, 0.5)

func get_growth_modifier() -> float:
	var result := get_modifier("growth") * get_perk_modifier("growth")
	if disease >= 70.0:
		result *= 0.72
	return result

func get_morale_title() -> String:
	if morale >= 80.0:
		return "INSPIRED"
	if morale >= 60.0:
		return "STEADY"
	if morale >= 40.0:
		return "UNEASY"
	if morale >= 20.0:
		return "DISCONTENT"
	return "REBELLIOUS"

func get_stability_title() -> String:
	if stability >= 80.0:
		return "SECURE"
	if stability >= 60.0:
		return "ORDERED"
	if stability >= 40.0:
		return "FRAGILE"
	if stability >= 20.0:
		return "UNREST"
	return "CRISIS"

func get_morale_color() -> Color:
	if morale >= 70.0:
		return Color(0.42,0.78,0.48)
	if morale >= 40.0:
		return Color(0.86,0.72,0.34)
	return Color(0.82,0.35,0.28)

func get_stability_color() -> Color:
	if stability >= 70.0:
		return Color(0.42,0.72,0.58)
	if stability >= 40.0:
		return Color(0.84,0.68,0.32)
	return Color(0.82,0.32,0.26)

func get_disease_title() -> String:
	if disease >= 70.0:
		return "EPIDEMIC"
	if disease >= 40.0:
		return "OUTBREAK"
	if disease >= 15.0:
		return "WATCH"
	return "HEALTHY"

func get_crisis_summary() -> String:
	var warnings: Array[String] = []
	if morale < 30.0:
		warnings.append("Low morale threatens productivity.")
	if stability < 25.0:
		warnings.append("Public order is close to collapse.")
	if disease >= 50.0:
		warnings.append("Disease is spreading through the ward.")
	if unrest >= 60.0:
		warnings.append("Unrest is rising among residents.")
	if crisis_flags.get("bridge_damaged", false):
		warnings.append("The old bridge remains damaged.")
	if crisis_flags.get("cellar_damp", false):
		warnings.append("Store cellars remain damp.")
	if warnings.is_empty():
		return "The settlement is stable. No major civic crisis is active."
	return "\n".join(warnings)

func get_council_report() -> String:
	return "COUNCIL LEVEL %d  •  %d XP\nMORALE %.0f%% — %s\nSTABILITY %.0f%% — %s\nHEALTH %.0f%% — %s\n%s\n%s" % [council_level,council_experience,morale,get_morale_title(),stability,get_stability_title(),100.0-disease,get_disease_title(),get_active_policy_text(),get_crisis_summary()]

func get_council_summary() -> String:
	return "Morale %.0f%%  •  Order %.0f%%  •  Health %.0f%%" % [morale,stability,100.0-disease]

func get_event_history_text() -> String:
	if event_history.is_empty():
		return "No council decisions have been recorded."
	var lines: Array[String] = []
	for entry in event_history:
		lines.append("• " + entry)
	return "\n".join(lines)

func get_policy_history_text() -> String:
	if policy_history.is_empty():
		return "No edicts have been issued."
	var lines: Array[String] = []
	for entry in policy_history:
		lines.append("• " + get_policy_title(entry))
	return "\n".join(lines)

func get_event_category(event_id: String) -> String:
	return str(EVENT_DATA.get(event_id, {}).get("category", "general")).to_upper()

func get_event_weight(event_id: String) -> float:
	return float(EVENT_DATA.get(event_id, {}).get("weight", 1.0))

func get_event_count() -> int:
	return EVENT_DATA.size()

func get_policy_count() -> int:
	return maxi(0, POLICY_DATA.size() - 1)

func get_morale() -> float:
	return morale

func get_stability() -> float:
	return stability

func get_disease() -> float:
	return disease

func get_unrest() -> float:
	return unrest

func add_morale(amount: float) -> void:
	morale = clampf(morale + amount, 0.0, 100.0)

func add_stability(amount: float) -> void:
	stability = clampf(stability + amount, 0.0, 100.0)

func add_disease(amount: float) -> void:
	disease = clampf(disease + amount, 0.0, 100.0)

func set_crisis_flag(flag_id: String, enabled: bool) -> void:
	crisis_flags[flag_id] = enabled

func has_crisis_flag(flag_id: String) -> bool:
	return bool(crisis_flags.get(flag_id, false))

func clear_crisis_flag(flag_id: String) -> void:
	crisis_flags.erase(flag_id)

func get_level_progress() -> float:
	if council_level >= 5:
		return 1.0
	return clampf(float(council_experience % 80) / 80.0, 0.0, 1.0)

func get_next_level_xp() -> int:
	if council_level >= 5:
		return council_experience
	return (council_level * 80) - council_experience

func get_perk_ids() -> Array[String]:
	return ["stewardship","discipline","medicine","logistics","inspiration"]

func unlock_perk(perk_id: String) -> bool:
	if council_perks.has(perk_id):
		return false
	var required_level := get_perk_required_level(perk_id)
	if required_level <= 0 or council_level < required_level:
		return false
	council_perks.append(perk_id)
	return true

func get_perk_required_level(perk_id: String) -> int:
	match perk_id:
		"stewardship", "discipline": return 2
		"medicine", "logistics": return 3
		"inspiration": return 4
	return 0

func get_perk_status(perk_id: String) -> String:
	if has_perk(perk_id):
		return "UNLOCKED"
	var required_level := get_perk_required_level(perk_id)
	if council_level < required_level:
		return "Requires council level %d" % required_level
	return "Available to unlock"

func has_perk(perk_id: String) -> bool:
	return council_perks.has(perk_id)

func get_perk_modifier(key: String) -> float:
	var modifier := 1.0
	if key == "gold" and has_perk("stewardship"):
		modifier *= 1.08
	if key == "army_damage" and has_perk("discipline"):
		modifier *= 1.05
	if key == "food_upkeep" and has_perk("logistics"):
		modifier *= 0.94
	if key == "growth" and has_perk("inspiration"):
		modifier *= 1.08
	if key == "disease_decay" and has_perk("medicine"):
		modifier *= 1.4
	return modifier

func get_perk_title(perk_id: String) -> String:
	match perk_id:
		"stewardship": return "Stewardship"
		"discipline": return "Military Discipline"
		"medicine": return "Public Medicine"
		"logistics": return "Supply Logistics"
		"inspiration": return "Civic Inspiration"
	return "Unknown Perk"

func get_perk_description(perk_id: String) -> String:
	match perk_id:
		"stewardship": return "Increase gold production by 8%."
		"discipline": return "Increase army damage by 5%."
		"medicine": return "Disease fades 40% faster."
		"logistics": return "Reduce food upkeep by 6%."
		"inspiration": return "Increase population growth by 8%."
	return ""

func apply_perk_modifiers() -> void:
	if has_perk("medicine"):
		disease = maxf(0.0, disease - 0.02)

func get_recruitment_bonus() -> float:
	return 1.05 if has_perk("discipline") else 1.0

func get_trade_bonus() -> float:
	return 1.08 if has_perk("stewardship") else 1.0

func get_population_bonus() -> float:
	return 1.08 if has_perk("inspiration") else 1.0

func get_food_efficiency() -> float:
	return 0.94 if has_perk("logistics") else 1.0

func get_medical_efficiency() -> float:
	return 1.4 if has_perk("medicine") else 1.0

func get_event_cooldown() -> float:
	return event_cooldown

func get_policy_time_left() -> float:
	return policy_timer

func get_policy_cooldown() -> float:
	return policy_cooldown

func get_active_policy() -> String:
	return active_policy

func get_last_resolution() -> String:
	return last_resolution

func get_lifetime_statistics() -> Dictionary:
	return {
		"events":lifetime_events,
		"decisions":completed_events,
		"declined":declined_events,
		"policies":lifetime_policies,
		"gold_earned":lifetime_gold_earned,
		"food_spent":lifetime_food_spent,
		"council_level":council_level
	}

func record_resource_delta(resource_id: String, amount: int) -> void:
	if resource_id == "gold" and amount > 0:
		lifetime_gold_earned += amount
	if resource_id == "food" and amount < 0:
		lifetime_food_spent += -amount

func reset() -> void:
	rng.randomize()
	random_seed = int(rng.seed)
	morale = 65.0
	stability = 72.0
	disease = 0.0
	unrest = 0.0
	event_cooldown = 55.0
	active_policy = "none"
	policy_timer = 0.0
	policy_cooldown = 0.0
	completed_events = 0
	declined_events = 0
	last_event_id = ""
	event_history.clear()
	policy_history.clear()
	temporary_army_bonus = 0.0
	temporary_scout_bonus = 0.0
	army_bonus_timer = 0.0
	scout_bonus_timer = 0.0
	emergency_repair_timer = 0.0
	public_order_timer = 0.0
	last_resolution = ""
	crisis_flags.clear()
	council_level = 1
	council_experience = 0
	council_perks.clear()
	event_chain_id = ""
	event_chain_step = 0
	event_chain_timer = 0.0
	tax_rate = 1.0
	ration_level = 1.0
	active_edict_days = 0
	lifetime_gold_earned = 0
	lifetime_food_spent = 0
	lifetime_events = 0
	lifetime_policies = 0

func save_state() -> Dictionary:
	return {
		"random_seed":random_seed,
		"rng_state":rng.state,
		"morale":morale,
		"stability":stability,
		"disease":disease,
		"unrest":unrest,
		"event_cooldown":event_cooldown,
		"active_policy":active_policy,
		"policy_timer":policy_timer,
		"policy_cooldown":policy_cooldown,
		"completed_events":completed_events,
		"declined_events":declined_events,
		"last_event_id":last_event_id,
		"event_history":event_history.duplicate(),
		"policy_history":policy_history.duplicate(),
		"temporary_army_bonus":temporary_army_bonus,
		"temporary_scout_bonus":temporary_scout_bonus,
		"army_bonus_timer":army_bonus_timer,
		"scout_bonus_timer":scout_bonus_timer,
		"last_resolution":last_resolution,
		"crisis_flags":crisis_flags.duplicate(true),
		"council_level":council_level,
		"council_experience":council_experience,
		"council_perks":council_perks.duplicate(),
		"lifetime_gold_earned":lifetime_gold_earned,
		"lifetime_food_spent":lifetime_food_spent,
		"lifetime_events":lifetime_events,
		"lifetime_policies":lifetime_policies
	}

func load_state(data: Dictionary) -> void:
	random_seed = int(data.get("random_seed", random_seed))
	if random_seed == 0:
		random_seed = 10003
	rng.seed = random_seed
	rng.state = int(data.get("rng_state", rng.state))
	morale = clampf(float(data.get("morale", 65.0)), 0.0, 100.0)
	stability = clampf(float(data.get("stability", 72.0)), 0.0, 100.0)
	disease = clampf(float(data.get("disease", 0.0)), 0.0, 100.0)
	unrest = clampf(float(data.get("unrest", 0.0)), 0.0, 100.0)
	event_cooldown = maxf(0.0, float(data.get("event_cooldown", 55.0)))
	active_policy = str(data.get("active_policy", "none"))
	if not POLICY_DATA.has(active_policy):
		active_policy = "none"
	policy_timer = maxf(0.0, float(data.get("policy_timer", 0.0)))
	policy_cooldown = maxf(0.0, float(data.get("policy_cooldown", 0.0)))
	completed_events = maxi(0, int(data.get("completed_events", 0)))
	declined_events = maxi(0, int(data.get("declined_events", 0)))
	last_event_id = str(data.get("last_event_id", ""))
	event_history.clear()
	for entry in data.get("event_history", []):
		event_history.append(str(entry))
	policy_history.clear()
	for entry in data.get("policy_history", []):
		policy_history.append(str(entry))
	temporary_army_bonus = clampf(float(data.get("temporary_army_bonus", 0.0)), 0.0, 0.5)
	temporary_scout_bonus = clampf(float(data.get("temporary_scout_bonus", 0.0)), 0.0, 0.5)
	army_bonus_timer = maxf(0.0, float(data.get("army_bonus_timer", 0.0)))
	scout_bonus_timer = maxf(0.0, float(data.get("scout_bonus_timer", 0.0)))
	last_resolution = str(data.get("last_resolution", ""))
	crisis_flags = data.get("crisis_flags", {}).duplicate(true)
	council_level = clampi(int(data.get("council_level", 1)), 1, 5)
	council_experience = maxi(0, int(data.get("council_experience", 0)))
	council_perks.clear()
	for perk_id in data.get("council_perks", []):
		if get_perk_ids().has(str(perk_id)):
			council_perks.append(str(perk_id))
	lifetime_gold_earned = maxi(0, int(data.get("lifetime_gold_earned", 0)))
	lifetime_food_spent = maxi(0, int(data.get("lifetime_food_spent", 0)))
	lifetime_events = maxi(0, int(data.get("lifetime_events", 0)))
	lifetime_policies = maxi(0, int(data.get("lifetime_policies", 0)))

func get_debug_snapshot() -> Dictionary:
	return {
		"morale":morale,
		"stability":stability,
		"disease":disease,
		"unrest":unrest,
		"active_policy":active_policy,
		"policy_timer":policy_timer,
		"event_cooldown":event_cooldown,
		"council_level":council_level,
		"council_experience":council_experience,
		"crisis_flags":crisis_flags.duplicate(true)
	}
