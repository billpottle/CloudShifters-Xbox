extends Node3D

signal world_state_changed(attacked: bool)
signal message_requested(message: String)
signal region_changed(region_name: String)

const SOURCE_LAYOUT_ORIGIN := Vector3(30.0, 9.0, 30.0)
const SOURCE_LAYOUT_SCALE := 0.65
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
const BADGE_CENTERS := {
	"acorn_badge": Vector3(-11, 0, -47),
	"wrath_egg_badge": Vector3(11, 0, -47),
	"monster_badge": Vector3(-11, 0, -56),
	"cave_badge": Vector3(11, 0, -56),
	"tower_badge": Vector3(-11, 0, -68),
	"path_badge": Vector3(11, 0, -68),
	"fire_ball_badge": Vector3(0, 0, -75),
}

var current_region_name := "Glade"
var base_region: Node3D
var attacked_overlay: Node3D
var recovered_layout: Node3D
var ground_material: StandardMaterial3D
var school_gate: Node3D
var school_gate_label: Label3D
var gregor: Node3D
var school_rats: Array[Node] = []
var spawned_badge_challenges: Dictionary = {}
var ins_kade: Node3D
var attacked_act: Node3D
var cypher: Node3D
var village_invaders: Array[Node] = []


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
	add_child(recovered_layout)
	_build_glade_base()
	_build_recovered_assembly_layout()
	_build_gameplay_slice()
	_build_school_region()
	_build_attacked_overlay()
	_apply_story_state(GameState.get_story_flag("glade_attacked"))
	_apply_school_gate_state(GameState.get_story_flag(&"gregor_defeated"))
	if GameState.get_story_flag(&"glade_attacked"):
		_ensure_attacked_act()
		current_region_name = "Glade Attacked"
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	GameState.quest_changed.connect(_on_quest_changed)


func toggle_glade_state() -> void:
	GameState.toggle_story_flag("glade_attacked")


func toggle_recovered_layout() -> bool:
	recovered_layout.visible = not recovered_layout.visible
	return recovered_layout.visible


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"glade_attacked":
		_apply_story_state(value)
	elif flag_name == &"gregor_defeated":
		_apply_school_gate_state(value)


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


