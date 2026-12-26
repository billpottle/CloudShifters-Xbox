extends Node3D

const CAMPAIGN_CHECKS := preload("res://tests/campaign_checks.gd")

@onready var world: Node3D = $World
@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	_ensure_input_map()
	world.world_state_changed.connect(_on_world_state_changed)
	world.message_requested.connect(hud.show_message)
	world.region_changed.connect(_on_region_changed)
	world.shop_requested.connect(hud.open_shop)
	world.region_load_started.connect(hud.show_loading_screen)
	world.region_load_finished.connect(hud.hide_loading_screen)
	hud.bind_world(world)
	hud.bind_player(player)
	_on_world_state_changed(GameState.get_story_flag("glade_attacked"))
	_on_region_changed(world.current_region_name)
	if "--streaming-benchmark" in OS.get_cmdline_user_args():
		call_deferred("_run_streaming_benchmark")
	elif "--gameplay-smoke-test" in OS.get_cmdline_user_args():
		call_deferred("_run_gameplay_smoke_test")
	elif "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("_run_smoke_test")
	elif "--capture-tiberius" in OS.get_cmdline_user_args():
		call_deferred("_capture_tiberius_preview")
	elif "--capture-palace" in OS.get_cmdline_user_args():
		call_deferred("_capture_palace_preview")
	elif "--capture-glade" in OS.get_cmdline_user_args():
		call_deferred("_capture_glade_preview")
	elif "--capture-village" in OS.get_cmdline_user_args():
		call_deferred("_capture_village_preview")
	elif "--capture-resident" in OS.get_cmdline_user_args():
		call_deferred("_capture_resident_preview")
	elif "--capture-mist-lake" in OS.get_cmdline_user_args():
		call_deferred("_capture_mist_lake_preview")
	elif "--capture-river" in OS.get_cmdline_user_args():
		call_deferred("_capture_river_preview")
	elif "--capture-spring" in OS.get_cmdline_user_args():
		call_deferred("_capture_spring_preview")
	elif "--capture-hud" in OS.get_cmdline_user_args():
		call_deferred("_capture_hud_preview")
	elif "--capture-character" in OS.get_cmdline_user_args():
		call_deferred("_capture_character_preview")
	elif "--capture-weapon" in OS.get_cmdline_user_args():
		call_deferred("_capture_weapon_preview")
	elif "--capture-school" in OS.get_cmdline_user_args():
		call_deferred("_capture_school_preview")
	elif "--capture-menu" in OS.get_cmdline_user_args():
		call_deferred("_capture_menu_preview")
	elif "--capture-level-up" in OS.get_cmdline_user_args():
		call_deferred("_capture_level_up_preview")
	elif "--capture-loading" in OS.get_cmdline_user_args():
		call_deferred("_capture_loading_preview")
	elif "--capture-shop" in OS.get_cmdline_user_args():
		call_deferred("_capture_shop_preview")
	elif "--capture-cloud-wheel" in OS.get_cmdline_user_args():
		call_deferred("_capture_cloud_wheel_preview")
	elif "--capture-cloudwalk" in OS.get_cmdline_user_args():
		call_deferred("_capture_cloudwalk_preview")
	elif "--capture-forest" in OS.get_cmdline_user_args():
		call_deferred("_capture_forest_preview")
	elif "--capture-creatures" in OS.get_cmdline_user_args():
		call_deferred("_capture_creatures_preview")
	elif "--capture-skyreach" in OS.get_cmdline_user_args():
		call_deferred("_capture_skyreach_preview")
	elif "--capture-skyreach-base" in OS.get_cmdline_user_args():
		call_deferred("_capture_skyreach_base_preview")
	elif "--school-preview" in OS.get_cmdline_user_args():
		call_deferred("_run_school_preview")
	elif "--attacked-preview" in OS.get_cmdline_user_args():
		call_deferred("_run_attacked_preview")
	elif "--tiberius-preview" in OS.get_cmdline_user_args():
		call_deferred("_run_tiberius_preview")
	else:
		world.restore_checkpoint(player)


func _on_world_state_changed(attacked: bool) -> void:
	hud.set_world_state(attacked)
	AudioManager.set_world_context(world.current_region_name, attacked)


