extends RefCounted

const TECHNOLOGIES := {
	"woodcraft": {"title": "Woodcraft", "branch": "Industry", "description": "Efficient forestry and improved saw techniques.", "cost": {"wood": 25, "stone": 10, "gold": 5}, "requires": [], "bonus": {"wood": 1.20}},
	"masonry": {"title": "Fortified Masonry", "branch": "Industry", "description": "Quarry methods and efficient engineering reduce the materials needed to restore fortifications.", "cost": {"wood": 20, "stone": 35, "gold": 10}, "requires": ["woodcraft"], "bonus": {"stone": 1.20, "repair_cost": 0.85}},
	"crop_rotation": {"title": "Crop Rotation", "branch": "Agriculture", "description": "Improve yields and stabilize the food supply.", "cost": {"wood": 20, "stone": 10, "food": 20, "gold": 5}, "requires": [], "bonus": {"food": 1.20}},
	"irrigation": {"title": "Irrigation Canals", "branch": "Agriculture", "description": "Reliable water channels increase farm output.", "cost": {"wood": 35, "stone": 25, "gold": 12}, "requires": ["crop_rotation"], "bonus": {"food": 1.20, "growth": 1.25}},
	"ironworking": {"title": "Ironworking", "branch": "Military", "description": "Better smelting improves ore yields and arms.", "cost": {"wood": 25, "stone": 25, "iron": 8, "gold": 15}, "requires": [], "bonus": {"iron": 1.25, "army_damage": 1.08}},
	"steel_forging": {"title": "Steel Forging", "branch": "Military", "description": "Tempered steel improves every soldier's striking power.", "cost": {"wood": 30, "stone": 35, "iron": 18, "gold": 25}, "requires": ["ironworking"], "bonus": {"army_damage": 1.18}},
	"logistics": {"title": "Quartermaster Corps", "branch": "Industry", "description": "Better storage and routing reduce supply losses.", "cost": {"wood": 45, "stone": 30, "gold": 25}, "requires": ["masonry", "irrigation"], "bonus": {"wood": 1.08, "stone": 1.08, "food": 1.08, "iron": 1.08, "gold": 1.08, "food_upkeep": 0.85}},
	"ballistics": {"title": "Advanced Ballistics", "branch": "Military", "description": "Improved rangefinding and ammunition raise tower damage.", "cost": {"wood": 35, "stone": 45, "iron": 15, "gold": 30}, "requires": ["ironworking", "masonry"], "bonus": {"tower_damage": 1.20}},
	"field_medicine": {"title": "Field Medicine", "branch": "Military", "description": "Battlefield triage reduces losses during prolonged campaigns.", "cost": {"wood": 20, "food": 35, "iron": 8, "gold": 20}, "requires": ["crop_rotation", "ironworking"], "bonus": {"army_damage": 1.05, "food_upkeep": 0.92}}
}

var researched: Array[String] = []

func get_ids() -> Array[String]:
	var result: Array[String] = []
	for key in TECHNOLOGIES.keys():
		result.append(str(key))
	return result

func get_title(technology_id: String) -> String:
	if not TECHNOLOGIES.has(technology_id):
		return "Unknown"
	return str(TECHNOLOGIES[technology_id].title)

func get_details(technology_id: String) -> String:
	if not TECHNOLOGIES.has(technology_id):
		return "Select a technology to inspect its effects and cost."
	var data: Dictionary = TECHNOLOGIES[technology_id]
	var costs: Array[String] = []
	for resource_id in data.cost.keys():
		costs.append("%d %s" % [int(data.cost[resource_id]), str(resource_id).capitalize()])
	var effects: Array[String] = []
	for bonus_id in data.bonus.keys():
		var percentage := int(round((float(data.bonus[bonus_id]) - 1.0) * 100.0))
		var effect_text := "+%d%% %s" % [percentage, str(bonus_id).replace("_", " ")]
		if percentage < 0:
			effect_text = "%d%% %s" % [percentage, str(bonus_id).replace("_", " ")]
		effects.append(effect_text)
	return "%s\nCost: %s\nEffect: %s" % [str(data.description), ", ".join(costs), ", ".join(effects)]

func get_status(technology_id: String) -> String:
	if not TECHNOLOGIES.has(technology_id):
		return "Unknown research."
	if technology_id in researched:
		return "Already researched."
	var data: Dictionary = TECHNOLOGIES[technology_id]
	var missing: Array[String] = []
	for prerequisite in data.requires:
		if str(prerequisite) not in researched:
			missing.append(get_title(str(prerequisite)))
	if not missing.is_empty():
		return "Requires: " + ", ".join(missing)
	return "Available for research."

func research(technology_id: String, treasury: Dictionary) -> Dictionary:
	if not TECHNOLOGIES.has(technology_id):
		return {"ok": false, "message": "Unknown technology."}
	if technology_id in researched:
		return {"ok": false, "message": "This technology has already been researched."}
	var data: Dictionary = TECHNOLOGIES[technology_id]
	for prerequisite in data.requires:
		if str(prerequisite) not in researched:
			return {"ok": false, "message": "Research prerequisite first: %s." % get_title(str(prerequisite))}
	var missing: Array[String] = []
	for resource_id in data.cost.keys():
		var required := int(data.cost[resource_id])
		var available := int(treasury.get(resource_id, 0))
		if available < required:
			missing.append("%s %d/%d" % [str(resource_id).capitalize(), available, required])
	if not missing.is_empty():
		return {"ok": false, "message": "Insufficient resources — " + ", ".join(missing) + "."}
	for resource_id in data.cost.keys():
		treasury[resource_id] = int(treasury.get(resource_id, 0)) - int(data.cost[resource_id])
	researched.append(technology_id)
	return {"ok": true, "message": "%s researched. Its benefits are now active." % str(data.title)}

func multiplier(bonus_id: String) -> float:
	var result := 1.0
	for technology_id in researched:
		var data: Dictionary = TECHNOLOGIES[technology_id]
		var bonuses: Dictionary = data.bonus
		if bonuses.has(bonus_id):
			result *= float(bonuses[bonus_id])
	return result

func get_summary() -> String:
	if researched.is_empty():
		return "No technologies researched."
	var titles: Array[String] = []
	for technology_id in researched:
		titles.append(get_title(technology_id))
	return "Researched: " + ", ".join(titles)

func save_state() -> Array[String]:
	return researched.duplicate()

func load_state(saved: Array) -> void:
	researched.clear()
	for technology_id in saved:
		var key := str(technology_id)
		if TECHNOLOGIES.has(key) and key not in researched:
			researched.append(key)
