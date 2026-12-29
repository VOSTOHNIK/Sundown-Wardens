extends Node3D

const TechnologySystem = preload("res://scripts/technology_system.gd")
const UiTheme = preload("res://scripts/ui_theme.gd")
const UiFrame = preload("res://scripts/ui_frame.gd")
const WorldClimate = preload("res://scripts/world_climate.gd")
const SettlementCouncil = preload("res://scripts/settlement_council.gd")
const RegionalTrade = preload("res://scripts/regional_trade.gd")
const FrontierContracts = preload("res://scripts/frontier_contracts.gd")

const GRID_SIZE := 32
const CELL_SIZE := 2.0
const WORLD_HALF := GRID_SIZE * CELL_SIZE * 0.5
const MIN_ZOOM := 12.0
const MAX_ZOOM := 42.0
const SAVE_PATH := "user://sundown_wardens_save.json"
const WALL_GRID_X := 16
const GATE_GRID_Y := 16
const GATE_MAX_HP := 450.0
const WALL_SEGMENT_MAX_HP := 240.0
const WALL_SEGMENT_DAMAGE_PER_SEC := 18.0

const BUILDINGS := {
	"watchtower": {"title": "Watchtower", "wood": 30, "stone": 15, "gold": 0, "kind": "defense"},
	"archer_tower": {"title": "Archer Tower", "wood": 42, "stone": 18, "gold": 5, "kind": "defense"},
	"ballista_tower": {"title": "Ballista Tower", "wood": 35, "stone": 38, "gold": 12, "kind": "defense"},
	"lumber_camp": {"title": "Lumber Camp", "wood": 20, "stone": 5, "gold": 0, "kind": "wood"},
	"quarry": {"title": "Quarry", "wood": 20, "stone": 10, "gold": 0, "kind": "stone"},
	"farm": {"title": "Farm", "wood": 28, "stone": 8, "gold": 0, "kind": "food"},
	"iron_mine": {"title": "Iron Mine", "wood": 35, "stone": 25, "gold": 8, "kind": "iron"},
	"market": {"title": "Market", "wood": 45, "stone": 20, "gold": 10, "kind": "gold"},
	"storehouse": {"title": "Storehouse", "wood": 48, "stone": 24, "gold": 8, "kind": "wood"},
	"granary": {"title": "Granary", "wood": 36, "stone": 18, "gold": 5, "kind": "food"},
	"cottage": {"title": "Cottage", "wood": 24, "stone": 12, "gold": 0, "kind": "housing"},
	"barracks": {"title": "Barracks", "wood": 55, "stone": 45, "gold": 20, "kind": "military"},
	"wall": {"title": "Outer Barricade", "wood": 18, "stone": 20, "gold": 0, "kind": "obstacle"},
	"spike_trap": {"title": "Spike Trap", "wood": 25, "stone": 10, "gold": 5, "kind": "trap"},
	"tar_pit": {"title": "Tar Pit", "wood": 20, "stone": 8, "gold": 12, "kind": "trap"}
}

const TOWER_STATS := {
	"watchtower": {"damage": 18.0, "range": 12.0, "interval": 1.1, "projectile_speed": 15.0, "role": "Balanced"},
	"archer_tower": {"damage": 9.0, "range": 11.0, "interval": 0.55, "projectile_speed": 19.0, "role": "Rapid fire"},
	"ballista_tower": {"damage": 38.0, "range": 16.0, "interval": 2.2, "projectile_speed": 22.0, "role": "Heavy hitter"}
}

var camera: Camera3D
var climate_sun: DirectionalLight3D
var climate_world_environment: WorldEnvironment
var climate_sky_material: ProceduralSkyMaterial
var camera_target := Vector3.ZERO
var camera_distance := 25.0
var placing_type := ""
var placed_cells: Dictionary = {}
var buildings: Array[Dictionary] = []
var ghost: MeshInstance3D
var ui_label: Label
var hint_label: Label
var selection_label: Label
var status_label: Label
var build_buttons: Dictionary = {}
var selected_index := -1
var resources := {"wood": 120, "stone": 90, "gold": 35, "food": 45, "iron": 0}
var elapsed := 0.0
var ground_material: StandardMaterial3D
var ghost_material: StandardMaterial3D
var enemies: Array[Dictionary] = []
var core_health := 100
var wave_number := 0
var wave_active := false
var wave_spawn_left := 0
var wave_spawn_timer := 0.0
var tower_cooldowns: Dictionary = {}
var combat_label: Label
var threat_summary_label: Label
var threat_wall_label: Label
var threat_gate_label: Label
var threat_order_label: Label
var resource_value_labels: Array[Label] = []
var core_node: Node3D
var projectiles: Array[Dictionary] = []
var building_info_label: Label
var rain_particles: CPUParticles3D
var frost_particles: CPUParticles3D
var selection_marker: MeshInstance3D
var wall_health_bar: ProgressBar
var gate_health_bar: ProgressBar
var keep_health_bar: ProgressBar
var wave_spawn_index := 0
var battle_kills := 0
var kill_streak := 0
var best_kill_streak := 0
var kill_streak_timer := 0.0
var last_wave_reward := 0
var wave_forecast_label: Label
var game_started := false
var pause_menu_open := false
var hud_layer: CanvasLayer
var menu_layer: CanvasLayer
var menu_root: Control
var menu_title: Label
var menu_buttons_box: VBoxContainer
var settings_box: VBoxContainer
var master_volume_slider: HSlider
var fullscreen_toggle: CheckButton
var resolution_option: OptionButton
var credits_label: Label
var credits_back_button: Button
var speed_label: Label
var hud_population_label: Label
var hud_side_panel: Control
var hud_intel_panel: Control
var hud_panels_visible := true
var game_speed := 1.0
var generated_route: Array[Vector3] = []
var route_visuals: Array[Node3D] = []
var route_seed := 0
var enemy_animation_time := 0.0
var gate_hp := GATE_MAX_HP
var gate_node: Node3D
var gate_health_label: Label
var wall_segments: Dictionary = {}
var breach_target_y := GATE_GRID_Y
var wall_health_label: Label
var castle_health_label: Label
var army_label: Label
var build_category_option: OptionButton
var build_option: OptionButton
var build_card_grid: GridContainer
var build_category_row: HBoxContainer
var recruit_card_grid: GridContainer
var research_panel: VBoxContainer
var research_toggle_button: Button
var active_build_category := 0
var hud_build_panel: Control
var hud_army_panel: Control
var hud_academy_panel: Control
var hud_siege_panel: Control
var recruit_option: OptionButton
var soldiers: Array[Dictionary] = []
var soldier_cooldowns: Dictionary = {}
var selected_soldiers: Array[int] = []
var army_order_label: Label
var objective_label: Label
var campaign_objective_index := 0
var campaign_objective_progress := 0
var tower_priority_option: OptionButton
var tower_target_priority := "closest"
var reward_option: OptionButton
var reward_button: Button
var reward_pending := false
var relic_tower_damage := 1.0
var relic_army_damage := 1.0
var relic_income_bonus := 1.0
var relic_names: Array[String] = []
var population := 8
var employed_workers := 0
var available_jobs := 0
var population_growth_timer := 0.0
var starvation_cycles := 0
var population_label: Label
var technology_system
var world_climate
var settlement_council
var regional_trade
var frontier_contracts
var trade_status_label: Label
var trade_contract_option: OptionButton
var trade_route_option: OptionButton
var trade_quantity_option: SpinBox
var climate_status_label: Label
var council_status_label: Label
var council_policy_option: OptionButton
var council_policy_info: Label
var hud_council_panel: Control
var council_perk_buttons: Dictionary = {}
var technology_option: OptionButton
var technology_status_label: Label
var settlement_event_label: Label
var settlement_event_button_a: Button
var settlement_event_button_b: Button
var pending_settlement_event := ""
var settlement_event_timer := 0.0
const CAMPAIGN_OBJECTIVES := [
	{"event": "economy_build", "title": "Establish the Supply Line", "description": "Construct 2 economic buildings.", "target": 2, "wood": 25, "stone": 15, "gold": 5},
	{"event": "recruit", "title": "Raise the Garrison", "description": "Recruit 3 soldiers at the barracks.", "target": 3, "wood": 15, "food": 25, "gold": 12},
	{"event": "upgrade", "title": "Strengthen the Settlement", "description": "Upgrade buildings 2 times.", "target": 2, "wood": 35, "stone": 30, "gold": 10},
	{"event": "wave_clear", "title": "Hold the Line", "description": "Defeat 2 complete enemy waves.", "target": 2, "wood": 30, "stone": 25, "food": 30, "gold": 20},
	{"event": "repair", "title": "Restore the Defenses", "description": "Complete 2 wall or gate repairs.", "target": 2, "wood": 20, "stone": 20, "gold": 30}
]

const UNIT_DATA := {
	"swordsman": {"title": "Swordsman", "food": 8, "iron": 0, "gold": 3, "hp": 110.0, "damage": 17.0, "range": 3.2, "interval": 0.9, "speed": 0.0},
	"archer": {"title": "Archer", "food": 8, "iron": 0, "gold": 5, "hp": 65.0, "damage": 13.0, "range": 11.0, "interval": 1.15, "speed": 0.0},
	"spearman": {"title": "Spearman", "food": 14, "iron": 3, "gold": 10, "hp": 95.0, "damage": 25.0, "range": 3.8, "interval": 1.3, "speed": 0.0},
	"knight": {"title": "Knight", "food": 20, "iron": 8, "gold": 35, "hp": 190.0, "damage": 38.0, "range": 4.0, "interval": 1.0, "speed": 0.0},
	"crossbow": {"title": "Crossbow", "food": 16, "iron": 5, "gold": 22, "hp": 78.0, "damage": 28.0, "range": 13.0, "interval": 1.65, "speed": 0.0},
	"guardian": {"title": "Guardian", "food": 24, "iron": 10, "gold": 28, "hp": 250.0, "damage": 23.0, "range": 3.4, "interval": 1.2, "speed": 0.0}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	technology_system = TechnologySystem.new()
	world_climate = WorldClimate.new()
	settlement_council = SettlementCouncil.new()
	regional_trade = RegionalTrade.new()
	frontier_contracts = FrontierContracts.new()
	_create_world()
	_create_siege_wall()
	_create_camera()
	_create_lighting()
	_create_weather_effects()
	_create_ui()
	_create_menu()
	_create_ghost()
	_create_core()
	_create_selection_marker()
	# Apply the default construction selection only after every UI control and the ghost exist.
	if is_instance_valid(build_option) and build_option.item_count > 0:
		_on_build_option_selected(build_option.selected)
	_update_camera()
	_update_ui()

func _create_world() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(GRID_SIZE * CELL_SIZE, GRID_SIZE * CELL_SIZE)
	ground.mesh = plane
	ground.position.y = -0.08
	ground_material = StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.16, 0.22, 0.19)
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	add_child(ground)
	_add_terrain_zone(Vector2(30.0, GRID_SIZE * CELL_SIZE), Vector3(-17.0, -0.045, 0.0), Color(0.20, 0.27, 0.21))
	_add_terrain_zone(Vector2(4.0, GRID_SIZE * CELL_SIZE), Vector3(0.0, -0.044, 0.0), Color(0.31, 0.30, 0.25))
	_add_terrain_zone(Vector2(30.0, GRID_SIZE * CELL_SIZE), Vector3(17.0, -0.045, 0.0), Color(0.29, 0.22, 0.18))

	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES, _make_unshaded(Color(0.31, 0.39, 0.34)))
	for i in range(GRID_SIZE + 1):
		var p := -WORLD_HALF + float(i) * CELL_SIZE
		lines.surface_add_vertex(Vector3(p, 0.005, -WORLD_HALF))
		lines.surface_add_vertex(Vector3(p, 0.005, WORLD_HALF))
		lines.surface_add_vertex(Vector3(-WORLD_HALF, 0.005, p))
		lines.surface_add_vertex(Vector3(WORLD_HALF, 0.005, p))
	lines.surface_end()
	var grid_mesh := MeshInstance3D.new()
	grid_mesh.mesh = lines
	add_child(grid_mesh)

	var border := MeshInstance3D.new()
	var border_mesh := BoxMesh.new()
	border_mesh.size = Vector3(GRID_SIZE * CELL_SIZE + 0.4, 0.25, GRID_SIZE * CELL_SIZE + 0.4)
	border.mesh = border_mesh
	border.position.y = -0.22
	var border_mat := StandardMaterial3D.new()
	border_mat.albedo_color = Color(0.09, 0.12, 0.11)
	border.material_override = border_mat
	add_child(border)

	_add_world_dressing()
	_add_monster_camps()

func _add_world_dressing() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 734921
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.22, 0.13, 0.075)
	var foliage := StandardMaterial3D.new()
	foliage.albedo_color = Color(0.15, 0.27, 0.16)
	var foliage_light := StandardMaterial3D.new()
	foliage_light.albedo_color = Color(0.26, 0.34, 0.18)
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.34, 0.34, 0.31)
	for side in [-1.0, 1.0]:
		for i in range(17):
			var tree := Node3D.new()
			var height := rng.randf_range(1.7, 2.5)
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.15
			trunk_mesh.bottom_radius = 0.25
			trunk_mesh.height = height
			trunk.mesh = trunk_mesh
			trunk.position.y = height * 0.5
			trunk.material_override = bark
			tree.add_child(trunk)
			for crown_index in range(3):
				var crown := MeshInstance3D.new()
				var crown_mesh := SphereMesh.new()
				crown_mesh.radius = rng.randf_range(0.68, 0.95)
				crown_mesh.height = crown_mesh.radius * 1.6
				crown.mesh = crown_mesh
				crown.position = Vector3(rng.randf_range(-0.3, 0.3), height * 0.72 + float(crown_index) * 0.38, rng.randf_range(-0.25, 0.25))
				crown.material_override = foliage if crown_index != 1 else foliage_light
				tree.add_child(crown)
			tree.position = Vector3(side * rng.randf_range(27.0, 30.0), 0, -27.0 + float(i) * 3.35 + rng.randf_range(-0.7, 0.7))
			tree.rotation.y = rng.randf_range(-PI, PI)
			add_child(tree)
		for i in range(14):
			var rock := MeshInstance3D.new()
			var rock_mesh := SphereMesh.new()
			rock_mesh.radius = rng.randf_range(0.25, 0.65)
			rock_mesh.height = rock_mesh.radius * rng.randf_range(0.55, 1.1)
			rock.mesh = rock_mesh
			rock.material_override = rock_mat
			rock.position = Vector3(side * rng.randf_range(24.5, 30.0), rock_mesh.height * 0.3, rng.randf_range(-29.0, 29.0))
			rock.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-PI, PI), rng.randf_range(-0.25, 0.25))
			add_child(rock)
	var deadwood := StandardMaterial3D.new()
	deadwood.albedo_color = Color(0.20, 0.14, 0.10)
	for i in range(10):
		var log := MeshInstance3D.new()
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.08
		log_mesh.bottom_radius = 0.12
		log_mesh.height = rng.randf_range(1.2, 2.0)
		log.mesh = log_mesh
		log.material_override = deadwood
		log.position = Vector3(rng.randf_range(5.0, 24.0), 0.16, rng.randf_range(-27.0, 27.0))
		log.rotation = Vector3(PI * 0.5, rng.randf_range(-0.5, 0.5), 0)
		add_child(log)


func _add_monster_camps() -> void:
	var ash := StandardMaterial3D.new()
	ash.albedo_color = Color(0.13, 0.11, 0.10)
	ash.roughness = 1.0
	var hide_mat := StandardMaterial3D.new()
	hide_mat.albedo_color = Color(0.24, 0.13, 0.12)
	var bone_mat := StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.68, 0.60, 0.43)
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color(1.0, 0.31, 0.07)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.9, 0.12, 0.015)
	var camp_positions := [Vector3(17.5, 0.0, -13.0), Vector3(23.0, 0.0, 0.0), Vector3(17.5, 0.0, 13.0)]
	for camp_index in range(camp_positions.size()):
		var camp_root := Node3D.new()
		camp_root.position = camp_positions[camp_index]
		add_child(camp_root)
		var ash_ring := MeshInstance3D.new()
		var ash_mesh := CylinderMesh.new()
		ash_mesh.top_radius = 2.4
		ash_mesh.bottom_radius = 2.6
		ash_mesh.height = 0.035
		ash_ring.mesh = ash_mesh
		ash_ring.position.y = 0.02
		ash_ring.material_override = ash
		camp_root.add_child(ash_ring)
		for tent_index in range(2):
			var tent := MeshInstance3D.new()
			var tent_mesh := CylinderMesh.new()
			tent_mesh.top_radius = 0.0
			tent_mesh.bottom_radius = 1.15
			tent_mesh.height = 1.8
			tent.mesh = tent_mesh
			tent.position = Vector3(-1.0 + float(tent_index) * 2.0, 0.9, -0.75 if tent_index == 0 else 0.8)
			tent.rotation.z = -0.12
			tent.material_override = hide_mat
			camp_root.add_child(tent)
			var flap := MeshInstance3D.new()
			var flap_mesh := BoxMesh.new()
			flap_mesh.size = Vector3(0.72, 0.65, 0.06)
			flap.mesh = flap_mesh
			flap.position = tent.position + Vector3(0.0, -0.25, 0.88)
			flap.material_override = bone_mat
			camp_root.add_child(flap)
		var fire_bed := MeshInstance3D.new()
		var bed_mesh := CylinderMesh.new()
		bed_mesh.top_radius = 0.58
		bed_mesh.bottom_radius = 0.68
		bed_mesh.height = 0.16
		fire_bed.mesh = bed_mesh
		fire_bed.position.y = 0.09
		fire_bed.material_override = bone_mat
		camp_root.add_child(fire_bed)
		var fire := MeshInstance3D.new()
		var fire_mesh := SphereMesh.new()
		fire_mesh.radius = 0.28
		fire_mesh.height = 0.72
		fire.mesh = fire_mesh
		fire.position.y = 0.42
		fire.material_override = ember_mat
		camp_root.add_child(fire)
		for spike_index in range(6):
			var angle := TAU * float(spike_index) / 6.0
			var spike := MeshInstance3D.new()
			var spike_mesh := PrismMesh.new()
			spike_mesh.size = Vector3(0.16, 1.0, 0.16)
			spike.mesh = spike_mesh
			spike.position = Vector3(cos(angle) * 2.1, 0.48, sin(angle) * 2.1)
			spike.rotation.z = -cos(angle) * 0.25
			spike.rotation.x = sin(angle) * 0.25
			spike.material_override = bone_mat
			camp_root.add_child(spike)
		var pole := MeshInstance3D.new()
		var pole_mesh := CylinderMesh.new()
		pole_mesh.top_radius = 0.035
		pole_mesh.bottom_radius = 0.05
		pole_mesh.height = 2.8
		pole.mesh = pole_mesh
		pole.position = Vector3(0.0, 1.4, -2.0)
		pole.material_override = bone_mat
		camp_root.add_child(pole)
		var banner := MeshInstance3D.new()
		var banner_mesh := BoxMesh.new()
		banner_mesh.size = Vector3(0.10, 0.92, 0.62)
		banner.mesh = banner_mesh
		banner.position = Vector3(0.0, 2.15, -1.72)
		var banner_mat := StandardMaterial3D.new()
		banner_mat.albedo_color = Color(0.34, 0.08, 0.07) if camp_index != 1 else Color(0.48, 0.27, 0.10)
		banner.material_override = banner_mat
		camp_root.add_child(banner)


func _add_terrain_zone(zone_size: Vector2, zone_position: Vector3, color: Color) -> void:
	var zone := MeshInstance3D.new()
	var zone_mesh := PlaneMesh.new()
	zone_mesh.size = zone_size
	zone.mesh = zone_mesh
	zone.position = zone_position
	var zone_material := StandardMaterial3D.new()
	zone_material.albedo_color = color
	zone_material.roughness = 1.0
	zone.material_override = zone_material
	add_child(zone)

func _create_siege_wall() -> void:
	wall_segments.clear()
	for grid_y in range(GRID_SIZE):
		if grid_y == GATE_GRID_Y - 1 or grid_y == GATE_GRID_Y:
			continue
		_create_wall_segment(grid_y, WALL_SEGMENT_MAX_HP)
	_refresh_gate_visual()

func _create_wall_segment(grid_y: int, hp: float) -> void:
	var segment := MeshInstance3D.new()
	segment.name = "WallSegment_%d" % grid_y
	var segment_mesh := BoxMesh.new()
	segment_mesh.size = Vector3(1.7, 2.5, 1.85)
	segment.mesh = segment_mesh
	segment.position = _cell_center(Vector2i(WALL_GRID_X, grid_y)) + Vector3(0.0, 1.25, 0.0)
	var segment_material := StandardMaterial3D.new()
	var damage_ratio := clampf(hp / WALL_SEGMENT_MAX_HP, 0.0, 1.0)
	segment_material.albedo_color = Color(0.43, 0.20 + 0.23 * damage_ratio, 0.18 + 0.21 * damage_ratio)
	segment.material_override = segment_material
	add_child(segment)
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color(0.54, 0.53, 0.47)
	for merlon_index in range(4):
		var merlon := MeshInstance3D.new()
		var merlon_mesh := BoxMesh.new()
		merlon_mesh.size = Vector3(0.36, 0.42, 0.42)
		merlon.mesh = merlon_mesh
		merlon.position = Vector3(-0.62 + float(merlon_index) * 0.42, 1.42, 0)
		merlon.material_override = cap_mat
		segment.add_child(merlon)
	for side in [-1.0, 1.0]:
		var brace := MeshInstance3D.new()
		var brace_mesh := BoxMesh.new()
		brace_mesh.size = Vector3(0.20, 1.65, 0.24)
		brace.mesh = brace_mesh
		brace.position = Vector3(side * 0.73, -0.15, 0)
		brace.material_override = cap_mat
		segment.add_child(brace)
	wall_segments[grid_y] = {"hp": hp, "node": segment}

func _set_wall_segment_hp(grid_y: int, hp: float) -> void:
	if not wall_segments.has(grid_y):
		return
	var data: Dictionary = wall_segments[grid_y]
	data.hp = clampf(hp, 0.0, WALL_SEGMENT_MAX_HP)
	var node: MeshInstance3D = data.node
	if float(data.hp) <= 0.0:
		if is_instance_valid(node):
			_spawn_impact_effect(node.global_position, Color(0.70, 0.57, 0.39), 1.4)
			_spawn_debris_burst(node.global_position, Color(0.48, 0.46, 0.39), 12)
			node.queue_free()
		data.node = null
	elif is_instance_valid(node):
		var material := node.material_override as StandardMaterial3D
		var ratio := float(data.hp) / WALL_SEGMENT_MAX_HP
		material.albedo_color = Color(0.43, 0.20 + 0.23 * ratio, 0.18 + 0.21 * ratio)
	else:
		_create_wall_segment(grid_y, float(data.hp))
		return
	wall_segments[grid_y] = data

func _refresh_gate_visual() -> void:
	if gate_hp <= 0.0:
		if is_instance_valid(gate_node):
			gate_node.queue_free()
		gate_node = null
		return
	if is_instance_valid(gate_node):
		return
	gate_node = Node3D.new()
	gate_node.name = "MainGate"
	var gate_material := StandardMaterial3D.new()
	gate_material.albedo_color = Color(0.30, 0.19, 0.12)
	var left_door := MeshInstance3D.new()
	var door_mesh := BoxMesh.new()
	door_mesh.size = Vector3(1.35, 2.15, 1.55)
	left_door.mesh = door_mesh
	left_door.position = Vector3(0.0, 1.08, -0.82)
	left_door.material_override = gate_material
	gate_node.add_child(left_door)
	var right_door := MeshInstance3D.new()
	var right_mesh := BoxMesh.new()
	right_mesh.size = Vector3(1.35, 2.15, 1.55)
	right_door.mesh = right_mesh
	right_door.position = Vector3(0.0, 1.08, 0.82)
	right_door.material_override = gate_material
	gate_node.add_child(right_door)
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.13, 0.15, 0.16)
	iron_mat.metallic = 0.72
	for side in [-1.0, 1.0]:
		for strap_y in [0.42, 1.08, 1.76]:
			var strap := MeshInstance3D.new()
			var strap_mesh := BoxMesh.new()
			strap_mesh.size = Vector3(1.39, 0.07, 0.045)
			strap.mesh = strap_mesh
			strap.position = Vector3(0, strap_y, side * 1.61)
			strap.material_override = iron_mat
			gate_node.add_child(strap)
	var crest := MeshInstance3D.new()
	var crest_mesh := PrismMesh.new()
	crest_mesh.size = Vector3(0.72, 0.55, 0.20)
	crest.mesh = crest_mesh
	crest.position = Vector3(0, 2.38, 0)
	var crest_mat := StandardMaterial3D.new()
	crest_mat.albedo_color = Color(0.64, 0.43, 0.16)
	crest.material_override = crest_mat
	gate_node.add_child(crest)
	gate_node.position = _cell_center(Vector2i(WALL_GRID_X, GATE_GRID_Y))
	add_child(gate_node)

func _make_unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "IsometricCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_distance
	camera.position = Vector3(18, 22, 18)
	add_child(camera)

func _create_lighting() -> void:
	climate_sun = DirectionalLight3D.new()
	climate_sun.rotation_degrees = Vector3(-48, -35, 0)
	climate_sun.light_energy = 1.25
	climate_sun.shadow_enabled = true
	add_child(climate_sun)
	climate_world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	climate_sky_material = ProceduralSkyMaterial.new()
	climate_sky_material.sky_top_color = Color(0.055, 0.09, 0.13)
	climate_sky_material.sky_horizon_color = Color(0.22, 0.25, 0.22)
	climate_sky_material.ground_bottom_color = Color(0.035, 0.045, 0.04)
	climate_sky_material.ground_horizon_color = Color(0.17, 0.19, 0.17)
	sky.sky_material = climate_sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.61, 0.58)
	environment.ambient_light_energy = 0.55
	climate_world_environment.environment = environment
	add_child(climate_world_environment)

func _apply_strategy_ui_theme(root: Control) -> void:
	UiTheme.apply(root)


