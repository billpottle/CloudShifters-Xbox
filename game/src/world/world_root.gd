extends Node3D

signal world_state_changed(attacked: bool)
signal message_requested(message: String)
signal region_changed(region_name: String)
signal shop_requested

const SOURCE_LAYOUT_ORIGIN := Vector3(30.0, 9.0, 30.0)
const SOURCE_LAYOUT_SCALE := 1.1
const WORLD_SPAN_SCALE := 1.8
const TIBERIUS_ENTRY := Vector3(260, 2.5, 72)
const TIBERIUS_CHECKPOINT := Vector3(260, 2.5, 47)
const PROP_FACTORY := preload("res://src/world/prop_factory.gd")
const TERRAIN_FACTORY := preload("res://src/world/terrain_factory.gd")
const WORLD_VISUAL_FACTORY := preload("res://src/world/world_visual_factory.gd")
const QUEST_NPC_SCENE := preload("res://src/interaction/quest_npc.tscn")
const ENEMY_SCENE := preload("res://src/combat/enemy.tscn")
const GREGOR_SCENE := preload("res://src/combat/gregor.tscn")
const SCHOOL_INSTRUCTOR_SCENE := preload("res://src/interaction/school_instructor.tscn")
const SCHOOL_RAT_SCENE := preload("res://src/combat/school_rat.tscn")
const BADGE_STATION_SCENE := preload("res://src/interaction/badge_station.tscn")
const CHALLENGE_TOKEN_SCENE := preload("res://src/interaction/challenge_token.tscn")
const FINAL_SCHOOL_DOOR_SCENE := preload("res://src/interaction/final_school_door.tscn")
const INS_KADE_SCENE := preload("res://src/combat/ins_kade.tscn")
const RETURN_PORTAL_SCENE := preload("res://src/interaction/return_portal.tscn")
const TAL_SCENE := preload("res://src/interaction/tal_npc.tscn")
const GUR_SCENE := preload("res://src/companion/gur.tscn")
const CYPHER_SCENE := preload("res://src/combat/cypher.tscn")
const TIBERIUS_PORTAL_SCENE := preload("res://src/interaction/tiberius_portal.tscn")
const TIBERIUS_KEY_SCENE := preload("res://src/interaction/tiberius_key.tscn")
const TIBERIUS_DOOR_SCENE := preload("res://src/interaction/tiberius_door.tscn")
const SENTRY_EYE_SCENE := preload("res://src/interaction/sentry_eye.tscn")
const TIBERIUS_SCENE := preload("res://src/combat/tiberius.tscn")
const SHOPKEEPER_SCRIPT := preload("res://src/interaction/shopkeeper.gd")
const CLOUD_WHEEL_PICKUP_SCRIPT := preload("res://src/interaction/cloud_wheel_pickup.gd")
const CLOUD_WHEEL_SWITCH_SCRIPT := preload("res://src/interaction/cloud_wheel_switch.gd")
const BADGE_CENTERS := {
	"acorn_badge": Vector3(-34, 0, -64),
	"wrath_egg_badge": Vector3(34, 0, -64),
	"monster_badge": Vector3(-46, 0, -106),
	"cave_badge": Vector3(46, 0, -106),
	"tower_badge": Vector3(-42, 0, -150),
	"path_badge": Vector3(42, 0, -150),
	"fire_ball_badge": Vector3(0, 0, -181),
}
const CLOUD_WHEEL_CENTER := Vector3(34, 0, -82)
const CLOUD_WHEEL_STAGE_FLAGS: Array[StringName] = [
	&"cloud_wheel_gale_key",
	&"cloud_wheel_gale_switch",
	&"cloud_wheel_storm_key",
	&"cloud_wheel_storm_switch",
	&"cloud_wheel_complete",
]

var current_region_name := "Glade"
var base_region: Node3D
var attacked_overlay: Node3D
var recovered_layout: Node3D
var ground_material: StandardMaterial3D
var school_gate: Node3D
var school_gate_label: Label3D
var school_boundary_barrier: StaticBody3D
var gregor: Node3D
var school_rats: Array[Node] = []
var spawned_badge_challenges: Dictionary = {}
var ins_kade: Node3D
var attacked_act: Node3D
var cypher: Node3D
var village_invaders: Array[Node] = []
var prop_factory = PROP_FACTORY.new()
var terrain_factory = TERRAIN_FACTORY.new()
var world_visual_factory = WORLD_VISUAL_FACTORY.new()
var tiberius_region: Node3D
var tiberius_portal: Node3D
var tiberius_door: Node3D
var tiberius: Node3D
var world_environment: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var cloud_wheel_visual: Node3D
var cloud_wheel_gale_gate: Node3D
var cloud_wheel_vault_gate: Node3D
var cloud_wheel_fall_reset_cooldown := 0.0


func _ready() -> void:
	_build_environment()
	base_region = Node3D.new()
	base_region.name = "GladeBase"
	add_child(base_region)
	attacked_overlay = Node3D.new()
	attacked_overlay.name = "GladeAttackedOverlay"
	add_child(attacked_overlay)
	recovered_layout = Node3D.new()
	recovered_layout.name = "RecoveredAssemblyLayout"
	recovered_layout.visible = false
	add_child(recovered_layout)
	_build_glade_base()
	_build_recovered_assembly_layout()
	_build_gameplay_slice()
	_build_school_region()
	_build_attacked_overlay()
	_build_tiberius_region()
	_apply_story_state(GameState.get_story_flag("glade_attacked"))
	_apply_school_gate_state(GameState.get_story_flag(&"gregor_defeated"))
	if GameState.get_story_flag(&"glade_attacked"):
		_ensure_attacked_act()
		current_region_name = "Glade Attacked"
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	GameState.quest_changed.connect(_on_quest_changed)


func _process(delta: float) -> void:
	if is_instance_valid(cloud_wheel_visual):
		cloud_wheel_visual.rotation.z += delta * 0.16
	cloud_wheel_fall_reset_cooldown = maxf(0.0, cloud_wheel_fall_reset_cooldown - delta)
	_check_cloud_wheel_fall()


func toggle_glade_state() -> void:
	GameState.toggle_story_flag("glade_attacked")


func toggle_recovered_layout() -> bool:
	recovered_layout.visible = not recovered_layout.visible
	return recovered_layout.visible


func authored_to_world(position_value: Vector3) -> Vector3:
	return _world_position(position_value)


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"glade_attacked":
		_apply_story_state(value)
	elif flag_name == &"gregor_defeated":
		_apply_school_gate_state(value)
	elif flag_name == &"cypher_defeated" and value:
		_spawn_tiberius_portal()
	elif flag_name == &"tiberius_door_open" and value:
		_spawn_tiberius()
	elif String(flag_name).begins_with("cloud_wheel_"):
		_update_cloud_wheel_gates()


func _on_quest_changed(quest_id: StringName, state: String) -> void:
	if quest_id == &"clear_school_road" and state == "active":
		_spawn_gregor()
	elif quest_id == &"rat_badge" and state == "active":
		_spawn_school_rats()
	elif state == "active" and String(quest_id) in BADGE_CENTERS:
		_spawn_badge_challenge(quest_id)
	elif quest_id == &"village_defense" and state == "active":
		_spawn_village_invaders()
	elif quest_id == &"defeat_cypher" and state == "active":
		_spawn_cypher()
	elif quest_id == &"defeat_tiberius" and state == "active":
		_spawn_tiberius()


func _apply_story_state(attacked: bool) -> void:
	attacked_overlay.visible = attacked
	ground_material.albedo_color = (
		Color(0.14, 0.2, 0.1) if attacked else Color(0.58, 0.78, 0.48)
	)
	world_state_changed.emit(attacked)


func _build_environment() -> void:
	var environment := Environment.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.012, 0.14, 0.46)
	sky_material.sky_horizon_color = Color(0.3, 0.74, 0.97)
	sky_material.ground_bottom_color = Color(0.075, 0.13, 0.18)
	sky_material.ground_horizon_color = Color(0.5, 0.69, 0.72)
	sky_material.sky_curve = 0.3
	sky_material.ground_curve = 0.14
	sky_material.sun_angle_max = 12.0
	sky_material.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.background_energy_multiplier = 0.72
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.46, 0.62, 0.8)
	environment.ambient_light_energy = 0.7
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 0.98
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.08
	environment.ssao_enabled = true
	environment.ssao_radius = 1.45
	environment.ssao_intensity = 1.25
	environment.ssao_power = 1.05
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.12
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.7, 0.82, 0.9)
	environment.fog_light_energy = 0.55
	environment.fog_density = 0.0008
	environment.fog_sky_affect = 0.34
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.77)
	sun.light_energy = 1.18
	sun.light_angular_distance = 1.05
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.58
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)

	var sky_fill := DirectionalLight3D.new()
	sky_fill.rotation_degrees = Vector3(-28.0, 144.0, 0.0)
	sky_fill.light_color = Color(0.35, 0.55, 0.82)
	sky_fill.light_energy = 0.32
	sky_fill.shadow_enabled = false
	add_child(sky_fill)