func _apply_story_state(attacked: bool) -> void:
	attacked_overlay.visible = attacked
	ground_material.albedo_color = (
		Color(0.23, 0.32, 0.18) if attacked else Color(0.28, 0.56, 0.22)
	)
	world_state_changed.emit(attacked)


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.22, 0.52, 0.82)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.76, 0.9)
	environment.ambient_light_energy = 0.75
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _build_glade_base() -> void:
	ground_material = _material(Color(0.28, 0.56, 0.22))
	_create_box(base_region, "GladeGround", Vector3(0, -0.5, 0), Vector3(150, 1, 150), ground_material)

	var path_material := _material(Color(0.55, 0.42, 0.24))
	_create_box(base_region, "VillagePath", Vector3(0, 0.03, -5), Vector3(7, 0.12, 55), path_material)

	var stone := _material(Color(0.42, 0.48, 0.52))
	var wood := _material(Color(0.38, 0.22, 0.11))
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -18.0 + float(index) * 7.0
		_create_box(base_region, "House_%02d" % index, Vector3(side * 9.0, 1.5, z), Vector3(6, 3, 5), wood)
		_create_box(base_region, "Roof_%02d" % index, Vector3(side * 9.0, 3.4, z), Vector3(6.8, 0.8, 5.8), stone, false)

	_create_box(base_region, "SchoolLeftGatehouse", Vector3(-7, 1.5, -31), Vector3(6, 3, 8), stone)
	_create_box(base_region, "SchoolRightGatehouse", Vector3(7, 1.5, -31), Vector3(6, 3, 8), stone)
	_create_box(base_region, "SchoolTower", Vector3(0, 6.0, -61), Vector3(8, 12, 7), stone)
	_create_box(base_region, "ForestRise", Vector3(24, 2.0, 8), Vector3(18, 4, 25), ground_material)
	_create_box(base_region, "CloudRoad", Vector3(-22, 4.0, -5), Vector3(15, 1, 7), _material(Color(0.8, 0.88, 0.95)))

	_create_label(base_region, "GLADE", Vector3(0, 5.5, 9), Color(0.85, 1.0, 0.82))
	_create_label(base_region, "SCHOOL", Vector3(0, 11.5, -34), Color(0.9, 0.94, 1.0))
	_create_label(base_region, "FOREST", Vector3(24, 6.0, 8), Color(0.78, 0.94, 0.7))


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

	var grouped_material := _material(Color(0.95, 0.56, 0.18, 0.48))
	var root_material := _material(Color(0.2, 0.72, 0.9, 0.48))
	var building_material := _material(Color(0.72, 0.45, 0.24, 0.82))
	var foliage_material := _material(Color(0.2, 0.66, 0.25, 0.82))
	var rock_material := _material(Color(0.48, 0.52, 0.56, 0.82))
	var character_material := _material(Color(0.86, 0.3, 0.72, 0.88))
	var other_material := _material(Color(0.55, 0.4, 0.86, 0.82))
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
		if Vector2(recovered_position.x, recovered_position.z).length() > 72.0:
			continue
		var member_count := int(anchor.get("member_count", 0))
		var marker_height := clampf(0.8 + sqrt(float(maxi(member_count, 1))) * 0.32, 1.0, 3.8)
		recovered_position.y = marker_height * 0.5
		_create_box(
			recovered_layout,
			"AssemblyAnchor_%04d" % int(anchor.get("object_index", visible_count)),
			recovered_position,
			Vector3(0.55, marker_height, 0.55),
			grouped_material if bool(anchor.get("grouped", false)) else root_material,
			false
		)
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
		if Vector2(recovered_position.x, recovered_position.z).length() > 72.0:
			continue
		var source_url := str(placement.get("source_url", "")).to_lower()
		var marker_material: Material = other_material
		var proxy_size := Vector3(0.28, 0.28, 0.28)
		if placement.get("kind", "") == "CHAR":
			marker_material = character_material
			proxy_size = Vector3(0.7, 1.8, 0.7)
		elif "/foliage/" in source_url or "/plant" in source_url:
			marker_material = foliage_material
			proxy_size = Vector3(0.55, 1.8, 0.55)
		elif "/rock/" in source_url:
			marker_material = rock_material
			proxy_size = Vector3(0.9, 0.65, 0.9)
		elif "house" in source_url:
			marker_material = building_material
			proxy_size = Vector3(4.4, 3.2, 4.4)
		elif "door" in source_url:
			marker_material = building_material
			proxy_size = Vector3(0.75, 1.9, 0.22)
		elif "window" in source_url:
			marker_material = building_material
			proxy_size = Vector3(0.7, 0.8, 0.18)
		elif "beam" in source_url:
			marker_material = building_material
			proxy_size = Vector3(0.28, 0.28, 2.3)
		elif "chimney" in source_url:
			marker_material = building_material
			proxy_size = Vector3(0.75, 1.7, 0.75)
		elif "dormer" in source_url:
			marker_material = building_material
			proxy_size = Vector3(1.2, 1.0, 1.0)
		elif (
			"fence" in source_url
			or "wall" in source_url
			or "column" in source_url
		):
			marker_material = building_material
			proxy_size = Vector3(1.5, 1.2, 0.35)
		var resolved_scale := clampf(float(placement.get("uniform_scale", 1.0)), 0.25, 2.5)
		proxy_size *= resolved_scale
		var parent_y := float(
			anchor_heights.get(int(placement.get("parent_assembly_index", -1)), source_position.y)
		)
		recovered_position.y = maxf(
			proxy_size.y * 0.5,
			(source_position.y - parent_y) * SOURCE_LAYOUT_SCALE + proxy_size.y * 0.5
		)
		_create_box(
			recovered_layout,
			"ResolvedObject_%04d" % int(placement.get("object_index", resolved_count)),
			recovered_position,
			proxy_size,
			marker_material,
			"house" in source_url
		)
		resolved_count += 1
	if visible_count > 0:
		_create_label(
			recovered_layout,
			"RECOVERED LAYOUT: %d GROUPS / %d OBJECTS" % [visible_count, resolved_count],
			Vector3(0, 7.0, 34),
			Color(0.74, 0.92, 1.0)
		)


func _build_gameplay_slice() -> void:
	var lep = QUEST_NPC_SCENE.instantiate()
	lep.position = Vector3(27.5, 0.0, -8.5)
	lep.message_requested.connect(message_requested.emit)
	add_child(lep)
	if not GameState.get_story_flag(&"first_shade_defeated"):
		var shade = ENEMY_SCENE.instantiate()
		shade.position = Vector3(20.0, 0.0, -18.0)
		shade.message_requested.connect(message_requested.emit)
		add_child(shade)
	var barrier_material := _material(Color(0.72, 0.08, 0.04, 0.92))
	school_gate = _create_box(
		base_region,
		"SchoolRoadBarrier",
		Vector3(0.0, 1.25, -25.5),
		Vector3(8.5, 2.5, 0.8),
		barrier_material,
		true
	)
	school_gate_label = _create_label(
		base_region, "SCHOOL ROAD BLOCKED", Vector3(0, 4.0, -25.5), Color(1.0, 0.4, 0.2)
	)
	if GameState.get_quest_state(&"clear_school_road") == "active":
		_spawn_gregor()


