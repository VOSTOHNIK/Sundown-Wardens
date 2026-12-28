extends RefCounted

const DAY_LENGTH := 24.0
const SEASON_LENGTH := 12
const WEATHER_MIN_DURATION := 28.0
const WEATHER_MAX_DURATION := 52.0

const SEASONS := [
	{"id":"spring","title":"SPRING","description":"Mild days encourage growth and recovery.","food":1.18,"wood":1.0,"stone":0.96,"iron":1.0,"growth":1.20,"enemy":0.96,"color":Color(0.39,0.55,0.36)},
	{"id":"summer","title":"SUMMER","description":"Long bright days improve harvests, but heat strains the garrison.","food":1.28,"wood":1.05,"stone":1.0,"iron":0.96,"growth":1.10,"enemy":1.0,"color":Color(0.69,0.57,0.31)},
	{"id":"autumn","title":"AUTUMN","description":"Cool weather favors timber work and careful stockpiling.","food":1.04,"wood":1.20,"stone":1.02,"iron":1.08,"growth":0.88,"enemy":1.08,"color":Color(0.61,0.37,0.22)},
	{"id":"winter","title":"WINTER","description":"Frozen ground slows industry and makes every ration count.","food":0.72,"wood":0.94,"stone":0.82,"iron":0.86,"growth":0.55,"enemy":1.18,"color":Color(0.48,0.60,0.69)}
]

const WEATHER := {
	"clear":{"title":"Clear skies","description":"Visibility is excellent. Ranged defenders have a steady aim.","food":1.0,"wood":1.0,"stone":1.0,"iron":1.0,"tower":1.08,"army":1.0,"enemy":1.0,"upkeep":1.0,"fog":0.0,"rain":0.0,"wind":0.15},
	"drizzle":{"title":"Light rain","description":"Soft rain refreshes the fields, but makes the approaches muddy.","food":1.12,"wood":0.96,"stone":0.98,"iron":1.0,"tower":0.97,"army":1.0,"enemy":0.96,"upkeep":1.0,"fog":0.08,"rain":0.25,"wind":0.25},
	"downpour":{"title":"Heavy downpour","description":"Flooded tracks hamper attackers and reduce ranged accuracy.","food":1.18,"wood":0.78,"stone":0.86,"iron":0.90,"tower":0.78,"army":0.96,"enemy":0.78,"upkeep":1.04,"fog":0.18,"rain":0.85,"wind":0.55},
	"thunderstorm":{"title":"Thunderstorm","description":"Lightning and violent winds make exposed work dangerous.","food":0.92,"wood":0.72,"stone":0.82,"iron":0.84,"tower":0.72,"army":0.90,"enemy":0.84,"upkeep":1.08,"fog":0.22,"rain":1.0,"wind":1.0},
	"fog":{"title":"Low fog","description":"The valley is hidden. Enemy approach warnings arrive late.","food":1.0,"wood":0.96,"stone":1.0,"iron":1.0,"tower":0.82,"army":0.96,"enemy":1.08,"upkeep":1.0,"fog":0.95,"rain":0.0,"wind":0.1},
	"heatwave":{"title":"Heatwave","description":"Scorching air reduces stamina and increases food demand.","food":0.84,"wood":1.02,"stone":1.04,"iron":0.92,"tower":1.0,"army":0.90,"enemy":1.04,"upkeep":1.22,"fog":0.0,"rain":0.0,"wind":0.08},
	"frost":{"title":"Hard frost","description":"Frozen ground slows labor and movement across the valley.","food":0.78,"wood":0.92,"stone":0.78,"iron":0.82,"tower":1.0,"army":0.92,"enemy":0.82,"upkeep":1.18,"fog":0.12,"rain":0.0,"wind":0.48},
	"windstorm":{"title":"Gale winds","description":"Strong gusts make precision shots difficult and scatter loose debris.","food":1.0,"wood":0.88,"stone":0.98,"iron":0.96,"tower":0.84,"army":0.96,"enemy":0.92,"upkeep":1.0,"fog":0.08,"rain":0.0,"wind":1.0}
}