func _build_glade_base() -> void:
	ground_material = _material(
		Color(0.58, 0.78, 0.48),
		"res://assets/textures/glade_meadow_painted_v1.png",
		0.05
	)
	terrain_factory.create_heightfield(
		base_region,
		"GladeSculptedTerrain",
		_world_position(Vector3(0, 0, -70)),
		Vector2(190 * WORLD_SPAN_SCALE, 350 * WORLD_SPAN_SCALE),
		Vector2i(56, 96),
		ground_material,
		_glade_height,
		true
	)
	var glade_hills := [
		["WestVillageHill", Vector3(-34, 0, 17), Vector2(16, 21), 2.4, 0.4],
		["EastVillageHill", Vector3(43, 0, -5), Vector2(17, 24), 2.8, 1.1],
		["WestSchoolHill", Vector3(-48, 0, -31), Vector2(21, 28), 3.6, 2.0],
		["EastSchoolHill", Vector3(52, 0, -36), Vector2(22, 30), 3.9, 2.8],
	]
	for hill in glade_hills:
		_create_mound(
			base_region,
			str(hill[0]),
			hill[1],
			hill[2],
			float(hill[3]),
			ground_material,
			float(hill[4])
		)

	var path_material := _material(
		Color(0.67, 0.42, 0.18), "res://assets/textures/glade_path.png", 0.09
	)
	var path_shoulder_material := _material(
		Color(0.34, 0.37, 0.12), "res://assets/textures/glade_path.png", 0.075
	)
	var village_path_points := _authored_curve([
		Vector3(-1.5, 0.055, 25), Vector3(1.5, 0.055, 16), Vector3(-1.0, 0.055, 5),
		Vector3(2.2, 0.055, -7), Vector3(-1.4, 0.055, -20), Vector3(0, 0.055, -35),
		Vector3(0, 0.055, -55),
	])
	terrain_factory.create_path_ribbon(
		base_region,
		"VillagePathShoulder",
		village_path_points,
		7.15 * WORLD_SPAN_SCALE,
		path_shoulder_material,
		8,
		0.13
	)
	var village_path_surface := village_path_points.duplicate()
	for index in range(village_path_surface.size()):
		var path_point: Vector3 = village_path_surface[index]
		path_point.y += 0.018
		village_path_surface[index] = path_point
	terrain_factory.create_path_ribbon(
		base_region,
		"VillagePath",
		village_path_surface,
		6.05 * WORLD_SPAN_SCALE,
		path_material,
		8,
		0.135
	)

	var stone := _material(
		Color(0.72, 0.78, 0.86), "res://assets/textures/castle_stone.png", 0.24
	)
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -18.0 + float(index) * 7.0
		prop_factory.create_house(
			base_region,
			"House_%02d" % index,
			_world_position(Vector3(side * 11.0, 0, z)),
			1.08 + float(index % 3) * 0.08
		)

	_create_box(base_region, "SchoolLeftGatehouse", Vector3(-7, 1.5, -31), Vector3(6, 3, 8), stone)
	_create_box(base_region, "SchoolRightGatehouse", Vector3(7, 1.5, -31), Vector3(6, 3, 8), stone)
	prop_factory.create_school_tower(
		base_region, "SchoolTower", _world_position(Vector3(0, 0, -61)), 1.0
	)
	terrain_factory.create_heightfield(
		base_region,
		"ForestRise",
		_world_position(Vector3(24, 0, 8)),
		Vector2(44 * WORLD_SPAN_SCALE, 58 * WORLD_SPAN_SCALE),
		Vector2i(24, 30),
		ground_material,
		_forest_mound_height,
		true
	)
	var forest_trail_points := PackedVector3Array()
	for trail_point in [
		Vector3(7, 0, 13),
		Vector3(14, 0, 13),
		Vector3(21, 0, 10),
		Vector3(28, 0, 6),
		Vector3(35, 0, 1),
		Vector3(43, 0, -5),
	]:
		var grounded_point: Vector3 = trail_point
		grounded_point.y = glade_surface_height(trail_point) + 0.09
		forest_trail_points.append(_world_position(grounded_point))
	terrain_factory.create_path_ribbon(
		base_region,
		"ForestTrail",
		forest_trail_points,
		4.6 * WORLD_SPAN_SCALE,
		path_material,
		7,
		0.14
	)
	var cloudwalk_points := [
		Vector3(-38.0, 0.1, -3.2),
		Vector3(-35.5, 0.75, -3.7),
		Vector3(-33.0, 1.4, -4.15),
		Vector3(-30.5, 2.05, -4.55),
		Vector3(-28.0, 2.65, -4.8),
		Vector3(-25.5, 3.05, -5.0),
		Vector3(-23.0, 3.35, -5.1),
		Vector3(-20.5, 2.75, -5.0),
		Vector3(-18.0, 2.0, -4.75),
		Vector3(-15.5, 1.25, -4.35),
		Vector3(-13.0, 0.45, -3.8),
	]
	for index in range(cloudwalk_points.size()):
		prop_factory.create_cloud(
			base_region,
			"GladeCloudwalk_%02d" % index,
			_world_position(cloudwalk_points[index]),
			0.92 if index < 5 else 0.86
		)
	world_visual_factory.create_ambient_motes(
		base_region,
		"CloudwalkMist",
		_world_position(Vector3(-25.5, 2.45, -4.6)),
		Vector3(24.0, 2.4, 5.0),
		82,
		Color(0.7, 0.9, 1.0, 0.38),
		0.11,
		0.16
	)
	for index in range(18):
		var angle := float(index) * 1.83
		var radius := 48.0 if index == 0 else 30.0 + float(index % 5) * 5.5
		prop_factory.create_tree(
			base_region,
			"GladeTree_%02d" % index,
			_world_position(Vector3(cos(angle) * radius, 0, sin(angle) * radius - 8)),
			0.75 + float(index % 4) * 0.1
		)
	for index in range(14):
		prop_factory.create_rock(
			base_region,
			"GladeRock_%02d" % index,
			_world_position(Vector3(-38 + (index * 13) % 76, 0, -32 + (index * 17) % 62)),
			0.55 + float(index % 3) * 0.18
		)
	_build_glade_visual_layers()
	_build_glade_landmarks()

	_create_label(base_region, "GLADE", Vector3(0, 5.5, 9), Color(0.85, 1.0, 0.82))
	_create_label(base_region, "SCHOOL", Vector3(0, 11.5, -34), Color(0.9, 0.94, 1.0))
	_create_label(base_region, "FOREST", Vector3(24, 6.0, 8), Color(0.78, 0.94, 0.7))


func _build_glade_visual_layers() -> void:
	world_visual_factory.create_cloud_layer(
		base_region,
		"GladeSkyClouds",
		[
			[_world_position(Vector3(-72, 34, -66)), 1.65, 0.92],
			[_world_position(Vector3(-24, 44, -118)), 2.05, 0.82],
			[_world_position(Vector3(44, 31, -83)), 1.4, 0.88],
			[_world_position(Vector3(79, 48, -142)), 2.25, 0.75],
			[_world_position(Vector3(-92, 51, -168)), 2.35, 0.68],
			[_world_position(Vector3(18, 58, -202)), 2.7, 0.62],
			[_world_position(Vector3(96, 38, -33)), 1.75, 0.78],
		],
		Color(1.0, 0.96, 0.9, 0.92)
	)
	world_visual_factory.create_grass_field(
		base_region,
		"WestGladeMeadowGrass",
		_world_position(Vector3(-39, 0.08, -58)),
		Vector2(33 * WORLD_SPAN_SCALE, 92 * WORLD_SPAN_SCALE),
		780,
		7319,
		Color(0.24, 0.53, 0.12)
	)
	world_visual_factory.create_grass_field(
		base_region,
		"EastGladeMeadowGrass",
		_world_position(Vector3(39, 0.08, -58)),
		Vector2(33 * WORLD_SPAN_SCALE, 92 * WORLD_SPAN_SCALE),
		780,
		9221,
		Color(0.29, 0.6, 0.14)
	)
	world_visual_factory.create_wildflower_field(
		base_region,
		"WestGladeWildflowers",
		_world_position(Vector3(-14, 0.13, -7)),
		Vector2(9 * WORLD_SPAN_SCALE, 31 * WORLD_SPAN_SCALE),
		520,
		10517,
		Color(0.92, 1.0, 0.9)
	)
	world_visual_factory.create_wildflower_field(
		base_region,
		"EastGladeWildflowers",
		_world_position(Vector3(14, 0.13, -7)),
		Vector2(9 * WORLD_SPAN_SCALE, 31 * WORLD_SPAN_SCALE),
		520,
		12539,
		Color(1.0, 0.36, 0.3)
	)
	var pond_center := _world_position(Vector3(-34, 0.16, -10))
	world_visual_factory.create_water(
		base_region,
		"GladeReflectingPond",
		pond_center,
		Vector2(18 * WORLD_SPAN_SCALE, 13 * WORLD_SPAN_SCALE),
		Color(0.025, 0.19, 0.3),
		Color(0.11, 0.68, 0.66)
	)
	for index in range(18):
		var angle := TAU * float(index) / 18.0
		var shoreline := Vector3(
			cos(angle) * 10.0 * WORLD_SPAN_SCALE,
			0.0,
			sin(angle) * 7.4 * WORLD_SPAN_SCALE
		)
		prop_factory.create_rock(
			base_region,
			"PondStone_%02d" % index,
			pond_center + shoreline,
			0.45 + float(index % 4) * 0.08
		)
	world_visual_factory.create_ambient_motes(
		base_region,
		"GladeFireflies",
		_world_position(Vector3(0, 2.2, -32)),
		Vector3(88, 2.6, 150),
		115,
		Color(0.92, 1.0, 0.48, 0.72),
		0.22,
		0.095
	)


func _build_glade_landmarks() -> void:
	world_visual_factory.create_cloud_sea(
		base_region,
		"CloudlandsLowerSea",
		_world_position(Vector3(0, -9.5, -88)),
		Vector2(680, 980)
	)
	world_visual_factory.create_rainbow_arc(
		base_region,
		"WesternRainbow",
		_world_position(Vector3(-62, -3.0, -82)),
		31.0,
		0.08
	)
	world_visual_factory.create_rainbow_arc(
		base_region,
		"AcademyRainbow",
		_world_position(Vector3(74, -4.0, -176)),
		38.0,
		-0.12
	)
	world_visual_factory.create_sky_beacon(
		base_region,
		"AcademySkyBeacon",
		_world_position(Vector3(0, 0.0, -214)),
		138.0
	)

	prop_factory.create_stone_arch(
		base_region,
		"GladeRoadArch",
		_glade_grounded_position(Vector3(0, 0, -30.5), 0.0),
		1.25
	)
	for side in [-1.0, 1.0]:
		for index in range(3):
			var hedge := prop_factory.create_hedge(
				base_region,
				"SchoolRoadHedge_%s_%02d" % ["L" if side < 0 else "R", index],
				_glade_grounded_position(
					Vector3(side * 6.25, 0, -17.0 - float(index) * 4.0), 0.0
				),
				1.08
			)
			hedge.rotation.y = PI * 0.5

	var ancient_tree_definitions := [
		[Vector3(-31, 0, 20), 1.08, 0.2],
		[Vector3(-29, 0, -2), 1.22, -0.35],
		[Vector3(-43, 0, -18), 1.04, 0.7],
		[Vector3(27, 0, 20), 1.2, -0.42],
		[Vector3(36, 0, 10), 1.34, 0.48],
		[Vector3(43, 0, -5), 1.16, -0.7],
		[Vector3(29, 0, -17), 1.26, 0.3],
		[Vector3(48, 0, -31), 1.12, -0.18],
		[Vector3(-47, 0, -36), 1.08, 0.54],
	]
	for index in range(ancient_tree_definitions.size()):
		var definition: Array = ancient_tree_definitions[index]
		var authored_position: Vector3 = definition[0]
		var tree := prop_factory.create_ancient_tree(
			base_region,
			"AncientGladeTree_%02d" % index,
			_glade_grounded_position(authored_position, -0.08),
			float(definition[1])
		)
		tree.rotation.y = float(definition[2])

	var forest_flower_centers := [
		Vector3(16, 0, 20),
		Vector3(22, 0, 4),
		Vector3(31, 0, 11),
		Vector3(40, 0, -8),
	]
	for index in range(forest_flower_centers.size()):
		var flower_center: Vector3 = forest_flower_centers[index]
		flower_center.y = glade_surface_height(flower_center) + 0.12
		world_visual_factory.create_wildflower_field(
			base_region,
			"ForestWhiteFlowers_%02d" % index,
			_world_position(flower_center),
			Vector2(4.0 * WORLD_SPAN_SCALE, 4.2 * WORLD_SPAN_SCALE),
			190,
			31019 + index * 719,
			Color(0.9, 1.0, 0.86) if index % 2 == 0 else Color(1.0, 0.24, 0.18)
		)
		world_visual_factory.create_grass_field(
			base_region,
			"ForestGroundCover_%02d" % index,
			_world_position(flower_center + Vector3(0, -0.035, 0)),
			Vector2(5.5 * WORLD_SPAN_SCALE, 5.8 * WORLD_SPAN_SCALE),
			320,
			35027 + index * 887,
			Color(0.13, 0.4, 0.065)
		)

	var young_tree_definitions := [
		[Vector3(12, 0, 20), 1.2],
		[Vector3(18, 0, 1), 1.3],
		[Vector3(24, 0, 18), 1.42],
		[Vector3(29, 0, -4), 1.18],
		[Vector3(35, 0, 14), 1.38],
		[Vector3(42, 0, 4), 1.28],
		[Vector3(48, 0, -12), 1.34],
	]
	for index in range(young_tree_definitions.size()):
		var tree_definition: Array = young_tree_definitions[index]
		var young_position: Vector3 = tree_definition[0]
		var young_tree := prop_factory.create_tree(
			base_region,
			"ForestCanopyTree_%02d" % index,
			_glade_grounded_position(young_position, -0.04),
			float(tree_definition[1])
		)
		young_tree.rotation.y = float(index) * 1.37

	for log_definition in [
		[Vector3(17, 0, 15), 0.35],
		[Vector3(34, 0, 1), -0.58],
		[Vector3(23, 0, -16), 0.82],
		[Vector3(-38, 0, -12), -0.28],
	]:
		var log_position: Vector3 = log_definition[0]
		var log := prop_factory.create_fallen_log(
			base_region,
			"ForestFall_%s" % str(log_position),
			_glade_grounded_position(log_position, 0.0),
			0.9
		)
		log.rotation.y = float(log_definition[1])

	var forest_campfire := prop_factory.create_campfire(
		base_region,
		"ForestCampfire",
		_glade_grounded_position(Vector3(27.0, 0, 7.5), 0.02),
		0.88
	)
	forest_campfire.rotation.y = -0.34

	var waterfall_stone := _material(
		Color(0.22, 0.3, 0.32), "res://assets/textures/castle_stone.png", 0.24
	)
	_create_box(
		base_region,
		"PondWaterfallLedge",
		Vector3(-34, 1.65, -17.2),
		Vector3(10.5, 3.3, 2.6),
		waterfall_stone,
		true
	)
	for index in range(9):
		prop_factory.create_rock(
			base_region,
			"WaterfallRock_%02d" % index,
			_world_position(Vector3(-43.0 + float(index) * 2.2, 0.0, -16.1 - float(index % 2) * 1.7)),
			0.72 + float(index % 3) * 0.15
		)


