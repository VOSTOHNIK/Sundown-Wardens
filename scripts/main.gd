extends Node3D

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
var core_node: Node3D
var projectiles: Array[Dictionary] = []
var building_info_label: Label
var wave_spawn_index := 0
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
var recruit_option: OptionButton
var soldiers: Array[Dictionary] = []
var soldier_cooldowns: Dictionary = {}
const UNIT_DATA := {
	"swordsman": {"title": "Swordsman", "food": 12, "iron": 2, "gold": 8, "hp": 110.0, "damage": 17.0, "range": 3.2, "interval": 0.9, "speed": 0.0},
	"archer": {"title": "Archer", "food": 10, "iron": 1, "gold": 14, "hp": 65.0, "damage": 13.0, "range": 11.0, "interval": 1.15, "speed": 0.0},
	"spearman": {"title": "Spearman", "food": 14, "iron": 3, "gold": 10, "hp": 95.0, "damage": 25.0, "range": 3.8, "interval": 1.3, "speed": 0.0},
	"knight": {"title": "Knight", "food": 20, "iron": 8, "gold": 35, "hp": 190.0, "damage": 38.0, "range": 4.0, "interval": 1.0, "speed": 0.0}
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_world()
	_create_siege_wall()
	_create_camera()
	_create_lighting()
	_create_ui()
	_create_menu()
	_create_ghost()
	_create_core()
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
	wall_segments[grid_y] = {"hp": hp, "node": segment}

func _set_wall_segment_hp(grid_y: int, hp: float) -> void:
	if not wall_segments.has(grid_y):
		return
	var data: Dictionary = wall_segments[grid_y]
	data.hp = clampf(hp, 0.0, WALL_SEGMENT_MAX_HP)
	var node: MeshInstance3D = data.node
	if float(data.hp) <= 0.0:
		if is_instance_valid(node):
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
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.055, 0.09, 0.13)
	sky_mat.sky_horizon_color = Color(0.22, 0.25, 0.22)
	sky_mat.ground_bottom_color = Color(0.035, 0.045, 0.04)
	sky_mat.ground_horizon_color = Color(0.17, 0.19, 0.17)
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.61, 0.58)
	environment.ambient_light_energy = 0.55
	world_env.environment = environment
	add_child(world_env)

func _create_ui() -> void:
	var layer := CanvasLayer.new()
	hud_layer = layer
	layer.layer = 5
	add_child(layer)

	# Compact strategy-game resource bar.
	var resource_panel := PanelContainer.new()
	resource_panel.anchor_left = 0.5
	resource_panel.anchor_right = 0.5
	resource_panel.offset_left = -390
	resource_panel.offset_right = 390
	resource_panel.offset_top = 12
	resource_panel.offset_bottom = 82
	layer.add_child(resource_panel)
	var resource_margin := MarginContainer.new()
	resource_margin.add_theme_constant_override("margin_left", 12)
	resource_margin.add_theme_constant_override("margin_right", 12)
	resource_margin.add_theme_constant_override("margin_top", 6)
	resource_margin.add_theme_constant_override("margin_bottom", 6)
	resource_panel.add_child(resource_margin)
	ui_label = Label.new()
	ui_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui_label.add_theme_font_size_override("font_size", 15)
	resource_margin.add_child(ui_label)

	# Left-side command dock with contextual dropdowns.
	var dock := PanelContainer.new()
	dock.position = Vector2(16, 96)
	dock.custom_minimum_size = Vector2(340, 0)
	dock.size = Vector2(340, 640)
	layer.add_child(dock)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 620)
	dock.add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)

	var construction_heading := Label.new()
	construction_heading.text = "BUILD MENU"
	construction_heading.add_theme_font_size_override("font_size", 16)
	column.add_child(construction_heading)
	var category_label := Label.new()
	category_label.text = "Building category"
	column.add_child(category_label)
	build_category_option = OptionButton.new()
	build_category_option.add_item("Defenses & Towers", 0)
	build_category_option.add_item("Economy & Industry", 1)
	build_category_option.add_item("Military", 2)
	build_category_option.add_item("Traps & Obstacles", 3)
	build_category_option.item_selected.connect(_on_build_category_selected)
	column.add_child(build_category_option)
	build_option = OptionButton.new()
	build_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_option.item_selected.connect(_on_build_option_selected)
	column.add_child(build_option)
	var build_hint := Label.new()
	build_hint.text = "Choose a category and structure, then click the map to place it. Esc cancels."
	build_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_hint.add_theme_font_size_override("font_size", 12)
	column.add_child(build_hint)
	_on_build_category_selected(0)

	var separator := HSeparator.new()
	column.add_child(separator)
	selection_label = Label.new()
	selection_label.text = "No building selected"
	column.add_child(selection_label)
	building_info_label = Label.new()
	building_info_label.text = "Select a structure on the map to inspect it."
	building_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_info_label.add_theme_font_size_override("font_size", 12)
	column.add_child(building_info_label)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	var upgrade_button := Button.new()
	upgrade_button.text = "Upgrade"
	upgrade_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_button.pressed.connect(_upgrade_selected)
	actions.add_child(upgrade_button)
	var sell_button := Button.new()
	sell_button.text = "Sell"
	sell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_button.pressed.connect(_sell_selected)
	actions.add_child(sell_button)
	var cancel_button := Button.new()
	cancel_button.text = "Cancel"
	cancel_button.pressed.connect(_cancel_build)
	actions.add_child(cancel_button)

	column.add_child(HSeparator.new())
	var army_heading := Label.new()
	army_heading.text = "RECRUITMENT"
	army_heading.add_theme_font_size_override("font_size", 16)
	column.add_child(army_heading)
	army_label = Label.new()
	army_label.text = "Garrison: 0 / 24"
	column.add_child(army_label)
	recruit_option = OptionButton.new()
	recruit_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for unit_key in UNIT_DATA.keys():
		var unit_cost: Dictionary = UNIT_DATA[unit_key]
		recruit_option.add_item("%s  •  %d Food / %d Iron / %d Gold" % [unit_cost.title, unit_cost.food, unit_cost.iron, unit_cost.gold])
		recruit_option.set_item_metadata(recruit_option.item_count - 1, str(unit_key))
	column.add_child(recruit_option)
	var recruit_button := Button.new()
	recruit_button.text = "Recruit selected unit"
	recruit_button.pressed.connect(_recruit_selected_unit)
	column.add_child(recruit_button)

	column.add_child(HSeparator.new())
	var campaign_heading := Label.new()
	campaign_heading.text = "SIEGE COMMAND"
	campaign_heading.add_theme_font_size_override("font_size", 16)
	column.add_child(campaign_heading)
	combat_label = Label.new()
	column.add_child(combat_label)
	var wave_button := Button.new()
	wave_button.text = "Start next wave"
	wave_button.pressed.connect(_start_wave)
	column.add_child(wave_button)
	gate_health_label = Label.new()
	column.add_child(gate_health_label)
	var repair_gate_button := Button.new()
	repair_gate_button.text = "Repair main gate  •  30 Wood / 25 Stone"
	repair_gate_button.pressed.connect(_repair_gate)
	column.add_child(repair_gate_button)
	wall_health_label = Label.new()
	column.add_child(wall_health_label)
	var repair_wall_button := Button.new()
	repair_wall_button.text = "Repair wall  •  8 Wood / 12 Stone"
	repair_wall_button.pressed.connect(_repair_wall)
	column.add_child(repair_wall_button)
	castle_health_label = Label.new()
	column.add_child(castle_health_label)

	column.add_child(HSeparator.new())
	var management_row := HBoxContainer.new()
	column.add_child(management_row)
	var save_button := Button.new()
	save_button.text = "Save"
	save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_button.pressed.connect(_save_game)
	management_row.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "Load"
	load_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load_button.pressed.connect(_load_game)
	management_row.add_child(load_button)
	var speed_row := HBoxContainer.new()
	column.add_child(speed_row)
	var speed_caption := Label.new()
	speed_caption.text = "Speed"
	speed_row.add_child(speed_caption)
	for speed_value in [1.0, 2.0, 3.0, 4.0, 5.0]:
		var speed_button := Button.new()
		speed_button.text = "x%d" % int(speed_value)
		speed_button.pressed.connect(_set_game_speed.bind(speed_value))
		speed_row.add_child(speed_button)
	speed_label = Label.new()
	speed_row.add_child(speed_label)
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)
	hint_label = Label.new()
	hint_label.text = "WASD / arrows: move • Mouse wheel: zoom\nClick: place or select • Esc: cancel"
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.add_theme_font_size_override("font_size", 11)
	column.add_child(hint_label)

	var footer := Label.new()
	footer.text = "SUNDOWN WARDENS  •  PROTOTYPE 1.3"
	footer.anchor_top = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_left = 16
	footer.offset_top = -28
	footer.offset_bottom = -8
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(0.75, 0.79, 0.72))
	layer.add_child(footer)