func _create_ui() -> void:
	var layer := CanvasLayer.new()
	hud_layer = layer
	layer.layer = 5
	add_child(layer)
	var ui_root := Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui_root)
	_apply_strategy_ui_theme(ui_root)

	# TOP RESOURCE / COMMAND BAR
	var top_bar := UiFrame.new()
	top_bar.anchor_left = 0.015
	top_bar.anchor_right = 0.985
	top_bar.offset_top = 10
	top_bar.offset_bottom = 62
	ui_root.add_child(top_bar)
	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 10)
	top_margin.add_theme_constant_override("margin_right", 8)
	top_margin.add_theme_constant_override("margin_top", 4)
	top_margin.add_theme_constant_override("margin_bottom", 4)
	top_bar.add_child(top_margin)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_margin.add_child(top_row)
	var title_stack := VBoxContainer.new()
	title_stack.custom_minimum_size = Vector2(142, 0)
	title_stack.add_theme_constant_override("separation", 0)
	top_row.add_child(title_stack)
	var game_title := Label.new()
	game_title.text = "SUNDOWN WARDENS"
	game_title.add_theme_font_size_override("font_size", 14)
	game_title.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	title_stack.add_child(game_title)
	var game_subtitle := Label.new()
	game_subtitle.text = "THE LAST FRONTIER  •  COMMAND"
	game_subtitle.add_theme_font_size_override("font_size", 9)
	game_subtitle.add_theme_color_override("font_color", Color(0.61, 0.67, 0.61))
	title_stack.add_child(game_subtitle)
	var top_separator := VSeparator.new()
	top_row.add_child(top_separator)
	ui_label = Label.new()
	ui_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui_label.add_theme_font_size_override("font_size", 14)
	ui_label.add_theme_color_override("font_color", Color(0.91, 0.88, 0.77))
	top_row.add_child(ui_label)
	ui_label.visible = false
	var resource_strip := HBoxContainer.new()
	resource_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resource_strip.add_theme_constant_override("separation", 4)
	top_row.add_child(resource_strip)
	for resource_spec in [["wood", "🪵", "WOOD"], ["stone", "🪨", "STONE"], ["gold", "🪙", "GOLD"], ["food", "🍖", "FOOD"], ["iron", "⚙", "IRON"]]:
		var resource_card := PanelContainer.new()
		resource_card.custom_minimum_size = Vector2(62, 40)
		resource_strip.add_child(resource_card)
		var resource_stack := VBoxContainer.new()
		resource_stack.add_theme_constant_override("separation", 0)
		resource_card.add_child(resource_stack)
		var resource_caption := HBoxContainer.new()
		resource_caption.add_theme_constant_override("separation", 3)
		resource_stack.add_child(resource_caption)
		var resource_icon := TextureRect.new()
		resource_icon.texture = load("res://assets/ui/resources/%s.svg" % str(resource_spec[0]))
		resource_icon.custom_minimum_size = Vector2(14, 14)
		resource_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		resource_caption.add_child(resource_icon)
		var resource_name_label := Label.new()
		resource_name_label.text = str(resource_spec[2])
		resource_name_label.add_theme_font_size_override("font_size", 8)
		resource_name_label.add_theme_color_override("font_color", Color(0.69, 0.70, 0.61))
		resource_caption.add_child(resource_name_label)
		var resource_value := Label.new()
		resource_value.text = "0"
		resource_value.add_theme_font_size_override("font_size", 13)
		resource_value.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
		resource_stack.add_child(resource_value)
		resource_value_labels.append(resource_value)
	var population_chip := PanelContainer.new()
	population_chip.custom_minimum_size = Vector2(76, 36)
	var population_chip_row := HBoxContainer.new()
	population_chip_row.add_theme_constant_override("separation", 4)
	population_chip.add_child(population_chip_row)
	var population_icon := Label.new()
	population_icon.text = "♟"
	population_icon.add_theme_font_size_override("font_size", 15)
	population_chip_row.add_child(population_icon)
	hud_population_label = Label.new()
	hud_population_label.text = "%d/%d" % [population, _get_housing_capacity()]
	hud_population_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud_population_label.add_theme_font_size_override("font_size", 12)
	hud_population_label.tooltip_text = "Population / housing capacity"
	population_chip_row.add_child(hud_population_label)
	top_row.add_child(population_chip)
	var command_stack := VBoxContainer.new()
	command_stack.add_theme_constant_override("separation", 2)
	top_row.add_child(command_stack)
	combat_label = Label.new()
	combat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	combat_label.add_theme_font_size_override("font_size", 10)
	combat_label.add_theme_color_override("font_color", Color(0.91, 0.69, 0.42))
	command_stack.add_child(combat_label)
	var command_row := HBoxContainer.new()
	command_row.add_theme_constant_override("separation", 4)
	command_stack.add_child(command_row)
	for speed_value in [1.0, 2.0, 3.0, 5.0]:
		var speed_button := Button.new()
		speed_button.text = "×%d" % int(speed_value)
		speed_button.custom_minimum_size = Vector2(30, 26)
		speed_button.tooltip_text = "Game speed ×%d" % int(speed_value)
		speed_button.pressed.connect(_set_game_speed.bind(speed_value))
		command_row.add_child(speed_button)
	speed_label = Label.new()
	speed_label.text = "×1"
	speed_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	speed_label.custom_minimum_size = Vector2(30, 0)
	command_row.add_child(speed_label)
	var panels_button := Button.new()
	panels_button.text = "◧"
	panels_button.custom_minimum_size = Vector2(30, 26)
	panels_button.tooltip_text = "Toggle information panels"
	panels_button.pressed.connect(_toggle_hud_panels)
	command_row.add_child(panels_button)
	var pause_button := Button.new()
	pause_button.text = "Ⅱ"
	pause_button.custom_minimum_size = Vector2(32, 26)
	pause_button.tooltip_text = "Pause / main menu (Esc)"
	pause_button.pressed.connect(_show_menu.bind("PAUSED", true))
	command_row.add_child(pause_button)
	var save_button := Button.new()
	save_button.text = "↧"
	save_button.custom_minimum_size = Vector2(30, 26)
	save_button.tooltip_text = "Save settlement"
	save_button.pressed.connect(_save_game)
	command_row.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "↥"
	load_button.custom_minimum_size = Vector2(30, 26)
	load_button.tooltip_text = "Load settlement"
	load_button.pressed.connect(_load_game)
	command_row.add_child(load_button)

	# LEFT COMMAND PANEL — separate pages prevent trade/events from burying selection data.
	var side_panel := UiFrame.new()
	hud_side_panel = side_panel
	side_panel.anchor_left = 0.015
	side_panel.anchor_right = 0.265
	side_panel.anchor_top = 0.53
	side_panel.anchor_bottom = 1.0
	side_panel.offset_top = 0
	side_panel.offset_bottom = -174
	side_panel.custom_minimum_size = Vector2(0, 0)
	side_panel.clip_contents = true
	ui_root.add_child(side_panel)
	var side_tabs := TabContainer.new()
	side_tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side_tabs.add_theme_constant_override("separation", 5)
	side_panel.add_child(side_tabs)

	var overview_page := VBoxContainer.new()
	overview_page.name = "OVERVIEW"
	overview_page.add_theme_constant_override("separation", 7)
	side_tabs.add_child(overview_page)
	var settlement_heading := Label.new()
	settlement_heading.text = "SETTLEMENT OVERVIEW"
	settlement_heading.add_theme_font_size_override("font_size", 13)
	settlement_heading.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	overview_page.add_child(settlement_heading)
	population_label = Label.new()
	population_label.add_theme_font_size_override("font_size", 12)
	overview_page.add_child(population_label)
	army_label = Label.new()
	army_label.add_theme_font_size_override("font_size", 12)
	overview_page.add_child(army_label)
	objective_label = Label.new()
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.add_theme_font_size_override("font_size", 11)
	objective_label.add_theme_color_override("font_color", Color(0.92, 0.82, 0.55))
	overview_page.add_child(objective_label)
	var overview_hint := Label.new()
	overview_hint.text = "Keep the population housed and fed. Build industry before expanding the garrison."
	overview_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overview_hint.add_theme_font_size_override("font_size", 10)
	overview_hint.add_theme_color_override("font_color", Color(0.63, 0.68, 0.62))
	overview_page.add_child(overview_hint)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.custom_minimum_size = Vector2(0, 42)
	status_label.add_theme_font_size_override("font_size", 11)
	status_label.add_theme_color_override("font_color", Color(0.88, 0.82, 0.68))
	overview_page.add_child(status_label)
	hint_label = Label.new()
	hint_label.text = "WASD / arrows: move camera  •  Wheel: zoom\nClick: select / place  •  Esc: cancel"
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_size_override("font_size", 10)
	hint_label.add_theme_color_override("font_color", Color(0.63, 0.68, 0.62))
	overview_page.add_child(hint_label)

	var trade_page := VBoxContainer.new()
	trade_page.name = "TRADE"
	trade_page.add_theme_constant_override("separation", 8)
	side_tabs.add_child(trade_page)
	var trade_heading := Label.new()
	trade_heading.text = "REGIONAL TRADE NETWORK"
	trade_heading.add_theme_font_size_override("font_size", 13)
	trade_heading.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	trade_page.add_child(trade_heading)
	trade_status_label = Label.new()
	trade_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trade_status_label.custom_minimum_size = Vector2(0, 76)
	trade_status_label.add_theme_font_size_override("font_size", 11)
	trade_status_label.add_theme_color_override("font_color", Color(0.70, 0.79, 0.72))
	trade_page.add_child(trade_status_label)
	var trade_actions := HBoxContainer.new()
	trade_actions.add_theme_constant_override("separation", 6)
	trade_page.add_child(trade_actions)
	var trade_sell_button := Button.new()
	trade_sell_button.text = "SELL 10 WOOD"
	trade_sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_sell_button.pressed.connect(_sell_trade_wood)
	trade_actions.add_child(trade_sell_button)
	var trade_contract_button := Button.new()
	trade_contract_button.text = "TAKE CONTRACT"
	trade_contract_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_contract_button.pressed.connect(_accept_trade_contract)
	trade_actions.add_child(trade_contract_button)
	var caravan_button := Button.new()
	caravan_button.text = "SEND CARAVAN"
	caravan_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caravan_button.pressed.connect(_dispatch_trade_caravan)
	trade_actions.add_child(caravan_button)

	var events_page := VBoxContainer.new()
	events_page.name = "EVENTS"
	events_page.add_theme_constant_override("separation", 8)
	side_tabs.add_child(events_page)
	var events_heading := Label.new()
	events_heading.text = "SETTLEMENT EVENTS"
	events_heading.add_theme_font_size_override("font_size", 13)
	events_heading.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	events_page.add_child(events_heading)
	settlement_event_label = Label.new()
	settlement_event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settlement_event_label.custom_minimum_size = Vector2(0, 86)
	settlement_event_label.add_theme_color_override("font_color", Color(0.91, 0.77, 0.48))
	settlement_event_label.visible = false
	events_page.add_child(settlement_event_label)
	var event_choices := VBoxContainer.new()
	event_choices.add_theme_constant_override("separation", 6)
	events_page.add_child(event_choices)
	settlement_event_button_a = Button.new()
	settlement_event_button_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settlement_event_button_a.custom_minimum_size = Vector2(0, 42)
	settlement_event_button_a.visible = false
	settlement_event_button_a.pressed.connect(_resolve_settlement_event.bind(0))
	event_choices.add_child(settlement_event_button_a)
	settlement_event_button_b = Button.new()
	settlement_event_button_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settlement_event_button_b.custom_minimum_size = Vector2(0, 42)
	settlement_event_button_b.visible = false
	settlement_event_button_b.pressed.connect(_resolve_settlement_event.bind(1))
	event_choices.add_child(settlement_event_button_b)
	var event_hint := Label.new()
	event_hint.text = "Decisions can affect supplies, morale, order and the safety of nearby roads."
	event_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_hint.add_theme_font_size_override("font_size", 10)
	event_hint.add_theme_color_override("font_color", Color(0.63, 0.68, 0.62))
	events_page.add_child(event_hint)

	var selection_page := VBoxContainer.new()
	selection_page.name = "SELECTED"
	selection_page.add_theme_constant_override("separation", 8)
	side_tabs.add_child(selection_page)
	var selection_heading := Label.new()
	selection_heading.text = "SELECTED OBJECT"
	selection_heading.add_theme_font_size_override("font_size", 13)
	selection_heading.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	selection_page.add_child(selection_heading)
	selection_label = Label.new()
	selection_label.text = "No building or army selected"
	selection_label.add_theme_font_size_override("font_size", 12)
	selection_page.add_child(selection_label)
	building_info_label = Label.new()
	building_info_label.text = "Select a structure or soldier on the battlefield."
	building_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_info_label.custom_minimum_size = Vector2(0, 96)
	building_info_label.add_theme_font_size_override("font_size", 11)
	selection_page.add_child(building_info_label)
	var selection_actions := HBoxContainer.new()
	selection_actions.add_theme_constant_override("separation", 6)
	selection_page.add_child(selection_actions)
	var upgrade_button := Button.new()
	upgrade_button.text = "UPGRADE"
	upgrade_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_button.pressed.connect(_upgrade_selected)
	selection_actions.add_child(upgrade_button)
	var sell_button := Button.new()
	sell_button.text = "SELL"
	sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_button.pressed.connect(_sell_selected)
	selection_actions.add_child(sell_button)
	var cancel_button := Button.new()
	cancel_button.text = "CANCEL"
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.pressed.connect(_cancel_build)
	selection_actions.add_child(cancel_button)
	# RIGHT INTELLIGENCE PANEL — LIVE SIEGE STATUS
	var intel_panel := UiFrame.new()
	hud_intel_panel = intel_panel
	intel_panel.anchor_left = 0.795
	intel_panel.anchor_right = 0.985
	intel_panel.anchor_top = 0.155
	intel_panel.anchor_bottom = 0.53
	intel_panel.offset_top = 0
	intel_panel.offset_bottom = 0
	ui_root.add_child(intel_panel)
	var intel_column := VBoxContainer.new()
	intel_column.add_theme_constant_override("separation", 4)
	intel_panel.add_child(intel_column)
	var intel_heading := Label.new()
	intel_heading.text = "⚑  SIEGE INTELLIGENCE"
	intel_heading.add_theme_font_size_override("font_size", 13)
	intel_heading.add_theme_color_override("font_color", Color(0.94, 0.75, 0.40))
	intel_column.add_child(intel_heading)
	var intel_rule := ColorRect.new()
	intel_rule.custom_minimum_size = Vector2(0, 2)
	intel_rule.color = Color(0.56, 0.40, 0.22, 0.95)
	intel_column.add_child(intel_rule)
	threat_summary_label = Label.new()
	threat_summary_label.add_theme_font_size_override("font_size", 13)
	threat_summary_label.add_theme_color_override("font_color", Color(0.96, 0.79, 0.49))
	threat_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intel_column.add_child(threat_summary_label)
	var threat_caption := Label.new()
	threat_caption.text = "DEFENSIVE LINE"
	threat_caption.add_theme_font_size_override("font_size", 10)
	threat_caption.add_theme_color_override("font_color", Color(0.66, 0.70, 0.62))
	intel_column.add_child(threat_caption)
	threat_wall_label = Label.new()
	threat_wall_label.add_theme_font_size_override("font_size", 11)
	intel_column.add_child(threat_wall_label)
	wall_health_bar = ProgressBar.new()
	wall_health_bar.custom_minimum_size = Vector2(0, 10)
	wall_health_bar.show_percentage = false
	intel_column.add_child(wall_health_bar)
	threat_gate_label = Label.new()
	threat_gate_label.add_theme_font_size_override("font_size", 11)
	intel_column.add_child(threat_gate_label)
	gate_health_bar = ProgressBar.new()
	gate_health_bar.custom_minimum_size = Vector2(0, 10)
	gate_health_bar.show_percentage = false
	intel_column.add_child(gate_health_bar)
	var intel_rule_two := ColorRect.new()
	intel_rule_two.custom_minimum_size = Vector2(0, 1)
	intel_rule_two.color = Color(0.36, 0.34, 0.27, 0.9)
	intel_column.add_child(intel_rule_two)
	var keep_health_caption := Label.new()
	keep_health_caption.text = "CASTLE KEEP INTEGRITY"
	keep_health_caption.add_theme_font_size_override("font_size", 10)
	intel_column.add_child(keep_health_caption)
	keep_health_bar = ProgressBar.new()
	keep_health_bar.custom_minimum_size = Vector2(0, 10)
	keep_health_bar.max_value = 100.0
	keep_health_bar.show_percentage = false
	intel_column.add_child(keep_health_bar)
	threat_order_label = Label.new()
	threat_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	threat_order_label.add_theme_font_size_override("font_size", 9)
	threat_order_label.add_theme_color_override("font_color", Color(0.79, 0.81, 0.71))
	intel_column.add_child(threat_order_label)
	var intel_tip := Label.new()
	intel_tip.text = "Repairs and garrison orders: SIEGE tab."
	intel_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intel_tip.add_theme_font_size_override("font_size", 9)
	intel_tip.add_theme_color_override("font_color", Color(0.63, 0.68, 0.61))
	intel_column.add_child(intel_tip)

	# BOTTOM COMMAND DECK — BUILD / ARMY / RESEARCH / SIEGE
	var dock := UiFrame.new()
	dock.anchor_left = 0.285
	dock.anchor_right = 0.985
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_top = -252
	dock.offset_bottom = -8
	ui_root.add_child(dock)
	var dock_margin := MarginContainer.new()
	dock_margin.add_theme_constant_override("margin_left", 12)
	dock_margin.add_theme_constant_override("margin_right", 12)
	dock_margin.add_theme_constant_override("margin_top", 8)
	dock_margin.add_theme_constant_override("margin_bottom", 8)
	dock.add_child(dock_margin)
	var dock_column := VBoxContainer.new()
	dock_column.add_theme_constant_override("separation", 7)
	dock_margin.add_child(dock_column)
	var main_tabs := HBoxContainer.new()
	main_tabs.add_theme_constant_override("separation", 8)
	dock_column.add_child(main_tabs)
	var tab_specs := [["BUILD", "⌂"], ["ARMY", "⚔"], ["ACADEMY", "✧"], ["SIEGE", "🛡"], ["COUNCIL", "⚖"]]
	for tab_spec in tab_specs:
		var tab_button := Button.new()
		tab_button.text = "%s   %s" % [tab_spec[1], tab_spec[0]]
		tab_button.custom_minimum_size = Vector2(112, 32)
		tab_button.pressed.connect(_show_hud_tab.bind(str(tab_spec[0])))
		main_tabs.add_child(tab_button)
	var page_host := Control.new()
	page_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_column.add_child(page_host)

	hud_build_panel = VBoxContainer.new()
	hud_build_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_build_panel.add_theme_constant_override("separation", 5)
	page_host.add_child(hud_build_panel)
	build_category_row = HBoxContainer.new()
	build_category_row.add_theme_constant_override("separation", 8)
	hud_build_panel.add_child(build_category_row)
	var category_names := ["🛡  DEFENSE", "⌂  SETTLEMENT", "⚔  MILITARY", "☠  TRAPS"]
	var category_tooltips := ["Defensive towers and wall structures", "Economy, industry and housing", "Military buildings", "Traps and obstacles"]
	for category_index in range(category_names.size()):
		var category_button := Button.new()
		category_button.text = category_names[category_index]
		category_button.tooltip_text = category_tooltips[category_index]
		category_button.custom_minimum_size = Vector2(118, 30)
		category_button.pressed.connect(_on_build_category_selected.bind(category_index))
		build_category_row.add_child(category_button)
	build_category_option = OptionButton.new()
	build_category_option.add_item("Defenses & Towers", 0)
	build_category_option.add_item("Economy & Industry", 1)
	build_category_option.add_item("Military", 2)
	build_category_option.add_item("Traps & Obstacles", 3)
	build_category_option.item_selected.connect(_on_build_category_selected)
	build_category_option.visible = false
	hud_build_panel.add_child(build_category_option)
	build_option = OptionButton.new()
	build_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_option.item_selected.connect(_on_build_option_selected)
	build_option.visible = false
	hud_build_panel.add_child(build_option)
	build_card_grid = GridContainer.new()
	var hud_width := get_viewport().get_visible_rect().size.x
	build_card_grid.columns = 6 if hud_width >= 1500.0 else 4
	build_card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_card_grid.add_theme_constant_override("h_separation", 7)
	build_card_grid.add_theme_constant_override("v_separation", 5)
	hud_build_panel.add_child(build_card_grid)
	_on_build_category_selected(0)

	hud_army_panel = VBoxContainer.new()
	hud_army_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_army_panel.visible = false
	hud_army_panel.add_theme_constant_override("separation", 5)
	page_host.add_child(hud_army_panel)
	var army_page_heading := Label.new()
	army_page_heading.text = "RECRUITMENT   •   Build a Barracks to raise troops"
	army_page_heading.add_theme_font_size_override("font_size", 11)
	hud_army_panel.add_child(army_page_heading)
	recruit_option = OptionButton.new()
	recruit_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recruit_option.visible = false
	hud_army_panel.add_child(recruit_option)
	recruit_card_grid = GridContainer.new()
	recruit_card_grid.columns = 6 if hud_width >= 1500.0 else 4
	recruit_card_grid.add_theme_constant_override("h_separation", 7)
	recruit_card_grid.add_theme_constant_override("v_separation", 5)
	hud_army_panel.add_child(recruit_card_grid)
	for unit_key in UNIT_DATA.keys():
		var unit_cost: Dictionary = UNIT_DATA[unit_key]
		recruit_option.add_item(str(unit_cost.title), recruit_option.item_count)
		recruit_option.set_item_metadata(recruit_option.item_count - 1, str(unit_key))
		var unit_card := Button.new()
		unit_card.custom_minimum_size = Vector2(104, 76)
		unit_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		unit_card.text = "%s\nF %d   I %d   G %d" % [str(unit_cost.title), int(unit_cost.food), int(unit_cost.iron), int(unit_cost.gold)]
		unit_card.icon = load("res://assets/ui/units/%s.svg" % str(unit_key))
		unit_card.expand_icon = true
		unit_card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		unit_card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		unit_card.tooltip_text = "%s\nFood %d • Iron %d • Gold %d\nHealth %.0f • Damage %.0f • Range %.1f" % [str(unit_cost.title), int(unit_cost.food), int(unit_cost.iron), int(unit_cost.gold), float(unit_cost.hp), float(unit_cost.damage), float(unit_cost.range)]
		unit_card.add_theme_font_size_override("font_size", 11)
		unit_card.pressed.connect(_on_recruit_card_pressed.bind(recruit_option.item_count - 1))
		recruit_card_grid.add_child(unit_card)
	army_order_label = Label.new()
	army_order_label.text = "Select troops on the field. Right-click to move or attack-move."
	army_order_label.add_theme_font_size_override("font_size", 10)
	hud_army_panel.add_child(army_order_label)

	hud_academy_panel = VBoxContainer.new()
	hud_academy_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_academy_panel.visible = false
	hud_academy_panel.add_theme_constant_override("separation", 6)
	page_host.add_child(hud_academy_panel)
	var academy_heading := Label.new()
	academy_heading.text = "WARDEN ACADEMY   •   Research permanent settlement upgrades"
	academy_heading.add_theme_font_size_override("font_size", 12)
	hud_academy_panel.add_child(academy_heading)
	research_toggle_button = Button.new()
	research_toggle_button.text = "SHOW / HIDE RESEARCH DETAILS"
	research_toggle_button.custom_minimum_size = Vector2(180, 30)
	research_toggle_button.pressed.connect(_toggle_research_panel)
	hud_academy_panel.add_child(research_toggle_button)
	research_panel = VBoxContainer.new()
	research_panel.add_theme_constant_override("separation", 5)
	hud_academy_panel.add_child(research_panel)
	technology_option = OptionButton.new()
	technology_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for technology_id in technology_system.get_ids():
		var technology_data: Dictionary = TechnologySystem.TECHNOLOGIES[technology_id]
		technology_option.add_item("%s · %s" % [technology_data.title, technology_data.branch])
		technology_option.set_item_metadata(technology_option.item_count - 1, technology_id)
	research_panel.add_child(technology_option)
	var research_button := Button.new()
	research_button.text = "BEGIN RESEARCH"
	research_button.custom_minimum_size = Vector2(160, 30)
	research_button.pressed.connect(_research_selected_technology)
	research_panel.add_child(research_button)
	technology_status_label = Label.new()
	technology_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	technology_status_label.add_theme_font_size_override("font_size", 10)
	research_panel.add_child(technology_status_label)

	hud_siege_panel = VBoxContainer.new()
	hud_siege_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_siege_panel.visible = false
	hud_siege_panel.add_theme_constant_override("separation", 5)
	page_host.add_child(hud_siege_panel)
	var siege_top_row := HBoxContainer.new()
	siege_top_row.add_theme_constant_override("separation", 8)
	hud_siege_panel.add_child(siege_top_row)
	var wave_button := Button.new()
	wave_button.text = "⚔  START NEXT WAVE"
	wave_button.custom_minimum_size = Vector2(170, 34)
	wave_button.pressed.connect(_start_wave)
	siege_top_row.add_child(wave_button)
	var priority_caption := Label.new()
	priority_caption.text = "Tower target:"
	priority_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	siege_top_row.add_child(priority_caption)
	tower_priority_option = OptionButton.new()
	for priority in ["closest", "strongest", "weakest", "fastest", "siege"]:
		tower_priority_option.add_item(priority.capitalize())
	tower_priority_option.item_selected.connect(_on_tower_priority_selected)
	siege_top_row.add_child(tower_priority_option)
	reward_option = OptionButton.new()
	reward_option.add_item("Ember Runes — +15% tower damage")
	reward_option.add_item("Warden Oath — +20% army damage")
	reward_option.add_item("Supply Charter — +10% resource income")
	reward_option.visible = false
	siege_top_row.add_child(reward_option)
	reward_button = Button.new()
	reward_button.text = "CLAIM RELIC"
	reward_button.visible = false
	reward_button.pressed.connect(_claim_battle_reward)
	siege_top_row.add_child(reward_button)
	wave_forecast_label = Label.new()
	wave_forecast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wave_forecast_label.custom_minimum_size = Vector2(0, 34)
	wave_forecast_label.add_theme_font_size_override("font_size", 10)
	wave_forecast_label.add_theme_color_override("font_color", Color(0.78, 0.73, 0.61))
	hud_siege_panel.add_child(wave_forecast_label)
	var repairs_row := HBoxContainer.new()
	repairs_row.add_theme_constant_override("separation", 12)
	hud_siege_panel.add_child(repairs_row)
	gate_health_label = Label.new()
	repairs_row.add_child(gate_health_label)
	var repair_gate_button := Button.new()
	repair_gate_button.text = "REPAIR GATE  ·  30 WOOD / 25 STONE"
	repair_gate_button.pressed.connect(_repair_gate)
	repairs_row.add_child(repair_gate_button)
	wall_health_label = Label.new()
	repairs_row.add_child(wall_health_label)
	var repair_wall_button := Button.new()
	repair_wall_button.text = "REPAIR WALL  ·  8 WOOD / 12 STONE"
	repair_wall_button.pressed.connect(_repair_wall)
	repairs_row.add_child(repair_wall_button)
	castle_health_label = Label.new()
	hud_siege_panel.add_child(castle_health_label)
	var garrison_heading := Label.new()
	garrison_heading.text = "GARRISON ORDERS"
	garrison_heading.add_theme_font_size_override("font_size", 10)
	hud_siege_panel.add_child(garrison_heading)
	var garrison_actions := HBoxContainer.new()
	garrison_actions.add_theme_constant_override("separation", 6)
	hud_siege_panel.add_child(garrison_actions)
	var rally_button := Button.new()
	rally_button.text = "RALLY TO GATE"
	rally_button.tooltip_text = "Move the entire garrison into a defensive formation inside the main gate."
	rally_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rally_button.pressed.connect(_rally_garrison)
	garrison_actions.add_child(rally_button)
	var hold_button := Button.new()
	hold_button.text = "HOLD POSITIONS"
	hold_button.tooltip_text = "Cancel movement orders and hold every soldier at their current position."
	hold_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hold_button.pressed.connect(_hold_garrison)
	garrison_actions.add_child(hold_button)
	combat_label.text = "WAVE STATUS"
	hud_council_panel = ScrollContainer.new()
	hud_council_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_council_panel.visible = false
	hud_council_panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hud_council_panel.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	page_host.add_child(hud_council_panel)
	var council_content := VBoxContainer.new()
	council_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	council_content.add_theme_constant_override("separation", 6)
	hud_council_panel.add_child(council_content)
	var council_heading := Label.new()
	council_heading.text = "THE WARDEN COUNCIL  •  SEASONS, PUBLIC ORDER & EDICTS"
	council_heading.add_theme_font_size_override("font_size", 12)
	council_heading.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	council_content.add_child(council_heading)
	climate_status_label = Label.new()
	climate_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	climate_status_label.custom_minimum_size = Vector2(0, 76)
	climate_status_label.add_theme_font_size_override("font_size", 11)
	council_content.add_child(climate_status_label)
	council_content.add_child(HSeparator.new())
	council_status_label = Label.new()
	council_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	council_status_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	council_status_label.add_theme_font_size_override("font_size", 11)
	council_content.add_child(council_status_label)
	var edict_row := HBoxContainer.new()
	edict_row.add_theme_constant_override("separation", 8)
	council_content.add_child(edict_row)
	council_policy_option = OptionButton.new()
	council_policy_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for policy_id in settlement_council.get_policy_ids():
		council_policy_option.add_item(settlement_council.get_policy_title(policy_id))
		council_policy_option.set_item_metadata(council_policy_option.item_count - 1, policy_id)
	edict_row.add_child(council_policy_option)
	var issue_edict_button := Button.new()
	issue_edict_button.text = "ISSUE EDICT"
	issue_edict_button.custom_minimum_size = Vector2(126, 34)
	issue_edict_button.pressed.connect(_issue_council_policy)
	edict_row.add_child(issue_edict_button)
	council_policy_info = Label.new()
	council_policy_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	council_policy_info.add_theme_font_size_override("font_size", 10)
	council_content.add_child(council_policy_info)
	var perk_heading := Label.new()
	perk_heading.text = "COUNCIL PERKS  •  Unlock as the council gains experience"
	perk_heading.add_theme_font_size_override("font_size", 10)
	council_content.add_child(perk_heading)
	var perk_grid := GridContainer.new()
	perk_grid.columns = 5
	perk_grid.add_theme_constant_override("h_separation", 5)
	perk_grid.add_theme_constant_override("v_separation", 4)
	council_content.add_child(perk_grid)
	for perk_id in settlement_council.get_perk_ids():
		var perk_button := Button.new()
		perk_button.custom_minimum_size = Vector2(110, 48)
		perk_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		perk_button.tooltip_text = settlement_council.get_perk_description(perk_id) + "\n" + settlement_council.get_perk_status(perk_id)
		perk_button.pressed.connect(_unlock_council_perk.bind(perk_id))
		perk_grid.add_child(perk_button)
		council_perk_buttons[perk_id] = perk_button
	council_policy_option.item_selected.connect(_on_council_policy_selected)
	_update_council_panel()

	var footer := Label.new()
	footer.text = "1–5: COMMAND TABS  •  F1: TOGGLE PANELS  •  WASD: CAMERA  •  RIGHT-CLICK: ORDERS"
	footer.anchor_left = 0.285
	footer.anchor_right = 0.985
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_left = 2
	footer.offset_top = -23
	footer.offset_bottom = -8
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_theme_font_size_override("font_size", 9)
	footer.add_theme_color_override("font_color", Color(0.65, 0.69, 0.62))
	ui_root.add_child(footer)
	side_tabs.current_tab = 0
	_show_hud_tab("BUILD")
	_set_hud_mouse_filters(ui_root)