func _build_recovered_assembly_layout() -> void:
	var path := "res://data/runtime/recovered_layouts.json"
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return
	var manifest = JSON.parse_string(file.get_as_text())
	if not manifest is Dictionary:
		return
	var glade: Dictionary = {}
	for region in manifest.get("source_regions", []):
		if region is Dictionary and region.get("source_file", "") == "182738051.lvl":
			glade = region
			break
	if glade.is_empty():
		return

	var anchor_heights := {}
	var visible_count := 0
	for anchor in glade.get("assembly_anchors", []):
		if not anchor is Dictionary:
			continue
		var source_values: Array = anchor.get("position", [])
		if source_values.size() != 3:
			continue
		var source_position := Vector3(
			float(source_values[0]), float(source_values[1]), float(source_values[2])
		)
		anchor_heights[int(anchor.get("object_index", -1))] = source_position.y
		var recovered_position := (source_position - SOURCE_LAYOUT_ORIGIN) * SOURCE_LAYOUT_SCALE
		if Vector2(recovered_position.x, recovered_position.z).length() > 125.0:
			continue
		visible_count += 1

	var resolved_count := 0
	for placement in glade.get("resolved_placements", []):
		if not placement is Dictionary:
			continue
		var source_values: Array = placement.get("position", [])
		if source_values.size() != 3:
			continue
		var source_position := Vector3(
			float(source_values[0]), float(source_values[1]), float(source_values[2])
		)
		var recovered_position := (source_position - SOURCE_LAYOUT_ORIGIN) * SOURCE_LAYOUT_SCALE
		if Vector2(recovered_position.x, recovered_position.z).length() > 125.0:
			continue
		var source_url := str(placement.get("source_url", "")).to_lower()
		var resolved_scale := clampf(float(placement.get("uniform_scale", 1.0)), 0.45, 2.4)
		var parent_y := float(
			anchor_heights.get(int(placement.get("parent_assembly_index", -1)), source_position.y)
		)
		recovered_position.y = maxf(0.0, (source_position.y - parent_y) * SOURCE_LAYOUT_SCALE)
		prop_factory.create_from_source(
			recovered_layout,
			"ResolvedObject_%04d" % int(placement.get("object_index", resolved_count)),
			source_url,
			str(placement.get("kind", "")),
			recovered_position,
			resolved_scale
		)
		resolved_count += 1
	if visible_count > 0:
		_create_label(
			recovered_layout,
			"RECOVERED LAYOUT: %d GROUPS / %d OBJECTS" % [visible_count, resolved_count],
			Vector3(0, 7.0, 60),
			Color(0.74, 0.92, 1.0),
			false
		)


func _build_gameplay_slice() -> void:
	var lep = QUEST_NPC_SCENE.instantiate()
	lep.position = _glade_grounded_position(Vector3(8.0, 0.0, 5.0))
	lep.message_requested.connect(message_requested.emit)
	add_child(lep)
	if not GameState.get_story_flag(&"first_shade_defeated"):
		var shade = ENEMY_SCENE.instantiate()
		shade.position = _glade_grounded_position(Vector3(18.0, 0.0, -5.0))
		shade.message_requested.connect(message_requested.emit)
		add_child(shade)
	school_gate = prop_factory.create_portcullis(
		base_region,
		"SchoolRoadBarrier",
		_world_position(Vector3(0.0, 0.0, -27.8)),
		1.18
	)
	school_gate_label = _create_label(
		base_region, "SCHOOL ROAD BLOCKED", Vector3(0, 4.0, -25.5), Color(1.0, 0.4, 0.2)
	)
	_build_school_boundary_barrier()
	_build_village_weapon_shop()
	if GameState.get_quest_state(&"clear_school_road") == "active":
		_spawn_gregor()


func _build_village_weapon_shop() -> void:
	var timber := _material(
		Color(0.25, 0.11, 0.045), "res://assets/textures/dark_timber.png", 0.42
	)
	var metal := _material(Color(0.62, 0.72, 0.8))
	var awning := _material(Color(0.035, 0.25, 0.52))
	_create_box(base_region, "ArmoryCounter", Vector3(-10, 1.0, 16.3), Vector3(8, 2, 2.2), timber)
	_create_box(base_region, "ArmoryAwning", Vector3(-10, 3.6, 16.6), Vector3(10, 0.32, 5.2), awning, false)
	for post_x in [-14.4, -5.6]:
		_create_box(base_region, "ArmoryPost_%s" % post_x, Vector3(post_x, 1.8, 18.6), Vector3(0.35, 3.6, 0.35), timber)
	for index in range(4):
		var display_x := -13.0 + float(index) * 2.0
		_create_box(
			base_region,
			"ArmoryBlade_%02d" % index,
			Vector3(display_x, 2.2, 15.05),
			Vector3(0.18, 2.25, 0.12),
			metal,
			false
		)
		_create_box(
			base_region,
			"ArmoryGuard_%02d" % index,
			Vector3(display_x, 1.2, 15.05),
			Vector3(0.8, 0.16, 0.18),
			_material(Color(0.9, 0.57, 0.08)),
			false
		)
	prop_factory.create_crate(base_region, "ArmoryStockCrate", _world_position(Vector3(-15, 0, 16)), 0.9)
	prop_factory.create_barrel(base_region, "ArmoryCoinBarrel", _world_position(Vector3(-5, 0, 16)), 0.9)
	var shopkeeper = SHOPKEEPER_SCRIPT.new()
	shopkeeper.position = _glade_grounded_position(Vector3(-10, 0, 14.9))
	shopkeeper.message_requested.connect(message_requested.emit)
	shopkeeper.shop_requested.connect(shop_requested.emit)
	add_child(shopkeeper)


func _build_school_region() -> void:
	var path_material := _material(
		Color(0.76, 0.62, 0.46), "res://assets/textures/glade_path.png", 0.09
	)
	var campus_material := _material(
		Color(0.38, 0.64, 0.27), "res://assets/textures/glade_grass.png", 0.085
	)
	var school_material := _material(
		Color(0.68, 0.76, 0.86), "res://assets/textures/castle_stone.png", 0.22
	)
	var awning_material := _material(Color(0.08, 0.62, 0.23))
	terrain_factory.create_path_ribbon(
		base_region,
		"SchoolApproach",
		_authored_curve([
			Vector3(0, 0.07, -27), Vector3(-0.8, 0.07, -38), Vector3(1.2, 0.07, -49),
			Vector3(0, 0.07, -61),
		]),
		7.5 * WORLD_SPAN_SCALE,
		path_material
	)
	terrain_factory.create_organic_patch(
		base_region,
		"SchoolCourtyard",
		_world_position(Vector3(0, 0.035, -58)),
		Vector2(25 * WORLD_SPAN_SCALE, 20 * WORLD_SPAN_SCALE),
		campus_material,
		0.8
	)
	_create_checker_court(
		base_region,
		"SchoolEntryCourt",
		Vector3(0, 0.095, -43.0),
		Vector2(18, 11),
		10,
		6
	)
	prop_factory.create_school_wing(
		base_region, "SchoolWestWing", _world_position(Vector3(-17, 0, -60)), 1.0
	)
	prop_factory.create_school_wing(
		base_region, "SchoolEastWing", _world_position(Vector3(17, 0, -60)), -1.0
	)
	_create_box(base_region, "GreenAwning", Vector3(0, 2.4, -43), Vector3(8, 0.35, 4), awning_material, false)
	_create_label(base_region, "RAT BADGE", Vector3(0, 4.0, -43), Color(0.55, 1.0, 0.58))
	for index in range(8):
		var side := -1.0 if index % 2 == 0 else 1.0
		prop_factory.create_window(
			base_region,
			"SchoolWindow_%02d" % index,
			_world_position(Vector3(side * 12.8, 2.9, -48 - float(index / 2) * 7.5)),
			1.25
		)
	for index in range(6):
		prop_factory.create_lamp(
			base_region,
			"SchoolLamp_%02d" % index,
			_world_position(Vector3(-8 + float(index % 2) * 16, 0, -42 - float(index / 2) * 14)),
			1.0
		)
	for index in range(10):
		prop_factory.create_flower(
			base_region,
			"SchoolFlower_%02d" % index,
			_world_position(Vector3(-18 + float((index * 7) % 36), 0, -47 - float((index * 11) % 28))),
			0.9 + float(index % 3) * 0.2
		)
	_build_school_visual_layers()

	var instructor = SCHOOL_INSTRUCTOR_SCENE.instantiate()
	instructor.position = _world_position(Vector3(0, 0, -43))
	instructor.message_requested.connect(message_requested.emit)
	add_child(instructor)

	var transition := Area3D.new()
	transition.name = "SchoolRegionTransition"
	transition.position = _world_position(Vector3(0, 1.5, -36))
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = _world_size(Vector3(12, 3, 2))
	collision.shape = shape
	transition.add_child(collision)
	transition.body_entered.connect(_on_school_region_entered)
	add_child(transition)

	if GameState.get_quest_state(&"rat_badge") == "active":
		_spawn_school_rats()
	_build_school_challenge_districts()
	_build_remaining_badge_stations()
	_build_final_school_challenge()


func _build_school_visual_layers() -> void:
	world_visual_factory.create_grass_field(
		base_region,
		"WestAcademyGrass",
		_world_position(Vector3(-42, 0.1, -126)),
		Vector2(22 * WORLD_SPAN_SCALE, 76 * WORLD_SPAN_SCALE),
		540,
		4403,
		Color(0.21, 0.48, 0.11)
	)
	world_visual_factory.create_grass_field(
		base_region,
		"EastAcademyGrass",
		_world_position(Vector3(42, 0.1, -126)),
		Vector2(22 * WORLD_SPAN_SCALE, 76 * WORLD_SPAN_SCALE),
		540,
		5903,
		Color(0.27, 0.56, 0.13)
	)
	world_visual_factory.create_wildflower_field(
		base_region,
		"WestAcademyScarletField",
		_world_position(Vector3(-45, 0.14, -137)),
		Vector2(22 * WORLD_SPAN_SCALE, 76 * WORLD_SPAN_SCALE),
		920,
		22039,
		Color(1.0, 0.06, 0.055)
	)
	world_visual_factory.create_wildflower_field(
		base_region,
		"EastAcademyScarletField",
		_world_position(Vector3(45, 0.14, -137)),
		Vector2(22 * WORLD_SPAN_SCALE, 76 * WORLD_SPAN_SCALE),
		920,
		25219,
		Color(0.96, 0.08, 0.07)
	)
	var pool_center := _world_position(Vector3(28, 0.14, -87))
	world_visual_factory.create_water(
		base_region,
		"AcademySkyPool",
		pool_center,
		Vector2(15 * WORLD_SPAN_SCALE, 10 * WORLD_SPAN_SCALE),
		Color(0.04, 0.18, 0.36),
		Color(0.22, 0.61, 0.82)
	)
	for index in range(12):
		var angle := TAU * float(index) / 12.0
		prop_factory.create_rock(
			base_region,
			"AcademyPoolStone_%02d" % index,
			pool_center + Vector3(
				cos(angle) * 8.4 * WORLD_SPAN_SCALE,
				0.0,
				sin(angle) * 5.8 * WORLD_SPAN_SCALE
			),
			0.42 + float(index % 3) * 0.1
		)
	world_visual_factory.create_ambient_motes(
		base_region,
		"AcademyMagicDust",
		_world_position(Vector3(0, 3.2, -125)),
		Vector3(112, 4.5, 155),
		95,
		Color(0.46, 0.86, 1.0, 0.54),
		0.16,
		0.085
	)