var day := 1
var season_index := 0
var day_progress := 0.0
var weather_id := "clear"
var weather_timer := 0.0
var weather_duration := 36.0
var weather_change_count := 0
var climate_seed := 0
var rng := RandomNumberGenerator.new()
var last_weather_id := "clear"
var seasonal_history: Array[String] = []
var day_events: Array[String] = []
var storm_damage_timer := 0.0
var frost_damage_timer := 0.0
var drought_timer := 0.0
var total_days_survived := 0
var weather_forecast: Array[String] = []
var forecast_timer := 0.0
var temperature := 16.0
var rainfall := 0.0
var wind_strength := 0.15
var visibility := 1.0
var season_transition_pending := false

func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		climate_seed = seed_value
		rng.seed = climate_seed
	else:
		rng.randomize()
		climate_seed = int(rng.seed)
	_seed_forecast()

func advance(delta: float) -> Dictionary:
	var result := {"day_changed":false,"season_changed":false,"weather_changed":false,"storm_tick":false,"frost_tick":false}
	if delta <= 0.0:
		return result
	day_progress += delta
	weather_timer += delta
	forecast_timer += delta
	storm_damage_timer += delta
	frost_damage_timer += delta
	drought_timer += delta
	if day_progress >= DAY_LENGTH:
		day_progress = fmod(day_progress, DAY_LENGTH)
		day += 1
		total_days_survived += 1
		result.day_changed = true
		if (day - 1) % SEASON_LENGTH == 0:
			season_index = (season_index + 1) % SEASONS.size()
			season_transition_pending = true
			result.season_changed = true
	if weather_timer >= weather_duration:
		_change_weather()
		result.weather_changed = true
	if weather_id == "thunderstorm" and storm_damage_timer >= 12.0:
		storm_damage_timer = 0.0
		result.storm_tick = true
	if weather_id == "frost" and frost_damage_timer >= 18.0:
		frost_damage_timer = 0.0
		result.frost_tick = true
	if forecast_timer >= 18.0:
		forecast_timer = 0.0
		_seed_forecast()
	_update_environment_readouts()
	return result

func _change_weather() -> void:
	last_weather_id = weather_id
	weather_timer = 0.0
	weather_duration = rng.randf_range(WEATHER_MIN_DURATION, WEATHER_MAX_DURATION)
	var candidates: Array[String] = []
	for key in WEATHER.keys():
		if str(key) != weather_id:
			candidates.append(str(key))
	var weights: Array[float] = []
	for candidate in candidates:
		var weight := _weather_weight(candidate)
		weights.append(weight)
	weather_id = _weighted_pick(candidates, weights)
	weather_change_count += 1
	if weather_id == "thunderstorm":
		storm_damage_timer = 0.0
	if weather_id == "frost":
		frost_damage_timer = 0.0

func _weather_weight(id: String) -> float:
	var season := get_season_id()
	match id:
		"drizzle":
			return 2.4 if season in ["spring","autumn"] else 1.2
		"downpour":
			return 1.8 if season in ["spring","autumn"] else 0.7
		"thunderstorm":
			return 1.4 if season == "summer" else 0.65
		"fog":
			return 1.8 if season in ["autumn","winter"] else 0.9
		"heatwave":
			return 2.1 if season == "summer" else 0.15
		"frost":
			return 2.2 if season == "winter" else 0.12
		"windstorm":
			return 1.6 if season == "autumn" else 0.8
	return 2.0

func _weighted_pick(options: Array[String], weights: Array[float]) -> String:
	var total := 0.0
	for weight in weights:
		total += maxf(0.0, weight)
	if total <= 0.0 or options.is_empty():
		return "clear"
	var roll := rng.randf() * total
	for index in range(options.size()):
		roll -= maxf(0.0, weights[index])
		if roll <= 0.0:
			return options[index]
	return options.back()

func _seed_forecast() -> void:
	weather_forecast.clear()
	var options: Array[String] = []
	for key in WEATHER.keys():
		options.append(str(key))
	for index in range(3):
		var candidate := options[rng.randi_range(0, options.size() - 1)]
		weather_forecast.append(candidate)