func _build_school_region() -> void:
	var path_material := _material(Color(0.55, 0.42, 0.24))
	var campus_material := _material(Color(0.33, 0.5, 0.3))
	var school_material := _material(Color(0.4, 0.46, 0.52))
	var awning_material := _material(Color(0.08, 0.62, 0.23))
	_create_box(base_region, "SchoolApproach", Vector3(0, 0.03, -48), Vector3(7, 0.12, 38), path_material)
	_create_box(base_region, "SchoolCourtyard", Vector3(0, 0.02, -58), Vector3(44, 0.1, 34), campus_material)
	_create_box(base_region, "SchoolWestWing", Vector3(-17, 3, -60), Vector3(8, 6, 24), school_material)
	_create_box(base_region, "SchoolEastWing", Vector3(17, 3, -60), Vector3(8, 6, 24), school_material)
	_create_box(base_region, "GreenAwning", Vector3(0, 2.4, -43), Vector3(8, 0.35, 4), awning_material, false)
	_create_label(base_region, "RAT BADGE", Vector3(0, 4.0, -43), Color(0.55, 1.0, 0.58))

	var instructor = SCHOOL_INSTRUCTOR_SCENE.instantiate()
	instructor.position = Vector3(0, 0, -43)
	instructor.message_requested.connect(message_requested.emit)
	add_child(instructor)

	var transition := Area3D.new()
	transition.name = "SchoolRegionTransition"
	transition.position = Vector3(0, 1.5, -36)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(12, 3, 2)
	collision.shape = shape
	transition.add_child(collision)
	transition.body_entered.connect(_on_school_region_entered)
	add_child(transition)

	if GameState.get_quest_state(&"rat_badge") == "active":
		_spawn_school_rats()
	_build_remaining_badge_stations()
	_build_final_school_challenge()