func _build_school_challenge_districts() -> void:
	var grass := _material(
		Color(0.35, 0.6, 0.24), "res://assets/textures/glade_grass.png", 0.09
	)
	var stone := _material(
		Color(0.62, 0.68, 0.78), "res://assets/textures/castle_stone.png", 0.22
	)
	var sand := _material(
		Color(0.7, 0.57, 0.44), "res://assets/textures/glade_path.png", 0.09
	)
	var cloud := _material(Color(0.76, 0.86, 0.96))
	for ridge in [
		["WestCampusRidgeA", Vector3(-78, 0, -77), Vector2(18, 32), 3.4, 3.1],
		["EastCampusRidgeA", Vector3(78, 0, -76), Vector2(18, 31), 3.1, 3.8],
		["WestCampusRidgeB", Vector3(-79, 0, -137), Vector2(17, 29), 4.2, 4.5],
		["EastCampusRidgeB", Vector3(79, 0, -137), Vector2(17, 30), 3.8, 5.2],
		["WestCampusRidgeC", Vector3(-68, 0, -192), Vector2(20, 26), 3.2, 5.9],
		["EastCampusRidgeC", Vector3(68, 0, -192), Vector2(20, 26), 3.5, 6.6],
		["WestAcademyBackRise", Vector3(-62, 0, -230), Vector2(29, 23), 7.8, 7.0],
		["EastAcademyBackRise", Vector3(62, 0, -230), Vector2(29, 23), 7.4, 7.7],
	]:
		_create_mound(
			base_region,
			str(ridge[0]),
			ridge[1],
			ridge[2],
			float(ridge[3]),
			grass,
			float(ridge[4])
		)
	terrain_factory.create_path_ribbon(
		base_region,
		"SchoolSpine",
		_authored_curve([
			Vector3(0, 0.075, -54), Vector3(1.4, 0.075, -82), Vector3(-1.8, 0.075, -110),
			Vector3(1.2, 0.075, -145), Vector3(-0.7, 0.075, -174), Vector3(0, 0.075, -199),
		]),
		7.5 * WORLD_SPAN_SCALE,
		sand,
		8,
		0.1
	)
	for z in [-64.0, -106.0, -150.0]:
		terrain_factory.create_path_ribbon(
			base_region,
			"DistrictCrossbar_%s" % z,
			_authored_curve([
				Vector3(-58, 0.072, z - 1.0), Vector3(-20, 0.072, z + 0.8),
				Vector3(20, 0.072, z - 0.7), Vector3(58, 0.072, z + 1.2),
			]),
			6.2 * WORLD_SPAN_SCALE,
			sand,
			6,
			0.08
		)
	_create_school_patch("AcornGrove", Vector3(-34, 0.035, -72), Vector2(24, 25), grass, 0.3)
	_create_school_patch("CloudMazeIsland", Vector3(34, 0.045, -72), Vector2(24, 25), cloud, 1.4)
	_create_school_patch("MonsterArenaGround", Vector3(-46, 0.035, -114), Vector2(25, 25), stone, 2.1)
	_create_school_patch("CaveDistrictGround", Vector3(46, 0.035, -114), Vector2(25, 25), sand, 2.9)
	_create_school_patch("TowerDistrictGround", Vector3(-42, 0.045, -158), Vector2(23, 23), cloud, 3.6)
	_create_school_patch("PetePathGround", Vector3(42, 0.035, -158), Vector2(23, 23), grass, 4.3)
	_create_school_patch("FireCourtGround", Vector3(0, 0.035, -186), Vector2(29, 19), stone, 5.2)
	for index in range(10):
		prop_factory.create_tree(
			base_region,
			"AcornTree_%02d" % index,
			_world_position(Vector3(-48 + float((index * 9) % 29), 0, -84 + float((index * 13) % 34))),
			0.72 + float(index % 3) * 0.12
		)
	_build_cloud_wheel_puzzle()
	for index in range(8):
		prop_factory.create_fence(
			base_region,
			"ArenaFence_%02d" % index,
			_world_position(Vector3(-62 + float(index % 4) * 10.5, 0, -132 + float(index / 4) * 35)),
			1.2
		)
	for index in range(14):
		prop_factory.create_rock(
			base_region,
			"CaveRock_%02d" % index,
			_world_position(Vector3(30 + float((index * 11) % 34), 0, -132 + float((index * 17) % 38))),
			1.1 + float(index % 4) * 0.3
		)
	for index in range(6):
		prop_factory.create_lamp(
			base_region,
			"FireCourtLamp_%02d" % index,
			_world_position(Vector3(-20 + float(index) * 8, 0, -193)),
			1.15
		)
	for index in range(12):
		var corridor_side := -1.0 if index % 2 == 0 else 1.0
		var corridor_z := -82.0 - float(index / 2) * 20.0
		prop_factory.create_lamp(
			base_region,
			"AcademySpineLamp_%02d" % index,
			_world_position(Vector3(corridor_side * 10.5, 0, corridor_z)),
			1.08
		)
		prop_factory.create_tree(
			base_region,
			"AcademySpineTree_%02d" % index,
			_world_position(Vector3(corridor_side * (19.0 + float(index % 3) * 3.0), 0, corridor_z - 7.0)),
			0.72 + float(index % 4) * 0.08
		)
	for index in range(3):
		prop_factory.create_stone_arch(
			base_region,
			"AcademyMilestoneArch_%02d" % index,
			_world_position(Vector3(0, 0, -104.0 - float(index) * 42.0)),
			1.52
		)
	for index in range(14):
		var back_side := -1.0 if index % 2 == 0 else 1.0
		prop_factory.create_tree(
			base_region,
			"AcademyBackTree_%02d" % index,
			_world_position(Vector3(
				back_side * (43.0 + float((index * 7) % 31)),
				0,
				-218.0 - float((index * 11) % 24)
			)),
			0.9 + float(index % 4) * 0.13
		)
	_build_school_perimeter_landmarks()
	_create_label(base_region, "ACORN GROVE", Vector3(-34, 7, -48), Color(0.82, 1.0, 0.62))
	_create_label(base_region, "CLOUD MAZE", Vector3(34, 7, -48), Color(0.76, 0.9, 1.0))
	_create_label(base_region, "MONSTER ARENA", Vector3(-46, 7, -92), Color(1.0, 0.58, 0.42))
	_create_label(base_region, "UNDER-LAKE CAVE", Vector3(46, 7, -92), Color(0.7, 0.84, 1.0))


func _build_cloud_wheel_puzzle() -> void:
	var center := CLOUD_WHEEL_CENTER
	_build_cloud_wheel_monument(center)
	var platform_definitions := [
		# Entry ramp: three deliberate jumps lift the player off the academy lawn.
		[Vector3(34, 0.8, -69.5), 1.05],
		[Vector3(34, 1.75, -72.8), 0.9],
		[Vector3(31.5, 2.6, -76.0), 0.82],
		# Outer wheel ring. Alternating heights force jumping instead of flat walking.
		[Vector3(27.0, 3.0, -72.5), 0.82],
		[Vector3(22.0, 3.65, -75.0), 0.76],
		[Vector3(18.7, 4.25, -79.0), 0.72],
		[Vector3(18.0, 4.8, -83.0), 0.72],
		[Vector3(19.5, 4.0, -88.0), 0.76],
		[Vector3(23.5, 3.35, -91.5), 0.8],
		[Vector3(28.5, 3.0, -93.5), 0.78],
		[Vector3(39.5, 3.0, -93.5), 0.78],
		[Vector3(45.0, 3.35, -91.0), 0.8],
		[Vector3(49.0, 3.8, -87.0), 0.76],
		[Vector3(50.0, 4.15, -82.5), 0.74],
		[Vector3(48.0, 3.55, -77.5), 0.76],
		[Vector3(43.5, 3.0, -74.0), 0.82],
		[Vector3(38.0, 2.65, -72.5), 0.84],
		# Gale-key spur and the switch landing on the opposite side.
		[Vector3(15.7, 5.05, -84.5), 0.64],
		[Vector3(52.5, 4.25, -83.0), 0.68],
		# The gated upper spiral. Its 1.2–1.45 m rises require repeated climbing jumps.
		[Vector3(34.0, 3.6, -95.0), 0.76],
		[Vector3(30.8, 4.9, -97.2), 0.68],
		[Vector3(31.2, 6.25, -101.0), 0.66],
		[Vector3(35.0, 7.65, -103.0), 0.66],
		[Vector3(39.0, 9.0, -101.0), 0.64],
		[Vector3(38.0, 10.35, -97.0), 0.64],
		[Vector3(34.5, 11.0, -99.7), 0.66],
		[Vector3(29.0, 9.8, -98.0), 0.68],
		# Descent to the locked heart chamber.
		[Vector3(30.0, 8.7, -94.5), 0.66],
		[Vector3(32.0, 7.55, -91.5), 0.68],
		[Vector3(34.0, 6.65, -89.0), 0.72],
		[Vector3(34.0, 6.65, -85.2), 1.1],
	]
	for index in range(platform_definitions.size()):
		var definition: Array = platform_definitions[index]
		prop_factory.create_cloud(
			base_region,
			"CloudWheelPlatform_%02d" % index,
			_world_position(definition[0]),
			float(definition[1])
		)

	cloud_wheel_gale_gate = prop_factory.create_portcullis(
		base_region,
		"CloudWheelGaleGate",
		_world_position(Vector3(34, 3.25, -94.0)),
		0.68
	)
	cloud_wheel_gale_gate.scale = Vector3(2.55, 0.72, 0.76)
	cloud_wheel_vault_gate = prop_factory.create_portcullis(
		base_region,
		"CloudWheelVaultGate",
		_world_position(Vector3(34, 6.55, -87.2)),
		0.6
	)
	cloud_wheel_vault_gate.scale = Vector3(1.65, 0.7, 0.72)
	_create_label(
		base_region,
		"THE CLOUD WHEEL\nKEYS AWAKEN SWITCHES  •  SWITCHES OPEN THE RINGS",
		Vector3(34, 14.5, -82),
		Color(0.56, 0.9, 1.0)
	)

	_add_cloud_wheel_pickup(
		&"cloud_wheel_gale_key", &"", "GALE KEY", Vector3(15.7, 6.45, -84.5), false
	)
	_add_cloud_wheel_switch(
		&"cloud_wheel_gale_switch",
		&"cloud_wheel_gale_key",
		"GALE SWITCH",
		Vector3(52.5, 4.9, -83.0)
	)
	_add_cloud_wheel_pickup(
		&"cloud_wheel_storm_key",
		&"cloud_wheel_gale_switch",
		"STORM KEY",
		Vector3(34.5, 12.35, -99.7),
		false
	)
	_add_cloud_wheel_switch(
		&"cloud_wheel_storm_switch",
		&"cloud_wheel_storm_key",
		"STORM SWITCH",
		Vector3(29.0, 10.5, -98.0)
	)
	_add_cloud_wheel_pickup(
		&"cloud_wheel_complete",
		&"cloud_wheel_storm_switch",
		"WHEEL HEART",
		Vector3(34, 8.0, -84.8),
		true
	)
	_update_cloud_wheel_gates()