func _set_hud_mouse_filters(parent: Node) -> void:
	for child in parent.get_children():
		if child is Container:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		elif child is Label or child is ColorRect or child is TextureRect:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if child is Node:
			_set_hud_mouse_filters(child)



func _toggle_hud_panels() -> void:
	hud_panels_visible = not hud_panels_visible
	if hud_side_panel != null:
		hud_side_panel.visible = hud_panels_visible
	if hud_intel_panel != null:
		hud_intel_panel.visible = hud_panels_visible

func _show_hud_tab(tab_name: String) -> void:
	if hud_build_panel == null:
		return
	hud_build_panel.visible = tab_name == "BUILD"
	hud_army_panel.visible = tab_name == "ARMY"
	hud_academy_panel.visible = tab_name == "ACADEMY"
	hud_siege_panel.visible = tab_name == "SIEGE"
	hud_council_panel.visible = tab_name == "COUNCIL"


func _on_council_policy_selected(index: int) -> void:
	if council_policy_option == null or index < 0 or index >= council_policy_option.item_count:
		return
	var policy_id := str(council_policy_option.get_item_metadata(index))
	council_policy_info.text = "%s\nCost: %s\nDuration: %.0f seconds." % [settlement_council.get_policy_description(policy_id), settlement_council.get_policy_cost_text(policy_id), settlement_council.get_policy_duration(policy_id)]

func _issue_council_policy() -> void:
	if council_policy_option == null or council_policy_option.selected < 0:
		return
	var policy_id := str(council_policy_option.get_item_metadata(council_policy_option.selected))
	var result: Dictionary = settlement_council.activate_policy(policy_id, {"resources":resources})
	status_label.text = str(result.get("message", "The council has no response."))
	_update_council_panel()
	_update_ui()

func _update_council_panel() -> void:
	if settlement_council == null or world_climate == null:
		return
	if climate_status_label != null:
		climate_status_label.text = "%s  %s\n%s\n%s\n%s\nForecast: %s" % [world_climate.get_season_icon(), world_climate.get_status_text(), world_climate.get_weather_icon() + " " + world_climate.get_weather_description(), world_climate.get_season_strategy(), world_climate.get_warning(), world_climate.get_forecast_text()]
	if council_status_label != null:
		council_status_label.text = settlement_council.get_council_report()
	if trade_status_label != null and regional_trade != null:
		trade_status_label.text = "TRADE %s • LV %d\n%s\n%s" % [regional_trade.get_economy_grade(), regional_trade.trade_level, regional_trade.get_caravan_risk_summary(), regional_trade.get_trade_warning()]
	if council_policy_option != null and council_policy_option.selected >= 0:
		_on_council_policy_selected(council_policy_option.selected)
	for perk_id in council_perk_buttons.keys():
		var perk_button: Button = council_perk_buttons[perk_id]
		var perk_status: String = str(settlement_council.get_perk_status(str(perk_id)))
		perk_button.text = "%s\n%s" % [settlement_council.get_perk_title(str(perk_id)), perk_status]
		perk_button.disabled = settlement_council.has_perk(str(perk_id)) or settlement_council.council_level < settlement_council.get_perk_required_level(str(perk_id))
		perk_button.tooltip_text = settlement_council.get_perk_description(str(perk_id)) + "\n" + perk_status

func _dispatch_trade_caravan() -> void:
	if regional_trade == null:
		return
	regional_trade.sync_inventory(resources)
	var route_name: String = str(regional_trade.get_best_trade_route())
	if route_name.is_empty():
		status_label.text = "No safe trade route is open."
		return
	var result: Dictionary = regional_trade.dispatch_caravan(route_name, "wood", 10, 8)
	status_label.text = str(result.get("message", "Caravan dispatch failed."))
	resources.wood = regional_trade.get_wood_stock()
	regional_trade.sync_inventory(resources)
	_update_ui()

func _sell_trade_wood() -> void:
	if regional_trade == null:
		return
	var result: Dictionary = regional_trade.sell_to_market("wood", 10, resources)
	status_label.text = str(result.get("message", "Trade unavailable."))
	resources.wood = regional_trade.get_wood_stock()
	regional_trade.sync_inventory(resources)
	_update_ui()

func _accept_trade_contract() -> void:
	if regional_trade == null:
		return
	var contracts: Array = regional_trade.get_contract_catalog()
	if contracts.is_empty():
		return
	var selected_contract: Dictionary = contracts[mini(regional_trade.get_contract_count(), contracts.size() - 1)]
	var result: Dictionary = regional_trade.accept_contract(str(selected_contract.id))
	status_label.text = str(result.get("message", "Contract unavailable."))
	_update_ui()

func _unlock_council_perk(perk_id: String) -> void:
	if settlement_council.unlock_perk(perk_id):
		status_label.text = "Council perk unlocked: %s." % settlement_council.get_perk_title(perk_id)
	else:
		status_label.text = settlement_council.get_perk_status(perk_id)
	_update_council_panel()
	_update_ui()

func _show_council_event(event_id: String) -> void:
	var event_data: Dictionary = settlement_council.get_event(event_id)
	var choices: Array = event_data.get("choices", [])
	if choices.size() < 2:
		return
	pending_settlement_event = "council:" + event_id
	settlement_event_label.text = "%s  •  %s\n%s" % [str(event_data.get("title", "COUNCIL")), settlement_council.get_event_category(event_id), str(event_data.get("description", ""))]
	var choice_a: Dictionary = choices[0]
	var choice_b: Dictionary = choices[1]
	settlement_event_button_a.text = "%s\n%s" % [str(choice_a.get("title", "Choice A")), _format_council_cost(choice_a)]
	settlement_event_button_b.text = "%s\n%s" % [str(choice_b.get("title", "Choice B")), _format_council_cost(choice_b)]
	settlement_event_label.visible = true
	settlement_event_button_a.visible = true
	settlement_event_button_b.visible = true
	status_label.text = "The Warden Council requires a decision: %s." % str(event_data.get("title", "Settlement event"))
	_update_council_panel()

func _format_council_cost(choice: Dictionary) -> String:
	var costs: Dictionary = choice.get("cost", {})
	var gains: Dictionary = choice.get("gain", {})
	var parts: Array[String] = []
	for resource_id in costs.keys():
		parts.append("-%d %s" % [int(costs[resource_id]), str(resource_id).capitalize()])
	for resource_id in gains.keys():
		parts.append("+%d %s" % [int(gains[resource_id]), str(resource_id).capitalize()])
	var morale_change := int(choice.get("morale", 0))
	var order_change := int(choice.get("stability", 0))
	var resident_change := int(choice.get("population", 0))
	if morale_change != 0:
		parts.append("Morale %+d" % morale_change)
	if order_change != 0:
		parts.append("Order %+d" % order_change)
	if resident_change != 0:
		parts.append("Residents %+d" % resident_change)
	if parts.is_empty():
		parts.append("No resource cost")
	return "  ".join(parts)

func _apply_storm_damage() -> void:
	var candidates: Array[int] = []
	for wall_y in wall_segments.keys():
		var wall_data: Dictionary = wall_segments[wall_y]
		if float(wall_data.get("hp", 0.0)) > 0.0:
			candidates.append(int(wall_y))
	if not candidates.is_empty() and randf() < 0.45:
		var damaged_y: int = candidates[randi_range(0, candidates.size() - 1)]
		var wall_data: Dictionary = wall_segments[damaged_y]
		var impact_position: Vector3 = _cell_center(Vector2i(WALL_GRID_X, damaged_y)) + Vector3(0, 1.4, 0)
		_set_wall_segment_hp(damaged_y, float(wall_data.hp) - 5.0)
		_spawn_impact_effect(impact_position, Color(0.55, 0.66, 0.78), 0.8)
		status_label.text = "Lightning struck wall segment %d. Inspect the defensive line." % damaged_y
	else:
		status_label.text = "A thunderclap rolls across the valley. The garrison holds its nerve."

func _research_selected_technology() -> void:
	if technology_option == null or technology_option.item_count == 0:
		return
	var index := technology_option.selected
	if index < 0 or index >= technology_option.item_count:
		return
	var technology_id := str(technology_option.get_item_metadata(index))
	var result: Dictionary = technology_system.research(technology_id, resources)
	status_label.text = str(result.message)
	_update_ui()

func _on_tower_priority_selected(index: int) -> void:
	var priorities := ["closest", "strongest", "weakest", "fastest", "siege"]
	if index >= 0 and index < priorities.size():
		tower_target_priority = priorities[index]
		status_label.text = "Tower target priority: %s." % tower_target_priority.capitalize()

func _claim_battle_reward() -> void:
	if not reward_pending or reward_option == null:
		return
	match reward_option.selected:
		0:
			relic_tower_damage *= 1.15
			relic_names.append("Ember Runes")
		1:
			relic_army_damage *= 1.20
			relic_names.append("Warden Oath")
		2:
			relic_income_bonus *= 1.10
			relic_names.append("Supply Charter")
	reward_pending = false
	reward_option.visible = false
	reward_button.visible = false
	status_label.text = "Relic claimed: %s." % relic_names[-1]
	_update_ui()


func _on_recruit_card_pressed(index: int) -> void:
	if recruit_option == null or index < 0 or index >= recruit_option.item_count:
		return
	recruit_option.select(index)
	_recruit_selected_unit()

func _toggle_research_panel() -> void:
	if research_panel == null:
		return
	research_panel.visible = not research_panel.visible
	if research_panel.visible:
		research_toggle_button.text = "✕"
	else:
		research_toggle_button.text = "🔬"

func _on_build_category_selected(index: int) -> void:
	if build_option == null:
		return
	var categories := [
		[["watchtower", "Watchtower"], ["archer_tower", "Archer Tower"], ["ballista_tower", "Ballista"], ["wall", "Outer Barricade"]],
		[["lumber_camp", "Lumber Camp"], ["quarry", "Quarry"], ["farm", "Farm"], ["iron_mine", "Iron Mine"], ["market", "Market"], ["cottage", "Cottage"]],
		[["barracks", "Barracks"]],
		[["spike_trap", "Spike Trap"], ["tar_pit", "Tar Pit"]]
	]
	if index < 0 or index >= categories.size():
		return
	active_build_category = index
	build_category_option.select(index)
	build_option.clear()
	for child in build_card_grid.get_children():
		child.queue_free()
	build_buttons.clear()
	for item in categories[index]:
		var key: String = item[0]
		var title: String = item[1]
		var data: Dictionary = BUILDINGS[key]
		var option_index := build_option.item_count
		build_option.add_item("%s  •  %d Wood / %d Stone / %d Gold" % [title, data.wood, data.stone, data.gold])
		build_option.set_item_metadata(option_index, key)
		var card := Button.new()
		card.custom_minimum_size = Vector2(132, 112)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_text = true
		card.text = "%s\n🪵 %d   🪨 %d   🪙 %d" % [title, data.wood, data.stone, data.gold]
		card.icon = load("res://assets/ui/buildings/%s.svg" % key)
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_theme_font_size_override("font_size", 12)
		card.add_theme_color_override("font_color", Color(0.91, 0.87, 0.74))
		card.tooltip_text = "%s\nCost: %d Wood / %d Stone / %d Gold" % [title, data.wood, data.stone, data.gold]
		card.pressed.connect(_on_build_card_pressed.bind(key))
		build_card_grid.add_child(card)
		build_buttons[key] = card
	if build_option.item_count > 0:
		build_option.select(0)
		if is_instance_valid(ghost):
			_on_build_option_selected(0)
	else:
		placing_type = ""
		if is_instance_valid(ghost):
			ghost.visible = false


func _on_build_card_pressed(building_key: String) -> void:
	if not BUILDINGS.has(building_key):
		return
	for option_index in range(build_option.item_count):
		if str(build_option.get_item_metadata(option_index)) == building_key:
			build_option.select(option_index)
			break
	_select_building(building_key)

func _on_build_option_selected(index: int) -> void:
	if index < 0 or index >= build_option.item_count:
		return
	var building_key = build_option.get_item_metadata(index)
	if building_key == null or not BUILDINGS.has(str(building_key)):
		status_label.text = "Invalid building selection. Choose a building again."
		return
	_select_building(str(building_key))

func _recruit_selected_unit() -> void:
	if not is_instance_valid(recruit_option) or recruit_option.item_count == 0:
		status_label.text = "No recruitable units are available."
		return
	# Resolve the selected unit from the same ordered key list used to populate
	# the OptionButton. This avoids relying on OptionButton metadata, which can
	# become stale or return null after UI list changes.
	var unit_keys: Array = UNIT_DATA.keys()
	var unit_index := recruit_option.selected
	if unit_index < 0 or unit_index >= unit_keys.size():
		unit_index = 0
		recruit_option.select(unit_index)
	var unit_key := str(unit_keys[unit_index])
	_recruit_unit(unit_key)

func _create_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 20
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_layer.add_child(menu_root)
	var shade := ColorRect.new()
	shade.color = Color(0.018, 0.028, 0.03, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(940, 570)
	center.add_child(frame)
	var frame_margin := MarginContainer.new()
	frame_margin.add_theme_constant_override("margin_left", 24)
	frame_margin.add_theme_constant_override("margin_right", 24)
	frame_margin.add_theme_constant_override("margin_top", 22)
	frame_margin.add_theme_constant_override("margin_bottom", 22)
	frame.add_child(frame_margin)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 24)
	frame_margin.add_child(layout)

	var left_column := VBoxContainer.new()
	left_column.custom_minimum_size = Vector2(390, 0)
	left_column.add_theme_constant_override("separation", 10)
	layout.add_child(left_column)
	var crest := Label.new()
	crest.text = "✥"
	crest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crest.add_theme_font_size_override("font_size", 44)
	crest.add_theme_color_override("font_color", Color(0.83, 0.65, 0.34))
	left_column.add_child(crest)
	menu_title = Label.new()
	menu_title.text = "S U N D O W N   W A R D E N S"
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 23)
	menu_title.add_theme_color_override("font_color", Color(0.91, 0.81, 0.59))
	left_column.add_child(menu_title)
	var subtitle := Label.new()
	subtitle.text = "THE LAST LIGHT OF THE FRONTIER"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", Color(0.63, 0.69, 0.64))
	left_column.add_child(subtitle)
	left_column.add_child(HSeparator.new())

	menu_buttons_box = VBoxContainer.new()
	menu_buttons_box.add_theme_constant_override("separation", 8)
	left_column.add_child(menu_buttons_box)
	_menu_button(menu_buttons_box, "CONTINUE SETTLEMENT", _menu_continue)
	_menu_button(menu_buttons_box, "NEW SETTLEMENT", _menu_new_game)
	_menu_button(menu_buttons_box, "LOAD GAME", _menu_load)
	_menu_button(menu_buttons_box, "SETTINGS", _menu_settings)
	_menu_button(menu_buttons_box, "CREDITS", _menu_credits)
	_menu_button(menu_buttons_box, "QUIT TO DESKTOP", _menu_quit)

	settings_box = VBoxContainer.new()
	settings_box.visible = false
	settings_box.add_theme_constant_override("separation", 8)
	left_column.add_child(settings_box)
	var settings_heading := Label.new()
	settings_heading.text = "GAME SETTINGS"
	settings_heading.add_theme_font_size_override("font_size", 17)
	settings_box.add_child(settings_heading)
	var volume_label := Label.new()
	volume_label.text = "Master volume"
	settings_box.add_child(volume_label)
	master_volume_slider = HSlider.new()
	master_volume_slider.min_value = 0.0
	master_volume_slider.max_value = 1.0
	master_volume_slider.step = 0.05
	master_volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(0))
	master_volume_slider.value_changed.connect(_set_master_volume)
	settings_box.add_child(master_volume_slider)
	fullscreen_toggle = CheckButton.new()
	fullscreen_toggle.text = "Fullscreen"
	fullscreen_toggle.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen_toggle.toggled.connect(_set_fullscreen)
	settings_box.add_child(fullscreen_toggle)
	var resolution_label := Label.new()
	resolution_label.text = "Window resolution"
	settings_box.add_child(resolution_label)
	resolution_option = OptionButton.new()
	resolution_option.add_item("1280 × 720", 0)
	resolution_option.add_item("1600 × 900", 1)
	resolution_option.add_item("1920 × 1080", 2)
	resolution_option.item_selected.connect(_set_resolution)
	resolution_option.select(0)
	settings_box.add_child(resolution_option)
	_menu_button(settings_box, "BACK", _menu_back_from_settings)

	var right_column := VBoxContainer.new()
	right_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_column.add_theme_constant_override("separation", 12)
	layout.add_child(right_column)
	var frontier_heading := Label.new()
	frontier_heading.text = "THE FRONTIER IS NOT FORGOTTEN"
	frontier_heading.add_theme_font_size_override("font_size", 17)
	frontier_heading.add_theme_color_override("font_color", Color(0.91, 0.78, 0.49))
	right_column.add_child(frontier_heading)
	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 2)
	divider.color = Color(0.48, 0.36, 0.22, 0.9)
	right_column.add_child(divider)
	var story := Label.new()
	story.text = "Beyond the old stone wall, the dark is gathering. Rebuild the settlement, restore the watch, and hold the line until dawn."
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 15)
	story.add_theme_color_override("font_color", Color(0.83, 0.84, 0.77))
	right_column.add_child(story)
	var feature_grid := GridContainer.new()
	feature_grid.columns = 2
	feature_grid.add_theme_constant_override("h_separation", 10)
	feature_grid.add_theme_constant_override("v_separation", 10)
	right_column.add_child(feature_grid)
	for feature in [["⌂", "BUILD THE SETTLEMENT", "Gather resources and expand your economy."], ["♜", "FORTIFY THE WALL", "Raise towers, repair gates and defend breaches."], ["⚔", "COMMAND THE GARRISON", "Recruit troops and direct their movements."], ["✧", "RESEARCH", "Unlock permanent upgrades at the Academy."]]:
		var feature_panel := PanelContainer.new()
		feature_panel.custom_minimum_size = Vector2(205, 92)
		feature_grid.add_child(feature_panel)
		var feature_margin := MarginContainer.new()
		feature_margin.add_theme_constant_override("margin_left", 9)
		feature_margin.add_theme_constant_override("margin_right", 9)
		feature_margin.add_theme_constant_override("margin_top", 7)
		feature_margin.add_theme_constant_override("margin_bottom", 7)
		feature_panel.add_child(feature_margin)
		var feature_column := VBoxContainer.new()
		feature_column.add_theme_constant_override("separation", 3)
		feature_margin.add_child(feature_column)
		var feature_title := Label.new()
		feature_title.text = "%s  %s" % [feature[0], feature[1]]
		feature_title.add_theme_font_size_override("font_size", 10)
		feature_title.add_theme_color_override("font_color", Color(0.88, 0.75, 0.48))
		feature_column.add_child(feature_title)
		var feature_desc := Label.new()
		feature_desc.text = feature[2]
		feature_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		feature_desc.add_theme_font_size_override("font_size", 10)
		feature_column.add_child(feature_desc)
	credits_label = Label.new()
	credits_label.text = "SUNDOWN WARDENS\n\nOriginal indie strategy game\nGodot 4.8\n\nDesign, code and world-building"
	credits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits_label.visible = false
	right_column.add_child(credits_label)
	credits_back_button = Button.new()
	credits_back_button.text = "BACK"
	credits_back_button.custom_minimum_size = Vector2(150, 36)
	credits_back_button.pressed.connect(_menu_back_from_credits)
	credits_back_button.visible = false
	right_column.add_child(credits_back_button)

	menu_root.visible = true
	hud_layer.visible = false


func _menu_button(parent: Control, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(330, 42)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)

func _show_menu(title: String, paused: bool) -> void:
	pause_menu_open = paused
	menu_title.text = title
	menu_buttons_box.visible = true
	settings_box.visible = false
	credits_label.visible = false
	credits_back_button.visible = false
	menu_root.visible = true
	hud_layer.visible = false
	if paused:
		get_tree().paused = true
	else:
		get_tree().paused = false

func _menu_continue() -> void:
	game_started = true
	pause_menu_open = false
	get_tree().paused = false
	menu_root.visible = false
	hud_layer.visible = true