func _update_environment_readouts() -> void:
	var season := get_season()
	var weather := get_weather()
	var seasonal_temperature := [13.0, 25.0, 11.0, -3.0]
	var weather_offset := {"clear":2.0,"drizzle":-2.0,"downpour":-4.0,"thunderstorm":-3.0,"fog":-1.0,"heatwave":10.0,"frost":-9.0,"windstorm":-2.0}
	temperature = seasonal_temperature[season_index] + float(weather_offset.get(weather_id, 0.0))
	rainfall = float(weather.get("rain", 0.0))
	wind_strength = float(weather.get("wind", 0.0))
	visibility = 1.0 - float(weather.get("fog", 0.0)) * 0.72

func get_season() -> Dictionary:
	return SEASONS[clampi(season_index, 0, SEASONS.size() - 1)]

func get_season_id() -> String:
	return str(get_season().id)

func get_weather() -> Dictionary:
	return WEATHER.get(weather_id, WEATHER["clear"])

func get_weather_title() -> String:
	return str(get_weather().title)

func get_weather_description() -> String:
	return str(get_weather().description)

func get_season_title() -> String:
	return str(get_season().title)

func get_day_progress_ratio() -> float:
	return clampf(day_progress / DAY_LENGTH, 0.0, 1.0)

func get_time_of_day() -> String:
	var ratio := get_day_progress_ratio()
	if ratio < 0.22:
		return "DAWN"
	if ratio < 0.55:
		return "DAY"
	if ratio < 0.76:
		return "DUSK"
	return "NIGHT"

func get_hour() -> int:
	return int(floor(get_day_progress_ratio() * 24.0))

func get_modifier(key: String) -> float:
	var season := get_season()
	var weather := get_weather()
	var season_key := key
	var weather_key := key
	if key == "tower":
		season_key = "enemy"
	elif key == "army":
		season_key = "enemy"
	elif key == "upkeep":
		season_key = "food"
	var seasonal := float(season.get(season_key, 1.0))
	var current_weather := float(weather.get(weather_key, 1.0))
	if key == "enemy":
		return seasonal * current_weather
	if key == "tower":
		return current_weather
	if key == "army":
		return current_weather
	if key == "upkeep":
		return current_weather
	return seasonal * current_weather

func get_modifier_bundle() -> Dictionary:
	return {
		"wood":get_modifier("wood"),
		"stone":get_modifier("stone"),
		"food":get_modifier("food"),
		"iron":get_modifier("iron"),
		"gold":get_modifier("gold"),
		"tower":get_modifier("tower"),
		"army":get_modifier("army"),
		"enemy":get_modifier("enemy"),
		"upkeep":get_modifier("upkeep"),
		"growth":float(get_season().growth),
		"visibility":visibility
	}

func get_forecast_text() -> String:
	var pieces: Array[String] = []
	for index in range(weather_forecast.size()):
		var forecast_id := weather_forecast[index]
		var forecast_data: Dictionary = WEATHER.get(forecast_id, WEATHER["clear"])
		pieces.append("%d. %s" % [index + 1, str(forecast_data.title)])
	return " • ".join(pieces)

func get_status_text() -> String:
	return "%s  |  DAY %d  |  %s  |  %.0f°C  |  VIS %.0f%%" % [get_season_title(), day, get_time_of_day(), temperature, visibility * 100.0]

func get_long_status() -> String:
	return "%s\n%s\n%s\nForecast: %s" % [get_status_text(), str(get_season().description), get_weather_description(), get_forecast_text()]

func consume_season_transition() -> bool:
	var pending := season_transition_pending
	season_transition_pending = false
	return pending

func is_storming() -> bool:
	return weather_id == "thunderstorm" or weather_id == "downpour"

func is_harsh_weather() -> bool:
	return weather_id in ["thunderstorm","heatwave","frost","windstorm"]

func get_weather_risk() -> int:
	match weather_id:
		"thunderstorm": return 3
		"heatwave","frost": return 2
		"downpour","windstorm": return 1
	return 0

func get_weather_icon() -> String:
	match weather_id:
		"drizzle": return "🌦"
		"downpour": return "🌧"
		"thunderstorm": return "⛈"
		"fog": return "🌫"
		"heatwave": return "☀"
		"frost": return "❄"
		"windstorm": return "🌬"
	return "☀"