func _build_cloud_wheel_monument(center: Vector3) -> void:
	cloud_wheel_visual = Node3D.new()
	cloud_wheel_visual.name = "CloudWheelMechanism"
	cloud_wheel_visual.position = _world_position(center + Vector3(0, 8.2, 0.8))
	cloud_wheel_visual.add_to_group("cloud_wheel_mechanism")
	base_region.add_child(cloud_wheel_visual)
	var ring_material := prop_factory.material(
		"cloud_wheel_ring",
		Color(0.2, 0.58, 0.82),
		"",
		0.3,
		Color(0.04, 0.34, 0.72)
	)
	var gold_material := prop_factory.material(
		"cloud_wheel_gold",
		Color(0.94, 0.62, 0.12),
		"",
		0.3,
		Color(0.5, 0.22, 0.015)
	)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 8.2
	ring_mesh.outer_radius = 9.2
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	ring.mesh = ring_mesh
	ring.rotation.x = PI * 0.5
	ring.material_override = ring_material
	cloud_wheel_visual.add_child(ring)
	for index in range(8):
		var spoke := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.32, 15.8, 0.32)
		spoke.mesh = mesh
		spoke.rotation.z = TAU * float(index) / 8.0
		spoke.material_override = gold_material if index % 2 == 0 else ring_material
		cloud_wheel_visual.add_child(spoke)
	var hub := MeshInstance3D.new()
	var hub_mesh := SphereMesh.new()
	hub_mesh.radius = 1.2
	hub_mesh.height = 2.4
	hub_mesh.radial_segments = 18
	hub_mesh.rings = 9
	hub.mesh = hub_mesh
	hub.material_override = gold_material
	cloud_wheel_visual.add_child(hub)


func _add_cloud_wheel_pickup(
	stage_flag: StringName,
	prerequisite_flag: StringName,
	item_name: String,
	authored_position: Vector3,
	final_heart: bool
) -> void:
	var pickup = CLOUD_WHEEL_PICKUP_SCRIPT.new()
	pickup.stage_flag = stage_flag
	pickup.prerequisite_flag = prerequisite_flag
	pickup.item_name = item_name
	pickup.final_heart = final_heart
	pickup.position = _world_position(authored_position)
	pickup.stage_collected.connect(_on_cloud_wheel_stage_completed)
	pickup.message_requested.connect(message_requested.emit)
	add_child(pickup)


func _add_cloud_wheel_switch(
	stage_flag: StringName,
	prerequisite_flag: StringName,
	switch_name: String,
	authored_position: Vector3
) -> void:
	var wheel_switch = CLOUD_WHEEL_SWITCH_SCRIPT.new()
	wheel_switch.stage_flag = stage_flag
	wheel_switch.prerequisite_flag = prerequisite_flag
	wheel_switch.switch_name = switch_name
	wheel_switch.position = _world_position(authored_position)
	wheel_switch.activated.connect(_on_cloud_wheel_stage_completed)
	wheel_switch.message_requested.connect(message_requested.emit)
	add_child(wheel_switch)


func _on_cloud_wheel_stage_completed(stage_flag: StringName) -> void:
	var progress := 0
	for flag in CLOUD_WHEEL_STAGE_FLAGS:
		progress += int(GameState.get_story_flag(flag))
	GameState.set_quest_progress(&"wrath_egg_badge", progress)
	_update_cloud_wheel_gates()
	if stage_flag == &"cloud_wheel_complete":
		if GameState.get_quest_state(&"wrath_egg_badge") == "active":
			GameState.set_story_flag(&"wrath_egg_badge_earned", true)
			GameState.set_quest_state(&"wrath_egg_badge", "complete")
			GameState.add_gold(35)
			GameState.add_experience(75)
			message_requested.emit(
				"Cloud Wheel solved! Both rings are aligned and the Wheel Heart is yours."
			)
		return
	var stage_message := {
		"cloud_wheel_gale_key": "Gale Key recovered. Reach the opposite spoke and trigger its switch.",
		"cloud_wheel_gale_switch": "Gale ring unlocked. The upper spiral is open — climb it.",
		"cloud_wheel_storm_key": "Storm Key recovered. Find the switch on the high outer spoke.",
		"cloud_wheel_storm_switch": "Storm ring aligned. Descend through the open vault to the Wheel Heart.",
	}
	message_requested.emit(str(stage_message.get(String(stage_flag), "The Cloud Wheel shifts into place.")))


func _update_cloud_wheel_gates() -> void:
	_set_cloud_wheel_gate_open(
		cloud_wheel_gale_gate, GameState.get_story_flag(&"cloud_wheel_gale_switch")
	)
	_set_cloud_wheel_gate_open(
		cloud_wheel_vault_gate, GameState.get_story_flag(&"cloud_wheel_storm_switch")
	)


func _set_cloud_wheel_gate_open(gate: Node3D, open: bool) -> void:
	if not is_instance_valid(gate):
		return
	gate.visible = not open
	_set_collisions_disabled(gate, open)


func _set_collisions_disabled(node: Node, disabled: bool) -> void:
	for child in node.get_children():
		if child is CollisionShape3D:
			child.disabled = disabled
		else:
			_set_collisions_disabled(child, disabled)


func _check_cloud_wheel_fall() -> void:
	if (
		cloud_wheel_fall_reset_cooldown > 0.0
		or GameState.get_quest_state(&"wrath_egg_badge") != "active"
	):
		return
	var player_node := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(player_node):
		return
	var west := _world_position(Vector3(14, 0, 0)).x
	var east := _world_position(Vector3(54, 0, 0)).x
	var north := _world_position(Vector3(0, 0, -105)).z
	var south := _world_position(Vector3(0, 0, -69.2)).z
	if (
		player_node.global_position.x >= west
		and player_node.global_position.x <= east
		and player_node.global_position.z >= north
		and player_node.global_position.z <= south
		and player_node.global_position.y < 0.48
	):
		player_node.global_position = _world_position(Vector3(34, 4.0, -70.0))
		player_node.velocity = Vector3.ZERO
		cloud_wheel_fall_reset_cooldown = 1.25
		message_requested.emit("The wheel's updraft catches your fall and returns you to the first spoke.")


func cloud_wheel_summary() -> Dictionary:
	return {
		"mechanism": is_instance_valid(cloud_wheel_visual),
		"platform_count": get_tree().get_nodes_in_group("cloud_terrain").filter(
			func(node: Node) -> bool: return node.name.begins_with("CloudWheelPlatform")
		).size(),
		"stage_count": CLOUD_WHEEL_STAGE_FLAGS.size(),
		"gale_gate": is_instance_valid(cloud_wheel_gale_gate),
		"vault_gate": is_instance_valid(cloud_wheel_vault_gate),
		"fall_reset": true,
	}


func _build_school_perimeter_landmarks() -> void:
	var wall_material := _material(
		Color(0.25, 0.31, 0.38), "res://assets/textures/castle_stone.png", 0.24
	)
	var wall_cap := _material(
		Color(0.42, 0.5, 0.58), "res://assets/textures/castle_stone.png", 0.22
	)
	for side in [-1.0, 1.0]:
		for segment in range(7):
			var center_z := -75.0 - float(segment) * 24.0
			_create_box(
				base_region,
				"AcademyPerimeter_%s_%02d" % ["W" if side < 0 else "E", segment],
				Vector3(side * 64.0, 1.65, center_z),
				Vector3(2.2, 3.3, 22.0),
				wall_material,
				true
			)
			for crenel in range(5):
				_create_box(
					base_region,
					"AcademyCrenel_%s_%02d_%02d" % ["W" if side < 0 else "E", segment, crenel],
					Vector3(side * 64.0, 3.75, center_z - 8.0 + float(crenel) * 4.0),
					Vector3(2.8, 0.9, 1.65),
					wall_cap,
					false
				)
	for segment in range(5):
		var center_x := -48.0 + float(segment) * 24.0
		_create_box(
			base_region,
			"AcademyBackWall_%02d" % segment,
			Vector3(center_x, 1.65, -245.0),
			Vector3(22.0, 3.3, 2.2),
			wall_material,
			true
		)
	_create_checker_court(
		base_region,
		"AcademyMidCourt",
		Vector3(0, 0.105, -104.0),
		Vector2(25, 17),
		10,
		7
	)
	_create_checker_court(
		base_region,
		"AcademyHighCourt",
		Vector3(0, 0.105, -150.0),
		Vector2(25, 17),
		10,
		7
	)


func _build_remaining_badge_stations() -> void:
	var definitions := {
		"acorn_badge": ["Acorn Instructor", "Collect all 9 red acorns. Watch out for the shooters."],
		"wrath_egg_badge": ["Wheel Keeper", "Solve the Cloud Wheel: recover two keys, trigger their switches, climb the upper ring, and unlock the Wheel Heart."],
		"monster_badge": ["Battle Instructor", "Battle your way to the trophy at the end."],
		"cave_badge": ["Cave Instructor", "Find the cave and fight your way through to the trophy."],
		"tower_badge": ["Tower Instructor", "Find your way to the trophy at the very top."],
		"path_badge": ["Pete", "Solve the path above to find the trophy below. Remember: Pete tells two lies."],
		"fire_ball_badge": ["Fire Ball Instructor", "Move the three balls to the lower fires. Match colors."],
	}
	var awning_material := _material(Color(0.06, 0.5, 0.18))
	for badge_id in definitions:
		var center: Vector3 = BADGE_CENTERS[badge_id]
		_create_box(
			base_region,
			"%s_Awning" % badge_id,
			center + Vector3(0, 2.35, 0),
			Vector3(6, 0.3, 3.5),
			awning_material,
			false
		)
		var station = BADGE_STATION_SCENE.instantiate()
		station.badge_id = StringName(badge_id)
		station.station_name = definitions[badge_id][0]
		station.instruction = definitions[badge_id][1]
		station.position = _world_position(center)
		station.message_requested.connect(message_requested.emit)
		station.challenge_requested.connect(_on_badge_challenge_requested)
		add_child(station)
		if GameState.get_quest_state(StringName(badge_id)) == "active":
			_spawn_badge_challenge(StringName(badge_id))
	_build_traversal_proxies()


func _build_traversal_proxies() -> void:
	var tower_center: Vector3 = BADGE_CENTERS["tower_badge"]
	var path_center: Vector3 = BADGE_CENTERS["path_badge"]
	for index in range(5):
		prop_factory.create_cloud(
			base_region,
			"TowerStep_%02d" % index,
			_world_position(tower_center + Vector3(-8 + index * 3.0, 0.5 + index * 1.25, -10)),
			0.72
		)
	for index in range(6):
		prop_factory.create_cloud(
			base_region,
			"PathTile_%02d" % index,
			_world_position(path_center + Vector3(-8 + index * 3.2, 0.35 + (index % 2) * 0.7, -8 - index * 2.0)),
			0.58
		)