func _menu_new_game() -> void:
	get_tree().paused = false
	for entry in buildings:
		var old_node: Node3D = entry.node
		if is_instance_valid(old_node):
			old_node.queue_free()
	for enemy_data in enemies:
		var old_enemy: Node3D = enemy_data.node
		if is_instance_valid(old_enemy):
			old_enemy.queue_free()
	for shot_data in projectiles:
		var old_shot: Node3D = shot_data.node
		if is_instance_valid(old_shot):
			old_shot.queue_free()
	buildings.clear()
	enemies.clear()
	projectiles.clear()
	placed_cells.clear()
	tower_cooldowns.clear()
	selected_index = -1
	placing_type = ""
	game_speed = 1.0
	if speed_label != null: speed_label.text = "×1"
	_clear_route_visuals()
	gate_hp = GATE_MAX_HP
	_refresh_gate_visual()
	for wall_y in wall_segments.keys():
		_set_wall_segment_hp(int(wall_y), WALL_SEGMENT_MAX_HP)
	breach_target_y = GATE_GRID_Y
	_generate_random_route()
	resources = {"wood": 120, "stone": 90, "gold": 35, "food": 45, "iron": 0}
	technology_system.load_state([])
	world_climate.reset()
	settlement_council.reset()
	population = 8
	employed_workers = 0
	available_jobs = 0
	population_growth_timer = 0.0
	starvation_cycles = 0
	settlement_event_timer = 0.0
	pending_settlement_event = ""
	settlement_event_label.visible = false
	settlement_event_button_a.visible = false
	settlement_event_button_b.visible = false
	core_health = 100
	wave_number = 0
	wave_active = false
	wave_spawn_left = 0
	wave_spawn_index = 0
	status_label.text = "A new settlement awaits."
	game_started = true
	_menu_continue()
	_update_ui()

func _menu_load() -> void:
	get_tree().paused = false
	_load_game()
	if status_label.text == "Save loaded.":
		game_started = true
		_menu_continue()
	else:
		menu_title.text = "NO SAVE FOUND"
		menu_buttons_box.visible = true

func _menu_settings() -> void:
	menu_buttons_box.visible = false
	settings_box.visible = true
	credits_label.visible = false
	credits_back_button.visible = false

func _menu_back_from_settings() -> void:
	settings_box.visible = false
	menu_buttons_box.visible = true

func _menu_credits() -> void:
	menu_title.text = "CREDITS"
	menu_buttons_box.visible = false
	settings_box.visible = false
	credits_label.visible = true
	credits_back_button.visible = true

func _menu_back_from_credits() -> void:
	credits_label.visible = false
	credits_back_button.visible = false
	menu_title.text = "S U N D O W N   W A R D E N S"
	menu_buttons_box.visible = true

func _menu_quit() -> void:
	get_tree().quit()

func _set_master_volume(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(value, 0.001)))

func _set_fullscreen(enabled: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)

func _set_resolution(index: int) -> void:
	var sizes := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	if index >= 0 and index < sizes.size():
		DisplayServer.window_set_size(sizes[index])

func _add_build_button(parent: GridContainer, key: String, title: String) -> void:
	var button := Button.new()
	var data: Dictionary = BUILDINGS[key]
	button.text = "%s\nW %d   S %d   G %d" % [title, int(data.wood), int(data.stone), int(data.gold)]
	button.custom_minimum_size = Vector2(132, 76)
	button.tooltip_text = "%s\nCost: %d wood, %d stone, %d gold\nCategory: %s" % [title, int(data.wood), int(data.stone), int(data.gold), str(data.kind).capitalize()]
	var building_icon_path := "res://assets/ui/buildings/%s.svg" % key
	if ResourceLoader.exists(building_icon_path):
		button.icon = load(building_icon_path)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.pressed.connect(_select_building.bind(key))
	parent.add_child(button)
	build_buttons[key] = button

func _create_core() -> void:
	core_node = Node3D.new()
	core_node.name = "SettlementCore"
	var plinth := MeshInstance3D.new()
	var plinth_mesh := CylinderMesh.new()
	plinth_mesh.top_radius = 1.8
	plinth_mesh.bottom_radius = 2.0
	plinth_mesh.height = 0.65
	plinth.mesh = plinth_mesh
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.35, 0.38, 0.34)
	plinth.material_override = stone_mat
	plinth.position.y = 0.32
	core_node.add_child(plinth)
	var keep := MeshInstance3D.new()
	var keep_mesh := BoxMesh.new()
	keep_mesh.size = Vector3(1.7, 2.5, 1.7)
	keep.mesh = keep_mesh
	keep.position.y = 1.55
	var keep_mat := StandardMaterial3D.new()
	keep_mat.albedo_color = Color(0.48, 0.39, 0.27)
	keep.material_override = keep_mat
	core_node.add_child(keep)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(2.2, 1.0, 2.2)
	roof.mesh = roof_mesh
	roof.position.y = 3.25
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.28, 0.16, 0.13)
	roof.material_override = roof_mat
	core_node.add_child(roof)
	var corner_mat := StandardMaterial3D.new()
	corner_mat.albedo_color = Color(0.62, 0.56, 0.40)
	for side_x in [-1.0, 1.0]:
		for side_z in [-1.0, 1.0]:
			var corner := MeshInstance3D.new()
			var corner_mesh := BoxMesh.new()
			corner_mesh.size = Vector3(0.30, 2.55, 0.30)
			corner.mesh = corner_mesh
			corner.position = Vector3(side_x * 0.78, 1.55, side_z * 0.78)
			corner.material_override = corner_mat
			core_node.add_child(corner)
	var window_mat := _make_unshaded(Color(1.0, 0.62, 0.25))
	for side in [-1.0, 1.0]:
		var window := MeshInstance3D.new()
		var window_mesh := BoxMesh.new()
		window_mesh.size = Vector3(0.20, 0.42, 0.06)
		window.mesh = window_mesh
		window.position = Vector3(side * 0.42, 1.75, 0.88)
		window.material_override = window_mat
		core_node.add_child(window)
	var core_banner := MeshInstance3D.new()
	var banner_mesh := BoxMesh.new()
	banner_mesh.size = Vector3(0.08, 1.05, 0.48)
	core_banner.mesh = banner_mesh
	core_banner.position = Vector3(0.98, 2.65, 0)
	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = Color(0.58, 0.17, 0.12)
	core_banner.material_override = banner_mat
	core_node.add_child(core_banner)
	core_node.set_meta("core_banner", core_banner)
	core_node.position = Vector3(-22.0, 0.0, 0.0)
	add_child(core_node)

func _has_barracks() -> bool:
	for entry in buildings:
		if str(entry.type) == "barracks":
			return true
	return false

func _recruit_unit(unit_type: String) -> void:
	if not _has_barracks():
		status_label.text = "Build a Barracks before recruiting soldiers."
		return
	if soldiers.size() >= 32:
		status_label.text = "The garrison is full (32 soldiers)."
		return
	if not UNIT_DATA.has(unit_type):
		return
	var cost: Dictionary = UNIT_DATA[unit_type]
	var missing: Array[String] = []
	if int(resources.food) < int(cost.food):
		missing.append("Food: need %d, have %d" % [int(cost.food), int(resources.food)])
	if int(resources.iron) < int(cost.iron):
		missing.append("Iron: need %d, have %d" % [int(cost.iron), int(resources.iron)])
	if int(resources.gold) < int(cost.gold):
		missing.append("Gold: need %d, have %d" % [int(cost.gold), int(resources.gold)])
	if not missing.is_empty():
		status_label.text = "Cannot recruit %s — %s." % [str(cost.title), "; ".join(missing)]
		return
	resources.food -= int(cost.food)
	resources.iron -= int(cost.iron)
	resources.gold -= int(cost.gold)
	var previous_count := soldiers.size()
	_add_soldier(unit_type)
	if soldiers.size() == previous_count:
		# Never charge the player if soldier creation failed.
		resources.food += int(cost.food)
		resources.iron += int(cost.iron)
		resources.gold += int(cost.gold)
		status_label.text = "Recruitment failed: the soldier could not be created."
		_update_ui()
		return
	status_label.text = "%s recruited. Garrison: %d / 32." % [str(cost.title), soldiers.size()]
	_record_objective_progress("recruit")
	_apply_frontier_order_event("recruit")
	_update_ui()

func _add_soldier(unit_type: String, saved_data: Dictionary = {}) -> void:
	if not UNIT_DATA.has(unit_type):
		return
	var stats: Dictionary = UNIT_DATA[unit_type]
	var index := soldiers.size()
	var soldier := Node3D.new()
	soldier.name = str(stats.title) + "_" + str(index + 1)

	# Layered materials give each troop a readable, armored silhouette.
	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color(0.48, 0.53, 0.60) if unit_type in ["knight", "guardian", "crossbow"] else Color(0.31, 0.39, 0.34)
	armor.metallic = 0.48
	armor.roughness = 0.42
	var dark_armor := StandardMaterial3D.new()
	dark_armor.albedo_color = Color(0.13, 0.17, 0.19)
	dark_armor.metallic = 0.35
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color(0.25, 0.12, 0.065)
	leather.roughness = 0.9
	var gold_trim := StandardMaterial3D.new()
	gold_trim.albedo_color = Color(0.72, 0.49, 0.16)
	gold_trim.metallic = 0.62
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.68, 0.48, 0.33)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.78, 0.82, 0.83)
	steel.metallic = 0.82
	steel.roughness = 0.24
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.39, 0.12, 0.10) if unit_type != "archer" else Color(0.23, 0.34, 0.19)

	var torso := _soldier_piece(soldier, CapsuleMesh.new(), Vector3(0, 0.91, 0), armor)
	(torso.mesh as CapsuleMesh).radius = 0.27 if unit_type in ["knight", "guardian"] else 0.22
	(torso.mesh as CapsuleMesh).height = 0.9
	var chest := _soldier_piece(soldier, BoxMesh.new(), Vector3(0, 1.02, 0.015), dark_armor)
	(chest.mesh as BoxMesh).size = Vector3(0.48, 0.48, 0.30)
	var chest_plate := _soldier_piece(soldier, BoxMesh.new(), Vector3(0, 1.04, 0.18), armor)
	(chest_plate.mesh as BoxMesh).size = Vector3(0.34, 0.37, 0.055)
	var crest := _soldier_piece(soldier, SphereMesh.new(), Vector3(0, 0.83, 0.19), gold_trim)
	(crest.mesh as SphereMesh).radius = 0.075
	(crest.mesh as SphereMesh).height = 0.12

	# Helmet, brow and cheek guards.
	var head := _soldier_piece(soldier, SphereMesh.new(), Vector3(0, 1.58, 0), skin)
	(head.mesh as SphereMesh).radius = 0.18
	(head.mesh as SphereMesh).height = 0.34
	var helmet := _soldier_piece(soldier, SphereMesh.new(), Vector3(0, 1.70, 0), armor)
	(helmet.mesh as SphereMesh).radius = 0.205
	(helmet.mesh as SphereMesh).height = 0.28
	var visor := _soldier_piece(soldier, BoxMesh.new(), Vector3(0, 1.59, 0.17), dark_armor)
	(visor.mesh as BoxMesh).size = Vector3(0.28, 0.075, 0.055)
	for side in [-1.0, 1.0]:
		var cheek := _soldier_piece(soldier, BoxMesh.new(), Vector3(side * 0.145, 1.52, 0.10), armor)
		(cheek.mesh as BoxMesh).size = Vector3(0.09, 0.20, 0.12)
	var plume := _soldier_piece(soldier, CapsuleMesh.new(), Vector3(0, 1.91, -0.025), cloth)
	(plume.mesh as CapsuleMesh).radius = 0.045
	(plume.mesh as CapsuleMesh).height = 0.28
	plume.rotation.z = -0.35

	# Waist belt, skirt panels and articulated legs.
	var belt := _soldier_piece(soldier, CylinderMesh.new(), Vector3(0, 0.63, 0), leather)
	(belt.mesh as CylinderMesh).top_radius = 0.24
	(belt.mesh as CylinderMesh).bottom_radius = 0.25
	(belt.mesh as CylinderMesh).height = 0.13
	for side in [-1.0, 1.0]:
		var tasset := _soldier_piece(soldier, BoxMesh.new(), Vector3(side * 0.13, 0.48, 0.10), cloth)
		(tasset.mesh as BoxMesh).size = Vector3(0.19, 0.30, 0.09)
	var leg_pivots: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(side * 0.13, 0.48, 0)
		soldier.add_child(leg_pivot)
		var leg := _soldier_piece(leg_pivot, CapsuleMesh.new(), Vector3(0, -0.22, 0), dark_armor)
		(leg.mesh as CapsuleMesh).radius = 0.105
		(leg.mesh as CapsuleMesh).height = 0.48
		var greave := _soldier_piece(leg_pivot, BoxMesh.new(), Vector3(0, -0.22, 0.10), armor)
		(greave.mesh as BoxMesh).size = Vector3(0.16, 0.27, 0.08)
		var boot := _soldier_piece(leg_pivot, BoxMesh.new(), Vector3(0, -0.43, 0.07), leather)
		(boot.mesh as BoxMesh).size = Vector3(0.19, 0.12, 0.30)
		leg_pivots.append(leg_pivot)

	# Shoulder plates and arm pivots swing during movement and attacks.
	var arm_pivots: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * 0.29, 1.22, 0)
		soldier.add_child(arm_pivot)
		var shoulder := _soldier_piece(arm_pivot, SphereMesh.new(), Vector3(0, 0, 0), armor)
		(shoulder.mesh as SphereMesh).radius = 0.16
		(shoulder.mesh as SphereMesh).height = 0.22
		var upper_arm := _soldier_piece(arm_pivot, CapsuleMesh.new(), Vector3(0, -0.20, 0), dark_armor)
		(upper_arm.mesh as CapsuleMesh).radius = 0.085
		(upper_arm.mesh as CapsuleMesh).height = 0.38
		var bracer := _soldier_piece(arm_pivot, BoxMesh.new(), Vector3(0, -0.30, 0.07), armor)
		(bracer.mesh as BoxMesh).size = Vector3(0.15, 0.20, 0.13)
		arm_pivots.append(arm_pivot)

	# Unit-specific weapons and shields.
	var weapon_pivot := Node3D.new()
	weapon_pivot.position = Vector3(0.36, 1.02, 0.08)
	soldier.add_child(weapon_pivot)
	if unit_type in ["archer", "crossbow"]:
		var bow := _soldier_piece(weapon_pivot, TorusMesh.new(), Vector3(0, -0.10, 0), leather)
		(bow.mesh as TorusMesh).inner_radius = 0.035
		(bow.mesh as TorusMesh).outer_radius = 0.075
		bow.rotation.x = PI * 0.5
		var grip := _soldier_piece(weapon_pivot, CylinderMesh.new(), Vector3(0, -0.10, 0.02), gold_trim)
		(grip.mesh as CylinderMesh).top_radius = 0.025
		(grip.mesh as CylinderMesh).bottom_radius = 0.025
		(grip.mesh as CylinderMesh).height = 0.32
	else:
		var handle := _soldier_piece(weapon_pivot, CylinderMesh.new(), Vector3(0, -0.20, 0), leather)
		(handle.mesh as CylinderMesh).top_radius = 0.035
		(handle.mesh as CylinderMesh).bottom_radius = 0.035
		(handle.mesh as CylinderMesh).height = 0.48
		var blade := _soldier_piece(weapon_pivot, BoxMesh.new(), Vector3(0, 0.18, 0), steel)
		(blade.mesh as BoxMesh).size = Vector3(0.09, 0.48, 0.035)
		var crossguard := _soldier_piece(weapon_pivot, BoxMesh.new(), Vector3(0, -0.015, 0), gold_trim)
		(crossguard.mesh as BoxMesh).size = Vector3(0.27, 0.055, 0.07)
	if unit_type == "archer":
		var quiver := _soldier_piece(soldier, CylinderMesh.new(), Vector3(-0.22, 1.12, -0.20), leather)
		(quiver.mesh as CylinderMesh).top_radius = 0.09
		(quiver.mesh as CylinderMesh).bottom_radius = 0.11
		(quiver.mesh as CylinderMesh).height = 0.48
		for arrow_index in range(3):
			var arrow := _soldier_piece(soldier, CylinderMesh.new(), Vector3(-0.22 + float(arrow_index) * 0.045, 1.42, -0.20), steel)
			(arrow.mesh as CylinderMesh).top_radius = 0.012
			(arrow.mesh as CylinderMesh).bottom_radius = 0.012
			(arrow.mesh as CylinderMesh).height = 0.34
	if unit_type == "crossbow":
		var stock := _soldier_piece(soldier, BoxMesh.new(), Vector3(0.38, 1.02, 0.20), leather)
		(stock.mesh as BoxMesh).size = Vector3(0.12, 0.12, 0.62)
		var crossbow_limb := _soldier_piece(soldier, BoxMesh.new(), Vector3(0.38, 1.08, 0.48), steel)
		(crossbow_limb.mesh as BoxMesh).size = Vector3(0.62, 0.07, 0.08)
	if unit_type in ["knight", "guardian"]:
		var cape := _soldier_piece(soldier, BoxMesh.new(), Vector3(0, 0.95, -0.22), cloth)
		(cape.mesh as BoxMesh).size = Vector3(0.42, 0.85, 0.08)
		cape.rotation.x = -0.08
	if unit_type == "guardian":
		var crest_plate := _soldier_piece(soldier, BoxMesh.new(), Vector3(0, 1.22, 0.20), gold_trim)
		(crest_plate.mesh as BoxMesh).size = Vector3(0.34, 0.09, 0.06)
	if unit_type == "spearman":
		var shoulder_wrap := _soldier_piece(soldier, BoxMesh.new(), Vector3(0, 1.30, -0.02), cloth)
		(shoulder_wrap.mesh as BoxMesh).size = Vector3(0.56, 0.13, 0.34)
	if unit_type in ["swordsman", "knight", "guardian"]:
		var shield := _soldier_piece(soldier, BoxMesh.new(), Vector3(-0.43, 0.91, 0.10), cloth)
		(shield.mesh as BoxMesh).size = Vector3(0.13, 0.58, 0.42) if unit_type != "guardian" else Vector3(0.16, 0.78, 0.52)
		var shield_boss := _soldier_piece(soldier, SphereMesh.new(), Vector3(-0.51, 0.91, 0.13), gold_trim)
		(shield_boss.mesh as SphereMesh).radius = 0.075
		(shield_boss.mesh as SphereMesh).height = 0.10
	if unit_type == "spearman":
		var spear := _soldier_piece(soldier, CylinderMesh.new(), Vector3(0.43, 1.40, 0.10), leather)
		(spear.mesh as CylinderMesh).top_radius = 0.025
		(spear.mesh as CylinderMesh).bottom_radius = 0.025
		(spear.mesh as CylinderMesh).height = 1.45
		var spear_tip := _soldier_piece(soldier, PrismMesh.new(), Vector3(0.43, 2.15, 0.10), steel)
		(spear_tip.mesh as PrismMesh).size = Vector3(0.13, 0.28, 0.13)

	var slot := index % 8
	var row := int(index / 8)
	soldier.position = Vector3(-17.0 + float(row) * 1.0, 0.0, -7.0 + float(slot) * 1.8)
	add_child(soldier)
	soldiers.append({"node": soldier, "type": unit_type, "hp": float(stats.hp), "max_hp": float(stats.hp), "order": "guard", "arms": arm_pivots, "legs": leg_pivots, "weapon_pivot": weapon_pivot, "phase": randf() * TAU, "moving": false, "attack_flash": 0.0, "xp": maxf(0.0, float(saved_data.get("xp", 0.0))), "rank": clampi(int(saved_data.get("rank", 0)), 0, 3)})
	soldier_cooldowns[index] = randf_range(0.0, 0.4)