func get_season_icon() -> String:
	match get_season_id():
		"spring": return "🌱"
		"summer": return "☀"
		"autumn": return "🍂"
		"winter": return "❄"
	return "☀"

func get_warning() -> String:
	match weather_id:
		"thunderstorm": return "Storm warning: exposed structures may be struck."
		"heatwave": return "Heat warning: food upkeep is increased."
		"frost": return "Frost warning: industry and food output are reduced."
		"fog": return "Fog warning: tower accuracy is reduced."
		"downpour": return "Flood warning: roads and workshops are waterlogged."
	return ""

func get_recommended_action() -> String:
	match weather_id:
		"thunderstorm": return "Keep reserve timber for emergency repairs."
		"heatwave": return "Build farms and stockpile food before the next assault."
		"frost": return "Store food and avoid relying on a single mine."
		"fog": return "Keep infantry close to the wall; towers see less."
		"downpour": return "Use the muddy approach to slow enemy columns."
		"windstorm": return "Rely on infantry and heavy defenses over precision fire."
	return "Use the calm interval to improve your settlement."

func get_season_strategy() -> String:
	match get_season_id():
		"spring": return "Spring is the best time to expand housing and farms."
		"summer": return "Summer rewards food production; keep extra reserves for heat."
		"autumn": return "Autumn is ideal for timber, iron and defensive upgrades."
		"winter": return "Winter demands stored food and efficient worker assignments."
	return "Balance production and defense."

func get_seasonal_resource_hint(resource_id: String) -> String:
	var modifier := get_modifier(resource_id)
	if modifier >= 1.12:
		return "%s output is boosted by the current climate." % resource_id.capitalize()
	if modifier <= 0.88:
		return "%s output is reduced by the current climate." % resource_id.capitalize()
	return "%s output is near normal." % resource_id.capitalize()

func get_weather_color() -> Color:
	match weather_id:
		"drizzle": return Color(0.62,0.72,0.75)
		"downpour": return Color(0.42,0.52,0.62)
		"thunderstorm": return Color(0.34,0.38,0.52)
		"fog": return Color(0.68,0.72,0.73)
		"heatwave": return Color(0.95,0.73,0.43)
		"frost": return Color(0.72,0.84,0.94)
		"windstorm": return Color(0.68,0.59,0.48)
	return Color.WHITE

func get_season_color() -> Color:
	return get_season().color

func get_ambient_strength() -> float:
	var base := 1.0
	match get_time_of_day():
		"DAWN": base = 0.72
		"DAY": base = 1.0
		"DUSK": base = 0.78
		"NIGHT": base = 0.48
	if weather_id in ["downpour","thunderstorm","fog"]:
		base *= 0.78
	if weather_id == "heatwave":
		base *= 1.05
	return base

func get_sky_tint() -> Color:
	return get_season_color().lerp(get_weather_color(), 0.28)

func get_movement_modifier() -> float:
	return get_modifier("enemy")

func get_defender_accuracy_modifier() -> float:
	return get_modifier("tower")

func get_food_pressure_modifier() -> float:
	return get_modifier("upkeep")

func get_harvest_modifier() -> float:
	return get_modifier("food")

func get_industry_modifier(resource_id: String) -> float:
	return get_modifier(resource_id)

func get_day_label() -> String:
	return "DAY %02d" % day

func get_season_day() -> int:
	return ((day - 1) % SEASON_LENGTH) + 1

func get_days_until_season() -> int:
	return SEASON_LENGTH - get_season_day() + 1

func get_weather_time_left() -> float:
	return maxf(0.0, weather_duration - weather_timer)

func get_weather_intensity() -> float:
	var weather := get_weather()
	return maxf(maxf(float(weather.get("rain", 0.0)), float(weather.get("wind", 0.0))), float(weather.get("fog", 0.0)))

func get_climate_report() -> Dictionary:
	return {
		"day":day,
		"season":get_season_id(),
		"season_title":get_season_title(),
		"weather":weather_id,
		"weather_title":get_weather_title(),
		"temperature":temperature,
		"visibility":visibility,
		"rainfall":rainfall,
		"wind":wind_strength,
		"forecast":weather_forecast.duplicate(),
		"modifiers":get_modifier_bundle(),
		"risk":get_weather_risk(),
		"warning":get_warning(),
		"recommendation":get_recommended_action()
	}