func _build_final_school_challenge() -> void:
	var arena_material := _material(
		Color(0.44, 0.5, 0.64), "res://assets/textures/castle_stone.png", 0.22
	)
	terrain_factory.create_path_ribbon(
		base_region,
		"FinalApproach",
		_authored_curve([
			Vector3(0, 0.08, -193), Vector3(1.0, 0.08, -201), Vector3(-0.8, 0.08, -208),
		]),
		8.0 * WORLD_SPAN_SCALE,
		arena_material
	)
	_create_school_patch("FinalArena", Vector3(0, 0.04, -216), Vector2(20, 17), arena_material, 6.1)
	var door = FINAL_SCHOOL_DOOR_SCENE.instantiate()
	door.position = _world_position(Vector3(0, 0, -197))
	door.message_requested.connect(message_requested.emit)
	door.challenge_requested.connect(_spawn_ins_kade)
	add_child(door)
	if GameState.get_quest_state(&"wings_final") == "active":
		_spawn_ins_kade()
	var return_portal = RETURN_PORTAL_SCENE.instantiate()
	return_portal.position = _world_position(Vector3(0, 0, -234))
	return_portal.message_requested.connect(message_requested.emit)
	return_portal.return_requested.connect(_return_to_attacked_glade)
	add_child(return_portal)


func _spawn_ins_kade() -> void:
	if GameState.get_story_flag(&"has_wings") or is_instance_valid(ins_kade):
		return
	ins_kade = INS_KADE_SCENE.instantiate()
	ins_kade.position = _world_position(Vector3(0, 0, -216))
	ins_kade.message_requested.connect(message_requested.emit)
	add_child(ins_kade)


func _return_to_attacked_glade() -> void:
	_set_tiberius_atmosphere(false)
	GameState.set_story_flag(&"glade_attacked", true)
	if GameState.get_quest_state(&"attacked_return") == "locked":
		GameState.set_quest_state(&"attacked_return", "active")
	_ensure_attacked_act()
	current_region_name = "Glade Attacked"
	region_changed.emit(current_region_name)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		players[0].global_position = _world_position(Vector3(0, 2.5, 9))
		if players[0].has_method("set_checkpoint"):
			players[0].set_checkpoint(_world_position(Vector3(0, 2.5, 9)))
	message_requested.emit("It's not a moment too soon. Tiberius has attacked the village!")


func _ensure_attacked_act() -> void:
	if is_instance_valid(attacked_act):
		return
	attacked_act = Node3D.new()
	attacked_act.name = "AttackedGladeAct"
	add_child(attacked_act)
	var tal = TAL_SCENE.instantiate()
	tal.position = _world_position(Vector3(3, 0, 7))
	tal.message_requested.connect(message_requested.emit)
	tal.defense_requested.connect(_spawn_village_invaders)
	attacked_act.add_child(tal)
	var gur = GUR_SCENE.instantiate()
	gur.position = _world_position(Vector3(-2, 0, 8))
	attacked_act.add_child(gur)
	if GameState.get_quest_state(&"village_defense") == "active":
		_spawn_village_invaders()
	if GameState.get_quest_state(&"defeat_cypher") == "active":
		_spawn_cypher()
	if GameState.get_story_flag(&"cypher_defeated"):
		_spawn_tiberius_portal()


func _spawn_village_invaders() -> void:
	_ensure_attacked_act()
	village_invaders = village_invaders.filter(
		func(invader: Node) -> bool: return is_instance_valid(invader)
	)
	if not village_invaders.is_empty():
		return
	var positions := [
		Vector3(-12, 0, 2), Vector3(10, 0, 1), Vector3(-9, 0, -12),
		Vector3(11, 0, -14), Vector3(0, 0, -20),
	]
	var remaining := maxi(0, 5 - GameState.get_quest_progress(&"village_defense"))
	for index in range(remaining):
		var invader = ENEMY_SCENE.instantiate()
		invader.enemy_id = &"glade_invader"
		invader.defeated_flag = &""
		invader.defeat_message = ""
		invader.max_health = 100
		invader.position = _world_position(positions[index])
		invader.defeated.connect(_on_village_invader_defeated)
		attacked_act.add_child(invader)
		village_invaders.append(invader)


func _on_village_invader_defeated(enemy_id: StringName) -> void:
	if enemy_id != &"glade_invader" or GameState.get_quest_state(&"village_defense") != "active":
		return
	var progress := mini(5, GameState.get_quest_progress(&"village_defense") + 1)
	GameState.set_quest_progress(&"village_defense", progress)
	if progress >= 5:
		GameState.set_story_flag(&"village_defended", true)
		GameState.set_quest_state(&"village_defense", "complete")
		GameState.set_quest_state(&"defeat_cypher", "active")
		GameState.add_experience(150)
		message_requested.emit("Glade is secure. Cypher waits on the mountain and guards Tiberius's portal.")
	else:
		message_requested.emit("Village attackers defeated: %d / 5" % progress)


func _spawn_cypher() -> void:
	_ensure_attacked_act()
	if GameState.get_story_flag(&"cypher_defeated") or is_instance_valid(cypher):
		return
	cypher = CYPHER_SCENE.instantiate()
	cypher.position = _world_position(Vector3(24, 4.5, 8))
	cypher.message_requested.connect(message_requested.emit)
	attacked_act.add_child(cypher)


func _spawn_tiberius_portal() -> void:
	if is_instance_valid(tiberius_portal):
		return
	if not is_instance_valid(attacked_act):
		_ensure_attacked_act()
	if is_instance_valid(tiberius_portal):
		return
	if not is_instance_valid(attacked_act):
		return
	tiberius_portal = TIBERIUS_PORTAL_SCENE.instantiate()
	tiberius_portal.position = _world_position(Vector3(29, 4.5, 12))
	tiberius_portal.message_requested.connect(message_requested.emit)
	tiberius_portal.enter_requested.connect(_enter_tiberius_region)
	attacked_act.add_child(tiberius_portal)


func _build_tiberius_region() -> void:
	tiberius_region = Node3D.new()
	tiberius_region.name = "TiberiusTerritory"
	add_child(tiberius_region)
	var sand := _material(
		Color(0.58, 0.55, 0.5), "res://assets/textures/tiberius_sand.png", 0.19
	)
	var palace_stone := _material(
		Color(0.36, 0.3, 0.44), "res://assets/textures/castle_stone.png", 0.2
	)
	var void_material := _material(Color(0.16, 0.02, 0.2))
	terrain_factory.create_heightfield(
		tiberius_region,
		"TiberiusSculptedTerrain",
		_world_position(Vector3(260, 0, -10)),
		Vector2(150 * WORLD_SPAN_SCALE, 190 * WORLD_SPAN_SCALE),
		Vector2i(48, 64),
		sand,
		_tiberius_height,
		true
	)
	for dune in [
		["WestDuneNorth", Vector3(207, 0, 47), Vector2(15, 25), 2.7, 7.2],
		["EastDuneNorth", Vector3(313, 0, 37), Vector2(15, 27), 3.0, 7.9],
		["WestDuneSouth", Vector3(207, 0, -45), Vector2(14, 28), 3.2, 8.6],
		["EastDuneSouth", Vector3(313, 0, -54), Vector2(14, 27), 2.8, 9.3],
		["WestInnerDuneNorth", Vector3(235, 0, 31), Vector2(11, 22), 1.8, 10.1],
		["EastInnerDuneNorth", Vector3(287, 0, 18), Vector2(10, 20), 1.6, 10.8],
		["WestInnerDuneSouth", Vector3(232, 0, -35), Vector2(10, 23), 2.0, 11.5],
		["EastInnerDuneSouth", Vector3(288, 0, -43), Vector2(11, 21), 1.9, 12.2],
	]:
		_create_mound(
			tiberius_region,
			str(dune[0]),
			dune[1],
			dune[2],
			float(dune[3]),
			sand,
			float(dune[4])
		)
	for lane in [-38.0, 38.0]:
		_create_box(
			tiberius_region,
			"VoidChannel_%s" % lane,
			Vector3(260 + lane, -0.02, -8),
			Vector3(9, 0.12, 175),
			void_material,
			false
		)
	_create_box(
		tiberius_region,
		"PalaceBack",
		Vector3(260, 9.0, -112),
		Vector3(72, 18, 7),
		palace_stone
	)
	for index in range(9):
		_create_box(
			tiberius_region,
			"PalaceBackCrenel_%02d" % index,
			Vector3(228 + float(index) * 8.0, 19.4, -112),
			Vector3(3.6, 3.0, 7.2),
			palace_stone
		)
	for side in [-1.0, 1.0]:
		for index in range(7):
			_create_box(
				tiberius_region,
				"PalaceSideCrenel_%s_%02d" % [side, index],
				Vector3(260 + side * 35.0, 19.4, -106 + float(index) * 9.0),
				Vector3(7.2, 3.0, 3.8),
				palace_stone
			)
	for tower in [
		["PalaceTowerNorthWest", Vector3(228, 0, -108), 1.45],
		["PalaceTowerNorthEast", Vector3(292, 0, -108), 1.45],
		["PalaceTowerGateWest", Vector3(230, 0, -57), 1.3],
		["PalaceTowerGateEast", Vector3(290, 0, -57), 1.3],
	]:
		prop_factory.create_palace_tower(
			tiberius_region,
			str(tower[0]),
			_world_position(tower[1]),
			float(tower[2])
		)
	_create_box(
		tiberius_region,
		"PalaceWest",
		Vector3(225, 9.0, -82),
		Vector3(7, 18, 66),
		palace_stone
	)
	_create_box(
		tiberius_region,
		"PalaceEast",
		Vector3(295, 9.0, -82),
		Vector3(7, 18, 66),
		palace_stone
	)
	_create_box(
		tiberius_region,
		"PalaceDoorWest",
		Vector3(244, 9.0, -55),
		Vector3(25, 18, 7),
		palace_stone
	)
	_create_box(
		tiberius_region,
		"PalaceDoorEast",
		Vector3(276, 9.0, -55),
		Vector3(25, 18, 7),
		palace_stone
	)
	for index in range(10):
		var side := -1.0 if index % 2 == 0 else 1.0
		prop_factory.create_pillar(
			tiberius_region,
			"PalacePillar_%02d" % index,
			_world_position(Vector3(260 + side * 27, 0, -52 - float(index / 2) * 13)),
			2.35
		)
	for index in range(18):
		var cliff_side := -1.0 if index % 2 == 0 else 1.0
		var cliff_z := 74.0 - float(index / 2) * 20.0
		prop_factory.create_rock(
			tiberius_region,
			"BoundaryCliff_%02d" % index,
			_world_position(Vector3(260 + cliff_side * 63, 0, cliff_z)),
			3.4 + float(index % 4) * 0.7
		)
	for index in range(14):
		prop_factory.create_mushroom(
			tiberius_region,
			"GlowStalk_%02d" % index,
			_world_position(Vector3(220 + float((index * 29) % 80), 0, 58 - float((index * 17) % 120))),
			1.7 + float(index % 3) * 0.45
		)
	for index in range(20):
		var x := 205.0 + float((index * 19) % 110)
		var z := 78.0 - float((index * 31) % 175)
		prop_factory.create_rock(
			tiberius_region,
			"TiberiusRock_%02d" % index,
			_world_position(Vector3(x, 0, z)),
			0.75 + float(index % 4) * 0.22
		)
	for index in range(12):
		var prop_position := _world_position(
			Vector3(238 + (index * 17) % 45, 0, 42 - (index * 23) % 78)
		)
		if index % 3 == 0:
			prop_factory.create_barrel(
				tiberius_region, "PalaceBarrel_%02d" % index, prop_position, 1.0
			)
		elif index % 3 == 1:
			prop_factory.create_crate(
				tiberius_region, "PalaceCrate_%02d" % index, prop_position, 1.05
			)
		else:
			prop_factory.create_fence(
				tiberius_region, "PalaceFence_%02d" % index, prop_position, 1.0
			)
	for index in range(6):
		prop_factory.create_dungeon_piece(
			tiberius_region,
			"PalaceDungeonPiece_%02d" % index,
			_world_position(Vector3(238 + float(index % 2) * 44, 0, -70 - float(index / 2) * 16)),
			1.2
		)
	prop_factory.create_throne(
		tiberius_region, "TiberiusThrone", _world_position(Vector3(260, 0, -108)), 1.75
	)
	for index in range(4):
		prop_factory.create_brazier(
			tiberius_region,
			"PalaceBrazier_%02d" % index,
			_world_position(Vector3(248 + float(index % 2) * 24, 0, -84 - float(index / 2) * 19)),
			1.35
		)
	for index in range(4):
		prop_factory.create_banner(
			tiberius_region,
			"PalaceBanner_%02d" % index,
			_world_position(Vector3(239 + float(index % 2) * 42, 4.5, -79 - float(index / 2) * 28)),
			1.55
		)
	_build_tiberius_visual_layers()
	_build_tiberius_sentries()
	var key = TIBERIUS_KEY_SCENE.instantiate()
	key.position = _world_position(Vector3(300, 0, -24))
	key.message_requested.connect(message_requested.emit)
	tiberius_region.add_child(key)
	tiberius_door = TIBERIUS_DOOR_SCENE.instantiate()
	tiberius_door.position = _world_position(Vector3(260, 0, -55))
	tiberius_door.scale = Vector3(1.4, 1.8, 1.0)
	tiberius_door.message_requested.connect(message_requested.emit)
	tiberius_door.opened.connect(_spawn_tiberius)
	tiberius_region.add_child(tiberius_door)
	_create_label(
		tiberius_region,
		"AVOID THE GAZE — FIND THE HIDDEN KEY",
		Vector3(260, 9, 68),
		Color(0.94, 0.66, 1.0)
	)
	if GameState.get_story_flag(&"tiberius_door_open"):
		_spawn_tiberius()