func _soldier_piece(parent: Node3D, mesh: Mesh, piece_position: Vector3, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = piece_position
	piece.material_override = material
	parent.add_child(piece)
	return piece

func _animate_soldiers() -> void:
	for soldier_data in soldiers:
		var arms: Array = soldier_data.get("arms", [])
		var legs: Array = soldier_data.get("legs", [])
		if arms.size() < 2 or legs.size() < 2:
			continue
		var phase := enemy_animation_time * (7.5 if bool(soldier_data.get("moving", false)) else 2.0) + float(soldier_data.get("phase", 0.0))
		var stride := 0.62 if bool(soldier_data.get("moving", false)) else 0.045
		var swing := sin(phase) * stride
		var attack := float(soldier_data.get("attack_flash", 0.0))
		var left_arm: Node3D = arms[0]
		var right_arm: Node3D = arms[1]
		var left_leg: Node3D = legs[0]
		var right_leg: Node3D = legs[1]
		left_arm.rotation.x = swing * 0.8
		right_arm.rotation.x = -swing * 0.8 - attack * 0.9
		left_leg.rotation.x = -swing
		right_leg.rotation.x = swing
		var weapon_pivot: Node3D = soldier_data.get("weapon_pivot")
		if is_instance_valid(weapon_pivot):
			weapon_pivot.rotation.x = -attack * 0.9
			weapon_pivot.rotation.z = sin(phase * 0.5) * 0.035


func _clear_soldiers() -> void:
	selected_soldiers.clear()
	for soldier_data in soldiers:
		var node: Node3D = soldier_data.node
		if is_instance_valid(node) and node.is_inside_tree():
			node.queue_free()
	soldiers.clear()
	soldier_cooldowns.clear()

func _get_saved_army() -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	for soldier_data in soldiers:
		saved.append({"type": str(soldier_data.type), "xp": float(soldier_data.get("xp", 0.0)), "rank": int(soldier_data.get("rank", 0))})
	return saved

func _update_soldiers(delta: float) -> void:
	for i in range(soldiers.size()):
		var soldier_data: Dictionary = soldiers[i]
		var stats: Dictionary = UNIT_DATA[str(soldier_data.type)]
		var soldier_node: Node3D = soldier_data.node
		var target_index := -1
		var best_distance := float(stats.range)
		for enemy_index in range(enemies.size()):
			var enemy_node: Node3D = enemies[enemy_index].node
			var distance := Vector2(soldier_node.position.x - enemy_node.position.x, soldier_node.position.z - enemy_node.position.z).length()
			if distance < best_distance:
				best_distance = distance
				target_index = enemy_index
		if target_index >= 0:
			soldier_data.moving = false
			var facing_target: Node3D = enemies[target_index].node
			var facing := facing_target.position - soldier_node.position
			if facing.length_squared() > 0.001:
				soldier_node.rotation.y = atan2(facing.x, facing.z)
			soldier_data.attack_flash = maxf(float(soldier_data.get("attack_flash", 0.0)), 0.35)
			var cooldown := float(soldier_cooldowns.get(i, 0.0)) - delta
			if cooldown <= 0.0:
				var target_data: Dictionary = enemies[target_index]
				var veteran_rank := clampi(int(soldier_data.get("rank", 0)), 0, 3)
				var damage: float = float(stats.damage) * float(relic_army_damage) * float(technology_system.multiplier("army_damage")) * (1.0 + float(veteran_rank) * 0.07) * world_climate.get_modifier("army") * settlement_council.get_combat_modifier("army")
				var troop_type := str(soldier_data.type)
				var enemy_type := str(target_data.type)
				if troop_type == "crossbow" and enemy_type in ["armored", "siege_titan", "brute"]:
					damage *= 1.45
				if troop_type == "spearman" and enemy_type in ["brute", "siege_titan"]:
					damage *= 1.65
				if troop_type == "knight" and float(target_data.hp) / maxf(1.0, float(target_data.max_hp)) <= 0.30:
					damage *= 1.5
				if troop_type == "archer":
					target_data.bleed_timer = maxf(float(target_data.get("bleed_timer", 0.0)), 3.5)
					target_data.bleed_damage = maxf(float(target_data.get("bleed_damage", 0.0)), 3.0 + float(wave_number) * 0.25)
				if troop_type == "guardian":
					damage *= 1.12
				else:
					for ally_data in soldiers:
						if str(ally_data.get("type", "")) == "guardian":
							var guardian_node: Node3D = ally_data.get("node")
							if is_instance_valid(guardian_node) and guardian_node != soldier_node:
								var guardian_distance := Vector2(guardian_node.position.x - soldier_node.position.x, guardian_node.position.z - soldier_node.position.z).length()
								if guardian_distance <= 4.5:
									damage *= 1.08
									break
				var armor_factor := 1.35 if float(target_data.get("armor_break_timer", 0.0)) > 0.0 else 1.0
				target_data.hp = float(target_data.hp) - damage * armor_factor
				enemies[target_index] = target_data
				if float(target_data.hp) <= 0.0:
					_remove_enemy(target_index)
				soldier_data.xp = float(soldier_data.get("xp", 0.0)) + 1.0
				soldier_data.rank = mini(3, int(floor(float(soldier_data.xp) / 20.0)))
				soldiers[i] = soldier_data
				soldier_cooldowns[i] = float(stats.interval) * (1.0 - float(soldier_data.rank) * 0.025)
			else:
				soldier_cooldowns[i] = cooldown
			continue
		soldier_data.attack_flash = maxf(0.0, float(soldier_data.get("attack_flash", 0.0)) - delta * 5.0)
		if soldier_data.has("order_position"):
			var destination: Vector3 = soldier_data.order_position + soldier_data.get("formation_offset", Vector3.ZERO)
			var offset := destination - soldier_node.position
			if offset.length() > 0.35:
				soldier_data.moving = true
				soldier_node.position += offset.normalized() * 3.4 * delta
			else:
				soldier_data.moving = false
				soldier_node.position = destination
				if str(soldier_data.get("order", "")) == "move":
					soldier_data.erase("order_position")
					soldier_data.erase("formation_offset")
					soldier_data.erase("order")
					soldiers[i] = soldier_data
		soldier_cooldowns[i] = maxf(0.0, float(soldier_cooldowns.get(i, 0.0)) - delta)

func _get_wave_threat_summary(forecast_wave: int) -> String:
	var total_enemies := 4 + forecast_wave * 2
	var composition := "Raider columns"
	if forecast_wave >= 2:
		composition += " • runners"
	if forecast_wave >= 3:
		composition += " • banners / saboteurs"
	if forecast_wave >= 4:
		composition += " • brutes / armored"
	if forecast_wave % 5 == 0:
		composition = "SIEGE BOSS: Titan • " + composition
	elif forecast_wave >= 6:
		composition += " • elite champion possible"
	return "NEXT ASSAULT  •  %d enemies expected\n%s" % [total_enemies, composition]


func _start_wave() -> void:
	if wave_active or core_health <= 0 or reward_pending:
		if reward_pending:
			status_label.text = "Claim your battle reward before starting the next wave."
		return
	wave_number += 1
	wave_active = true
	wave_spawn_left = 4 + wave_number * 2
	wave_spawn_timer = 0.25
	status_label.text = "Wave %d is approaching! %s" % [wave_number, _get_wave_threat_summary(wave_number)]
	_update_ui()

func _update_wave_spawning(delta: float) -> void:
	if not wave_active:
		return
	if wave_spawn_left <= 0:
		return
	wave_spawn_timer -= delta
	if wave_spawn_timer <= 0.0:
		_spawn_enemy()
		wave_spawn_left -= 1
		wave_spawn_timer = maxf(0.65, 1.5 - float(wave_number) * 0.04)

func _spawn_enemy() -> void:
	var enemy_type := "raider"
	var cycle := wave_spawn_index % 6
	if wave_number >= 5 and wave_number % 5 == 0 and wave_spawn_index == 0:
		enemy_type = "siege_titan"
	elif wave_number >= 3 and cycle == 3:
		enemy_type = "banner"
	elif wave_number >= 3 and cycle == 5:
		enemy_type = "saboteur"
	elif wave_number >= 4 and cycle == 1:
		enemy_type = "armored"
	elif wave_number >= 2 and cycle == 2:
		enemy_type = "runner"
	elif wave_number >= 3 and cycle == 4:
		enemy_type = "brute"
	wave_spawn_index += 1
	var enemy := Node3D.new()
	enemy.name = enemy_type.capitalize()
	var hp := 42.0 + float(wave_number - 1) * 10.0
	var speed := 2.0 + minf(float(wave_number) * 0.05, 0.7)
	var is_elite := wave_number >= 6 and wave_spawn_index % 7 == 6
	var color := Color(0.34, 0.39, 0.27)
	var body_scale := Vector3(0.72, 0.9, 0.48)
	match enemy_type:
		"runner":
			hp *= 0.58
			speed *= 1.75
			color = Color(0.68, 0.43, 0.18)
			body_scale = Vector3(0.52, 0.72, 0.4)
		"brute":
			hp *= 2.8
			speed *= 0.58
			color = Color(0.27, 0.25, 0.34)
			body_scale = Vector3(1.05, 1.12, 0.72)
		"saboteur":
			hp *= 0.9
			speed *= 1.12
			color = Color(0.66, 0.29, 0.18)
			body_scale = Vector3(0.68, 0.88, 0.48)
		"banner":
			hp *= 1.35
			speed *= 0.82
			color = Color(0.42, 0.30, 0.58)
			body_scale = Vector3(0.82, 1.25, 0.58)
		"armored":
			hp *= 2.0
			speed *= 0.72
			color = Color(0.38, 0.43, 0.49)
			body_scale = Vector3(0.88, 1.0, 0.62)
		"siege_titan":
			hp *= 5.5
			speed *= 0.42
			color = Color(0.30, 0.20, 0.25)
			body_scale = Vector3(1.55, 1.65, 1.05)
		_:
			body_scale = Vector3(0.72, 0.9, 0.48)
	if is_elite:
		hp *= 1.85
		speed *= 1.12
		color = color.lerp(Color(0.55, 0.18, 0.20), 0.45)
		enemy.name = "Elite " + enemy_type.capitalize()
	var monster_parts := _make_monster_model(enemy, color, body_scale, enemy_type)
	_add_monster_armor_and_features(enemy, enemy_type, body_scale)
	if is_elite:
		var elite_ring := MeshInstance3D.new()
		var ring_mesh := TorusMesh.new()
		ring_mesh.inner_radius = body_scale.x * 0.72
		ring_mesh.outer_radius = body_scale.x * 0.86
		elite_ring.mesh = ring_mesh
		elite_ring.position.y = 0.12
		elite_ring.rotation.x = PI * 0.5
		var elite_material := StandardMaterial3D.new()
		elite_material.albedo_color = Color(0.75, 0.20, 0.16)
		elite_material.emission_enabled = true
		elite_material.emission = Color(0.65, 0.08, 0.035)
		elite_ring.material_override = elite_material
		enemy.add_child(elite_ring)
		enemy.set_meta("elite_ring", elite_ring)

	var hp_back := MeshInstance3D.new()
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(1.15, 0.11, 0.08)
	hp_back.mesh = back_mesh
	var model_height := body_scale.y * 2.2
	hp_back.position = Vector3(0, model_height + 0.35, 0)
	hp_back.material_override = _make_unshaded(Color(0.16, 0.08, 0.07))
	enemy.add_child(hp_back)
	var hp_fill := MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(1.1, 0.075, 0.09)
	hp_fill.mesh = fill_mesh
	hp_fill.position = Vector3(0, model_height + 0.36, 0)
	hp_fill.material_override = _make_unshaded(Color(0.25, 0.82, 0.34))
	enemy.add_child(hp_fill)

	var route := _enemy_path_points()
	enemy.position = route[0]
	add_child(enemy)
	enemies.append({"node": enemy, "hp": hp, "max_hp": hp, "speed": speed, "path_index": 1, "path": route.duplicate(), "type": enemy_type, "hp_bar": hp_fill, "parts": monster_parts, "torso_base_y": monster_parts.torso.position.y, "elite": is_elite, "bleed_timer": 0.0, "bleed_tick": 0.0, "bleed_damage": 0.0, "slow_timer": 0.0, "armor_break_timer": 0.0})
	if enemy_type == "siege_titan":
		status_label.text = "SIEGE TITAN DETECTED! Prioritize siege targets and reinforce the breach."
		_spawn_impact_effect(enemy.global_position + Vector3(0, 0.8, 0), Color(0.82, 0.22, 0.16), 1.9)
		_spawn_debris_burst(enemy.global_position, Color(0.42, 0.28, 0.24), 8)
	elif is_elite:
		status_label.text = "ELITE CHAMPION ENTERING THE FIELD: %s." % enemy_type.replace("_", " ").to_upper()
		_spawn_impact_effect(enemy.global_position + Vector3(0, 0.8, 0), Color(0.78, 0.26, 0.20), 1.35)
	_update_ui()

func _make_monster_model(root: Node3D, color: Color, body_scale: Vector3, enemy_type: String) -> Dictionary:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = 0.92
	var dark := StandardMaterial3D.new()
	dark.albedo_color = color.darkened(0.38)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.55, 0.16)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.55, 0.16, 0.025)

	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = body_scale.x * 0.48
	torso_mesh.height = body_scale.y * 1.65
	torso.mesh = torso_mesh
	torso.position.y = body_scale.y * 0.92
	torso.material_override = skin
	root.add_child(torso)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = body_scale.x * 0.36
	head_mesh.height = body_scale.x * 0.72
	head.mesh = head_mesh
	head.position = Vector3(0, body_scale.y * 1.9, 0)
	head.material_override = skin
	root.add_child(head)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.075 if enemy_type != "brute" else 0.11
		eye.mesh = eye_mesh
		eye.position = Vector3(side * body_scale.x * 0.16, body_scale.y * 1.95, body_scale.z * 0.34)
		eye.material_override = eye_mat
		root.add_child(eye)

	var arms: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.15 if enemy_type != "brute" else 0.24
		arm_mesh.height = body_scale.y * 0.95
		arm.mesh = arm_mesh
		arm.position = Vector3(side * body_scale.x * 0.72, body_scale.y * 0.9, 0)
		arm.rotation.z = side * -0.22
		arm.material_override = dark
		root.add_child(arm)
		arms.append(arm)

	var legs: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.17 if enemy_type != "brute" else 0.25
		leg_mesh.height = body_scale.y * 0.72
		leg.mesh = leg_mesh
		leg.position = Vector3(side * body_scale.x * 0.27, body_scale.y * 0.28, 0)
		leg.material_override = dark
		root.add_child(leg)
		legs.append(leg)

	return {"torso": torso, "head": head, "arms": arms, "legs": legs, "phase": randf() * TAU}

func _animate_enemies() -> void:
	for enemy_data in enemies:
		var parts: Dictionary = enemy_data.get("parts", {})
		if parts.is_empty():
			continue
		var phase := enemy_animation_time * (8.5 if enemy_data.type == "runner" else 5.0) + float(parts.phase)
		var swing := sin(phase) * (0.62 if enemy_data.type == "runner" else 0.38)
		var enemy_node: Node3D = enemy_data.node
		if enemy_node.has_meta("banner_flag"):
			var banner_flag: Node3D = enemy_node.get_meta("banner_flag")
			banner_flag.rotation.x = sin(enemy_animation_time * 3.2 + float(parts.phase)) * 0.18
			banner_flag.rotation.z = cos(enemy_animation_time * 2.4 + float(parts.phase)) * 0.10
		if enemy_node.has_meta("titan_core"):
			var titan_core: Node3D = enemy_node.get_meta("titan_core")
			var core_pulse := 1.0 + 0.12 * sin(enemy_animation_time * 4.0 + float(parts.phase))
			titan_core.scale = Vector3.ONE * core_pulse
		if enemy_node.has_meta("saboteur_charge"):
			var saboteur_charge: Node3D = enemy_node.get_meta("saboteur_charge")
			var charge_pulse := 1.0 + 0.20 * absf(sin(enemy_animation_time * 5.5 + float(parts.phase)))
			saboteur_charge.scale = Vector3.ONE * charge_pulse
		if enemy_node.has_meta("elite_ring"):
			var elite_ring: Node3D = enemy_node.get_meta("elite_ring")
			var ring_pulse := 1.0 + 0.09 * sin(enemy_animation_time * 4.2 + float(parts.phase))
			elite_ring.scale = Vector3.ONE * ring_pulse
		var bob := absf(cos(phase)) * 0.10
		var torso: Node3D = parts.torso
		var head: Node3D = parts.head
		torso.position.y = float(enemy_data.get("torso_base_y", torso.position.y)) + bob * 0.08
		head.rotation.x = sin(phase * 0.5) * 0.06
		var arms: Array = parts.arms
		var legs: Array = parts.legs
		var left_arm: Node3D = arms[0]
		var right_arm: Node3D = arms[1]
		var left_leg: Node3D = legs[0]
		var right_leg: Node3D = legs[1]
		left_arm.rotation.x = swing
		right_arm.rotation.x = -swing
		left_leg.rotation.x = -swing * 0.8
		right_leg.rotation.x = swing * 0.8

func _animate_towers() -> void:
	for entry in buildings:
		if not TOWER_STATS.has(str(entry.type)):
			continue
		var node: Node3D = entry.node
		if is_instance_valid(node) and node.has_meta("pennant"):
			var pennant: Node3D = node.get_meta("pennant")
			pennant.rotation.z = sin(enemy_animation_time * 2.2 + float(entry.cell_x)) * 0.12

func _enemy_path_points() -> Array[Vector3]:
	if generated_route.is_empty():
		_generate_random_route()
	return generated_route

func _generate_random_route() -> void:
	route_seed = randi_range(10000, 999999999)
	_generate_random_route_from_seed(route_seed)

func _generate_random_route_from_seed(seed_value: int) -> void:
	_clear_route_visuals()
	route_seed = seed_value
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var start := Vector2i(GRID_SIZE - 1, rng.randi_range(2, GRID_SIZE - 3))
	if rng.randf() < 0.28:
		breach_target_y = GATE_GRID_Y
	else:
		breach_target_y = rng.randi_range(1, GRID_SIZE - 2)
		if breach_target_y == GATE_GRID_Y - 1 or breach_target_y == GATE_GRID_Y:
			breach_target_y = 10 if breach_target_y == GATE_GRID_Y - 1 else 22
	var goal := Vector2i(5, GATE_GRID_Y)
	var route_ids: Array[Vector2i] = []
	for attempt in range(24):
		var astar := AStarGrid2D.new()
		astar.region = Rect2i(0, 0, GRID_SIZE, GRID_SIZE)
		astar.cell_size = Vector2(1, 1)
		astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
		astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
		astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
		astar.update()
		for x in range(2, GRID_SIZE - 2):
			for y in range(1, GRID_SIZE - 1):
				var cell := Vector2i(x, y)
				if cell == start or cell == goal:
					continue
				if rng.randf() < 0.105:
					astar.set_point_solid(cell, true)
		for wall_y in range(GRID_SIZE):
			astar.set_point_solid(Vector2i(WALL_GRID_X, wall_y), true)
		astar.set_point_solid(Vector2i(WALL_GRID_X, GATE_GRID_Y - 1), true)
		astar.set_point_solid(Vector2i(WALL_GRID_X, GATE_GRID_Y), true)
		astar.set_point_solid(Vector2i(WALL_GRID_X, breach_target_y), false)
		var candidate := astar.get_id_path(start, goal)
		if candidate.size() >= 18:
			for id in candidate:
				route_ids.append(id)
			break
	if route_ids.is_empty():
		var y_step: int = 1
		if start.y > breach_target_y:
			y_step = -1
		var y_stop: int = breach_target_y + y_step
		for y in range(start.y, y_stop, y_step):
			route_ids.append(Vector2i(start.x, y))
		for x in range(start.x - 1, goal.x - 1, -1):
			route_ids.append(Vector2i(x, breach_target_y))
		var final_y_step := 1 if breach_target_y < GATE_GRID_Y else -1
		var final_y := breach_target_y + final_y_step
		while final_y != GATE_GRID_Y + final_y_step:
			route_ids.append(Vector2i(goal.x, final_y))
			final_y += final_y_step
	generated_route.clear()
	for id in route_ids:
		generated_route.append(_cell_center(id))
	_build_route_fences(route_ids)

func _build_route_fences(route_ids: Array[Vector2i]) -> void:
	var route_lookup: Dictionary = {}
	for id in route_ids:
		route_lookup[id] = true
	for i in range(1, route_ids.size() - 1, 2):
		var previous: Vector2i = route_ids[i - 1]
		var current: Vector2i = route_ids[i]
		var next: Vector2i = route_ids[i + 1]
		var direction := Vector2(next - previous).normalized()
		var perpendicular := Vector2(-direction.y, direction.x)
		for side in [-1.0, 1.0]:
			var fence_position: Vector3 = _cell_center(current) + Vector3(perpendicular.x, 0.0, perpendicular.y) * 1.35 * side
			_add_fence_post(fence_position)

func _add_fence_post(position: Vector3) -> void:
	var post := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.31, 0.22, 0.13)
	var post_mesh := MeshInstance3D.new()
	var post_box := BoxMesh.new()
	post_box.size = Vector3(0.14, 0.95, 0.14)
	post_mesh.mesh = post_box
	post_mesh.position.y = 0.48
	post_mesh.material_override = wood
	post.add_child(post_mesh)
	var rail := MeshInstance3D.new()
	var rail_box := BoxMesh.new()
	rail_box.size = Vector3(1.0, 0.12, 0.12)
	rail.mesh = rail_box
	rail.position.y = 0.65
	rail.material_override = wood
	post.add_child(rail)
	post.position = position
	add_child(post)
	route_visuals.append(post)

func _clear_route_visuals() -> void:
	for visual in route_visuals:
		if is_instance_valid(visual):
			visual.queue_free()
	route_visuals.clear()

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy_data: Dictionary = enemies[i]
		var enemy_node: Node3D = enemy_data.node
		var path: Array = enemy_data.get("path", generated_route)
		var path_index := int(enemy_data.path_index)
		var hp_bar: MeshInstance3D = enemy_data.hp_bar
		var hp_ratio := clampf(float(enemy_data.hp) / float(enemy_data.max_hp), 0.0, 1.0)
		hp_bar.scale.x = maxf(0.02, hp_ratio)
		hp_bar.position.x = -0.55 * (1.0 - hp_ratio)
		var bleed_timer := maxf(0.0, float(enemy_data.get("bleed_timer", 0.0)) - delta)
		var bleed_tick := float(enemy_data.get("bleed_tick", 0.0)) + delta
		if bleed_timer > 0.0 and bleed_tick >= 0.75:
			enemy_data.hp = float(enemy_data.hp) - float(enemy_data.get("bleed_damage", 2.0))
			bleed_tick = 0.0
			_spawn_impact_effect(enemy_node.global_position + Vector3(0, 1.0, 0), Color(0.65, 0.12, 0.10), 0.28)
		enemy_data.bleed_timer = bleed_timer
		enemy_data.bleed_tick = bleed_tick
		enemy_data.slow_timer = maxf(0.0, float(enemy_data.get("slow_timer", 0.0)) - delta)
		enemy_data.armor_break_timer = maxf(0.0, float(enemy_data.get("armor_break_timer", 0.0)) - delta)
		if float(enemy_data.hp) <= 0.0:
			enemies[i] = enemy_data
			_remove_enemy(i)
			continue
		enemies[i] = enemy_data
		if str(enemy_data.get("type", "")) == "banner":
			for ally_index in range(enemies.size()):
				if ally_index == i:
					continue
				var ally: Dictionary = enemies[ally_index]
				var ally_node: Node3D = ally.node
				var aura_distance := Vector2(ally_node.position.x - enemy_node.position.x, ally_node.position.z - enemy_node.position.z).length()
				if aura_distance <= 7.0:
					ally.hp = minf(float(ally.max_hp), float(ally.hp) + 2.0 * delta)
					enemies[ally_index] = ally
		var triggered: Dictionary = enemy_data.get("triggered_defenses", {})
		var enemy_removed := false
		for defense_index in range(buildings.size()):
			var defense: Dictionary = buildings[defense_index]
			if str(defense.type) not in ["wall", "spike_trap", "tar_pit"] or triggered.has(defense_index):
				continue
			var defense_pos: Vector3 = defense.node.position
			var defense_distance := Vector2(enemy_node.position.x - defense_pos.x, enemy_node.position.z - defense_pos.z).length()
			if defense_distance <= 1.25:
				triggered[defense_index] = true
				match str(defense.type):
					"spike_trap":
						enemy_data.hp = float(enemy_data.hp) - (42.0 + wave_number * 4.0)
						status_label.text = "Spike trap hit a %s!" % str(enemy_data.type)
					"tar_pit":
						enemy_data.hp = float(enemy_data.hp) - 12.0
						enemy_data.slow_timer = maxf(float(enemy_data.get("slow_timer", 0.0)), 5.0)
						status_label.text = "Tar pit slowed a %s!" % str(enemy_data.type)
					"wall":
						enemy_data.speed = float(enemy_data.speed) * 0.62
						status_label.text = "Outer barricade slowed a %s!" % str(enemy_data.type)
				enemy_data.triggered_defenses = triggered
				if float(enemy_data.hp) <= 0.0:
					enemies[i] = enemy_data
					_remove_enemy(i)
					enemy_removed = true
					break
				enemies[i] = enemy_data
		if enemy_removed:
			continue
		var target_wall: Dictionary = wall_segments.get(breach_target_y, {})
		var wall_z := _cell_center(Vector2i(WALL_GRID_X, breach_target_y)).z
		if not target_wall.is_empty() and float(target_wall.hp) > 0.0 and absf(enemy_node.position.x - 1.0) <= 1.8 and absf(enemy_node.position.z - wall_z) <= 1.1:
			var wall_damage := WALL_SEGMENT_DAMAGE_PER_SEC
			if str(enemy_data.get("type", "")) == "saboteur":
				wall_damage *= 2.5
			elif str(enemy_data.get("type", "")) == "siege_titan":
				wall_damage *= 4.0
			_set_wall_segment_hp(breach_target_y, float(target_wall.hp) - wall_damage * delta)
			var wall_impact_timer := float(enemy_data.get("impact_timer", 0.0)) - delta
			if wall_impact_timer <= 0.0:
				var impact_position := enemy_node.global_position + Vector3(-0.45, 0.85, 0.0)
				var impact_tint := Color(0.58, 0.43, 0.28) if str(enemy_data.get("type", "")) != "siege_titan" else Color(0.72, 0.34, 0.22)
				_spawn_impact_effect(impact_position, impact_tint, 0.65 if str(enemy_data.get("type", "")) != "siege_titan" else 1.0)
				_spawn_debris_burst(impact_position, impact_tint, 2 if str(enemy_data.get("type", "")) != "siege_titan" else 4)
				wall_impact_timer = 0.72 if str(enemy_data.get("type", "")) != "siege_titan" else 0.48
			enemy_data.impact_timer = wall_impact_timer
			var updated_wall: Dictionary = wall_segments[breach_target_y]
			if float(updated_wall.hp) <= 0.0:
				status_label.text = "Wall breach at segment %d! Enemies are entering the settlement." % breach_target_y
			_update_ui()
			enemies[i] = enemy_data
			continue
		if gate_hp > 0.0 and absf(enemy_node.position.x - 1.0) <= 1.8 and absf(enemy_node.position.z) <= 2.8:
			var previous_gate_hp := gate_hp
			gate_hp = maxf(0.0, gate_hp - 18.0 * delta)
			var gate_impact_timer := float(enemy_data.get("impact_timer", 0.0)) - delta
			if gate_impact_timer <= 0.0:
				var gate_impact_position := enemy_node.global_position + Vector3(-0.45, 0.9, 0.0)
				_spawn_impact_effect(gate_impact_position, Color(0.68, 0.43, 0.25), 0.75)
				_spawn_debris_burst(gate_impact_position, Color(0.42, 0.27, 0.16), 3)
				gate_impact_timer = 0.62
			enemy_data.impact_timer = gate_impact_timer
			if gate_hp <= 0.0:
				if is_instance_valid(gate_node):
					_spawn_impact_effect(gate_node.global_position + Vector3(0, 1.0, 0), Color(0.70, 0.43, 0.24), 1.7)
					_spawn_debris_burst(gate_node.global_position, Color(0.37, 0.23, 0.14), 16)
				_refresh_gate_visual()
				status_label.text = "The main gate has fallen! The breach is open."
			if int(previous_gate_hp) != int(gate_hp):
				_update_ui()
			enemies[i] = enemy_data
			continue
		if path_index >= path.size():
			_damage_core(10 + wave_number * 2)
			_remove_enemy(i)
			continue
		var target: Vector3 = path[path_index]
		var offset := target - enemy_node.position
		if offset.length() <= 0.35:
			enemy_data.path_index = path_index + 1
			enemies[i] = enemy_data
		else:
			var travel_direction := Vector3(offset.x, 0.0, offset.z)
			if travel_direction.length_squared() > 0.001:
				enemy_node.rotation.y = atan2(travel_direction.x, travel_direction.z)
			enemy_node.position += offset.normalized() * float(enemy_data.speed) * world_climate.get_modifier("enemy") * settlement_council.get_combat_modifier("enemy") * (0.48 if float(enemy_data.get("slow_timer", 0.0)) > 0.0 else 1.0) * delta


func _get_repair_material_cost(base_cost: int) -> int:
	var council_discount: float = float(settlement_council.get_repair_discount())
	var final_cost: float = float(base_cost) * technology_system.multiplier("repair_cost") * (1.0 - council_discount)
	return maxi(1, int(ceil(final_cost)))

func _repair_gate() -> void:
	if gate_hp >= GATE_MAX_HP:
		status_label.text = "The main gate is already fully repaired."
		return
	var wood_cost := _get_repair_material_cost(30)
	var stone_cost := _get_repair_material_cost(25)
	if int(resources.wood) < wood_cost or int(resources.stone) < stone_cost:
		status_label.text = "Gate repair requires %d wood and %d stone." % [wood_cost, stone_cost]
		return
	resources.wood -= wood_cost
	resources.stone -= stone_cost
	gate_hp = minf(GATE_MAX_HP, gate_hp + 180.0)
	_refresh_gate_visual()
	status_label.text = "Main gate repaired to %d HP. Materials used: %d wood / %d stone." % [int(gate_hp), wood_cost, stone_cost]
	_record_objective_progress("repair")
	_apply_frontier_order_event("repair")
	_update_ui()

func _repair_wall() -> void:
	var selected_y := -1
	var lowest_hp := WALL_SEGMENT_MAX_HP
	for wall_y in wall_segments.keys():
		var wall_data: Dictionary = wall_segments[wall_y]
		var current_hp := float(wall_data.hp)
		if current_hp < lowest_hp:
			lowest_hp = current_hp
			selected_y = int(wall_y)
	if selected_y < 0:
		status_label.text = "The wall is already fully repaired."
		return
	var wood_cost := _get_repair_material_cost(8)
	var stone_cost := _get_repair_material_cost(12)
	if int(resources.wood) < wood_cost or int(resources.stone) < stone_cost:
		status_label.text = "Wall repair requires %d wood and %d stone." % [wood_cost, stone_cost]
		return
	resources.wood -= wood_cost
	resources.stone -= stone_cost
	var repaired_hp := minf(WALL_SEGMENT_MAX_HP, lowest_hp + 120.0)
	_set_wall_segment_hp(selected_y, repaired_hp)
	status_label.text = "Wall segment %d repaired to %d / %d HP. Materials used: %d wood / %d stone." % [selected_y, int(repaired_hp), int(WALL_SEGMENT_MAX_HP), wood_cost, stone_cost]
	_record_objective_progress("repair")
	_apply_frontier_order_event("repair")
	_update_ui()

func _damage_core(amount: int) -> void:
	core_health = maxi(0, core_health - amount)
	status_label.text = "The settlement core was hit for %d damage!" % amount
	if core_health <= 0:
		wave_active = false
		status_label.text = "The settlement has fallen. Restart the prototype to try again."
	_update_ui()