func _build_remaining_badge_stations() -> void:
	var definitions := {
		"acorn_badge": ["Acorn Instructor", "Collect all 9 red acorns. Watch out for the shooters."],
		"wrath_egg_badge": ["Maze Instructor", "Navigate the cloud maze and find 10 purple Wrath Eggs."],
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
		station.position = center
		station.message_requested.connect(message_requested.emit)
		station.challenge_requested.connect(_on_badge_challenge_requested)
		add_child(station)
		if GameState.get_quest_state(StringName(badge_id)) == "active":
			_spawn_badge_challenge(StringName(badge_id))
	_build_traversal_proxies()


func _build_traversal_proxies() -> void:
	var cloud_material := _material(Color(0.78, 0.88, 0.96))
	for index in range(5):
		_create_box(
			base_region,
			"TowerStep_%02d" % index,
			Vector3(-16 + index * 1.8, 0.5 + index * 0.8, -72),
			Vector3(2.2, 1.0, 2.2),
			cloud_material
		)
	for index in range(6):
		_create_box(
			base_region,
			"PathTile_%02d" % index,
			Vector3(8 + index * 1.7, 0.35 + (index % 2) * 0.55, -73 - index * 1.8),
			Vector3(1.4, 0.7, 1.4),
			cloud_material
		)


func _build_final_school_challenge() -> void:
	var arena_material := _material(Color(0.23, 0.28, 0.38))
	_create_box(base_region, "FinalApproach", Vector3(0, 0.03, -85), Vector3(8, 0.12, 20), arena_material)
	_create_box(base_region, "FinalArena", Vector3(0, 0.02, -96), Vector3(26, 0.1, 20), arena_material)
	var door = FINAL_SCHOOL_DOOR_SCENE.instantiate()
	door.position = Vector3(0, 0, -83)
	door.message_requested.connect(message_requested.emit)
	door.challenge_requested.connect(_spawn_ins_kade)
	add_child(door)
	if GameState.get_quest_state(&"wings_final") == "active":
		_spawn_ins_kade()
	var return_portal = RETURN_PORTAL_SCENE.instantiate()
	return_portal.position = Vector3(0, 0, -104)
	return_portal.message_requested.connect(message_requested.emit)
	return_portal.return_requested.connect(_return_to_attacked_glade)
	add_child(return_portal)


func _spawn_ins_kade() -> void:
	if GameState.get_story_flag(&"has_wings") or is_instance_valid(ins_kade):
		return
	ins_kade = INS_KADE_SCENE.instantiate()
	ins_kade.position = Vector3(0, 0, -96)
	ins_kade.message_requested.connect(message_requested.emit)
	add_child(ins_kade)


func _return_to_attacked_glade() -> void:
	GameState.set_story_flag(&"glade_attacked", true)
	if GameState.get_quest_state(&"attacked_return") == "locked":
		GameState.set_quest_state(&"attacked_return", "active")
	_ensure_attacked_act()
	current_region_name = "Glade Attacked"
	region_changed.emit(current_region_name)
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		players[0].global_position = Vector3(0, 2.5, 9)
	message_requested.emit("It's not a moment too soon. Tiberius has attacked the village!")


func _ensure_attacked_act() -> void:
	if is_instance_valid(attacked_act):
		return
	attacked_act = Node3D.new()
	attacked_act.name = "AttackedGladeAct"
	add_child(attacked_act)
	var tal = TAL_SCENE.instantiate()
	tal.position = Vector3(3, 0, 7)
	tal.message_requested.connect(message_requested.emit)
	tal.defense_requested.connect(_spawn_village_invaders)
	attacked_act.add_child(tal)
	var gur = GUR_SCENE.instantiate()
	gur.position = Vector3(-2, 0, 8)
	attacked_act.add_child(gur)
	if GameState.get_quest_state(&"village_defense") == "active":
		_spawn_village_invaders()
	if GameState.get_quest_state(&"defeat_cypher") == "active":
		_spawn_cypher()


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
		invader.position = positions[index]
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
	cypher.position = Vector3(24, 4.5, 8)
	cypher.message_requested.connect(message_requested.emit)
	attacked_act.add_child(cypher)


func _on_badge_challenge_requested(badge_id: StringName) -> void:
	_spawn_badge_challenge(badge_id)


func _spawn_badge_challenge(badge_id: StringName) -> void:
	var key := String(badge_id)
	if spawned_badge_challenges.get(key, false):
		return
	spawned_badge_challenges[key] = true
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
			enemy.position = center + Vector3((index % 3 - 1) * 2.5, 0, -5 - (index / 3) * 3)
			enemy.defeated.connect(_on_badge_enemy_defeated)
			add_child(enemy)
	else:
		for index in range(remaining):
			var token = CHALLENGE_TOKEN_SCENE.instantiate()
			token.badge_id = badge_id
			token.token_name = _badge_token_name(key)
			token.position = _badge_token_position(key, center, index)
			token.collected.connect(_on_badge_token_collected)
			add_child(token)


func _badge_token_name(badge_id: String) -> String:
	match badge_id:
		"acorn_badge": return "Red Acorn"
		"wrath_egg_badge": return "Wrath Egg"
		"fire_ball_badge": return "Fire Ball"
		_: return "Purple Trophy"


func _badge_token_position(badge_id: String, center: Vector3, index: int) -> Vector3:
	if badge_id == "tower_badge":
		return Vector3(-8.8, 5.2, -72)
	if badge_id == "path_badge":
		return Vector3(16.5, 2.0, -82)
	var angle := float(index) * 2.39996
	var radius := 4.0 + float(index % 3) * 1.8
	return center + Vector3(cos(angle) * radius, 0.65, sin(angle) * radius - 5.0)


func _on_badge_token_collected(badge_id: StringName) -> void:
	_advance_school_badge(badge_id)


func _on_badge_enemy_defeated(enemy_id: StringName) -> void:
	_advance_school_badge(enemy_id)


func _advance_school_badge(badge_id: StringName) -> void:
	if GameState.get_quest_state(badge_id) != "active":
		return
	var target := int(GameState.SCHOOL_BADGE_TARGETS.get(String(badge_id), 1))
	var progress := mini(target, GameState.get_quest_progress(badge_id) + 1)
	GameState.set_quest_progress(badge_id, progress)
	if progress >= target:
		GameState.set_story_flag(StringName("%s_earned" % badge_id), true)
		GameState.set_quest_state(badge_id, "complete")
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
		current_region_name = "Glade High School"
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
		rat.position = positions[index]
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
	gregor.position = Vector3(7.0, 0.0, -20.0)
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


func _build_attacked_overlay() -> void:
	var ash := _material(Color(0.17, 0.14, 0.13))
	var danger := _material(Color(0.72, 0.16, 0.08))
	for index in range(12):
		var x := -16.0 + float((index * 7) % 32)
		var z := -24.0 + float((index * 11) % 44)
		_create_box(
			attacked_overlay,
			"Debris_%02d" % index,
			Vector3(x, 0.35, z),
			Vector3(1.4 + (index % 3), 0.7, 0.9),
			ash,
			false
		)
	_create_box(attacked_overlay, "BurningBarricade", Vector3(0, 1.0, -12), Vector3(8, 2, 1.2), danger)
	_create_label(attacked_overlay, "GLADE ATTACKED", Vector3(0, 7.0, 8), Color(1.0, 0.36, 0.2))


func _create_box(
	parent: Node3D,
	box_name: String,
	position_value: Vector3,
	size: Vector3,
	material: Material,
	with_collision := true
) -> Node3D:
	var root: Node3D
	if with_collision:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		root = body
	else:
		root = Node3D.new()
	root.name = box_name
	root.position = position_value
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	root.add_child(mesh_instance)
	parent.add_child(root)
	return root


func _create_label(parent: Node3D, text: String, position_value: Vector3, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.position = position_value
	label.font_size = 64
	label.modulate = color
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	return label


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