func reset() -> void:
	rng.randomize()
	climate_seed = int(rng.seed)
	day = 1
	season_index = 0
	day_progress = 0.0
	weather_id = "clear"
	weather_timer = 0.0
	weather_duration = 36.0
	weather_change_count = 0
	last_weather_id = "clear"
	seasonal_history.clear()
	day_events.clear()
	storm_damage_timer = 0.0
	frost_damage_timer = 0.0
	drought_timer = 0.0
	total_days_survived = 0
	forecast_timer = 0.0
	temperature = 16.0
	rainfall = 0.0
	wind_strength = 0.15
	visibility = 1.0
	season_transition_pending = false
	_seed_forecast()

func save_state() -> Dictionary:
	return {
		"climate_seed":climate_seed,
		"rng_state":rng.state,
		"day":day,
		"season_index":season_index,
		"day_progress":day_progress,
		"weather_id":weather_id,
		"weather_timer":weather_timer,
		"weather_duration":weather_duration,
		"weather_change_count":weather_change_count,
		"last_weather_id":last_weather_id,
		"storm_damage_timer":storm_damage_timer,
		"frost_damage_timer":frost_damage_timer,
		"drought_timer":drought_timer,
		"total_days_survived":total_days_survived,
		"forecast_timer":forecast_timer,
		"temperature":temperature,
		"rainfall":rainfall,
		"wind_strength":wind_strength,
		"visibility":visibility,
		"weather_forecast":weather_forecast.duplicate()
	}

func load_state(data: Dictionary) -> void:
	climate_seed = int(data.get("climate_seed", climate_seed))
	if climate_seed == 0:
		climate_seed = 10001
	rng.seed = climate_seed
	rng.state = int(data.get("rng_state", rng.state))
	day = maxi(1, int(data.get("day", 1)))
	season_index = posmod(int(data.get("season_index", int(floor(float(day - 1) / float(SEASON_LENGTH))))), SEASONS.size())
	day_progress = clampf(float(data.get("day_progress", 0.0)), 0.0, DAY_LENGTH)
	weather_id = str(data.get("weather_id", "clear"))
	if not WEATHER.has(weather_id):
		weather_id = "clear"
	weather_timer = maxf(0.0, float(data.get("weather_timer", 0.0)))
	weather_duration = clampf(float(data.get("weather_duration", 36.0)), WEATHER_MIN_DURATION, WEATHER_MAX_DURATION)
	weather_change_count = maxi(0, int(data.get("weather_change_count", 0)))
	last_weather_id = str(data.get("last_weather_id", "clear"))
	storm_damage_timer = maxf(0.0, float(data.get("storm_damage_timer", 0.0)))
	frost_damage_timer = maxf(0.0, float(data.get("frost_damage_timer", 0.0)))
	drought_timer = maxf(0.0, float(data.get("drought_timer", 0.0)))
	total_days_survived = maxi(0, int(data.get("total_days_survived", day - 1)))
	forecast_timer = maxf(0.0, float(data.get("forecast_timer", 0.0)))
	temperature = float(data.get("temperature", 16.0))
	rainfall = clampf(float(data.get("rainfall", 0.0)), 0.0, 1.0)
	wind_strength = clampf(float(data.get("wind_strength", 0.15)), 0.0, 1.0)
	visibility = clampf(float(data.get("visibility", 1.0)), 0.0, 1.0)
	weather_forecast.clear()
	for forecast_id in data.get("weather_forecast", []):
		if WEATHER.has(str(forecast_id)):
			weather_forecast.append(str(forecast_id))
	if weather_forecast.is_empty():
		_seed_forecast()
	_update_environment_readouts()

func get_debug_snapshot() -> Dictionary:
	return {
		"day":day,
		"season_index":season_index,
		"day_progress":day_progress,
		"weather_id":weather_id,
		"weather_timer":weather_timer,
		"weather_duration":weather_duration,
		"weather_change_count":weather_change_count,
		"last_weather_id":last_weather_id,
		"temperature":temperature,
		"visibility":visibility
	}