func _build_tiberius_visual_layers() -> void:
	world_visual_factory.create_water(
		tiberius_region,
		"WestVoidCurrent",
		_world_position(Vector3(222, 0.08, -8)),
		Vector2(8.5 * WORLD_SPAN_SCALE, 174 * WORLD_SPAN_SCALE),
		Color(0.035, 0.0, 0.075),
		Color(0.34, 0.04, 0.52)
	)
	world_visual_factory.create_water(
		tiberius_region,
		"EastVoidCurrent",
		_world_position(Vector3(298, 0.08, -8)),
		Vector2(8.5 * WORLD_SPAN_SCALE, 174 * WORLD_SPAN_SCALE),
		Color(0.035, 0.0, 0.075),
		Color(0.34, 0.04, 0.52)
	)
	world_visual_factory.create_cloud_layer(
		tiberius_region,
		"TiberiusStormBanks",
		[
			[_world_position(Vector3(198, 27, -32)), 2.2, 0.42],
			[_world_position(Vector3(226, 38, -118)), 2.7, 0.36],
			[_world_position(Vector3(282, 31, -139)), 2.25, 0.39],
			[_world_position(Vector3(324, 42, -61)), 2.8, 0.34],
			[_world_position(Vector3(263, 52, 18)), 2.6, 0.32],
		],
		Color(0.5, 0.35, 0.55, 0.72)
	)
	world_visual_factory.create_ambient_motes(
		tiberius_region,
		"TiberiusVoidDust",
		_world_position(Vector3(260, 5.0, -18)),
		Vector3(125, 7.5, 165),
		145,
		Color(0.76, 0.22, 0.96, 0.58),
		0.28,
		0.12
	)


func _build_tiberius_sentries() -> void:
	var definitions := [
		[Vector3(235, 0, 48), -0.4, 64.0, 0.75],
		[Vector3(280, 0, 38), 2.4, 76.0, 0.62],
		[Vector3(248, 0, 14), -1.2, 58.0, 0.95],
		[Vector3(292, 0, -4), 2.7, 82.0, 0.7],
		[Vector3(260, 0, -28), 0.0, 50.0, 1.1],
	]
	for index in range(definitions.size()):
		var definition: Array = definitions[index]
		var eye = SENTRY_EYE_SCENE.instantiate()
		eye.name = "SentryEye_%02d" % index
		eye.position = _world_position(definition[0])
		eye.rotation.y = float(definition[1])
		eye.scale = Vector3.ONE * 1.55
		eye.scan_degrees = float(definition[2])
		eye.scan_speed = float(definition[3])
		eye.checkpoint_global = _world_position(TIBERIUS_CHECKPOINT)
		eye.message_requested.connect(message_requested.emit)
		tiberius_region.add_child(eye)


func _enter_tiberius_region() -> void:
	GameState.set_story_flag(&"tiberius_region_entered", true)
	if GameState.get_quest_state(&"find_tiberius_key") == "locked":
		GameState.set_quest_state(&"find_tiberius_key", "active")
	current_region_name = "Tiberius's Lair"
	_set_tiberius_atmosphere(true)
	region_changed.emit(current_region_name)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		players[0].global_position = _world_position(TIBERIUS_ENTRY)
		if players[0].has_method("set_checkpoint"):
			players[0].set_checkpoint(_world_position(TIBERIUS_ENTRY))
	message_requested.emit("Grab the hidden key before the sentry eyes can catch a glimpse.")


func _set_tiberius_atmosphere(enabled: bool) -> void:
	if not is_instance_valid(world_environment) or world_environment.environment == null:
		return
	var environment := world_environment.environment
	if is_instance_valid(sky_material):
		sky_material.sky_top_color = Color(0.085, 0.018, 0.15) if enabled else Color(0.012, 0.14, 0.46)
		sky_material.sky_horizon_color = Color(0.45, 0.12, 0.17) if enabled else Color(0.3, 0.74, 0.97)
		sky_material.ground_bottom_color = Color(0.025, 0.004, 0.055) if enabled else Color(0.075, 0.13, 0.18)
		sky_material.ground_horizon_color = Color(0.24, 0.065, 0.12) if enabled else Color(0.5, 0.69, 0.72)
	environment.ambient_light_color = Color(0.42, 0.22, 0.4) if enabled else Color(0.46, 0.62, 0.8)
	environment.ambient_light_energy = 0.48 if enabled else 0.55
	environment.adjustment_saturation = 0.84 if enabled else 1.08
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.31, 0.14, 0.22) if enabled else Color(0.7, 0.82, 0.9)
	environment.fog_light_energy = 0.46 if enabled else 0.55
	environment.fog_density = 0.0038 if enabled else 0.0008
	environment.fog_sky_affect = 0.78 if enabled else 0.34


func _spawn_tiberius() -> void:
	if not GameState.get_story_flag(&"tiberius_door_open"):
		return
	if GameState.get_story_flag(&"tiberius_defeated") or is_instance_valid(tiberius):
		return
	tiberius = TIBERIUS_SCENE.instantiate()
	tiberius.position = _world_position(Vector3(260, 0, -99))
	tiberius.message_requested.connect(message_requested.emit)
	tiberius.defeated.connect(_on_tiberius_defeated)
	tiberius_region.add_child(tiberius)


func _on_tiberius_defeated(enemy_id: StringName) -> void:
	if enemy_id != &"tiberius":
		return
	GameState.set_story_flag(&"campaign_complete", true)
	message_requested.emit(
		"Cloud Shifters restored the Glade. Campaign complete — Cadin, Gur, Lep, and Tal are safe."
	)


func _on_badge_challenge_requested(badge_id: StringName) -> void:
	if not GameState.get_story_flag(&"gregor_defeated"):
		message_requested.emit("The academy trials remain sealed until Gregor is defeated.")
		return
	_spawn_badge_challenge(badge_id)


func _spawn_badge_challenge(badge_id: StringName) -> void:
	if not GameState.get_story_flag(&"gregor_defeated"):
		return
	var key := String(badge_id)
	if spawned_badge_challenges.get(key, false):
		return
	spawned_badge_challenges[key] = true
	if key == "wrath_egg_badge":
		var wheel_progress := 0
		for flag in CLOUD_WHEEL_STAGE_FLAGS:
			wheel_progress += int(GameState.get_story_flag(flag))
		GameState.set_quest_progress(badge_id, wheel_progress)
		_update_cloud_wheel_gates()
		message_requested.emit(
			"The Cloud Wheel awakens. First, jump the outer ring and recover the Gale Key."
		)
		return
	var target := int(GameState.SCHOOL_BADGE_TARGETS.get(key, 1))
	var remaining := maxi(0, target - GameState.get_quest_progress(badge_id))
	var center: Vector3 = BADGE_CENTERS[key]
	if key == "monster_badge" or key == "cave_badge":
		for index in range(remaining):
			var enemy = ENEMY_SCENE.instantiate()
			enemy.enemy_id = badge_id
			enemy.defeated_flag = &""
			enemy.defeat_message = ""
			enemy.max_health = 68 if key == "monster_badge" else 100
			enemy.position = _world_position(
				center + Vector3((index % 3 - 1) * 2.5, 0, -5 - (index / 3) * 3)
			)
			enemy.defeated.connect(_on_badge_enemy_defeated)
			add_child(enemy)
	else:
		for index in range(remaining):
			var token = CHALLENGE_TOKEN_SCENE.instantiate()
			token.badge_id = badge_id
			token.token_name = _badge_token_name(key)
			token.position = _world_position(_badge_token_position(key, center, index))
			token.collected.connect(_on_badge_token_collected)
			add_child(token)


func _badge_token_name(badge_id: String) -> String:
	match badge_id:
		"acorn_badge": return "Red Acorn"
		"wrath_egg_badge": return "Cloud Wheel Stage"
		"fire_ball_badge": return "Fire Ball"
		_: return "Purple Trophy"


func _badge_token_position(badge_id: String, center: Vector3, index: int) -> Vector3:
	if badge_id == "tower_badge":
		return center + Vector3(5.0, 6.2, -10)
	if badge_id == "path_badge":
		return center + Vector3(9.0, 2.4, -18)
	var angle := float(index) * 2.39996
	var radius := 4.0 + float(index % 3) * 1.8
	return center + Vector3(cos(angle) * radius, 0.65, sin(angle) * radius - 5.0)


func _on_badge_token_collected(badge_id: StringName) -> void:
	_advance_school_badge(badge_id)


func _on_badge_enemy_defeated(enemy_id: StringName) -> void:
	_advance_school_badge(enemy_id)


func _advance_school_badge(badge_id: StringName) -> void:
	if (
		not GameState.get_story_flag(&"gregor_defeated")
		or GameState.get_quest_state(badge_id) != "active"
	):
		return
	var target := int(GameState.SCHOOL_BADGE_TARGETS.get(String(badge_id), 1))
	var progress := mini(target, GameState.get_quest_progress(badge_id) + 1)
	GameState.set_quest_progress(badge_id, progress)
	if progress >= target:
		GameState.set_story_flag(StringName("%s_earned" % badge_id), true)
		GameState.set_quest_state(badge_id, "complete")
		GameState.add_gold(25)
		GameState.add_experience(75)
		message_requested.emit(
			"Badge earned! TROPHIES ACTIVATED: %d / 8" % GameState.get_school_badge_count()
		)
	else:
		message_requested.emit("%s: %d / %d" % [_badge_token_name(String(badge_id)), progress, target])


func _on_school_region_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or not GameState.get_story_flag(&"gregor_defeated"):
		return
	if current_region_name != "Glade High School":
		_set_tiberius_atmosphere(false)
		current_region_name = "Glade High School"
		if body.has_method("set_checkpoint"):
			body.set_checkpoint(_world_position(Vector3(0, 2.5, -42)))
		region_changed.emit(current_region_name)
		message_requested.emit(
			"Welcome to Glade High School. Earn 8 badges, then enter the big green door to earn your wings."
		)