func _on_region_changed(region_name: String) -> void:
	hud.set_region(region_name)
	AudioManager.set_world_context(region_name, GameState.get_story_flag(&"glade_attacked"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_world_state"):
		world.toggle_glade_state()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_recovered_layout"):
		var visible: bool = world.toggle_recovered_layout()
		hud.show_status("Recovered layout %s" % ("shown" if visible else "hidden"))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("save_game"):
		var error := GameState.save_game()
		hud.show_status("Game saved" if error == OK else "Save failed: %s" % error_string(error))
		get_viewport().set_input_as_handled()


func _run_streaming_benchmark() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	var resident: Dictionary = world.streaming_summary()
	await world.ensure_region_loaded_for_test(&"school")
	var school_active: Dictionary = world.streaming_summary()
	await world.unload_region_for_test(&"school")
	await world.ensure_region_loaded_for_test(&"tiberius")
	var tiberius_active: Dictionary = world.streaming_summary()
	await world.ensure_region_loaded_for_test(&"school")
	var legacy_equivalent: Dictionary = world.streaming_summary()
	await world.unload_region_for_test(&"school")
	await world.unload_region_for_test(&"tiberius")
	var released: Dictionary = world.streaming_summary()
	var legacy_nodes := int(legacy_equivalent.get("total_nodes", 0))
	var resident_nodes := int(resident.get("total_nodes", 0))
	var resident_node_reduction := 0.0
	if legacy_nodes > 0:
		resident_node_reduction = 100.0 * float(legacy_nodes - resident_nodes) / float(legacy_nodes)
	var result := {
		"resident_glade": resident,
		"school_active": school_active,
		"tiberius_active": tiberius_active,
		"legacy_all_regions_equivalent": legacy_equivalent,
		"released_back_to_glade": released,
		"resident_node_reduction_percent": snappedf(resident_node_reduction, 0.1),
		"resident_nodes_avoided": legacy_nodes - resident_nodes,
		"loading_screen_ready": bool(hud.hud_summary().get("loading_screen", false)),
	}
	var passed := (
		not bool(resident.get("school_loaded", true))
		and not bool(resident.get("tiberius_loaded", true))
		and bool(school_active.get("school_loaded", false))
		and not bool(school_active.get("tiberius_loaded", true))
		and not bool(tiberius_active.get("school_loaded", true))
		and bool(tiberius_active.get("tiberius_loaded", false))
		and bool(legacy_equivalent.get("school_loaded", false))
		and bool(legacy_equivalent.get("tiberius_loaded", false))
		and not bool(released.get("school_loaded", true))
		and not bool(released.get("tiberius_loaded", true))
		and bool(result.get("loading_screen_ready", false))
	)
	result["passed"] = passed
	print("CLOUD_SHIFTERS_STREAMING_BENCHMARK ", JSON.stringify(result))
	get_tree().quit(0 if passed else 1)


func _run_smoke_test() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	var streaming_initial: Dictionary = world.streaming_summary()
	await world.ensure_region_loaded_for_test(&"school")
	await world.ensure_region_loaded_for_test(&"tiberius")
	var streaming_loaded: Dictionary = world.streaming_summary()
	var player_nodes := get_tree().get_nodes_in_group("player")
	var source_region_count := _read_source_region_count()
	var player_visual_state: Dictionary = (
		player.visuals.visual_summary()
		if player.visuals.has_method("visual_summary")
		else {"part_count": player.visuals.get_child_count()}
	)
	var character_part_count := int(player_visual_state.get("part_count", 0))
	var arrow_key_count := int(_action_has_key(&"move_forward", KEY_UP))
	arrow_key_count += int(_action_has_key(&"move_back", KEY_DOWN))
	arrow_key_count += int(_action_has_key(&"move_left", KEY_LEFT))
	arrow_key_count += int(_action_has_key(&"move_right", KEY_RIGHT))
	var camera_controls: Dictionary = player.camera_control_summary()
	var camera_reset_key := _action_has_key(&"camera_reset", KEY_Q)
	var attack_keyboard := _action_has_key(&"attack", KEY_F)
	var attack_mouse := _action_has_mouse_button(&"attack", MOUSE_BUTTON_LEFT)
	var attack_controller := _action_has_joy_button(&"attack", JOY_BUTTON_B)
	var aura_burst_keyboard := _action_has_key(&"aura_burst", KEY_G)
	var aura_burst_controller := _action_has_joy_button(&"aura_burst", JOY_BUTTON_Y)
	var sprint_keyboard := _action_has_key(&"sprint", KEY_CTRL)
	var sprint_controller := _action_has_joy_button(&"sprint", JOY_BUTTON_LEFT_STICK)
	var menu_controller_stick := (
		_action_has_joy_axis(&"menu_up", JOY_AXIS_LEFT_Y, -1.0)
		and _action_has_joy_axis(&"menu_down", JOY_AXIS_LEFT_Y, 1.0)
	)
	InputPrompts.set_controller_mode(false)
	var controller_mode_event := InputEventJoypadButton.new()
	controller_mode_event.button_index = JOY_BUTTON_X
	controller_mode_event.pressed = true
	InputPrompts.observe_event(controller_mode_event)
	var controller_mode_switches := InputPrompts.using_controller
	var keyboard_mode_event := InputEventKey.new()
	keyboard_mode_event.physical_keycode = KEY_W
	keyboard_mode_event.pressed = true
	InputPrompts.observe_event(keyboard_mode_event)
	var keyboard_mode_switches := not InputPrompts.using_controller
	var movement_start := player.global_position
	var up_press := InputEventKey.new()
	up_press.physical_keycode = KEY_UP
	up_press.pressed = true
	Input.parse_input_event(up_press)
	for _frame in range(12):
		await get_tree().physics_frame
	var up_release := InputEventKey.new()
	up_release.physical_keycode = KEY_UP
	up_release.pressed = false
	Input.parse_input_event(up_release)
	var arrow_movement_distance := Vector2(
		player.global_position.x, player.global_position.z
	).distance_to(Vector2(movement_start.x, movement_start.z))
	var arrow_key_moves_player := arrow_movement_distance > 0.2
	player.global_position = movement_start
	player.velocity = Vector3.ZERO
	var sprint_press := InputEventKey.new()
	sprint_press.physical_keycode = KEY_CTRL
	sprint_press.pressed = true
	Input.parse_input_event(up_press)
	Input.parse_input_event(sprint_press)
	for _frame in range(2):
		await get_tree().physics_frame
	var sprint_activates: bool = Input.is_action_pressed("sprint")
	var sprint_release := InputEventKey.new()
	sprint_release.physical_keycode = KEY_CTRL
	sprint_release.pressed = false
	Input.parse_input_event(up_release)
	Input.parse_input_event(sprint_release)
	player.global_position = movement_start
	player.velocity = Vector3.ZERO
	player.attack_cooldown = 0.0
	var mouse_attack := InputEventMouseButton.new()
	mouse_attack.button_index = MOUSE_BUTTON_LEFT
	mouse_attack.pressed = true
	player._unhandled_input(mouse_attack)
	var left_click_triggers_attack: bool = player.attack_cooldown > 0.0
	var mouse_attack_deals_damage := false
	var attack_test_enemy := get_tree().get_first_node_in_group("enemy") as Node3D
	if is_instance_valid(attack_test_enemy):
		var attack_test_origin := player.global_position
		var enemy_health_before := int(attack_test_enemy.get("health"))
		player.global_position = attack_test_enemy.global_position + Vector3(0.0, 0.0, 1.6)
		player.attack_cooldown = 0.0
		player._unhandled_input(mouse_attack)
		mouse_attack_deals_damage = int(attack_test_enemy.get("health")) < enemy_health_before
		player.global_position = attack_test_origin
		player.velocity = Vector3.ZERO
	player.attack_cooldown = 0.0
	GameState.set_player_health(int(GameState.player.get("max_health", 100)))
	player.invulnerability_time = 0.0
	player.take_damage(7)
	var health_after_first_hit := int(GameState.player.get("health", 0))
	player.take_damage(7)
	var hit_protection_works := int(GameState.player.get("health", 0)) == health_after_first_hit
	GameState.set_player_health(int(GameState.player.get("max_health", 100)))
	player.invulnerability_time = 0.0
	player.health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	var recovery_checkpoint: Vector3 = player.global_position
	player.set_checkpoint(recovery_checkpoint)
	player.global_position += Vector3(1.5, 0, 0)
	player.take_damage(int(GameState.player.get("max_health", 100)) + 10)
	await get_tree().create_timer(player.respawn_delay + 0.2).timeout
	var recovery_horizontal_distance := Vector2(
		player.global_position.x, player.global_position.z
	).distance_to(Vector2(recovery_checkpoint.x, recovery_checkpoint.z))
	var death_recovery_works: bool = (
		not player.recovering_from_defeat
		and recovery_horizontal_distance < 0.08
		and int(GameState.player.get("health", 0)) == int(GameState.player.get("max_health", 100))
		and player.invulnerability_time > 0.0
	)
	player.invulnerability_time = 0.0
	var had_wings := GameState.get_story_flag(&"has_wings")
	GameState.set_story_flag(&"has_wings", false)
	var rescue_count_before := GameState.get_rescue_count()
	player.global_position = Vector3(
		recovery_checkpoint.x, player.fall_rescue_height - 1.5, recovery_checkpoint.z
	)
	player.velocity = Vector3(0.0, -4.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().create_timer(player.respawn_delay + 0.2).timeout
	var fall_rescue_horizontal_distance := Vector2(
		player.global_position.x, player.global_position.z
	).distance_to(Vector2(recovery_checkpoint.x, recovery_checkpoint.z))
	var fall_rescue_works: bool = (
		GameState.get_rescue_count() == rescue_count_before + 1
		and not player.recovering_from_defeat
		and fall_rescue_horizontal_distance < 0.08
		and int(GameState.player.get("health", 0)) == int(GameState.player.get("max_health", 100))
	)
	GameState.set_story_flag(&"has_wings", had_wings)
	player.invulnerability_time = 0.0
	var water_movement_works := false
	var water_feedback_works := false
	var water_test_snapshot: Dictionary = {}
	var deep_water := world.find_child("MistLakeSwimVolume", true, false) as Area3D
	if is_instance_valid(deep_water):
		var pre_water_position: Vector3 = player.global_position
		var splash_sfx_before := int(AudioManager.audio_summary().get("sfx_play_count", 0))
		player.enter_water(deep_water, 0.22, true, "Mist Lake")
		player.global_position = world.authored_to_world(Vector3(-53.0, -0.82, -18.0))
		await get_tree().physics_frame
		await get_tree().physics_frame
		var swimming_state: Dictionary = player.combat_summary()
		water_test_snapshot = swimming_state
		water_movement_works = (
			bool(swimming_state.get("swimming", false))
			and int(swimming_state.get("water_contacts", 0)) >= 1
			and float(swimming_state.get("swim_speed", 0.0))
			< float(swimming_state.get("move_speed", 0.0))
		)
		water_feedback_works = (
			get_tree().get_nodes_in_group("water_splash").size() >= 1
			and int(AudioManager.audio_summary().get("sfx_play_count", 0)) > splash_sfx_before
		)
		player.exit_water(deep_water)
		player.global_position = pre_water_position
		player.velocity = Vector3.ZERO
	var combat_state: Dictionary = player.combat_summary()
	var cloud_wheel_state: Dictionary = world.cloud_wheel_summary()
	var skyreach_state: Dictionary = world.skyreach_summary()
	var terrain_surface_count := get_tree().get_nodes_in_group("terrain_surface").size()
	var cloud_terrain_count := get_tree().get_nodes_in_group("cloud_terrain").size()
	var world_visual_count := get_tree().get_nodes_in_group("world_visual").size()
	var ancient_tree_count := get_tree().get_nodes_in_group("ancient_tree").size()
	var detailed_tree_count := get_tree().get_nodes_in_group("detailed_tree").size()
	var detailed_rock_count := get_tree().get_nodes_in_group("detailed_rock").size()
	var detailed_ground_cover_count := get_tree().get_nodes_in_group("detailed_ground_cover").size()
	var wildflower_field_count := get_tree().get_nodes_in_group("wildflower_field").size()
	var stone_arch_count := get_tree().get_nodes_in_group("stone_arch").size()
	var checker_court_count := get_tree().get_nodes_in_group("checker_court").size()
	var rainbow_count := get_tree().get_nodes_in_group("rainbow_landmark").size()
	var cloud_sea_count := get_tree().get_nodes_in_group("cloud_sea").size()
	var water_volume_count := get_tree().get_nodes_in_group("water_volume").size()
	var water_surface_count := get_tree().get_nodes_in_group("water_surface").size()
	var optional_enemy_count := get_tree().get_nodes_in_group("glade_optional_enemy").size()
	var village_building_count := get_tree().get_nodes_in_group("village_building").size()
	var village_roundhouse_count := get_tree().get_nodes_in_group("village_roundhouse").size()
	var village_workshop_count := get_tree().get_nodes_in_group("village_workshop").size()
	var village_tower_count := get_tree().get_nodes_in_group("village_tower_home").size()
	var village_npcs := get_tree().get_nodes_in_group("village_npc")
	var village_npc_dialogue_count := 0
	var village_npc_names := PackedStringArray()
	for villager in village_npcs:
		if villager.has_method("ambient_summary"):
			var resident_state: Dictionary = villager.ambient_summary()
			village_npc_dialogue_count += int(resident_state.get("dialogue_count", 0))
			village_npc_names.append(str(resident_state.get("name", "")))
	village_npc_names.sort()
	var shopkeeper_nodes := get_tree().get_nodes_in_group("shopkeeper")
	var canon_shopkeeper := (
		shopkeeper_nodes.size() == 1
		and str(shopkeeper_nodes[0].interaction_text()).contains("Arthur")
	)
	var stormbird_nodes := get_tree().get_nodes_in_group("stormbird_enemy")
	var bramble_boar_nodes := get_tree().get_nodes_in_group("bramble_boar_enemy")
	var stormbird_visual_state: Dictionary = {}
	var bramble_boar_visual_state: Dictionary = {}
	if not stormbird_nodes.is_empty():
		var stormbird_visual := (stormbird_nodes[0] as Node).find_child("Visual", false, false)
		if is_instance_valid(stormbird_visual) and stormbird_visual.has_method("visual_state"):
			stormbird_visual_state = stormbird_visual.visual_state()
	if not bramble_boar_nodes.is_empty():
		var bramble_boar_visual := (bramble_boar_nodes[0] as Node).find_child("Visual", false, false)
		if is_instance_valid(bramble_boar_visual) and bramble_boar_visual.has_method("visual_state"):
			bramble_boar_visual_state = bramble_boar_visual.visual_state()
	var visual_asset_count := int(ResourceLoader.exists("res://assets/textures/glade_path.png"))
	visual_asset_count += int(ResourceLoader.exists("res://assets/textures/soft_cloud_sprite.png"))
	var ground_hit := _terrain_probe(Vector3(0, 8, 10), Vector3(0, -4, 10))
	var ridge_hit := _terrain_probe(Vector3(-78, 10, -137), Vector3(-78, -4, -137))
	var cloud_hit := _terrain_probe(Vector3(-102, 14, 64), Vector3(-102, 4, 64))
	var economy_snapshot: Dictionary = GameState.player.duplicate(true)
	GameState.player["gold"] = int(GameState.WEAPON_CATALOG["basic_sword"]["cost"])
	GameState.player["inventory"] = ["fists"]
	GameState.player["equipped_weapon"] = "fists"
	var purchase_result := GameState.purchase_or_equip_weapon(&"basic_sword")
	var weapon_purchase_works := (
		bool(purchase_result.get("success", false))
		and bool(purchase_result.get("purchased", false))
		and GameState.owns_weapon(&"basic_sword")
		and GameState.get_equipped_weapon_id() == &"basic_sword"
		and int(GameState.player.get("gold", -1)) == 0
	)
	GameState.player = economy_snapshot
	GameState.progression_changed.emit()
	var enemy_gold_rewards := (
		is_instance_valid(attack_test_enemy) and int(attack_test_enemy.get("gold_reward")) > 0
	)
	var hud_state: Dictionary = hud.hud_summary()
	var lep := world.find_child("Lep", true, false) as Node3D
	var expected_lep_height: float = world.glade_surface_height(Vector3(8.0, 0.0, 5.0)) + 0.035
	var lep_grounded: bool = is_instance_valid(lep) and absf(lep.position.y - expected_lep_height) < 0.05
	var cloud_collider := cloud_hit.get("collider") as Node
	var cloud_walkable: bool = (
		not cloud_hit.is_empty()
		and is_instance_valid(cloud_collider)
		and cloud_collider.is_in_group("cloud_terrain")
	)
	hud.toggle_pause_menu()
	var menu_opens: bool = get_tree().paused and hud.pause_menu.visible
	hud.toggle_pause_menu()
	var menu_closes: bool = not get_tree().paused and not hud.pause_menu.visible
	var movement_checks := await CAMPAIGN_CHECKS.platform_controls(player)
	var level_up_resumes := await CAMPAIGN_CHECKS.overlapping_level_ups(hud.level_up_overlay)
	var level_thresholds_valid := (
		GameState.experience_target_for_level(1) == 100
		and GameState.experience_target_for_level(2) == 250
		and GameState.experience_target_for_level(3) == 475
		and GameState.experience_target_for_level(9) == 3400
	)
	var audio_state: Dictionary = AudioManager.audio_summary()
	var result := {
		"platform_controls": movement_checks,
		"overlapping_level_ups_resume": level_up_resumes,
		"project": ProjectSettings.get_setting("application/config/name"),
		"player_count": player_nodes.size(),
		"region": world.current_region_name,
		"glade_attacked": GameState.get_story_flag("glade_attacked"),
		"school_streamed_at_start": bool(streaming_initial.get("school_loaded", true)),
		"tiberius_streamed_at_start": bool(streaming_initial.get("tiberius_loaded", true)),
		"school_loads_on_demand": bool(streaming_loaded.get("school_loaded", false)),
		"tiberius_loads_on_demand": bool(streaming_loaded.get("tiberius_loaded", false)),
		"source_region_count": source_region_count,
		"character_part_count": character_part_count,
		"authored_player_visual": bool(player_visual_state.get("authored_model", false)),
		"player_animation_count": int(player_visual_state.get("animation_count", 0)),
		"authored_weapon_socket": bool(player_visual_state.get("weapon_socket", false)),
		"arrow_key_count": arrow_key_count,
		"camera_orbit": bool(camera_controls.get("orbit", false)),
		"camera_collision": bool(camera_controls.get("collision", false)),
		"camera_zoom_range": (
			float(camera_controls.get("zoom_max", 0.0))
			- float(camera_controls.get("zoom_min", 0.0))
		),
		"camera_reset_key": camera_reset_key,
		"attack_keyboard": attack_keyboard,
		"attack_mouse": attack_mouse,
		"attack_controller": attack_controller,
		"aura_burst_keyboard": aura_burst_keyboard,
		"aura_burst_controller": aura_burst_controller,
		"aura_burst_is_charged": bool(combat_state.get("aura_burst_is_charged", false)),
		"regular_attack_damage": int(combat_state.get("regular_attack_damage", 0)),
		"sprint_keyboard": sprint_keyboard,
		"sprint_controller": sprint_controller,
		"sprint_activates": sprint_activates,
		"sprint_speed": float(combat_state.get("sprint_speed", 0.0)),
		"menu_controller_stick": menu_controller_stick,
		"controller_mode_switches": controller_mode_switches,
		"keyboard_mode_switches": keyboard_mode_switches,
		"arrow_key_moves_player": arrow_key_moves_player,
		"left_click_triggers_attack": left_click_triggers_attack,
		"mouse_attack_deals_damage": mouse_attack_deals_damage,
		"attack_range": float(combat_state.get("attack_range", 0.0)),
		"hit_protection": hit_protection_works,
		"death_recovery": death_recovery_works,
		"fall_rescue": fall_rescue_works,
		"rescue_count": GameState.get_rescue_count(),
		"wings_extend_fall_rescue": (
			player.winged_fall_rescue_height < player.fall_rescue_height
		),
		"respawn_protection": float(combat_state.get("respawn_invulnerability", 0.0)),
		"terrain_surface_count": terrain_surface_count,
		"cloud_terrain_count": cloud_terrain_count,
		"world_visual_count": world_visual_count,
		"ancient_tree_count": ancient_tree_count,
		"detailed_tree_count": detailed_tree_count,
		"detailed_rock_count": detailed_rock_count,
		"detailed_ground_cover_count": detailed_ground_cover_count,
		"wildflower_field_count": wildflower_field_count,
		"stone_arch_count": stone_arch_count,
		"checker_court_count": checker_court_count,
		"rainbow_count": rainbow_count,
		"cloud_sea_count": cloud_sea_count,
		"water_volume_count": water_volume_count,
		"water_surface_count": water_surface_count,
		"optional_forest_enemy_count": optional_enemy_count,
		"village_building_count": village_building_count,
		"village_roundhouse_count": village_roundhouse_count,
		"village_workshop_count": village_workshop_count,
		"village_tower_count": village_tower_count,
		"village_npc_count": village_npcs.size(),
		"village_npc_dialogue_count": village_npc_dialogue_count,
		"village_npc_names": Array(village_npc_names),
		"canon_shopkeeper": canon_shopkeeper,
		"stormbird_enemy_count": stormbird_nodes.size(),
		"bramble_boar_enemy_count": bramble_boar_nodes.size(),
		"stormbird_animated": (
			bool(stormbird_visual_state.get("body", false))
			and bool(stormbird_visual_state.get("animated_wings", false))
			and int(stormbird_visual_state.get("leg_count", 0)) >= 2
		),
		"bramble_boar_animated": (
			bool(bramble_boar_visual_state.get("body", false))
			and bool(bramble_boar_visual_state.get("head", false))
			and int(bramble_boar_visual_state.get("leg_count", 0)) >= 4
		),
		"swimming_works": water_movement_works,
		"water_splash_feedback": water_feedback_works,
		"water_test_contacts": int(water_test_snapshot.get("water_contacts", 0)),
		"water_test_swimming": bool(water_test_snapshot.get("swimming", false)),
		"visual_asset_count": visual_asset_count,
		"terrain_collision": not ground_hit.is_empty(),
		"ridge_height": float(ridge_hit.get("position", Vector3.ZERO).y),
		"cloud_walkable": cloud_walkable,
		"lep_grounded": lep_grounded,
		"status_panel": bool(hud_state.get("status_panel", false)),
		"loading_screen": bool(hud_state.get("loading_screen", false)),
		"status_layered": bool(hud_state.get("status_layered", false)),
		"status_visual_style": str(hud_state.get("status_visual_style", "")),
		"minimap": bool(hud_state.get("minimap", false)),
		"minimap_region": str(hud_state.get("minimap_region", "")),
		"debug_overlay_removed": bool(hud_state.get("debug_overlay_removed", false)),
		"pause_menu": bool(hud_state.get("pause_menu", false)),
		"menu_keyboard_navigation": bool(hud_state.get("menu_keyboard_navigation", false)),
		"menu_controller_navigation": bool(hud_state.get("menu_controller_navigation", false)),
		"combat_help": bool(hud_state.get("combat_help", false)),
		"menu_opens_and_closes": menu_opens and menu_closes,
		"level_thresholds_valid": level_thresholds_valid,
		"audio_assets_loaded": bool(audio_state.get("all_assets_loaded", false)),
		"level_up_fanfare_loaded": bool(audio_state.get("celebration_loaded", false)),
		"weapon_purchase_works": weapon_purchase_works,
		"weapon_shop": bool(hud_state.get("weapon_shop", false)),
		"shop_weapon_count": int(hud_state.get("shop_weapon_count", 0)),
		"shop_weapon_images": int(hud_state.get("shop_weapon_images", 0)),
		"shop_currency_visible": bool(hud_state.get("shop_currency_visible", false)),
		"shopkeeper_count": get_tree().get_nodes_in_group("shopkeeper").size(),
		"enemy_gold_rewards": enemy_gold_rewards,
		"cloud_wheel_mechanism": bool(cloud_wheel_state.get("mechanism", false)),
		"cloud_wheel_platforms": int(cloud_wheel_state.get("platform_count", 0)),
		"cloud_wheel_stages": int(cloud_wheel_state.get("stage_count", 0)),
		"cloud_wheel_two_gates": (
			bool(cloud_wheel_state.get("gale_gate", false))
			and bool(cloud_wheel_state.get("vault_gate", false))
		),
		"cloud_wheel_fall_reset": bool(cloud_wheel_state.get("fall_reset", false)),
		"skyreach_mountain": bool(skyreach_state.get("mountain", false)),
		"skyreach_route_points": int(skyreach_state.get("route_point_count", 0)),
		"skyreach_route_collision_hits": int(
			skyreach_state.get("route_collision_hits", 0)
		),
		"skyreach_route_max_grade": float(skyreach_state.get("route_max_grade", 0.0)),
		"skyreach_elevation_gain": float(skyreach_state.get("elevation_gain", 0.0)),
		"skyreach_cloud_ledges": int(skyreach_state.get("cloud_ledge_count", 0)),
		"skyreach_overlook_height": float(skyreach_state.get("overlook_height", 0.0)),
		"skyreach_overlook_collision": bool(
			skyreach_state.get("overlook_collision", false)
		),
		"music_cue_count": int(audio_state.get("music_cue_count", 0)),
		"sfx_cue_count": int(audio_state.get("sfx_cue_count", 0)),
		"current_music_cue": str(audio_state.get("current_music_cue", "")),
	}
	print("CLOUD_SHIFTERS_SMOKE ", JSON.stringify(result))
	get_tree().quit(
		0
		if (
			player_nodes.size() == 1
			and not bool(streaming_initial.get("school_loaded", true))
			and not bool(streaming_initial.get("tiberius_loaded", true))
			and bool(streaming_loaded.get("school_loaded", false))
			and bool(streaming_loaded.get("tiberius_loaded", false))
			and source_region_count == 4
			and character_part_count >= 7
			and bool(player_visual_state.get("authored_model", false))
			and int(player_visual_state.get("animation_count", 0)) >= 8
			and bool(player_visual_state.get("weapon_socket", false))
			and arrow_key_count == 4
			and bool(camera_controls.get("orbit", false))
			and bool(camera_controls.get("collision", false))
			and float(camera_controls.get("zoom_max", 0.0)) > float(camera_controls.get("zoom_min", 0.0))
			and camera_reset_key
			and attack_keyboard
			and attack_mouse
			and attack_controller
			and aura_burst_keyboard
			and aura_burst_controller
			and bool(combat_state.get("aura_burst_is_charged", false))
			and int(combat_state.get("regular_attack_damage", 0)) > 0
			and sprint_keyboard
			and sprint_controller
			and sprint_activates
			and float(combat_state.get("sprint_speed", 0.0)) > float(combat_state.get("move_speed", 0.0))
			and menu_controller_stick
			and controller_mode_switches
			and keyboard_mode_switches
			and level_up_resumes
			and not movement_checks.values().has(false)
			and arrow_key_moves_player
			and left_click_triggers_attack
			and mouse_attack_deals_damage
			and float(combat_state.get("attack_range", 0.0)) >= 3.2
			and hit_protection_works
			and death_recovery_works
			and fall_rescue_works
			and player.winged_fall_rescue_height < player.fall_rescue_height
			and float(combat_state.get("respawn_invulnerability", 0.0)) >= 1.5
			and terrain_surface_count >= 20
			and cloud_terrain_count >= 20
			and world_visual_count >= 12
			and ancient_tree_count >= 9
			and detailed_tree_count >= 12
			and detailed_rock_count >= 12
			and detailed_ground_cover_count >= 8
			and wildflower_field_count >= 8
			and stone_arch_count >= 4
			and checker_court_count >= 3
			and rainbow_count >= 2
			and cloud_sea_count == 1
			and water_volume_count >= 13
			and water_surface_count >= 2
			and optional_enemy_count >= 10
			and village_building_count == 7
			and village_roundhouse_count == 2
			and village_workshop_count == 3
			and village_tower_count == 2
			and village_npcs.size() == 2
			and village_npc_dialogue_count == 6
			and village_npc_names == PackedStringArray(["Lynn", "Sara"])
			and canon_shopkeeper
			and stormbird_nodes.size() == 4
			and bramble_boar_nodes.size() == 6
			and bool(stormbird_visual_state.get("body", false))
			and bool(stormbird_visual_state.get("animated_wings", false))
			and int(stormbird_visual_state.get("leg_count", 0)) >= 2
			and bool(bramble_boar_visual_state.get("body", false))
			and bool(bramble_boar_visual_state.get("head", false))
			and int(bramble_boar_visual_state.get("leg_count", 0)) >= 4
			and water_movement_works
			and water_feedback_works
			and float(combat_state.get("wade_speed", 0.0)) < float(combat_state.get("move_speed", 0.0))
			and visual_asset_count == 2
			and not ground_hit.is_empty()
			and float(ridge_hit.get("position", Vector3.ZERO).y) > 2.0
			and cloud_walkable
			and lep_grounded
			and bool(hud_state.get("status_panel", false))
			and bool(hud_state.get("loading_screen", false))
			and bool(hud_state.get("status_layered", false))
			and str(hud_state.get("status_visual_style", "")) == "stormforged_v3"
			and bool(hud_state.get("minimap", false))
			and str(hud_state.get("minimap_region", "")) == "Glade"
			and bool(hud_state.get("debug_overlay_removed", false))
			and bool(hud_state.get("pause_menu", false))
			and bool(hud_state.get("level_up_screen", false))
			and bool(hud_state.get("level_up_growth_summary", false))
			and bool(hud_state.get("combat_help", false))
			and int(hud_state.get("menu_button_count", 0)) == 3
			and bool(hud_state.get("menu_keyboard_navigation", false))
			and bool(hud_state.get("menu_controller_navigation", false))
			and menu_opens
			and menu_closes
			and int(hud_state.get("experience_target", 0)) > 0
			and level_thresholds_valid
			and bool(audio_state.get("all_assets_loaded", false))
			and int(audio_state.get("music_cue_count", 0)) == 5
			and int(audio_state.get("sfx_cue_count", 0)) == 17
			and bool(audio_state.get("celebration_loaded", false))
			and weapon_purchase_works
			and bool(hud_state.get("weapon_shop", false))
			and int(hud_state.get("shop_weapon_count", 0)) == 3
			and int(hud_state.get("shop_weapon_images", 0)) == 3
			and bool(hud_state.get("shop_illustrated_cards", false))
			and bool(hud_state.get("shop_currency_visible", false))
			and shopkeeper_nodes.size() == 1
			and enemy_gold_rewards
			and bool(cloud_wheel_state.get("mechanism", false))
			and int(cloud_wheel_state.get("platform_count", 0)) >= 28
			and int(cloud_wheel_state.get("stage_count", 0)) == 5
			and bool(cloud_wheel_state.get("gale_gate", false))
			and bool(cloud_wheel_state.get("vault_gate", false))
			and bool(cloud_wheel_state.get("fall_reset", false))
			and bool(skyreach_state.get("mountain", false))
			and int(skyreach_state.get("route_point_count", 0)) >= 18
			and int(skyreach_state.get("route_collision_hits", 0))
			== int(skyreach_state.get("route_point_count", 0))
			and float(skyreach_state.get("route_max_grade", 1.0)) < 0.72
			and float(skyreach_state.get("elevation_gain", 0.0)) >= 23.0
			and int(skyreach_state.get("cloud_ledge_count", 0)) == 4
			and bool(skyreach_state.get("overlook_collision", false))
			and float(skyreach_state.get("overlook_height", 0.0)) >= 28.0
			and not str(audio_state.get("current_music_cue", "")).is_empty()
		)
		else 1
	)


func _terrain_probe(from_authored: Vector3, to_authored: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		world.authored_to_world(from_authored), world.authored_to_world(to_authored)
	)
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_ray(query)


func _school_barrier_probe() -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		world.authored_to_world(Vector3(40, 1.25, -28.5)),
		world.authored_to_world(Vector3(40, 1.25, -32.0))
	)
	query.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_ray(query)


func _read_source_region_count() -> int:
	var path := "res://data/runtime/recovered_layouts.json"
	if not FileAccess.file_exists(path):
		return 0
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return 0
	return int(parsed.get("campaign", {}).get("source_region_count", 0))


func _run_gameplay_smoke_test() -> void:
	await get_tree().process_frame
	var legacy_save_passed := CAMPAIGN_CHECKS.legacy_save_loading()
	GameState.new_game()
	GameState.quests["fire_ball_badge"] = "complete"
	GameState.quest_progress["fire_ball_badge"] = 3
	GameState.story_flags["fire_ball_badge_earned"] = true
	GameState.story_flags["fire_ball_badge_pickup_1"] = true
	GameState.story_flags["tower_fan_stopped"] = true
	GameState.quest_progress["pete_crossings"] = 2
	var invalid_save_write := GameState.save_game()
	GameState.new_game()
	var invalid_save_load := GameState.load_game()
	var invalid_save_repaired := (
		invalid_save_write == OK
		and invalid_save_load == OK
		and GameState.get_quest_state(&"fire_ball_badge") == "locked"
		and GameState.get_quest_progress(&"fire_ball_badge") == 0
		and GameState.get_school_badge_count() == 0
		and not GameState.get_story_flag(&"fire_ball_badge_earned")
		and not GameState.get_story_flag(&"fire_ball_badge_pickup_1")
		and not GameState.get_story_flag(&"tower_fan_stopped")
		and GameState.get_quest_progress(&"pete_crossings") == 0
	)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var interactables := get_tree().get_nodes_in_group("interactable")
	var enemies := get_tree().get_nodes_in_group("enemy")
	var passed := legacy_save_passed and invalid_save_repaired and not interactables.is_empty() and not enemies.is_empty()
	var premature_badge_blocked := false
	if passed:
		world._spawn_badge_challenge(&"fire_ball_badge")
		world._advance_school_badge(&"fire_ball_badge")
		var locked_barrier_hit := _school_barrier_probe()
		var locked_barrier_collider := locked_barrier_hit.get("collider") as Node
		premature_badge_blocked = (
			GameState.get_quest_state(&"fire_ball_badge") == "locked"
			and GameState.get_quest_progress(&"fire_ball_badge") == 0
			and GameState.get_school_badge_count() == 0
			and is_instance_valid(world.school_boundary_barrier)
			and world.school_boundary_barrier.visible
			and not locked_barrier_hit.is_empty()
			and is_instance_valid(locked_barrier_collider)
			and locked_barrier_collider.is_in_group("school_progression_barrier")
		)
		passed = premature_badge_blocked
	if passed:
		interactables[0].interact(player)
		passed = GameState.get_quest_state(&"help_lep") == "active"
	if passed:
		enemies[0].take_damage(1000)
		var rewarded_gold := int(GameState.player.gold)
		var second_hit: int = enemies[0].take_damage(1000)
		passed = GameState.get_story_flag(&"first_shade_defeated") and second_hit == 0 and GameState.player.gold == rewarded_gold
	if passed:
		interactables[0].interact(player)
		passed = (
			GameState.get_quest_state(&"help_lep") == "complete"
			and GameState.get_quest_state(&"clear_school_road") == "active"
			and int(GameState.player.get("experience", 0)) == 50
		)
	var gregor_node: Node
	if passed:
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.name == "Gregor":
				gregor_node = candidate
				break
		passed = is_instance_valid(gregor_node)
	if passed:
		gregor_node.take_damage(1000)
		await get_tree().physics_frame
		passed = (
			GameState.get_story_flag(&"gregor_defeated")
			and GameState.get_quest_state(&"clear_school_road") == "complete"
			and int(GameState.player.get("experience", 0)) == 150
			and not world.school_gate.visible
			and not world.school_boundary_barrier.visible
			and _school_barrier_probe().is_empty()
		)
	var instructor: Node
	var trial_run := preload("res://tests/school_playthrough.gd").new(player, world)
	var rats_spawned := 0
	var rats_defeated := 0
	if passed:
		await world._on_school_region_entered(player)
		passed = world.current_region_name == "Glade High School"
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "LunchMaster":
				instructor = candidate
				break
		passed = passed and is_instance_valid(instructor)
	if passed:
		instructor.interact(player)
		passed = GameState.get_quest_state(&"rat_badge") == "active"
	if passed:
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"school_rat":
				rats_spawned += 1
		GameState.purchase_or_equip_weapon(&"basic_sword")
		passed = await trial_run.fight(&"rat_badge")
		rats_defeated = GameState.get_quest_progress(&"rat_badge")
		passed = (
			passed and rats_defeated == 7
			and GameState.get_quest_progress(&"rat_badge") == 7
			and GameState.get_quest_state(&"rat_badge") == "complete"
			and GameState.get_story_flag(&"rat_badge_earned")
			and int(GameState.player.get("experience", 0)) == 225
		)
	var school_resume_passed := false
	if passed:
		school_resume_passed = await CAMPAIGN_CHECKS.school_checkpoint(player, world, hud)
		passed = school_resume_passed
	if passed:
		passed = await trial_run.play()
		passed = passed and GameState.get_school_badge_count() == 8 and GameState.player.experience == 750
	var final_door: Node
	if passed:
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "BigGreenDoor":
				final_door = candidate
				break
		passed = is_instance_valid(final_door)
	if passed:
		final_door.interact(player)
		passed = GameState.get_quest_state(&"wings_final") == "active"
	var kade: Node
	if passed:
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"ins_kade":
				kade = candidate
				break
		passed = is_instance_valid(kade)
	if passed:
		player.global_position = world.authored_to_world(Vector3(0, 0.5, -209))
		player.velocity = Vector3.ZERO
		passed = await trial_run.fight(&"wings_final")
		passed = (
			passed and GameState.get_story_flag(&"has_wings")
			and GameState.get_quest_state(&"wings_final") == "complete"
			and int(GameState.player.get("experience", 0)) == 1000
			and player.wings.show_wings
		)
	var return_portal: Node
	if passed:
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "ReturnPortal":
				return_portal = candidate
				break
		passed = is_instance_valid(return_portal)
	if passed:
		return_portal.interact(player)
		await _wait_for_region_stream()
		passed = (
			GameState.get_story_flag(&"glade_attacked")
			and GameState.get_quest_state(&"attacked_return") == "active"
			and world.current_region_name == "Glade Attacked"
		)
	var tal: Node
	if passed:
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "Tal":
				tal = candidate
				break
		passed = is_instance_valid(tal)
	if passed:
		tal.interact(player)
		passed = GameState.get_quest_state(&"village_defense") == "active"
	var invaders_defeated := 0
	if passed:
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"glade_invader":
				candidate.take_damage(1000)
				invaders_defeated += 1
		passed = (
			invaders_defeated == 5
			and GameState.get_story_flag(&"village_defended")
			and GameState.get_quest_state(&"defeat_cypher") == "active"
		)
	var cypher_node: Node
	var cypher_phase_passed := false
	var persistence_passed := false
	if passed:
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"cypher":
				cypher_node = candidate
				break
		passed = is_instance_valid(cypher_node)
	if passed:
		var health_before: int = cypher_node.health
		cypher_node.summon_gins()
		cypher_node.take_damage(100)
		cypher_phase_passed = cypher_node.invulnerable and cypher_node.health == health_before
		var gins_defeated := 0
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"cypher_gin":
				candidate.take_damage(1000)
				gins_defeated += 1
		cypher_phase_passed = (
			cypher_phase_passed and gins_defeated == 2 and not cypher_node.invulnerable
		)
		cypher_node.take_damage(1000)
		passed = (
			cypher_phase_passed
			and GameState.get_story_flag(&"cypher_defeated")
			and GameState.get_quest_state(&"defeat_cypher") == "complete"
			and int(GameState.player.get("experience", 0)) == 1450
		)
	var tiberius_phase_passed := false
	var campaign_complete_passed := false
	var tiberius_return_passed := false
	if passed:
		var portal_node: Node
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "TiberiusPortal":
				portal_node = candidate
				break
		passed = is_instance_valid(portal_node)
		if passed:
			portal_node.interact(player)
			await _wait_for_region_stream()
			passed = (
				GameState.get_story_flag(&"tiberius_region_entered")
				and GameState.get_quest_state(&"find_tiberius_key") == "active"
				and world.current_region_name == "Tiberius's Lair"
			)
	if passed:
		var key_node: Node
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "TiberiusKey":
				key_node = candidate
				break
		passed = is_instance_valid(key_node)
		if passed:
			key_node.interact(player)
			passed = (
				GameState.get_story_flag(&"tiberius_key_found")
				and GameState.get_quest_state(&"find_tiberius_key") == "complete"
				and GameState.get_quest_state(&"unlock_tiberius_door") == "active"
			)
	var palace_resume_passed := false
	if passed and GameState.save_game() == OK:
		await world._leave_tiberius_region()
		if GameState.load_game() == OK:
			world.restore_checkpoint(player)
			palace_resume_passed = (
				GameState.checkpoint_id == "tiberius" and world.current_region_name == "Tiberius's Lair"
				and player.global_position.is_equal_approx(world.authored_to_world(world.TIBERIUS_ENTRY))
				and GameState.TIBERIUS_KEY_ITEM in GameState.player.inventory
				and hud.objective_label.text == "UNLOCK THE PALACE"
			)
	passed = passed and palace_resume_passed
	if passed:
		var palace_door: Node
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "TiberiusDoor":
				palace_door = candidate
				break
		passed = is_instance_valid(palace_door)
		if passed:
			palace_door.interact(player)
			passed = (
				GameState.get_story_flag(&"tiberius_door_open")
				and GameState.get_quest_state(&"defeat_tiberius") == "active"
			)
	var tiberius_node: Node
	if passed:
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"tiberius":
				tiberius_node = candidate
				break
		passed = is_instance_valid(tiberius_node)
	if passed:
		var boss_health_before: int = tiberius_node.health
		tiberius_node.summon_gins()
		tiberius_node.take_damage(100)
		tiberius_phase_passed = (
			tiberius_node.invulnerable and tiberius_node.health == boss_health_before
		)
		var boss_gins_defeated := 0
		for candidate in get_tree().get_nodes_in_group("enemy"):
			if candidate.get("enemy_id") == &"tiberius_gin":
				candidate.take_damage(1000)
				boss_gins_defeated += 1
		tiberius_phase_passed = (
			tiberius_phase_passed
			and boss_gins_defeated == 3
			and not tiberius_node.invulnerable
		)
		tiberius_node.take_damage(1000)
		campaign_complete_passed = (
			tiberius_phase_passed
			and GameState.get_story_flag(&"tiberius_defeated")
			and GameState.get_story_flag(&"campaign_complete")
			and GameState.get_quest_state(&"defeat_tiberius") == "complete"
			and int(GameState.player.get("experience", 0)) == 2050
		)
		passed = campaign_complete_passed
	if passed:
		var tiberius_return: Node
		for candidate in get_tree().get_nodes_in_group("interactable"):
			if candidate.name == "TiberiusReturnPortal":
				tiberius_return = candidate
				break
		passed = is_instance_valid(tiberius_return)
		if passed:
			tiberius_return.interact(player)
			await _wait_for_region_stream()
			tiberius_return_passed = (
				world.current_region_name == "Glade Attacked"
				and not is_instance_valid(world.tiberius_region)
			)
			passed = tiberius_return_passed
	if passed:
		var save_error := GameState.save_game()
		GameState.new_game()
		var load_error := GameState.load_game()
		persistence_passed = (
			save_error == OK
			and load_error == OK
			and GameState.get_story_flag(&"cypher_defeated")
			and GameState.get_story_flag(&"tiberius_key_found")
			and GameState.get_story_flag(&"tiberius_door_open")
			and GameState.get_story_flag(&"tiberius_defeated")
			and GameState.get_story_flag(&"campaign_complete")
			and GameState.get_story_flag(&"has_wings")
			and GameState.get_school_badge_count() == 8
			and GameState.get_quest_state(&"defeat_cypher") == "complete"
			and GameState.get_quest_state(&"defeat_tiberius") == "complete"
			and int(GameState.player.get("experience", 0)) == 2050
			and int(GameState.player.get("level", 0)) == 7
		)
		passed = persistence_passed
	var audio_state: Dictionary = AudioManager.audio_summary()
	passed = passed and bool(audio_state.get("all_assets_loaded", false))
	passed = passed and int(audio_state.get("sfx_play_count", 0)) > 0
	print(
		"CLOUD_SHIFTERS_GAMEPLAY_SMOKE ",
		JSON.stringify(
			{
				"passed": passed,
				"legacy_save_loading": legacy_save_passed,
				"school_resume": school_resume_passed,
				"palace_resume": palace_resume_passed,
				"invalid_save_repaired": invalid_save_repaired,
				"premature_badge_blocked": premature_badge_blocked,
				"quest": GameState.get_quest_state(&"rat_badge"),
				"experience": int(GameState.player.get("experience", 0)),
				"level": int(GameState.player.get("level", 0)),
				"rats_spawned": rats_spawned,
				"rats_defeated": rats_defeated,
				"badges": GameState.get_school_badge_count(),
				"wings": GameState.get_story_flag(&"has_wings"),
				"invaders_defeated": invaders_defeated,
				"cypher_phase": cypher_phase_passed,
				"tiberius_phase": tiberius_phase_passed,
				"tiberius_return": tiberius_return_passed,
				"campaign_complete": campaign_complete_passed,
				"persistence": persistence_passed,
				"music": str(audio_state.get("current_music_cue", "")),
				"sfx_events": int(audio_state.get("sfx_play_count", 0)),
			}
		)
	)
	get_tree().quit(0 if passed else 1)


func _wait_for_region_stream() -> void:
	while world.region_streaming:
		await get_tree().process_frame


func _run_school_preview() -> void:
	await get_tree().process_frame
	GameState.new_game()
	GameState.set_quest_state(&"help_lep", "complete")
	GameState.set_quest_state(&"clear_school_road", "complete")
	GameState.set_story_flag(&"gregor_defeated", true)
	player.global_position = world.authored_to_world(Vector3(0, 2.5, -39))
	await world._on_school_region_entered(player)


func _run_attacked_preview() -> void:
	await get_tree().process_frame
	GameState.new_game()
	GameState.set_quest_state(&"help_lep", "complete")
	GameState.set_quest_state(&"clear_school_road", "complete")
	GameState.set_story_flag(&"gregor_defeated", true)
	GameState.set_story_flag(&"has_wings", true)
	await world._return_to_attacked_glade()


func _run_tiberius_preview() -> void:
	await get_tree().process_frame
	GameState.new_game()
	GameState.set_story_flag(&"gregor_defeated", true)
	GameState.set_story_flag(&"has_wings", true)
	GameState.set_story_flag(&"glade_attacked", true)
	GameState.set_story_flag(&"cypher_defeated", true)
	await world._enter_tiberius_region()


func _capture_tiberius_preview() -> void:
	await _run_tiberius_preview()
	await _capture_viewport("/tmp/cloud-shifters-tiberius-game.png")


func _capture_glade_preview() -> void:
	GameState.new_game()
	player.global_position = world.authored_to_world(Vector3(0, 2.5, 12))
	await _capture_viewport("/tmp/cloud-shifters-glade-game.png")


func _capture_village_preview() -> void:
	GameState.new_game()
	player.global_position = world.authored_to_world(Vector3(0, 2.5, 13))
	player.camera_yaw.rotation.y = 0.0
	player.target_camera_yaw = 0.0
	player.spring_arm.rotation.x = -0.14
	player.target_camera_pitch = -0.14
	player.spring_arm.spring_length = 12.0
	player.target_camera_distance = 12.0
	await _capture_viewport("/tmp/cloud-shifters-village-game.png")


func _capture_resident_preview() -> void:
	GameState.new_game()
	player.global_position = world.authored_to_world(Vector3(14.5, 2.5, 16.0))
	player.camera_yaw.rotation.y = 0.0
	player.target_camera_yaw = 0.0
	player.spring_arm.rotation.x = -0.1
	player.target_camera_pitch = -0.1
	player.spring_arm.spring_length = 8.0
	player.target_camera_distance = 8.0
	await _capture_viewport("/tmp/cloud-shifters-village-resident-game.png")


func _capture_mist_lake_preview() -> void:
	GameState.new_game()
	var overlook := Vector3(-23, 0, 1)
	overlook.y = world.glade_surface_height(overlook) + 2.6
	player.global_position = world.authored_to_world(overlook)
	player.camera_yaw.rotation.y = PI * 0.5
	player.target_camera_yaw = PI * 0.5
	player.spring_arm.rotation.x = -0.22
	player.target_camera_pitch = -0.22
	player.spring_arm.spring_length = 10.5
	player.target_camera_distance = 10.5
	await _capture_viewport("/tmp/cloud-shifters-mist-lake-game.png")


func _capture_river_preview() -> void:
	GameState.new_game()
	var riverbank := Vector3(31, 0, 9)
	riverbank.y = world.glade_surface_height(riverbank) + 2.4
	player.global_position = world.authored_to_world(riverbank)
	player.camera_yaw.rotation.y = -2.18
	player.target_camera_yaw = -2.18
	player.spring_arm.rotation.x = -0.18
	player.target_camera_pitch = -0.18
	player.spring_arm.spring_length = 9.0
	player.target_camera_distance = 9.0
	await _capture_viewport("/tmp/cloud-shifters-river-game.png")


func _capture_spring_preview() -> void:
	GameState.new_game()
	var spring_bank := Vector3(83.0, 0.0, 36.0)
	spring_bank.y = world.glade_surface_height(spring_bank) + 2.4
	player.global_position = world.authored_to_world(spring_bank)
	player.camera_yaw.rotation.y = -2.22
	player.target_camera_yaw = -2.22
	player.spring_arm.rotation.x = -0.17
	player.target_camera_pitch = -0.17
	player.spring_arm.spring_length = 9.0
	player.target_camera_distance = 9.0
	await _capture_viewport("/tmp/cloud-shifters-spring-game.png")


func _capture_hud_preview() -> void:
	GameState.new_game()
	GameState.add_experience(1164)
	GameState.set_player_health(307)
	hud.show_message("Lep: Cadin, the road ahead is dangerous. Keep your aura ready.")
	player.global_position = world.authored_to_world(Vector3(0, 2.5, 12))
	await _capture_viewport("/tmp/cloud-shifters-hud-game.png")


func _capture_character_preview() -> void:
	GameState.new_game()
	player.global_position = world.authored_to_world(Vector3(0, 2.5, 12))
	var camera_yaw: Node3D = player.get_node("CameraYaw")
	var spring_arm: SpringArm3D = player.get_node("CameraYaw/SpringArm3D")
	camera_yaw.rotation.y = 0.0
	player.visuals.rotation.y = 0.0
	spring_arm.rotation.x = -0.1
	spring_arm.spring_length = 2.65
	hud.visible = false
	await _capture_viewport("/tmp/cloud-shifters-character-game.png")


func _capture_weapon_preview() -> void:
	GameState.new_game()
	GameState.player["gold"] = 400
	GameState.purchase_or_equip_weapon(&"crystal_sword")
	player.global_position = world.authored_to_world(Vector3(0, 2.5, 12))
	player.camera_yaw.rotation.y = 0.0
	player.target_camera_yaw = 0.0
	player.visuals.rotation.y = 0.0
	player.spring_arm.rotation.x = -0.08
	player.target_camera_pitch = -0.08
	player.spring_arm.spring_length = 3.2
	player.target_camera_distance = 3.2
	hud.visible = false
	await _capture_viewport("/tmp/cloud-shifters-weapon-game.png")


func _capture_school_preview() -> void:
	await _run_school_preview()
	player.global_position = world.authored_to_world(Vector3(0, 3.5, -91))
	await _capture_viewport("/tmp/cloud-shifters-school-game.png")


func _capture_palace_preview() -> void:
	await _run_tiberius_preview()
	GameState.set_story_flag(&"tiberius_key_found", true)
	GameState.set_quest_state(&"find_tiberius_key", "complete")
	GameState.set_quest_state(&"unlock_tiberius_door", "active")
	world.tiberius_door.interact(player)
	player.global_position = world.authored_to_world(Vector3(260, 2.5, -78))
	player.visuals.rotation.y = PI
	await _capture_viewport("/tmp/cloud-shifters-palace-game.png")


func _capture_menu_preview() -> void:
	await get_tree().process_frame
	hud.toggle_pause_menu()
	get_tree().paused = false
	await _capture_viewport("/tmp/cloud-shifters-menu-game.png")


func _capture_level_up_preview() -> void:
	GameState.new_game()
	GameState.add_experience(100)
	get_tree().paused = false
	await _capture_viewport("/tmp/cloud-shifters-level-up-game.png")


func _capture_loading_preview() -> void:
	hud.show_loading_screen("GLADE HIGH SCHOOL", "Opening the academy gates")
	await _capture_viewport("/tmp/cloud-shifters-loading-game.png")


func _capture_shop_preview() -> void:
	GameState.new_game()
	GameState.add_gold(180)
	hud.open_shop()
	get_tree().paused = false
	await _capture_viewport("/tmp/cloud-shifters-shop-game.png")


func _capture_cloud_wheel_preview() -> void:
	await _run_school_preview()
	GameState.set_quest_state(&"wrath_egg_badge", "active")
	player.global_position = world.authored_to_world(Vector3(34, 4.2, -69.5))
	player.camera_yaw.rotation.y = 0.0
	player.target_camera_yaw = 0.0
	player.spring_arm.rotation.x = -0.13
	player.target_camera_pitch = -0.13
	player.target_camera_distance = 9.2
	await _capture_viewport("/tmp/cloud-shifters-cloud-wheel-game.png")


func _capture_cloudwalk_preview() -> void:
	await get_tree().process_frame
	player.global_position = world.authored_to_world(Vector3(-102, 11.0, 64))
	player.camera_yaw.rotation.y = 0.72
	player.target_camera_yaw = 0.72
	player.spring_arm.rotation.x = -0.25
	player.target_camera_pitch = -0.25
	player.spring_arm.spring_length = 9.5
	player.target_camera_distance = 9.5
	await _capture_viewport("/tmp/cloud-shifters-cloudwalk-game.png")


func _capture_forest_preview() -> void:
	await get_tree().process_frame
	player.global_position = world.authored_to_world(Vector3(18.0, 7.0, 8.0))
	player.camera_yaw.rotation.y = -PI * 0.5
	player.target_camera_yaw = -PI * 0.5
	player.spring_arm.rotation.x = -0.16
	player.target_camera_pitch = -0.16
	await _capture_viewport("/tmp/cloud-shifters-forest-game.png")


func _capture_creatures_preview() -> void:
	await get_tree().process_frame
	player.global_position = world.authored_to_world(Vector3(65.0, 4.0, 42.0))
	player.camera_yaw.rotation.y = 2.5
	player.target_camera_yaw = 2.5
	player.spring_arm.rotation.x = -0.12
	player.target_camera_pitch = -0.12
	player.spring_arm.spring_length = 10.0
	player.target_camera_distance = 10.0
	await _capture_viewport("/tmp/cloud-shifters-creatures-game.png")


func _capture_skyreach_preview() -> void:
	await get_tree().process_frame
	player.global_position = world.skyreach_overlook_position()
	player.camera_yaw.rotation.y = -0.72
	player.target_camera_yaw = -0.72
	player.spring_arm.rotation.x = -0.34
	player.target_camera_pitch = -0.34
	player.spring_arm.spring_length = 10.5
	player.target_camera_distance = 10.5
	await _capture_viewport("/tmp/cloud-shifters-skyreach-game.png")


func _capture_skyreach_base_preview() -> void:
	await get_tree().process_frame
	var trailhead := Vector3(-23.0, 0.0, 27.0)
	trailhead.y = world.glade_surface_height(trailhead) + 2.4
	player.global_position = world.authored_to_world(trailhead)
	player.camera_yaw.rotation.y = 2.14
	player.target_camera_yaw = 2.14
	player.spring_arm.rotation.x = -0.13
	player.target_camera_pitch = -0.13
	player.spring_arm.spring_length = 9.8
	player.target_camera_distance = 9.8
	await _capture_viewport("/tmp/cloud-shifters-skyreach-base-game.png")


func _capture_viewport(path: String) -> void:
	for _frame in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png(path)
	print("CLOUD_SHIFTERS_CAPTURE ", path, " error=", error)
	print("CLOUD_SHIFTERS_AUDIO_RUNTIME ", JSON.stringify(AudioManager.audio_summary()))
	get_tree().quit(0 if error == OK else 1)


func _ensure_input_map() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_forward", KEY_UP)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_back", KEY_DOWN)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_right", KEY_RIGHT)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("interact", KEY_E)
	_add_key_action("sprint", KEY_CTRL)
	_add_key_action("sprint", KEY_SHIFT)
	_add_key_action("attack", KEY_F)
	_add_key_action("attack", KEY_J)
	_add_key_action("aura_burst", KEY_G)
	_add_key_action("flight", KEY_SHIFT)
	_add_key_action("toggle_world_state", KEY_T)
	_add_key_action("toggle_recovered_layout", KEY_R)
	_add_key_action("save_game", KEY_F5)
	_add_key_action("release_mouse", KEY_ESCAPE)
	_add_key_action("camera_reset", KEY_Q)
	_add_key_action("pause_menu", KEY_M)
	_add_key_action("pause_menu", KEY_ESCAPE)
	_add_key_action("menu_up", KEY_W)
	_add_key_action("menu_up", KEY_UP)
	_add_key_action("menu_down", KEY_S)
	_add_key_action("menu_down", KEY_DOWN)
	_add_key_action("menu_confirm", KEY_E)
	_add_key_action("menu_confirm", KEY_ENTER)
	_add_key_action("menu_confirm", KEY_SPACE)
	_add_key_action("menu_back", KEY_ESCAPE)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button("jump", JOY_BUTTON_A)
	_add_joy_button("interact", JOY_BUTTON_X)
	_add_joy_button("sprint", JOY_BUTTON_LEFT_STICK)
	_add_joy_button("attack", JOY_BUTTON_B)
	_add_joy_button("aura_burst", JOY_BUTTON_Y)
	_add_joy_button("flight", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("camera_reset", JOY_BUTTON_RIGHT_STICK)
	_add_joy_button("camera_zoom_in", JOY_BUTTON_DPAD_UP)
	_add_joy_button("camera_zoom_out", JOY_BUTTON_DPAD_DOWN)
	_add_joy_button("pause_menu", JOY_BUTTON_START)
	_add_joy_axis("menu_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("menu_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button("menu_up", JOY_BUTTON_DPAD_UP)
	_add_joy_button("menu_down", JOY_BUTTON_DPAD_DOWN)
	_add_joy_button("menu_confirm", JOY_BUTTON_A)
	_add_joy_button("menu_back", JOY_BUTTON_B)
	_add_mouse_action("attack", MOUSE_BUTTON_LEFT)


func _add_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)


func _add_joy_axis(action: StringName, axis: JoyAxis, value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)


func _add_joy_button(action: StringName, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)


func _add_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventMouseButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)


func _action_has_key(action: StringName, keycode: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == keycode:
			return true
	return false


func _action_has_mouse_button(action: StringName, button: MouseButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton and event.button_index == button:
			return true
	return false


func _action_has_joy_button(action: StringName, button: JoyButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button:
			return true
	return false


func _action_has_joy_axis(action: StringName, axis: JoyAxis, value: float) -> bool:
	for event in InputMap.action_get_events(action):
		if (
			event is InputEventJoypadMotion
			and event.axis == axis
			and is_equal_approx(event.axis_value, value)
		):
			return true
	return false