func _spawn_impact_effect(world_position: Vector3, tint: Color, effect_scale: float = 1.0) -> void:
	var effect_root := Node3D.new()
	effect_root.position = world_position
	add_child(effect_root)

	var flash := MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.22 * effect_scale
	flash_mesh.height = 0.44 * effect_scale
	flash.mesh = flash_mesh
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.albedo_color = tint
	flash_material.emission_enabled = true
	flash_material.emission = tint * 0.75
	flash.material_override = flash_material
	effect_root.add_child(flash)

	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.18 * effect_scale
	ring_mesh.outer_radius = 0.25 * effect_scale
	ring.mesh = ring_mesh
	var ring_material := StandardMaterial3D.new()
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = tint.lightened(0.25)
	ring_material.emission_enabled = true
	ring_material.emission = tint * 0.5
	ring.material_override = ring_material
	ring.position.y = 0.08
	effect_root.add_child(ring)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(flash, "scale", Vector3.ONE * 2.2, 0.22).from(Vector3.ONE * 0.35)
	tween.tween_property(ring, "scale", Vector3.ONE * 2.8, 0.26).from(Vector3.ONE * 0.3)
	tween.tween_property(effect_root, "position:y", world_position.y + 0.42 * effect_scale, 0.24)
	tween.chain().tween_callback(effect_root.queue_free)


func _spawn_debris_burst(world_position: Vector3, tint: Color, amount: int = 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for piece_index in range(amount):
		var debris := MeshInstance3D.new()
		var debris_mesh := BoxMesh.new()
		debris_mesh.size = Vector3(rng.randf_range(0.10, 0.22), rng.randf_range(0.10, 0.25), rng.randf_range(0.10, 0.22))
		debris.mesh = debris_mesh
		var debris_material := StandardMaterial3D.new()
		debris_material.albedo_color = tint.darkened(rng.randf_range(0.0, 0.35))
		debris.material_override = debris_material
		debris.position = world_position + Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(0.2, 1.0), rng.randf_range(-0.45, 0.45))
		add_child(debris)
		var travel := Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(0.25, 1.4), rng.randf_range(-1.3, 1.3))
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(debris, "position", debris.position + travel, 0.42)
		tween.tween_property(debris, "rotation", Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5)), 0.42)
		tween.chain().tween_callback(debris.queue_free)



func _register_enemy_kill(enemy_type: String, was_elite: bool, enemy_node: Node3D) -> void:
	battle_kills += 1
	kill_streak += 1
	best_kill_streak = maxi(best_kill_streak, kill_streak)
	kill_streak_timer = 7.0
	if kill_streak > 0 and kill_streak % 5 == 0:
		var gold_bonus := 2 + int(kill_streak / 5)
		var iron_bonus := 1 if enemy_type in ["armored", "brute", "siege_titan"] else 0
		resources.gold += gold_bonus
		resources.iron += iron_bonus
		status_label.text = "BATTLE STREAK ×%d! Salvage: +%d gold, +%d iron." % [kill_streak, gold_bonus, iron_bonus]
		if is_instance_valid(enemy_node):
			_spawn_impact_effect(enemy_node.global_position + Vector3(0, 1.1, 0), Color(0.95, 0.72, 0.28), 0.85)
	if was_elite:
		resources.food += 2
		resources.wood += 4
		status_label.text = "Elite bounty recovered: +%d gold, +2 iron, +4 wood, +2 food." % (8 + wave_number)


func _remove_enemy(index: int) -> void:
	var node: Node3D = enemies[index].node
	var enemy_type := str(enemies[index].get("type", "raider"))
	var was_elite := bool(enemies[index].get("elite", false))
	_register_enemy_kill(enemy_type, was_elite, node)
	_apply_frontier_order_event("kill")
	if is_instance_valid(node) and node.is_inside_tree():
		var death_tint := Color(0.48, 0.63, 0.32)
		if enemy_type in ["brute", "siege_titan"]:
			death_tint = Color(0.62, 0.35, 0.28)
		elif enemy_type == "armored":
			death_tint = Color(0.57, 0.64, 0.72)
		_spawn_impact_effect(node.global_position + Vector3(0, 0.75, 0), death_tint, 1.15 if enemy_type == "siege_titan" else 0.9)
		_spawn_debris_burst(node.global_position, death_tint, 10 if enemy_type == "siege_titan" else 6)
	_discard_projectiles_for_target(node)
	if was_elite:
		resources.gold += 8 + wave_number
		resources.iron += 2
		status_label.text = "Elite %s defeated — salvage recovered!" % enemy_type.replace("_", " ").capitalize()
	if is_instance_valid(node) and node.is_inside_tree():
		node.get_parent().remove_child(node)
		node.queue_free()
	enemies.remove_at(index)
	if enemies.is_empty() and wave_spawn_left <= 0 and wave_active:
		wave_active = false
		var reward := 15 + wave_number * 5
		var milestone_text := ""
		if wave_number % 5 == 0:
			var cache_gold := 15 + wave_number * 2
			var cache_iron := 5 + int(wave_number / 5)
			resources.gold += cache_gold
			resources.iron += cache_iron
			resources.food += 8
			last_wave_reward = wave_number
			milestone_text = " Supply cache: +%d gold, +%d iron, +8 food." % [cache_gold, cache_iron]
		resources.gold += reward
		resources.wood += 8 + wave_number * 2
		reward_pending = true
		if reward_option != null:
			reward_option.visible = true
			reward_button.visible = true
		status_label.text = "Wave %d defeated! Choose one battle relic. Reward: %d gold.%s" % [wave_number, reward, milestone_text]
		_record_objective_progress("wave_clear")
		_apply_frontier_order_event("wave_clear")
	_update_ui()

func _update_towers(delta: float) -> void:
	for i in range(buildings.size()):
		var entry: Dictionary = buildings[i]
		if not TOWER_STATS.has(str(entry.type)):
			continue
		var stats: Dictionary = TOWER_STATS[entry.type]
		var level := int(entry.level)
		var cooldown := float(tower_cooldowns.get(i, 0.0)) - delta
		if cooldown > 0.0:
			tower_cooldowns[i] = cooldown
			continue
		var tower_position: Vector3 = entry.node.position
		var attack_range := float(stats.range) + float(level - 1)
		var target_index := -1
		var nearest := attack_range
		var best_priority := -INF
		for enemy_index in range(enemies.size()):
			var enemy_data: Dictionary = enemies[enemy_index]
			var enemy_position: Vector3 = enemy_data.node.position
			var distance := Vector2(tower_position.x - enemy_position.x, tower_position.z - enemy_position.z).length()
			if distance > attack_range:
				continue
			var priority_score := 0.0
			match tower_target_priority:
				"closest": priority_score = -distance
				"strongest": priority_score = float(enemy_data.hp)
				"weakest": priority_score = -float(enemy_data.hp)
				"fastest": priority_score = float(enemy_data.speed)
				"siege": priority_score = 100.0 if str(enemy_data.type) in ["saboteur", "siege_titan", "brute"] else 0.0
			if priority_score > best_priority:
				best_priority = priority_score
				nearest = distance
				target_index = enemy_index
		if target_index >= 0:
			var damage: float = float(stats.damage) * float(relic_tower_damage) * float(technology_system.multiplier("tower_damage")) * (1.0 + 0.25 * float(level - 1)) * world_climate.get_modifier("tower") * settlement_council.get_combat_modifier("tower")
			_spawn_projectile(tower_position + Vector3(0, 2.0, 0), enemies[target_index].node, damage, float(stats.projectile_speed), str(entry.type))
			tower_cooldowns[i] = float(stats.interval) * pow(0.92, float(level - 1))

func _spawn_projectile(from: Vector3, target: Node3D, damage: float, speed: float, effect: String = "") -> void:
	var shot := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	shot.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.78, 0.28)
	material.emission_enabled = true
	material.emission = Color(0.9, 0.42, 0.08)
	shot.material_override = material
	shot.position = from
	add_child(shot)
	projectiles.append({"node": shot, "target": target, "damage": damage, "speed": speed, "effect": effect})

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		if i >= projectiles.size():
			continue
		var shot_data: Dictionary = projectiles[i]
		var shot: Node3D = shot_data.get("node")
		if not is_instance_valid(shot) or not shot.is_inside_tree():
			projectiles.remove_at(i)
			continue
		var target: Node3D = shot_data.get("target")
		if not is_instance_valid(target) or not target.is_inside_tree():
			_dispose_projectile(i)
			continue
		var aim := target.global_position + Vector3(0, 0.65, 0)
		var offset := aim - shot.global_position
		var step := float(shot_data.get("speed", 15.0)) * delta
		if offset.length() <= step + 0.18:
			var damage := float(shot_data.get("damage", 0.0))
			# Remove this shot first: _remove_enemy() may purge every other shot
			# that is still tracking the same target.
			_dispose_projectile(i)
			var target_index := _find_enemy_index(target)
			if target_index >= 0:
				_spawn_impact_effect(aim, Color(1.0, 0.64, 0.25), 0.7)
				var enemy_data: Dictionary = enemies[target_index]
				enemy_data.hp = float(enemy_data.hp) - damage
				if str(shot_data.get("effect", "")) == "ballista":
					enemy_data.armor_break_timer = maxf(float(enemy_data.get("armor_break_timer", 0.0)), 3.0)
				enemies[target_index] = enemy_data
				if float(enemy_data.hp) <= 0.0:
					_remove_enemy(target_index)
		else:
			shot.global_position += offset.normalized() * step

func _find_enemy_index(target: Node3D) -> int:
	for enemy_index in range(enemies.size()):
		if is_instance_valid(enemies[enemy_index].node) and enemies[enemy_index].node == target:
			return enemy_index
	return -1

func _dispose_projectile(index: int) -> void:
	if index < 0 or index >= projectiles.size():
		return
	var shot_data: Dictionary = projectiles[index]
	var shot: Node3D = shot_data.get("node")
	if is_instance_valid(shot):
		if shot.is_inside_tree():
			shot.get_parent().remove_child(shot)
		shot.queue_free()
	projectiles.remove_at(index)

func _discard_projectiles_for_target(target: Node3D) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var shot_target: Node3D = projectiles[i].get("target")
		if not is_instance_valid(shot_target) or shot_target == target:
			_dispose_projectile(i)

func _create_selection_marker() -> void:
	selection_marker = MeshInstance3D.new()
	selection_marker.name = "SelectionMarker"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.58
	ring_mesh.outer_radius = 0.72
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	selection_marker.mesh = ring_mesh
	selection_marker.rotation.x = PI * 0.5
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.94, 0.73, 0.30, 0.88)
	ring_material.emission_enabled = true
	ring_material.emission = Color(0.48, 0.27, 0.06)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	selection_marker.material_override = ring_material
	selection_marker.position.y = 0.055
	selection_marker.visible = false
	add_child(selection_marker)


func _update_selection_marker() -> void:
	if not is_instance_valid(selection_marker):
		return
	if not selected_soldiers.is_empty():
		var center := Vector3.ZERO
		var valid_count := 0
		for soldier_index in selected_soldiers:
			if soldier_index < 0 or soldier_index >= soldiers.size():
				continue
			var soldier_node: Node3D = soldiers[soldier_index].node
			if not is_instance_valid(soldier_node):
				continue
			center += soldier_node.position
			valid_count += 1
		if valid_count <= 0:
			selection_marker.visible = false
			return
		center /= float(valid_count)
		var spread := 0.0
		for soldier_index in selected_soldiers:
			if soldier_index < 0 or soldier_index >= soldiers.size():
				continue
			var soldier_node: Node3D = soldiers[soldier_index].node
			if is_instance_valid(soldier_node):
				spread = maxf(spread, Vector2(soldier_node.position.x - center.x, soldier_node.position.z - center.z).length())
		selection_marker.position = Vector3(center.x, 0.055, center.z)
		var marker_scale := clampf(1.0 + spread * 0.18, 1.0, 3.2)
		selection_marker.scale = Vector3(marker_scale, 1.0, marker_scale)
		selection_marker.visible = true
	elif selected_index >= 0 and selected_index < buildings.size():
		var building_node: Node3D = buildings[selected_index].node
		if is_instance_valid(building_node):
			selection_marker.position = Vector3(building_node.position.x, 0.055, building_node.position.z)
			selection_marker.scale = Vector3(1.55, 1.0, 1.55)
			selection_marker.visible = true
		else:
			selection_marker.visible = false
	else:
		selection_marker.visible = false


func _create_ghost() -> void:
	ghost = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.55, 2.0, 1.55)
	ghost.mesh = mesh
	ghost_material = StandardMaterial3D.new()
	ghost_material.albedo_color = Color(0.35, 0.85, 0.58, 0.42)
	ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.material_override = ghost_material
	ghost.visible = false
	add_child(ghost)

func _update_climate_visuals(delta: float) -> void:
	if world_climate == null:
		return
	var light_target: float = 1.25 * float(world_climate.get_ambient_strength())
	if is_instance_valid(climate_sun):
		climate_sun.light_energy = lerpf(climate_sun.light_energy, light_target, clampf(delta * 1.8, 0.0, 1.0))
		climate_sun.light_color = Color.WHITE.lerp(world_climate.get_weather_color(), 0.22)
		var day_ratio: float = float(world_climate.get_day_progress_ratio())
		climate_sun.rotation_degrees.x = lerpf(-18.0, -68.0, day_ratio)
		climate_sun.rotation_degrees.y = -35.0 + day_ratio * 190.0
	if is_instance_valid(climate_world_environment) and climate_world_environment.environment != null:
		var environment: Environment = climate_world_environment.environment
		environment.ambient_light_color = Color(0.55, 0.61, 0.58).lerp(world_climate.get_sky_tint(), 0.28)
	if climate_sky_material != null:
		var tint: Color = world_climate.get_sky_tint()
		climate_sky_material.sky_top_color = Color(0.055, 0.09, 0.13).lerp(tint, 0.16)
		climate_sky_material.sky_horizon_color = Color(0.22, 0.25, 0.22).lerp(tint, 0.30)
	var weather_data: Dictionary = world_climate.get_weather()
	var rain_strength := float(weather_data.get("rain", 0.0))
	if is_instance_valid(rain_particles):
		rain_particles.emitting = rain_strength > 0.08
		# CPUParticles3D has no amount_ratio property; scale its live particle budget instead.
		rain_particles.amount = maxi(1, int(round(280.0 * clampf(rain_strength, 0.0, 1.0))))
		rain_particles.position = Vector3(camera_target.x, 14.0, camera_target.z)
	if is_instance_valid(frost_particles):
		var frost_active := str(world_climate.weather_id) == "frost"
		frost_particles.emitting = frost_active
		frost_particles.position = Vector3(camera_target.x, 8.0, camera_target.z)

func _create_weather_effects() -> void:
	# CPU particles are compatible with the project's GL Compatibility renderer.
	rain_particles = CPUParticles3D.new()
	rain_particles.name = "RainWeather"
	rain_particles.amount = 280
	rain_particles.lifetime = 0.9
	rain_particles.emitting = false
	rain_particles.local_coords = true
	rain_particles.direction = Vector3(-0.12, -1.0, 0.0)
	rain_particles.spread = 5.0
	rain_particles.gravity = Vector3(0.0, -2.0, 0.0)
	rain_particles.initial_velocity_min = 18.0
	rain_particles.initial_velocity_max = 25.0
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(23.0, 0.0, 23.0)
	var rain_streak := CylinderMesh.new()
	rain_streak.top_radius = 0.012
	rain_streak.bottom_radius = 0.018
	rain_streak.height = 0.34
	var rain_material := StandardMaterial3D.new()
	rain_material.albedo_color = Color(0.55, 0.70, 0.82, 0.58)
	rain_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_streak.material = rain_material
	rain_particles.mesh = rain_streak
	rain_particles.position = Vector3(0.0, 14.0, 0.0)
	add_child(rain_particles)

	frost_particles = CPUParticles3D.new()
	frost_particles.name = "FrostFlurries"
	frost_particles.amount = 90
	frost_particles.lifetime = 5.0
	frost_particles.emitting = false
	frost_particles.local_coords = true
	frost_particles.direction = Vector3(0.0, -1.0, 0.0)
	frost_particles.spread = 22.0
	frost_particles.gravity = Vector3(0.0, -0.45, 0.0)
	frost_particles.initial_velocity_min = 0.8
	frost_particles.initial_velocity_max = 2.2
	frost_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	frost_particles.emission_box_extents = Vector3(22.0, 0.0, 22.0)
	var snow_flake := SphereMesh.new()
	snow_flake.radius = 0.055
	snow_flake.height = 0.11
	var snow_material := StandardMaterial3D.new()
	snow_material.albedo_color = Color(0.84, 0.90, 0.94, 0.82)
	snow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow_flake.material = snow_material
	frost_particles.mesh = snow_flake
	frost_particles.position = Vector3(0.0, 8.0, 0.0)
	add_child(frost_particles)


func _process(delta: float) -> void:
	if not game_started or pause_menu_open:
		return
	enemy_animation_time += delta
	_animate_enemies()
	_animate_soldiers()
	_update_selection_marker()
	if is_instance_valid(core_node) and core_node.has_meta("core_banner"):
		var core_banner: Node3D = core_node.get_meta("core_banner")
		core_banner.rotation.x = sin(enemy_animation_time * 2.0) * 0.08
		core_banner.rotation.z = cos(enemy_animation_time * 1.5) * 0.08
	_animate_towers()
	var direction := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): direction.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): direction.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): direction.x += 1.0
	if direction.length_squared() > 0.0:
		camera_target += direction.normalized() * delta * camera_distance * 0.75
		camera_target.x = clampf(camera_target.x, -WORLD_HALF + 5.0, WORLD_HALF - 5.0)
		camera_target.z = clampf(camera_target.z, -WORLD_HALF + 5.0, WORLD_HALF - 5.0)
		_update_camera()
	if placing_type != "":
		_update_ghost()
	if kill_streak_timer > 0.0:
		kill_streak_timer = maxf(0.0, kill_streak_timer - delta)
		if kill_streak_timer <= 0.0:
			kill_streak = 0
	var game_delta: float = delta * game_speed
	var climate_result: Dictionary = world_climate.advance(game_delta)
	_update_climate_visuals(delta)
	var council_snapshot := {"food":int(resources.food), "iron":int(resources.iron), "wave":wave_number, "population":population, "housing":_get_housing_capacity(), "pending_event":pending_settlement_event}
	var council_result: Dictionary = settlement_council.advance(game_delta, world_climate, council_snapshot)
	regional_trade.calculate_storage(buildings)
	var trade_result: Dictionary = regional_trade.update(game_delta, world_climate.day, resources, world_climate, settlement_council)
	resources = regional_trade.export_inventory()
	if not trade_result.caravan_arrived.is_empty():
		status_label.text = "Trade arrival: %s." % ", ".join(trade_result.caravan_arrived)
	if not trade_result.caravan_lost.is_empty():
		status_label.text = "Caravan lost on the road: %s." % ", ".join(trade_result.caravan_lost)
	if not trade_result.contract_completed.is_empty():
		status_label.text = "Trade contract completed: %s." % ", ".join(trade_result.contract_completed)
	if not trade_result.contract_failed.is_empty():
		status_label.text = "Trade contract failed: %s." % ", ".join(trade_result.contract_failed)
	if not str(council_result.get("event_id", "")).is_empty() and pending_settlement_event.is_empty():
		_show_council_event(str(council_result.event_id))
	if bool(climate_result.get("storm_tick", false)):
		_apply_storm_damage()
	if bool(climate_result.get("season_changed", false)):
		status_label.text = "The season has turned: %s. %s" % [world_climate.get_season_title(), world_climate.get_season_strategy()]
	if bool(climate_result.get("weather_changed", false)):
		status_label.text = "Weather shift: %s. %s" % [world_climate.get_weather_title(), world_climate.get_recommended_action()]
	if bool(climate_result.get("weather_changed", false)) or bool(climate_result.get("season_changed", false)) or bool(council_result.get("policy_expired", false)):
		_update_council_panel()
	_update_wave_spawning(game_delta)
	_update_enemies(game_delta)
	_update_towers(game_delta)
	_update_projectiles(game_delta)
	_update_soldiers(game_delta)
	elapsed += game_delta
	population_growth_timer += game_delta
	settlement_event_timer += game_delta
	var growth_interval: float = 30.0 / maxf(0.25, float(technology_system.multiplier("growth")) * world_climate.get_modifier("growth") * settlement_council.get_growth_modifier())
	if population_growth_timer >= growth_interval:
		population_growth_timer -= growth_interval
		_try_population_growth()
	if elapsed >= 5.0:
		elapsed = 0.0
		_produce_resources()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			_toggle_hud_panels()
			return
		if event.keycode == KEY_1:
			_show_hud_tab("BUILD")
			return
		if event.keycode == KEY_2:
			_show_hud_tab("ARMY")
			return
		if event.keycode == KEY_3:
			_show_hud_tab("ACADEMY")
			return
		if event.keycode == KEY_4:
			_show_hud_tab("SIEGE")
			return
		if event.keycode == KEY_5:
			_show_hud_tab("COUNCIL")
			return
		if event.keycode == KEY_ESCAPE:
			if not game_started:
				return
			if placing_type != "":
				_cancel_build()
			elif pause_menu_open:
				_menu_continue()
			else:
				_show_menu("PAUSED", true)
			return
	if event is InputEventMouseButton and event.pressed:
		var hovered_control := get_viewport().gui_get_hovered_control()
		if hovered_control != null:
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = clampf(camera_distance - 2.0, MIN_ZOOM, MAX_ZOOM)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = clampf(camera_distance + 2.0, MIN_ZOOM, MAX_ZOOM)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if placing_type != "":
				_place_building()
			else:
				_select_at_mouse()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_issue_army_order()

func _select_building(key: String) -> void:
	if not BUILDINGS.has(key):
		return
	placing_type = key
	status_label.text = "Selected: %s — click a free highlighted tile to place." % str(BUILDINGS[key].title)
	_update_ui()
	_update_ghost()

func _cancel_build() -> void:
	placing_type = ""
	ghost.visible = false
	_update_ui()

func _update_camera() -> void:
	camera.size = camera_distance
	camera.position = camera_target + Vector3(camera_distance * 0.72, camera_distance * 0.92, camera_distance * 0.72)
	camera.look_at(camera_target, Vector3.UP)

func _get_mouse_ground_position() -> Variant:
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var normal := camera.project_ray_normal(mouse)
	return Plane(Vector3.UP, 0.0).intersects_ray(origin, normal)

func _get_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(floori((world_pos.x + WORLD_HALF) / CELL_SIZE), floori((world_pos.z + WORLD_HALF) / CELL_SIZE))

func _cell_center(cell: Vector2i) -> Vector3:
	return Vector3(-WORLD_HALF + (float(cell.x) + 0.5) * CELL_SIZE, 0.0, -WORLD_HALF + (float(cell.y) + 0.5) * CELL_SIZE)

func _is_cell_valid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < WALL_GRID_X - 1 and cell.y < GRID_SIZE and not placed_cells.has(cell)

func _is_cell_valid_for_type(cell: Vector2i, kind: String) -> bool:
	if cell.x < 0 or cell.y < 1 or cell.x >= GRID_SIZE - 1 or cell.y >= GRID_SIZE - 1 or placed_cells.has(cell):
		return false
	if kind == "wall" or kind == "spike_trap" or kind == "tar_pit":
		return cell.x > WALL_GRID_X
	return cell.x < WALL_GRID_X - 1

func _update_ghost() -> void:
	var hit = _get_mouse_ground_position()
	if hit == null or placing_type.is_empty():
		ghost.visible = false
		return
	var cell := _get_cell(hit)
	ghost.visible = true
	ghost.position = _cell_center(cell) + Vector3(0, 1.0, 0)
	var valid := _is_cell_valid_for_type(cell, placing_type) and _can_afford(placing_type)
	ghost_material.albedo_color = Color(0.3, 0.9, 0.55, 0.42) if valid else Color(0.95, 0.25, 0.2, 0.42)

func _can_afford(key: String) -> bool:
	var data: Dictionary = BUILDINGS[key]
	return int(resources.wood) >= int(data.wood) and int(resources.stone) >= int(data.stone) and int(resources.gold) >= int(data.gold)

func _pay_cost(key: String) -> void:
	var data: Dictionary = BUILDINGS[key]
	resources.wood -= int(data.wood)
	resources.stone -= int(data.stone)
	resources.gold -= int(data.gold)

func _place_building() -> void:
	if placing_type.is_empty() or not BUILDINGS.has(placing_type):
		status_label.text = "Choose a building from the construction list first."
		return
	var hit = _get_mouse_ground_position()
	if hit == null: return
	var cell := _get_cell(hit)
	if not _is_cell_valid_for_type(cell, placing_type):
		status_label.text = "Invalid location for %s. Place military and economy buildings in the settlement, left of the central wall." % str(BUILDINGS[placing_type].title)
		return
	if not _can_afford(placing_type):
		status_label.text = "Not enough resources for this building."
		return
	_pay_cost(placing_type)
	var entry := {"type": placing_type, "cell_x": cell.x, "cell_y": cell.y, "level": 1}
	var node := _make_building_visual(placing_type, 1)
	node.position = _cell_center(cell)
	add_child(node)
	entry["node"] = node
	buildings.append(entry)
	placed_cells[cell] = buildings.size() - 1
	selected_index = buildings.size() - 1
	status_label.text = "%s constructed." % BUILDINGS[placing_type].title
	if str(BUILDINGS[placing_type].kind) in ["wood", "stone", "food", "iron", "gold", "housing"]:
		_record_objective_progress("economy_build")
		_apply_frontier_order_event("economy_build")
	_update_ui()