func _spawn_school_rats() -> void:
	school_rats = school_rats.filter(func(rat: Node) -> bool: return is_instance_valid(rat))
	if not school_rats.is_empty() or GameState.get_quest_state(&"rat_badge") != "active":
		return
	var positions := [
		Vector3(-12, 0, -48), Vector3(10, 0, -47), Vector3(-15, 0, -57),
		Vector3(13, 0, -59), Vector3(-8, 0, -67), Vector3(8, 0, -69),
		Vector3(0, 0, -72),
	]
	var remaining := maxi(0, 7 - GameState.get_quest_progress(&"rat_badge"))
	for index in range(remaining):
		var rat = SCHOOL_RAT_SCENE.instantiate()
		rat.position = _world_position(positions[index])
		rat.defeated.connect(_on_school_enemy_defeated)
		add_child(rat)
		school_rats.append(rat)


func _on_school_enemy_defeated(enemy_id: StringName) -> void:
	if enemy_id != &"school_rat" or GameState.get_quest_state(&"rat_badge") != "active":
		return
	var progress := mini(7, GameState.get_quest_progress(&"rat_badge") + 1)
	GameState.set_quest_progress(&"rat_badge", progress)
	if progress >= 7:
		GameState.set_story_flag(&"rat_badge_earned", true)
		GameState.set_quest_state(&"rat_badge", "complete")
		GameState.add_experience(75)
		message_requested.emit("Badge earned! All 7 giant rats are caught. Seven school badges remain.")
	else:
		message_requested.emit("RATS CAUGHT: %d / 7" % progress)


func _spawn_gregor() -> void:
	if GameState.get_story_flag(&"gregor_defeated") or is_instance_valid(gregor):
		return
	gregor = GREGOR_SCENE.instantiate()
	gregor.position = _world_position(Vector3(7.0, 0.0, -20.0))
	gregor.message_requested.connect(message_requested.emit)
	add_child(gregor)


func _apply_school_gate_state(open: bool) -> void:
	if not is_instance_valid(school_gate):
		return
	school_gate.visible = not open
	if is_instance_valid(school_gate_label):
		school_gate_label.visible = not open
	for child in school_gate.get_children():
		if child is CollisionShape3D:
			child.disabled = open
	if is_instance_valid(school_boundary_barrier):
		school_boundary_barrier.visible = not open
		for child in school_boundary_barrier.get_children():
			if child is CollisionShape3D:
				child.disabled = open


func _build_school_boundary_barrier() -> void:
	var shield_material := prop_factory.material(
		"school_road_aura",
		Color(0.08, 0.55, 0.82, 0.16),
		"",
		0.3,
		Color(0.02, 0.22, 0.38)
	)
	shield_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var barrier := _create_box(
		base_region,
		"SchoolProgressionBarrier",
		Vector3(0, 1.25, -30.2),
		Vector3(190, 2.5, 1.1),
		shield_material,
		true
	)
	school_boundary_barrier = barrier as StaticBody3D
	if is_instance_valid(school_boundary_barrier):
		school_boundary_barrier.add_to_group("school_progression_barrier")


func _build_attacked_overlay() -> void:
	var danger := _material(Color(0.72, 0.16, 0.08))
	for index in range(12):
		var x := -16.0 + float((index * 7) % 32)
		var z := -24.0 + float((index * 11) % 44)
		if index % 3 == 0:
			prop_factory.create_crate(
				attacked_overlay, "DebrisCrate_%02d" % index, _world_position(Vector3(x, 0, z)), 0.85
			)
		elif index % 3 == 1:
			prop_factory.create_rock(
				attacked_overlay, "DebrisRock_%02d" % index, _world_position(Vector3(x, 0, z)), 0.7
			)
		else:
			prop_factory.create_beam(
				attacked_overlay, "DebrisBeam_%02d" % index, _world_position(Vector3(x, 0.18, z)), 0.75
			)
	_create_box(attacked_overlay, "BurningBarricade", Vector3(0, 1.0, -12), Vector3(8, 2, 1.2), danger)
	world_visual_factory.create_ambient_motes(
		attacked_overlay,
		"GladeEmbers",
		_world_position(Vector3(0, 2.8, -10)),
		Vector3(48, 5.0, 64),
		120,
		Color(1.0, 0.24, 0.035, 0.82),
		0.72,
		0.13
	)
	_create_label(attacked_overlay, "GLADE ATTACKED", Vector3(0, 7.0, 8), Color(1.0, 0.36, 0.2))


func _glade_height(local_x: float, local_z: float) -> float:
	var authored_x := local_x / WORLD_SPAN_SCALE
	var authored_z := -70.0 + local_z / WORLD_SPAN_SCALE
	var side_start := 72.0 if authored_z < -34.0 else 28.0
	var side_rise := smoothstep(side_start, 94.0, absf(authored_x))
	var end_rise := smoothstep(170.0, 178.0, absf(authored_z + 70.0))
	var ridge := maxf(side_rise, end_rise)
	var rolling := (
		sin(authored_x * 0.085 + authored_z * 0.025) * 1.15
		+ cos(authored_z * 0.062 - authored_x * 0.018) * 0.8
		+ sin((authored_x + authored_z) * 0.041) * 0.45
	)
	var meadow_ripple := sin(authored_x * 0.15) * cos(authored_z * 0.11) * 0.055
	return -0.08 + meadow_ripple * (1.0 - ridge) + ridge * (3.5 + rolling)


func glade_surface_height(authored_position: Vector3) -> float:
	var base_height := _glade_height(
		authored_position.x * WORLD_SPAN_SCALE,
		(authored_position.z + 70.0) * WORLD_SPAN_SCALE
	)
	var forest_height := _forest_mound_height(
		(authored_position.x - 24.0) * WORLD_SPAN_SCALE,
		(authored_position.z - 8.0) * WORLD_SPAN_SCALE
	)
	return maxf(base_height, forest_height)


func _glade_grounded_position(authored_position: Vector3, lift := 0.035) -> Vector3:
	var grounded := authored_position
	grounded.y += glade_surface_height(authored_position) + lift
	return _world_position(grounded)


func _forest_mound_height(local_x: float, local_z: float) -> float:
	var normalized_x := local_x / (22.0 * WORLD_SPAN_SCALE)
	var normalized_z := local_z / (29.0 * WORLD_SPAN_SCALE)
	var radial := normalized_x * normalized_x + normalized_z * normalized_z
	var mound := pow(clampf(1.0 - radial, 0.0, 1.0), 1.55)
	var asymmetry := 1.0 + normalized_x * 0.08 - normalized_z * 0.05
	return -0.03 + mound * 4.25 * asymmetry


func _tiberius_height(local_x: float, local_z: float) -> float:
	var authored_x := 260.0 + local_x / WORLD_SPAN_SCALE
	var authored_z := -10.0 + local_z / WORLD_SPAN_SCALE
	var lateral_distance := absf(authored_x - 260.0)
	var side_dune := smoothstep(48.0, 74.0, lateral_distance)
	var far_edge := smoothstep(88.0, 97.0, absf(authored_z + 10.0))
	var dune_weight := maxf(side_dune, far_edge)
	var dune_shape := (
		3.1
		+ sin(authored_z * 0.075 + authored_x * 0.025) * 1.0
		+ cos(authored_z * 0.037 - authored_x * 0.09) * 0.65
	)
	var sand_ripple := sin(authored_x * 0.21 + authored_z * 0.08) * 0.045
	return -0.09 + sand_ripple * (1.0 - dune_weight) + dune_weight * dune_shape


func _mound_height(
	local_x: float,
	local_z: float,
	radius: Vector2,
	height: float,
	seed: float
) -> float:
	var normalized_x := local_x / maxf(0.1, radius.x)
	var normalized_z := local_z / maxf(0.1, radius.y)
	var radial := normalized_x * normalized_x + normalized_z * normalized_z
	var profile := pow(clampf(1.0 - radial, 0.0, 1.0), 1.45)
	var organic := 1.0 + sin(normalized_x * 3.2 + seed) * 0.055 + cos(normalized_z * 3.7 - seed) * 0.045
	return -0.035 + profile * height * organic


func _authored_curve(points: Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	for point in points:
		result.append(_world_position(point))
	return result


func _create_mound(
	parent: Node3D,
	mound_name: String,
	center: Vector3,
	radius: Vector2,
	height: float,
	material: Material,
	seed: float
) -> Node3D:
	var world_radius := Vector2(radius.x * WORLD_SPAN_SCALE, radius.y * WORLD_SPAN_SCALE)
	return terrain_factory.create_heightfield(
		parent,
		mound_name,
		_world_position(center),
		world_radius * 2.0,
		Vector2i(18, 22),
		material,
		_mound_height.bind(world_radius, height, seed),
		true
	)


func _create_checker_court(
	parent: Node3D,
	court_name: String,
	center: Vector3,
	size: Vector2,
	columns: int,
	rows: int
) -> Node3D:
	var root := Node3D.new()
	root.name = court_name
	root.add_to_group("world_visual")
	root.add_to_group("checker_court")
	parent.add_child(root)
	var pale := _material(
		Color(0.74, 0.78, 0.82), "res://assets/textures/castle_stone.png", 0.28
	)
	var dark := _material(
		Color(0.16, 0.21, 0.27), "res://assets/textures/castle_stone.png", 0.25
	)
	var tile_size := Vector2(size.x / float(columns), size.y / float(rows))
	for row in range(rows):
		for column in range(columns):
			var tile_position := center + Vector3(
				-size.x * 0.5 + tile_size.x * (float(column) + 0.5),
				0,
				-size.y * 0.5 + tile_size.y * (float(row) + 0.5)
			)
			_create_box(
				root,
				"Tile_%02d_%02d" % [row, column],
				tile_position,
				Vector3(tile_size.x * 0.985, 0.055, tile_size.y * 0.985),
				pale if (row + column) % 2 == 0 else dark,
				false
			)
	return root


func _create_school_patch(
	patch_name: String,
	center: Vector3,
	radius: Vector2,
	material: Material,
	edge_seed: float
) -> Node3D:
	return terrain_factory.create_organic_patch(
		base_region,
		patch_name,
		_world_position(center),
		Vector2(radius.x * WORLD_SPAN_SCALE, radius.y * WORLD_SPAN_SCALE),
		material,
		edge_seed
	)


func _create_box(
	parent: Node3D,
	box_name: String,
	position_value: Vector3,
	size: Vector3,
	material: Material,
	with_collision := true,
	apply_world_scale := true
) -> Node3D:
	var final_position := _world_position(position_value) if apply_world_scale else position_value
	var final_size := _world_size(size) if apply_world_scale else size
	var root: Node3D
	if with_collision:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = final_size
		collision.shape = shape
		body.add_child(collision)
		root = body
	else:
		root = Node3D.new()
	root.name = box_name
	root.position = final_position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = final_size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	root.add_child(mesh_instance)
	parent.add_child(root)
	return root


func _create_label(
	parent: Node3D,
	text: String,
	position_value: Vector3,
	color: Color,
	apply_world_scale := true
) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = _world_position(position_value) if apply_world_scale else position_value
	label.font_size = 64
	label.modulate = color
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	return label


func _material(
	color: Color, texture_path := "", uv_scale := 0.3
) -> StandardMaterial3D:
	var material := prop_factory.material("world_%s" % color, color, texture_path, uv_scale)
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _world_position(position_value: Vector3) -> Vector3:
	return Vector3(
		position_value.x * WORLD_SPAN_SCALE,
		position_value.y,
		position_value.z * WORLD_SPAN_SCALE
	)


func _world_size(size: Vector3) -> Vector3:
	return Vector3(size.x * WORLD_SPAN_SCALE, size.y, size.z * WORLD_SPAN_SCALE)