func _on_build_category_selected(index: int) -> void:
	if build_option == null:
		return
	build_option.clear()
	var categories := [
		[["watchtower", "Watchtower"], ["archer_tower", "Archer Tower"], ["ballista_tower", "Ballista"], ["wall", "Outer Barricade"]],
		[["lumber_camp", "Lumber Camp"], ["quarry", "Quarry"], ["farm", "Farm"], ["iron_mine", "Iron Mine"], ["market", "Market"]],
		[["barracks", "Barracks"]],
		[["spike_trap", "Spike Trap"], ["tar_pit", "Tar Pit"]]
	]
	if index < 0 or index >= categories.size():
		return
	for item in categories[index]:
		var key: String = item[0]
		var data: Dictionary = BUILDINGS[key]
		build_option.add_item("%s  •  %d Wood / %d Stone" % [item[1], data.wood, data.stone])
		build_option.set_item_metadata(build_option.item_count - 1, key)

func _on_build_option_selected(index: int) -> void:
	if index < 0 or index >= build_option.item_count:
		return
	_select_building(str(build_option.get_item_metadata(index)))

func _recruit_selected_unit() -> void:
	if recruit_option == null or recruit_option.item_count == 0:
		return
	_recruit_unit(str(recruit_option.get_item_metadata(recruit_option.selected)))

func _update_ui() -> void:
	if ui_label == null: return
	ui_label.text = "🪵 %d     🪨 %d     🪙 %d     🌾 %d     ⚒ %d     |     Buildings %d   Army %d   Enemies %d" % [resources.wood, resources.stone, resources.gold, resources.food, resources.iron, buildings.size(), soldiers.size(), enemies.size()]
	if army_label != null:
		army_label.text = "Garrison: %d / 24 soldiers   •   Upkeep: %d Food / 5 sec" % [soldiers.size(), int(ceil(float(soldiers.size()) * 0.25))]
	if combat_label != null:
		combat_label.text = "Wave %d • Core: %d HP" % [wave_number, core_health]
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
	if selected_index >= 0 and selected_index < buildings.size():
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
		selection_label.text = "No building selected"
		building_info_label.text = "Select a tower to inspect damage, range, fire rate and DPS."
	hint_label.text = "WASD / arrows: move • Wheel: zoom\nClick: place/select • Esc: cancel\nSelect a tower to view its stats. Towers fire visible projectiles."