func _make_building_visual(kind: String, level: int) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(1.65, 0.3, 1.65)
	base.mesh = base_mesh
	base.position.y = 0.15
	var body := MeshInstance3D.new()
	var body_mesh: Mesh
	var body_mat := StandardMaterial3D.new()
	var body_height := 1.4
	match kind:
		"watchtower", "archer_tower", "ballista_tower":
			body_mesh = BoxMesh.new()
			var tower_scale := 1.0
			if kind == "ballista_tower": tower_scale = 1.18
			(body_mesh as BoxMesh).size = Vector3(0.85 * tower_scale, 2.0 + 0.25 * (level - 1), 0.85 * tower_scale)
			body_height = 1.3 + 0.125 * (level - 1)
			if kind == "archer_tower": body_mat.albedo_color = Color(0.28, 0.38, 0.25)
			elif kind == "ballista_tower": body_mat.albedo_color = Color(0.38, 0.31, 0.22)
			else: body_mat.albedo_color = Color(0.34, 0.23, 0.15)
		"lumber_camp":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.25, 1.0, 1.0)
			body_height = 0.65
			body_mat.albedo_color = Color(0.38, 0.25, 0.14)
		"quarry":
			body_mesh = SphereMesh.new()
			(body_mesh as SphereMesh).radius = 0.72
			(body_mesh as SphereMesh).height = 1.1
			body_height = 0.55
			body_mat.albedo_color = Color(0.43, 0.46, 0.47)
		"farm":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.45, 0.8, 1.2)
			body_height = 0.55
			body_mat.albedo_color = Color(0.55, 0.48, 0.22)
		"iron_mine":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.25, 1.15, 1.1)
			body_height = 0.7
			body_mat.albedo_color = Color(0.30, 0.34, 0.37)
		"cottage":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.45, 1.15, 1.35)
			body_height = 0.75
			body_mat.albedo_color = Color(0.48, 0.34, 0.23)
		"storehouse":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.55, 1.45, 1.35)
			body_height = 0.92
			body_mat.albedo_color = Color(0.42, 0.29, 0.17)
		"granary":
			body_mesh = CylinderMesh.new()
			(body_mesh as CylinderMesh).top_radius = 0.55
			(body_mesh as CylinderMesh).bottom_radius = 0.72
			(body_mesh as CylinderMesh).height = 1.45
			body_height = 0.95
			body_mat.albedo_color = Color(0.58, 0.47, 0.25)
		"market":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.5, 1.1, 1.3)
			body_height = 0.72
			body_mat.albedo_color = Color(0.55, 0.32, 0.18)
		"barracks":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.65, 1.35, 1.35)
			body_height = 0.85
			body_mat.albedo_color = Color(0.35, 0.27, 0.22)
		"wall":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.9, 1.15, 0.75)
			body_height = 0.72
			body_mat.albedo_color = Color(0.39, 0.40, 0.37)
		"spike_trap":
			body_mesh = BoxMesh.new()
			(body_mesh as BoxMesh).size = Vector3(1.45, 0.22, 1.45)
			body_height = 0.18
			body_mat.albedo_color = Color(0.27, 0.24, 0.19)
		"tar_pit":
			body_mesh = CylinderMesh.new()
			(body_mesh as CylinderMesh).top_radius = 0.68
			(body_mesh as CylinderMesh).bottom_radius = 0.72
			(body_mesh as CylinderMesh).height = 0.16
			body_height = 0.12
			body_mat.albedo_color = Color(0.10, 0.08, 0.07)
	body.mesh = body_mesh
	body.position.y = body_height
	body.material_override = body_mat
	root.add_child(base)
	root.add_child(body)
	if TOWER_STATS.has(kind):
		var roof := MeshInstance3D.new()
		var roof_mesh := PrismMesh.new()
		roof_mesh.size = Vector3(1.45, 0.8, 1.45)
		roof.mesh = roof_mesh
		roof.position.y = 2.55 + 0.25 * (level - 1)
		var roof_mat := StandardMaterial3D.new()
		if kind == "archer_tower": roof_mat.albedo_color = Color(0.22, 0.31, 0.20)
		elif kind == "ballista_tower": roof_mat.albedo_color = Color(0.28, 0.25, 0.19)
		else: roof_mat.albedo_color = Color(0.25, 0.16, 0.13)
		roof.material_override = roof_mat
		root.add_child(roof)
		var pennant_pivot := Node3D.new()
		pennant_pivot.position = Vector3(0.58, 2.75 + 0.25 * (level - 1), 0)
		root.add_child(pennant_pivot)
		var pennant := MeshInstance3D.new()
		var pennant_mesh := BoxMesh.new()
		pennant_mesh.size = Vector3(0.08, 0.65, 0.36)
		pennant.mesh = pennant_mesh
		var pennant_mat := StandardMaterial3D.new()
		pennant_mat.albedo_color = Color(0.58, 0.19, 0.14) if kind != "archer_tower" else Color(0.31, 0.48, 0.25)
		pennant.material_override = pennant_mat
		pennant.position = Vector3(0.0, -0.22, 0.18)
		pennant_pivot.add_child(pennant)
		root.set_meta("pennant", pennant_pivot)

	_add_building_details(root, kind, level)
	return root


func _building_detail(parent: Node3D, mesh: Mesh, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = position
	part.rotation = rotation
	part.material_override = material
	parent.add_child(part)
	return part


func _add_building_details(root: Node3D, kind: String, level: int) -> void:
	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.22, 0.13, 0.075)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.48, 0.48, 0.43)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.19, 0.22, 0.23)
	metal.metallic = 0.62
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.56, 0.23, 0.14)
	match kind:
		"watchtower", "archer_tower", "ballista_tower":
			for side in [-1.0, 1.0]:
				var support := BoxMesh.new()
				support.size = Vector3(0.16, 1.85, 0.16)
				_building_detail(root, support, Vector3(side * 0.50, 1.08, 0.50), timber)
			var platform := BoxMesh.new()
			platform.size = Vector3(1.28, 0.16, 1.28)
			_building_detail(root, platform, Vector3(0, 2.12 + 0.25 * float(level - 1), 0), timber)
			var parapet_mat := StandardMaterial3D.new()
			parapet_mat.albedo_color = Color(0.55, 0.53, 0.45)
			for merlon_index in range(4):
				var merlon := BoxMesh.new()
				merlon.size = Vector3(0.22, 0.32, 0.24)
				_building_detail(root, merlon, Vector3(-0.43 + float(merlon_index) * 0.29, 2.82 + 0.25 * float(level - 1), -0.52), parapet_mat)
			for side in [-1.0, 1.0]:
				var torch_stem := CylinderMesh.new()
				torch_stem.top_radius = 0.035
				torch_stem.bottom_radius = 0.05
				torch_stem.height = 0.38
				_building_detail(root, torch_stem, Vector3(side * 0.56, 2.42 + 0.25 * float(level - 1), 0.48), metal)
				var flame := SphereMesh.new()
				flame.radius = 0.11
				flame.height = 0.22
				var flame_mat := StandardMaterial3D.new()
				flame_mat.albedo_color = Color(1.0, 0.55, 0.14)
				flame_mat.emission_enabled = true
				flame_mat.emission = Color(1.0, 0.22, 0.025)
				_building_detail(root, flame, Vector3(side * 0.56, 2.68 + 0.25 * float(level - 1), 0.48), flame_mat)
			if kind == "ballista_tower":
				var frame := BoxMesh.new()
				frame.size = Vector3(0.95, 0.12, 0.16)
				_building_detail(root, frame, Vector3(0, 2.65, 0.05), metal)
				var arm := BoxMesh.new()
				arm.size = Vector3(0.12, 0.12, 1.25)
				_building_detail(root, arm, Vector3(0, 2.78, 0.05), timber)
		"lumber_camp":
			for side in [-1.0, 1.0]:
				var beam := BoxMesh.new()
				beam.size = Vector3(1.55, 0.13, 0.13)
				_building_detail(root, beam, Vector3(0, 1.18, side * 0.48), timber)
			for i in range(3):
				var log_mesh := CylinderMesh.new()
				log_mesh.top_radius = 0.12
				log_mesh.bottom_radius = 0.12
				log_mesh.height = 0.9
				_building_detail(root, log_mesh, Vector3(-0.55 + float(i) * 0.22, 0.38, 0.68), timber, Vector3(PI * 0.5, 0, PI * 0.5))
		"quarry", "iron_mine":
			for i in range(4):
				var ore_mesh := SphereMesh.new()
				ore_mesh.radius = 0.22 + float(i % 2) * 0.08
				ore_mesh.height = 0.28
				_building_detail(root, ore_mesh, Vector3(-0.48 + float(i % 2) * 0.72, 0.45 + float(i % 3) * 0.12, -0.55 + float(i / 2) * 0.72), metal if kind == "iron_mine" else stone)
			var entrance := BoxMesh.new()
			entrance.size = Vector3(0.62, 0.72, 0.10)
			_building_detail(root, entrance, Vector3(0, 0.48, 0.62), timber)
			if kind == "quarry":
				var cart_bed := BoxMesh.new()
				cart_bed.size = Vector3(0.62, 0.16, 0.42)
				_building_detail(root, cart_bed, Vector3(0.42, 0.28, 0.48), timber)
				for wheel_side in [-1.0, 1.0]:
					var wheel := TorusMesh.new()
					wheel.inner_radius = 0.11
					wheel.outer_radius = 0.17
					_building_detail(root, wheel, Vector3(0.42, 0.22, 0.48 + wheel_side * 0.25), metal, Vector3(PI * 0.5, 0, 0))
			else:
				var forge_glow := SphereMesh.new()
				forge_glow.radius = 0.16
				forge_glow.height = 0.25
				var forge_mat := StandardMaterial3D.new()
				forge_mat.albedo_color = Color(1.0, 0.35, 0.08)
				forge_mat.emission_enabled = true
				forge_mat.emission = Color(0.85, 0.15, 0.015)
				_building_detail(root, forge_glow, Vector3(0.45, 0.75, 0.68), forge_mat)
		"farm":
			var crop_mat := StandardMaterial3D.new()
			crop_mat.albedo_color = Color(0.40, 0.48, 0.18)
			for row in range(3):
				for crop in range(4):
					var stalk := CylinderMesh.new()
					stalk.top_radius = 0.025
					stalk.bottom_radius = 0.045
					stalk.height = 0.45
					_building_detail(root, stalk, Vector3(-0.50 + float(crop) * 0.32, 0.48, -0.48 + float(row) * 0.42), crop_mat)
		"cottage":
			var roof := PrismMesh.new()
			roof.size = Vector3(1.62, 0.72, 1.52)
			_building_detail(root, roof, Vector3(0, 1.55, 0), timber)
			var door := BoxMesh.new()
			door.size = Vector3(0.30, 0.62, 0.08)
			_building_detail(root, door, Vector3(0, 0.47, 0.70), timber)
			for side in [-1.0, 1.0]:
				var window_mesh := BoxMesh.new()
				window_mesh.size = Vector3(0.28, 0.26, 0.06)
				_building_detail(root, window_mesh, Vector3(side * 0.48, 0.92, 0.69), metal)
			var chimney := BoxMesh.new()
			chimney.size = Vector3(0.26, 0.78, 0.28)
			_building_detail(root, chimney, Vector3(0.48, 1.70, -0.36), stone)
			var chimney_cap := BoxMesh.new()
			chimney_cap.size = Vector3(0.36, 0.10, 0.38)
			_building_detail(root, chimney_cap, Vector3(0.48, 2.12, -0.36), timber)
			var lamp := SphereMesh.new()
			lamp.radius = 0.09
			lamp.height = 0.16
			var lamp_mat := StandardMaterial3D.new()
			lamp_mat.albedo_color = Color(1.0, 0.72, 0.30)
			lamp_mat.emission_enabled = true
			lamp_mat.emission = Color(0.75, 0.32, 0.06)
			_building_detail(root, lamp, Vector3(0.28, 0.78, 0.78), lamp_mat)
		"market":
			for side in [-1.0, 1.0]:
				var post_mesh := CylinderMesh.new()
				post_mesh.top_radius = 0.055
				post_mesh.bottom_radius = 0.07
				post_mesh.height = 1.25
				_building_detail(root, post_mesh, Vector3(side * 0.62, 0.85, 0.42), timber)
			var awning := BoxMesh.new()
			awning.size = Vector3(1.55, 0.12, 1.15)
			_building_detail(root, awning, Vector3(0, 1.48, 0.15), cloth, Vector3(-0.12, 0, 0))
			for stripe_index in range(5):
				var stripe := BoxMesh.new()
				stripe.size = Vector3(0.18, 0.035, 1.13)
				var stripe_mat := StandardMaterial3D.new()
				stripe_mat.albedo_color = Color(0.84, 0.70, 0.43) if stripe_index % 2 == 0 else Color(0.43, 0.16, 0.12)
				_building_detail(root, stripe, Vector3(-0.62 + float(stripe_index) * 0.31, 1.55, 0.15), stripe_mat, Vector3(-0.12, 0, 0))
			for i in range(3):
				var crate := BoxMesh.new()
				crate.size = Vector3(0.28, 0.28, 0.28)
				_building_detail(root, crate, Vector3(-0.48 + float(i) * 0.46, 0.34, 0.78), timber)
		"barracks":
			var roof := PrismMesh.new()
			roof.size = Vector3(1.95, 0.72, 1.65)
			_building_detail(root, roof, Vector3(0, 1.82, 0), timber)
			var chimney := BoxMesh.new()
			chimney.size = Vector3(0.25, 0.75, 0.25)
			_building_detail(root, chimney, Vector3(0.55, 1.75, -0.35), stone)
			var shield_mat := StandardMaterial3D.new()
			shield_mat.albedo_color = Color(0.48, 0.20, 0.13)
			for side in [-1.0, 1.0]:
				var shield := PrismMesh.new()
				shield.size = Vector3(0.42, 0.50, 0.13)
				_building_detail(root, shield, Vector3(side * 0.58, 0.92, 0.73), shield_mat)
				var shield_boss := SphereMesh.new()
				shield_boss.radius = 0.07
				shield_boss.height = 0.10
				_building_detail(root, shield_boss, Vector3(side * 0.58, 0.94, 0.82), metal)
			var standard_pole := CylinderMesh.new()
			standard_pole.top_radius = 0.025
			standard_pole.bottom_radius = 0.04
			standard_pole.height = 1.15
			_building_detail(root, standard_pole, Vector3(-0.72, 1.55, -0.35), metal)
			var standard_cloth := BoxMesh.new()
			standard_cloth.size = Vector3(0.42, 0.58, 0.06)
			_building_detail(root, standard_cloth, Vector3(-0.72, 2.05, -0.35), cloth)
		"wall":
			for side in [-1.0, 1.0]:
				var stake := BoxMesh.new()
				stake.size = Vector3(0.12, 0.72, 0.12)
				_building_detail(root, stake, Vector3(side * 0.65, 0.92, 0), timber)
		"spike_trap":
			for x in range(3):
				for z in range(3):
					var spike := PrismMesh.new()
					spike.size = Vector3(0.18, 0.68, 0.18)
					_building_detail(root, spike, Vector3(-0.48 + float(x) * 0.48, 0.47, -0.48 + float(z) * 0.48), metal)
		"tar_pit":
			var rim := TorusMesh.new()
			rim.inner_radius = 0.54
			rim.outer_radius = 0.72
			_building_detail(root, rim, Vector3(0, 0.20, 0), timber, Vector3(PI * 0.5, 0, 0))


func _add_monster_armor_and_features(root: Node3D, kind: String, body_scale: Vector3) -> void:
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.70, 0.62, 0.43)
	var armor := StandardMaterial3D.new()
	armor.albedo_color = Color(0.20, 0.23, 0.24) if kind in ["armored", "siege_titan"] else Color(0.29, 0.19, 0.14)
	armor.metallic = 0.42
	match kind:
		"raider":
			for side in [-1.0, 1.0]:
				var tusk := PrismMesh.new()
				tusk.size = Vector3(0.10, 0.25, 0.10)
				_building_detail(root, tusk, Vector3(side * 0.18, body_scale.y * 1.72, body_scale.z * 0.40), bone, Vector3(0, 0, side * 0.18))
				var shoulder := BoxMesh.new()
				shoulder.size = Vector3(0.32, 0.24, 0.22)
				_building_detail(root, shoulder, Vector3(side * body_scale.x * 0.68, body_scale.y * 1.24, 0), armor)
		"runner":
			for side in [-1.0, 1.0]:
				var horn := PrismMesh.new()
				horn.size = Vector3(0.18, 0.48, 0.18)
				_building_detail(root, horn, Vector3(side * 0.22, body_scale.y * 2.12, -0.02), bone, Vector3(0, 0, side * -0.35))
		"brute", "siege_titan":
			for side in [-1.0, 1.0]:
				var horn := PrismMesh.new()
				horn.size = Vector3(0.34, 0.78, 0.28) if kind == "siege_titan" else Vector3(0.24, 0.52, 0.22)
				_building_detail(root, horn, Vector3(side * body_scale.x * 0.34, body_scale.y * 1.92, 0), bone, Vector3(0, 0, side * -0.42))
				var pauldron := SphereMesh.new()
				pauldron.radius = body_scale.x * 0.30
				pauldron.height = body_scale.x * 0.38
				_building_detail(root, pauldron, Vector3(side * body_scale.x * 0.72, body_scale.y * 1.30, 0), armor)
			var spine := BoxMesh.new()
			spine.size = Vector3(0.18, body_scale.y * 0.85, 0.16)
			_building_detail(root, spine, Vector3(0, body_scale.y * 1.20, -body_scale.z * 0.48), armor)
		"armored":
			for side in [-1.0, 1.0]:
				var plate := BoxMesh.new()
				plate.size = Vector3(0.38, 0.58, 0.18)
				_building_detail(root, plate, Vector3(side * body_scale.x * 0.57, body_scale.y * 1.08, body_scale.z * 0.42), armor, Vector3(0, 0, side * 0.18))
		"saboteur":
			var hood := SphereMesh.new()
			hood.radius = body_scale.x * 0.42
			hood.height = body_scale.x * 0.62
			_building_detail(root, hood, Vector3(0, body_scale.y * 1.98, -0.03), armor)
		"banner":
			var pole := CylinderMesh.new()
			pole.top_radius = 0.035
			pole.bottom_radius = 0.045
			pole.height = body_scale.y * 2.5
			_building_detail(root, pole, Vector3(-body_scale.x * 0.9, body_scale.y * 1.25, 0), bone)
			var flag := BoxMesh.new()
			flag.size = Vector3(0.10, 0.75, 0.58)
			var flag_node := _building_detail(root, flag, Vector3(-body_scale.x * 0.9, body_scale.y * 2.1, 0.22), armor)
			root.set_meta("banner_flag", flag_node)


	# Silhouette accents make each enemy readable at a glance from the isometric camera.
	if kind == "siege_titan":
		var chest_plate := BoxMesh.new()
		chest_plate.size = Vector3(body_scale.x * 0.92, body_scale.y * 0.62, 0.20)
		_building_detail(root, chest_plate, Vector3(0, body_scale.y * 1.18, body_scale.z * 0.60), armor, Vector3(-0.12, 0, 0))
		for row in range(3):
			for side in [-1.0, 1.0]:
				var scale_plate := PrismMesh.new()
				scale_plate.size = Vector3(0.30, 0.38, 0.16)
				_building_detail(root, scale_plate, Vector3(side * (body_scale.x * 0.42 + float(row) * 0.05), body_scale.y * (0.72 + float(row) * 0.34), -body_scale.z * 0.50), armor, Vector3(0, 0, side * 0.22))
		var core := SphereMesh.new()
		core.radius = 0.16
		core.height = 0.24
		var core_mat := StandardMaterial3D.new()
		core_mat.albedo_color = Color(0.95, 0.25, 0.08)
		core_mat.emission_enabled = true
		core_mat.emission = Color(0.75, 0.10, 0.025)
		var core_node := _building_detail(root, core, Vector3(0, body_scale.y * 1.20, body_scale.z * 0.73), core_mat)
		root.set_meta("titan_core", core_node)
	elif kind == "armored":
		var shield := BoxMesh.new()
		shield.size = Vector3(0.58, 0.82, 0.16)
		_building_detail(root, shield, Vector3(body_scale.x * 0.92, body_scale.y * 0.92, body_scale.z * 0.48), armor, Vector3(0, 0, -0.10))
		var crest := PrismMesh.new()
		crest.size = Vector3(0.34, 0.26, 0.20)
		_building_detail(root, crest, Vector3(0, body_scale.y * 2.30, 0), bone, Vector3(0, 0, PI))
	elif kind == "saboteur":
		var satchel := BoxMesh.new()
		satchel.size = Vector3(0.34, 0.38, 0.28)
		_building_detail(root, satchel, Vector3(-body_scale.x * 0.72, body_scale.y * 0.82, -body_scale.z * 0.52), armor, Vector3(0.18, 0, -0.16))
		var charge := SphereMesh.new()
		charge.radius = 0.13
		charge.height = 0.20
		var charge_mat := StandardMaterial3D.new()
		charge_mat.albedo_color = Color(1.0, 0.32, 0.08)
		charge_mat.emission_enabled = true
		charge_mat.emission = Color(0.75, 0.12, 0.02)
		var charge_node := _building_detail(root, charge, Vector3(-body_scale.x * 0.72, body_scale.y * 0.82, -body_scale.z * 0.70), charge_mat)
		root.set_meta("saboteur_charge", charge_node)
	elif kind == "runner":
		for side in [-1.0, 1.0]:
			var shin_guard := BoxMesh.new()
			shin_guard.size = Vector3(0.18, 0.36, 0.24)
			_building_detail(root, shin_guard, Vector3(side * body_scale.x * 0.30, body_scale.y * 0.26, body_scale.z * 0.32), armor, Vector3(-0.25, 0, side * 0.08))
	elif kind == "brute":
		for side in [-1.0, 1.0]:
			var wrist_guard := BoxMesh.new()
			wrist_guard.size = Vector3(0.30, 0.38, 0.34)
			_building_detail(root, wrist_guard, Vector3(side * body_scale.x * 0.90, body_scale.y * 0.55, body_scale.z * 0.12), armor, Vector3(0, 0, side * 0.12))


func _select_at_mouse() -> void:
	var hit = _get_mouse_ground_position()
	if hit == null: return
	var nearest_soldier := -1
	var nearest_distance := 1.35
	for i in range(soldiers.size()):
		var soldier_node: Node3D = soldiers[i].node
		var distance := Vector2(soldier_node.position.x - hit.x, soldier_node.position.z - hit.z).length()
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_soldier = i
	if nearest_soldier >= 0:
		if Input.is_key_pressed(KEY_SHIFT):
			if not selected_soldiers.has(nearest_soldier):
				selected_soldiers.append(nearest_soldier)
		else:
			selected_soldiers = [nearest_soldier]
		selected_index = -1
		_update_ui()
		return
	selected_soldiers.clear()
	var cell := _get_cell(hit)
	if placed_cells.has(cell):
		selected_index = int(placed_cells[cell])
	else:
		selected_index = -1
	_update_ui()

func _issue_army_order() -> void:
	if selected_soldiers.is_empty():
		return
	var hit = _get_mouse_ground_position()
	if hit == null:
		return
	var target_enemy := -1
	var closest := 2.0
	for i in range(enemies.size()):
		var enemy_node: Node3D = enemies[i].node
		var distance := Vector2(enemy_node.position.x - hit.x, enemy_node.position.z - hit.z).length()
		if distance < closest:
			closest = distance
			target_enemy = i
	for slot in range(selected_soldiers.size()):
		var soldier_index := selected_soldiers[slot]
		if soldier_index < 0 or soldier_index >= soldiers.size():
			continue
		var data: Dictionary = soldiers[soldier_index]
		var destination: Vector3 = hit + Vector3(float(slot % 3) * 1.2, 0.0, float(int(slot / 3)) * 1.2)
		data.order = "attack_move" if target_enemy >= 0 else "move"
		data.order_position = enemies[target_enemy].node.position if target_enemy >= 0 else destination
		data.formation_offset = destination - hit
		soldiers[soldier_index] = data
	status_label.text = "Army order issued: %d soldiers." % selected_soldiers.size()
	_update_ui()

func _rally_garrison() -> void:
	if soldiers.is_empty():
		status_label.text = "The garrison is empty. Recruit soldiers at the barracks first."
		return
	for soldier_index in range(soldiers.size()):
		var soldier_data: Dictionary = soldiers[soldier_index]
		var column := soldier_index % 4
		var row := int(soldier_index / 4)
		var rally_position := Vector3(-3.5 - float(column) * 0.9, 0.0, -5.5 + float(row) * 1.55)
		soldier_data.order = "move"
		soldier_data.order_position = rally_position
		soldier_data.formation_offset = Vector3.ZERO
		soldiers[soldier_index] = soldier_data
	status_label.text = "Garrison rally ordered: %d soldiers are moving to the inner gate line." % soldiers.size()
	_update_ui()


func _hold_garrison() -> void:
	if soldiers.is_empty():
		status_label.text = "There are no soldiers to command."
		return
	for soldier_index in range(soldiers.size()):
		var soldier_data: Dictionary = soldiers[soldier_index]
		soldier_data.erase("order_position")
		soldier_data.erase("formation_offset")
		soldier_data.order = "guard"
		soldier_data.moving = false
		soldiers[soldier_index] = soldier_data
	status_label.text = "Hold position order issued to the entire garrison."
	_update_ui()


func _upgrade_selected() -> void:
	if selected_index < 0 or selected_index >= buildings.size(): return
	var entry: Dictionary = buildings[selected_index]
	var level := int(entry.level)
	if level >= 3:
		status_label.text = "This building is already max level."
		return
	var wood_cost := 20 * level
	var stone_cost := 15 * level
	if int(resources.wood) < wood_cost or int(resources.stone) < stone_cost:
		status_label.text = "Upgrade requires %d wood and %d stone." % [wood_cost, stone_cost]
		return
	resources.wood -= wood_cost
	resources.stone -= stone_cost
	entry.level = level + 1
	var old_node: Node3D = entry.node
	var old_position := old_node.position
	remove_child(old_node)
	old_node.queue_free()
	var new_node := _make_building_visual(str(entry.type), int(entry.level))
	new_node.position = old_position
	add_child(new_node)
	entry.node = new_node
	buildings[selected_index] = entry
	status_label.text = "%s upgraded to level %d." % [BUILDINGS[entry.type].title, entry.level]
	_record_objective_progress("upgrade")
	_apply_frontier_order_event("upgrade")
	_update_ui()

func _produce_resources() -> void:
	var wood_rate := 0.0
	var stone_rate := 0.0
	var food_rate := 0.0
	var iron_rate := 0.0
	var gold_rate := 0.0
	var workers_left := population
	employed_workers = 0
	available_jobs = 0
	# Food production is staffed first, followed by basic materials and industry.
	for priority_kind in ["farm", "lumber_camp", "quarry", "iron_mine", "market"]:
		for entry in buildings:
			var kind := str(entry.type)
			if kind != priority_kind:
				continue
			var required_workers := _building_worker_demand(kind)
			available_jobs += required_workers
			var assigned := mini(workers_left, required_workers)
			workers_left -= assigned
			employed_workers += assigned
			var staffing := float(assigned) / float(required_workers)
			var amount := float(entry.level)
			match kind:
				"lumber_camp": wood_rate += amount * 2.0 * staffing
				"quarry": stone_rate += amount * 2.0 * staffing
				"farm": food_rate += amount * 3.0 * staffing
				"iron_mine": iron_rate += amount * staffing
				"market": gold_rate += amount * staffing
	wood_rate *= world_climate.get_modifier("wood") * settlement_council.get_resource_modifier("wood")
	stone_rate *= world_climate.get_modifier("stone") * settlement_council.get_resource_modifier("stone")
	food_rate *= world_climate.get_modifier("food") * settlement_council.get_resource_modifier("food")
	iron_rate *= world_climate.get_modifier("iron") * settlement_council.get_resource_modifier("iron")
	gold_rate *= world_climate.get_modifier("gold") * settlement_council.get_resource_modifier("gold")
	resources.wood += int(round(wood_rate * relic_income_bonus * technology_system.multiplier("wood")))
	resources.stone += int(round(stone_rate * relic_income_bonus * technology_system.multiplier("stone")))
	resources.food += int(round(food_rate * relic_income_bonus * technology_system.multiplier("food")))
	resources.iron += int(round(iron_rate * relic_income_bonus * technology_system.multiplier("iron")))
	resources.gold += int(round(gold_rate * relic_income_bonus * technology_system.multiplier("gold")))
	var food_upkeep_modifier: float = world_climate.get_modifier("upkeep") * settlement_council.get_upkeep_modifier()
	var army_upkeep: int = int(ceil(float(soldiers.size()) * 0.25 * float(technology_system.multiplier("food_upkeep")) * food_upkeep_modifier))
	var citizen_upkeep: int = int(ceil(float(population) / 10.0 * float(technology_system.multiplier("food_upkeep")) * food_upkeep_modifier))
	var total_food_demand := army_upkeep + citizen_upkeep
	if int(resources.food) >= total_food_demand:
		resources.food -= total_food_demand
		starvation_cycles = 0
		settlement_council.add_morale(0.25)
	else:
		resources.food = 0
		settlement_council.add_morale(-4.0)
		settlement_council.add_stability(-2.0)
		settlement_council.add_disease(0.8)
		starvation_cycles += 1
		if starvation_cycles >= 3 and population > 0:
			population -= 1
			starvation_cycles = 0
			status_label.text = "Starvation! One resident has left the settlement."
	if wood_rate > 0.0 or stone_rate > 0.0 or food_rate > 0.0 or iron_rate > 0.0 or gold_rate > 0.0:
		status_label.text = "Production / 5 sec: +%.1f wood, +%.1f stone, +%.1f food, +%.1f iron, +%.1f gold. Workers: %d / %d. Food upkeep: -%d." % [wood_rate, stone_rate, food_rate, iron_rate, gold_rate, employed_workers, available_jobs, total_food_demand]
	_update_ui()


func _trigger_settlement_event() -> void:
	var event_ids := ["caravan", "refugees", "harvest", "mine"]
	pending_settlement_event = event_ids[randi_range(0, event_ids.size() - 1)]
	var event_data: Dictionary = {}
	match pending_settlement_event:
		"caravan":
			event_data = {"title": "MERCHANT CARAVAN", "description": "A guarded caravan offers a quick exchange. Their wagons are loaded with useful supplies.", "a": "Buy supplies • 12 Gold", "b": "Sell timber • 10 Wood"}
		"refugees":
			event_data = {"title": "REFUGEES AT THE GATE", "description": "Families fleeing the wilds ask for shelter. They could strengthen the settlement, but need homes and food.", "a": "Offer shelter • 10 Food", "b": "Politely refuse"}
		"harvest":
			event_data = {"title": "ABUNDANT HARVEST", "description": "Favorable weather has blessed the surrounding fields. Decide how to use the surplus.", "a": "Store grain • +25 Food", "b": "Trade surplus • +5 Gold"}
		"mine":
			event_data = {"title": "COLLAPSE IN THE QUARRY", "description": "Workers report a dangerous collapse in the stone and ore tunnels. The site can be reinforced or carefully scavenged.", "a": "Reinforce • 10 Wood / 8 Stone", "b": "Scavenge • +8 Stone"}
	settlement_event_label.text = "%s\n%s" % [str(event_data.title), str(event_data.description)]
	settlement_event_button_a.text = str(event_data.a)
	settlement_event_button_b.text = str(event_data.b)
	settlement_event_label.visible = true
	settlement_event_button_a.visible = true
	settlement_event_button_b.visible = true
	status_label.text = "A settlement event requires your decision."


func _resolve_settlement_event(choice: int) -> void:
	if pending_settlement_event.is_empty():
		return
	if pending_settlement_event.begins_with("council:"):
		var council_event_id := pending_settlement_event.trim_prefix("council:")
		var council_state := {"resources":resources, "population":population, "housing":_get_housing_capacity(), "soldier_count":soldiers.size()}
		var council_result: Dictionary = settlement_council.resolve_event(council_event_id, choice, council_state)
		if not bool(council_result.get("ok", false)):
			status_label.text = str(council_result.get("message", "Decision failed."))
			return
		population = int(council_state.get("population", population))
		var volunteer_recruits := int(council_result.get("option", {}).get("recruitment", 0))
		for recruit_index in range(volunteer_recruits):
			if soldiers.size() < 32:
				_add_soldier("swordsman")
		pending_settlement_event = ""
		settlement_event_label.visible = false
		settlement_event_button_a.visible = false
		settlement_event_button_b.visible = false
		status_label.text = str(council_result.get("message", "Council decision resolved."))
		_update_council_panel()
		_update_ui()
		return
	var event_id := pending_settlement_event
	pending_settlement_event = ""
	settlement_event_label.visible = false
	settlement_event_button_a.visible = false
	settlement_event_button_b.visible = false
	match event_id:
		"caravan":
			if choice == 0:
				if int(resources.gold) < 12:
					status_label.text = "The caravan departs: you cannot afford its supply offer."
				else:
					resources.gold -= 12
					resources.wood += 22
					resources.stone += 14
					status_label.text = "The caravan trade is complete. Supplies delivered."
			else:
				if int(resources.wood) < 10:
					status_label.text = "You do not have enough timber to trade."
				else:
					resources.wood -= 10
					resources.gold += 15
					status_label.text = "The caravan bought your surplus timber."
		"refugees":
			if choice == 0:
				if population + 3 > _get_housing_capacity() or int(resources.food) < 10:
					status_label.text = "There is not enough housing or food to shelter the refugees."
				else:
					resources.food -= 10
					population += 3
					status_label.text = "Three refugees joined the settlement and its workforce."
			else:
				status_label.text = "The refugees continue toward safer lands."
		"harvest":
			if choice == 0:
				resources.food += 25
				status_label.text = "The harvest stores are full. Food reserves increased."
			else:
				resources.gold += 5
				status_label.text = "The surplus harvest was traded for gold."
		"mine":
			if choice == 0:
				if int(resources.wood) < 10 or int(resources.stone) < 8:
					status_label.text = "Not enough materials to reinforce the damaged tunnels."
				else:
					resources.wood -= 10
					resources.stone -= 8
					resources.iron += 10
					status_label.text = "The mine was reinforced. Ore production can continue."
			else:
				resources.stone += 8
				status_label.text = "Scavengers recovered usable stone from the rubble."
	_update_ui()


func _building_worker_demand(kind: String) -> int:
	match kind:
		"lumber_camp", "quarry", "iron_mine":
			return 3
		"farm":
			return 4
		"market":
			return 2
	return 0


func _get_housing_capacity() -> int:
	var capacity := 8
	for entry in buildings:
		if str(entry.type) == "cottage":
			capacity += 8 * int(entry.level)
	return capacity


func _try_population_growth() -> void:
	if population >= _get_housing_capacity():
		return
	if int(resources.food) < 20:
		return
	resources.food -= 5
	population += 1
	status_label.text = "A new family has settled in the ward. Population: %d." % population
	_update_ui()

func _save_game() -> void:
	var saved_buildings: Array[Dictionary] = []
	for entry in buildings:
		saved_buildings.append({"type": entry.type, "cell_x": entry.cell_x, "cell_y": entry.cell_y, "level": entry.level})
	var saved_wall_hp: Array[float] = []
	for wall_y in range(GRID_SIZE):
		var wall_data: Dictionary = wall_segments.get(wall_y, {})
		saved_wall_hp.append(float(wall_data.get("hp", 0.0)))
	var payload := {"world_climate":world_climate.save_state(), "settlement_council":settlement_council.save_state(), "regional_trade":regional_trade.save_state(), "researched_technologies": technology_system.save_state(), "population": population, "population_growth_timer": population_growth_timer, "starvation_cycles": starvation_cycles, "settlement_event_timer": settlement_event_timer, "resources": resources, "buildings": saved_buildings, "route_seed": route_seed, "gate_hp": gate_hp, "wall_hp": saved_wall_hp, "core_health": core_health, "army": _get_saved_army(), "wave_number": wave_number, "tower_priority": tower_target_priority, "relic_tower_damage": relic_tower_damage, "relic_army_damage": relic_army_damage, "relic_income_bonus": relic_income_bonus, "relic_names": relic_names, "reward_pending": reward_pending, "campaign_objective_index": campaign_objective_index, "campaign_objective_progress": campaign_objective_progress, "frontier_contracts": frontier_contracts.save_state()}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		status_label.text = "Save failed: cannot open save file."
		return
	file.store_string(JSON.stringify(payload))
	file.close()
	status_label.text = "Game saved."

func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		status_label.text = "No save found yet."
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		status_label.text = "Load failed."
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("buildings") or not parsed.has("resources"):
		status_label.text = "Save file is invalid."
		return
	_clear_route_visuals()
	gate_hp = clampf(float(parsed.get("gate_hp", GATE_MAX_HP)), 0.0, GATE_MAX_HP)
	core_health = clampi(int(parsed.get("core_health", 100)), 0, 100)
	_refresh_gate_visual()
	var loaded_wall_hp: Array = parsed.get("wall_hp", [])
	for wall_y in range(GRID_SIZE):
		if wall_y == GATE_GRID_Y - 1 or wall_y == GATE_GRID_Y:
			continue
		var restored_hp := WALL_SEGMENT_MAX_HP
		if wall_y < loaded_wall_hp.size():
			restored_hp = clampf(float(loaded_wall_hp[wall_y]), 0.0, WALL_SEGMENT_MAX_HP)
		_set_wall_segment_hp(wall_y, restored_hp)
	wave_number = int(parsed.get("wave_number", 0))
	technology_system.load_state(parsed.get("researched_technologies", []))
	population = clampi(int(parsed.get("population", 8)), 0, 500)
	population_growth_timer = clampf(float(parsed.get("population_growth_timer", 0.0)), 0.0, 30.0)
	starvation_cycles = clampi(int(parsed.get("starvation_cycles", 0)), 0, 3)
	settlement_event_timer = clampf(float(parsed.get("settlement_event_timer", 0.0)), 0.0, 999999.0)
	world_climate.load_state(parsed.get("world_climate", {}))
	settlement_council.load_state(parsed.get("settlement_council", {}))
	regional_trade.load_state(parsed.get("regional_trade", {}))
	pending_settlement_event = ""
	if settlement_event_label != null:
		settlement_event_label.visible = false
		settlement_event_button_a.visible = false
		settlement_event_button_b.visible = false
	campaign_objective_index = clampi(int(parsed.get("campaign_objective_index", 0)), 0, CAMPAIGN_OBJECTIVES.size())
	campaign_objective_progress = maxi(0, int(parsed.get("campaign_objective_progress", 0)))
	frontier_contracts.load_state(parsed.get("frontier_contracts", {}))
	if campaign_objective_index < CAMPAIGN_OBJECTIVES.size():
		campaign_objective_progress = mini(campaign_objective_progress, int(CAMPAIGN_OBJECTIVES[campaign_objective_index].target))
	else:
		campaign_objective_progress = 0
	tower_target_priority = str(parsed.get("tower_priority", "closest"))
	if tower_priority_option != null:
		var priority_index := ["closest", "strongest", "weakest", "fastest", "siege"].find(tower_target_priority)
		tower_priority_option.select(maxi(0, priority_index))
	relic_tower_damage = float(parsed.get("relic_tower_damage", 1.0))
	relic_army_damage = float(parsed.get("relic_army_damage", 1.0))
	relic_income_bonus = float(parsed.get("relic_income_bonus", 1.0))
	relic_names.clear()
	for relic in parsed.get("relic_names", []):
		relic_names.append(str(relic))
	reward_pending = bool(parsed.get("reward_pending", false))
	if reward_option != null:
		reward_option.visible = reward_pending
		reward_button.visible = reward_pending
	route_seed = int(parsed.get("route_seed", 0))
	if route_seed != 0:
		_generate_random_route_from_seed(route_seed)
	else:
		_generate_random_route()
	for entry in buildings:
		var node: Node3D = entry.node
		remove_child(node)
		node.queue_free()
	buildings.clear()
	placed_cells.clear()
	selected_index = -1
	resources = {"wood": int(parsed.resources.get("wood", 0)), "stone": int(parsed.resources.get("stone", 0)), "gold": int(parsed.resources.get("gold", 0)), "food": int(parsed.resources.get("food", 45)), "iron": int(parsed.resources.get("iron", 0))}
	_clear_soldiers()
	for saved_unit in parsed.get("army", []):
		if typeof(saved_unit) == TYPE_DICTIONARY:
			_add_soldier(str(saved_unit.get("type", "swordsman")), saved_unit)
		else:
			_add_soldier(str(saved_unit))
	for saved in parsed.buildings:
		var kind := str(saved.get("type", ""))
		if not BUILDINGS.has(kind): continue
		var cell := Vector2i(int(saved.get("cell_x", -1)), int(saved.get("cell_y", -1)))
		if not _is_cell_valid_for_type(cell, kind): continue
		var level := clampi(int(saved.get("level", 1)), 1, 3)
		var node := _make_building_visual(kind, level)
		node.position = _cell_center(cell)
		add_child(node)
		var entry := {"type": kind, "cell_x": cell.x, "cell_y": cell.y, "level": level, "node": node}
		placed_cells[cell] = buildings.size()
		buildings.append(entry)
	status_label.text = "Save loaded."
	_update_ui()

func _set_game_speed(value: float) -> void:
	game_speed = clampf(value, 1.0, 5.0)
	if speed_label != null:
		speed_label.text = "×%d" % int(game_speed)

func _sell_selected() -> void:
	if selected_index < 0 or selected_index >= buildings.size():
		status_label.text = "Select a building before selling."
		return
	var entry: Dictionary = buildings[selected_index]
	var kind := str(entry.type)
	var base: Dictionary = BUILDINGS[kind]
	var level := int(entry.level)
	var refund_factor := 0.70
	var refund_wood := int(round(float(base.wood) * refund_factor))
	var refund_stone := int(round(float(base.stone) * refund_factor))
	var refund_gold := int(round(float(base.gold) * refund_factor))
	# Refund part of the upgrade investment as well.
	if level > 1:
		refund_wood += int(round(float(20 * (level - 1)) * refund_factor))
		refund_stone += int(round(float(15 * (level - 1)) * refund_factor))
	resources.wood += refund_wood
	resources.stone += refund_stone
	resources.gold += refund_gold
	var cell := Vector2i(int(entry.cell_x), int(entry.cell_y))
	var node: Node3D = entry.node
	if is_instance_valid(node):
		node.queue_free()
	buildings.remove_at(selected_index)
	placed_cells.erase(cell)
	tower_cooldowns.clear()
	for i in range(buildings.size()):
		var bcell := Vector2i(int(buildings[i].cell_x), int(buildings[i].cell_y))
		placed_cells[bcell] = i
	selected_index = -1
	status_label.text = "Sold %s. Refund: %d wood / %d stone / %d gold." % [base.title, refund_wood, refund_stone, refund_gold]
	_update_ui()

func _apply_frontier_order_event(event_id: String, amount: int = 1) -> void:
	if frontier_contracts == null:
		return
	var result: Dictionary = frontier_contracts.register_event(event_id, amount)
	if result.is_empty():
		return
	if bool(result.get("completed", false)):
		var finished: Dictionary = result.get("order", {})
		var rewards: Dictionary = finished.get("rewards", {})
		var reward_text: Array[String] = []
		for resource_id in ["wood", "stone", "gold", "food", "iron"]:
			var reward_amount := int(rewards.get(resource_id, 0))
			if reward_amount > 0:
				resources[resource_id] = int(resources.get(resource_id, 0)) + reward_amount
				reward_text.append("+%d %s" % [reward_amount, resource_id])
		status_label.text = "Frontier order completed: %s. %s" % [str(finished.get("title", "Order")), ", ".join(reward_text)]
	_update_ui()


func _record_objective_progress(event_name: String, amount: int = 1) -> void:
	if campaign_objective_index >= CAMPAIGN_OBJECTIVES.size() or amount <= 0:
		return
	var objective: Dictionary = CAMPAIGN_OBJECTIVES[campaign_objective_index]
	if str(objective.event) != event_name:
		return
	campaign_objective_progress += amount
	var target := int(objective.target)
	if campaign_objective_progress >= target:
		for resource_name in ["wood", "stone", "gold", "food", "iron"]:
			var reward_amount := int(objective.get(resource_name, 0))
			if reward_amount > 0:
				resources[resource_name] = int(resources.get(resource_name, 0)) + reward_amount
		status_label.text = "Mandate complete: %s. Supplies delivered!" % str(objective.title)
		campaign_objective_index += 1
		campaign_objective_progress = 0
		if campaign_objective_index >= CAMPAIGN_OBJECTIVES.size():
			status_label.text += " The settlement has fulfilled the Warden's first charter."
	_update_ui()


func _update_ui() -> void:
	if ui_label == null: return
	if objective_label != null:
		if campaign_objective_index >= CAMPAIGN_OBJECTIVES.size():
			objective_label.text = "🏆 CHARTER COMPLETE\n" + frontier_contracts.get_summary()
		else:
			var current_objective: Dictionary = CAMPAIGN_OBJECTIVES[campaign_objective_index]
			objective_label.text = "📜 %d/%d  %s  %d/%d\n%s" % [campaign_objective_index + 1, CAMPAIGN_OBJECTIVES.size(), str(current_objective.title), campaign_objective_progress, int(current_objective.target), frontier_contracts.get_summary()]
	ui_label.text = "🪵  %d     🪨  %d     🪙  %d     🍖  %d     ⚙  %d     │     🏘  %d     ⚔  %d" % [resources.wood, resources.stone, resources.gold, resources.food, resources.iron, buildings.size(), soldiers.size()]
	var resource_keys := ["wood", "stone", "gold", "food", "iron"]
	for resource_index in range(min(resource_value_labels.size(), resource_keys.size())):
		resource_value_labels[resource_index].text = str(resources[resource_keys[resource_index]])
	if threat_summary_label != null:
		threat_summary_label.text = "WAVE  %02d  •  KILLS %d\n%s\n%s %s" % [wave_number, battle_kills, "UNDER ATTACK" if not enemies.is_empty() else "FRONT QUIET", world_climate.get_season_icon(), world_climate.get_weather_title()]
	if threat_wall_label != null:
		var wall_current := 0.0
		var wall_capacity := 0.0
		for wall_value in wall_segments.values():
			wall_current += float(wall_value.hp)
			wall_capacity += WALL_SEGMENT_MAX_HP
		threat_wall_label.text = "WALL INTEGRITY   %d / %d" % [int(ceil(wall_current)), int(ceil(wall_capacity))]
		wall_health_bar.max_value = maxf(wall_capacity, 1.0)
		wall_health_bar.value = wall_current
	if threat_gate_label != null:
		threat_gate_label.text = "MAIN GATE   %d / %d" % [int(ceil(gate_hp)), int(GATE_MAX_HP)]
		gate_health_bar.max_value = GATE_MAX_HP
		gate_health_bar.value = gate_hp
		keep_health_bar.value = core_health
	if threat_order_label != null:
		threat_order_label.text = "ENEMY UNITS: %d\nGARRISON: %d / 32\nKEEP: %d / 100\nBREACH TARGET: %d" % [enemies.size(), soldiers.size(), core_health, breach_target_y]
	if technology_status_label != null:
		var selected_technology := ""
		if technology_option != null and technology_option.selected >= 0 and technology_option.selected < technology_option.item_count:
			selected_technology = str(technology_option.get_item_metadata(technology_option.selected))
		var selected_status: String = str(technology_system.get_status(selected_technology)) if not selected_technology.is_empty() else "Choose a research project."
		technology_status_label.text = "📚 %s\n%s\n%s" % [technology_system.get_title(selected_technology), technology_system.get_details(selected_technology), selected_status]
	if trade_status_label != null and regional_trade != null:
		trade_status_label.text = regional_trade.get_trade_report()
	if population_label != null:
		var housing := _get_housing_capacity()
		if hud_population_label != null:
			hud_population_label.text = "%d/%d" % [population, housing]
		population_label.text = "👥 %d/%d   🧑‍🌾 %d/%d   🍖 %d/5s" % [population, housing, employed_workers, available_jobs, int(ceil(float(population) / 10.0))]
	if army_label != null:
		var veteran_count := 0
		var elite_count := 0
		for soldier_data in soldiers:
			var rank := int(soldier_data.get("rank", 0))
			if rank >= 1:
				veteran_count += 1
			if rank >= 3:
				elite_count += 1
		army_label.text = "⚔ %d/32   ★ %d veterans (%d elite)   🍖 %d/5s" % [soldiers.size(), veteran_count, elite_count, int(ceil(float(soldiers.size()) * 0.25))]
	if wave_forecast_label != null:
		wave_forecast_label.text = _get_wave_threat_summary(wave_number + 1) if not wave_active else "ASSAULT IN PROGRESS  •  %d hostiles remain, %d reinforcements queued." % [enemies.size(), wave_spawn_left]
	if combat_label != null:
		combat_label.text = "WAVE %02d   •   %s   •   DAY %d\nKILLS %d   •   STREAK ×%d   •   BEST ×%d" % [wave_number, "UNDER ATTACK" if wave_active or not enemies.is_empty() else "FRONT QUIET", world_climate.day, battle_kills, kill_streak, best_kill_streak]
	_update_council_panel()
	if gate_health_label != null:
		gate_health_label.text = "Main gate: %d / %d HP" % [int(ceil(gate_hp)), int(GATE_MAX_HP)]
	if wall_health_label != null:
		var total_hp := 0.0
		var total_max := 0.0
		for wall_y in wall_segments.keys():
			var wall_data: Dictionary = wall_segments[wall_y]
			total_hp += float(wall_data.hp)
			total_max += WALL_SEGMENT_MAX_HP
		wall_health_label.text = "Wall: %d / %d HP • breach target: %d" % [int(ceil(total_hp)), int(total_max), breach_target_y]
	if castle_health_label != null:
		castle_health_label.text = "Castle Keep: %d / 100 HP" % core_health
	if army_order_label != null:
		army_order_label.text = "SELECTED SQUAD  %d / %d\nRight-click ground to move. Right-click enemies to attack-move." % [selected_soldiers.size(), soldiers.size()]
	if not selected_soldiers.is_empty():
		var valid_selection := 0
		var selected_hp := 0.0
		var selected_max_hp := 0.0
		var selected_types: Dictionary = {}
		var selected_order := "guard"
		for soldier_index in selected_soldiers:
			if soldier_index < 0 or soldier_index >= soldiers.size():
				continue
			var selected_data: Dictionary = soldiers[soldier_index]
			valid_selection += 1
			selected_hp += float(selected_data.get("hp", 0.0))
			selected_max_hp += float(selected_data.get("max_hp", 0.0))
			var selected_type := str(selected_data.get("type", "soldier"))
			selected_types[selected_type] = int(selected_types.get(selected_type, 0)) + 1
			selected_order = str(selected_data.get("order", selected_order))
		var composition_parts: PackedStringArray = PackedStringArray()
		for type_key in selected_types.keys():
			composition_parts.append("%s ×%d" % [str(type_key).capitalize(), int(selected_types[type_key])])
		var hp_percent := 100.0 if selected_max_hp <= 0.0 else selected_hp / selected_max_hp * 100.0
		selection_label.text = "SELECTED SQUAD  •  %d SOLDIERS" % valid_selection
		building_info_label.text = "COMPOSITION\n%s\nHEALTH  %.0f%%  (%d / %d)\nCURRENT ORDER  %s\nRight-click to move or attack-move. Shift-click soldiers to add them.\nBattle relics: %s" % [", ".join(composition_parts), hp_percent, int(selected_hp), int(selected_max_hp), selected_order.replace("_", " ").capitalize(), ", ".join(relic_names) if not relic_names.is_empty() else "none"]
	elif selected_index >= 0 and selected_index < buildings.size():
		var entry: Dictionary = buildings[selected_index]
		selection_label.text = "Selected: %s  •  Level %d/3" % [BUILDINGS[entry.type].title, entry.level]
		if TOWER_STATS.has(str(entry.type)):
			var stats: Dictionary = TOWER_STATS[entry.type]
			var level := int(entry.level)
			var damage := float(stats.damage) * (1.0 + 0.25 * float(level - 1))
			var radius := float(stats.range) + float(level - 1)
			var interval := float(stats.interval) * pow(0.92, float(level - 1))
			building_info_label.text = "%s\nDamage: %.0f\nRange: %.1f m\nFire interval: %.2f sec\nRate: %.2f shots/sec\nApprox. DPS: %.1f\nProjectile speed: %.0f m/s" % [stats.role, damage, radius, interval, 1.0 / interval, damage / interval, stats.projectile_speed]
		else:
			building_info_label.text = "Production structure. Upgrade cost: %d wood / %d stone." % [20 * int(entry.level), 15 * int(entry.level)]
	else:
		selection_label.text = "No building or army selected"
		building_info_label.text = "Select a structure or soldier. Shift-click soldiers to form a group."
	hint_label.text = "WASD: camera  •  Wheel: zoom  •  1–5: tabs\nF1: hide/show panels  •  Right-click: orders"
