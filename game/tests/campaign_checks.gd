extends RefCounted


static func legacy_save_loading() -> bool:
	if GameState.development_save_dir == null:
		return false
	var file := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({
		"version": 6, "player": {"gold": 41, "experience": 100},
		"story_flags": {"gregor_defeated": true}, "quest_progress": {"acorn_badge": 2},
		"quests": {"tower_badge": "complete", "path_badge": "complete"},
	}))
	file.close()
	if GameState.load_game() != OK or GameState.checkpoint_id != "village":
		return false
	if GameState.player.gold != 41 or GameState.player.level != 2 or GameState.get_quest_progress(&"acorn_badge") != 2:
		return false
	if not GameState.get_story_flag(&"tower_fan_stopped") or GameState.get_quest_progress(&"pete_crossings") != 3:
		return false
	var before := GameState.to_save_data()
	file = FileAccess.open(GameState.save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string('{"version":7,"player":{"inventory":42}}')
	file.close()
	return GameState.load_game() == ERR_INVALID_DATA and before == GameState.to_save_data()


static func school_checkpoint(player: CharacterBody3D, world: Node3D, hud: CanvasLayer) -> bool:
	for station in world.get_tree().get_nodes_in_group("badge_station"):
		if station.badge_id == &"acorn_badge":
			station.interact(player)
	var tokens := world.get_tree().get_nodes_in_group("challenge_target")
	if tokens.size() != 9:
		return false
	var taken: Node3D = tokens[4]
	var original_position := taken.global_position
	var gold_before := int(GameState.player.gold)
	taken._on_body_entered(player)
	taken._on_body_entered(player)
	if GameState.player.gold != gold_before + 2 or GameState.save_game() != OK:
		return false
	await world._on_school_region_entered(player)
	if GameState.checkpoint_id != "school_road" or GameState.load_game() != OK:
		return false
	world.restore_checkpoint(player)
	tokens = world.get_tree().get_nodes_in_group("challenge_target")
	if tokens.size() != 8 or GameState.get_quest_progress(&"acorn_badge") != 1:
		return false
	var nearest: Node3D = tokens[0]
	for token in tokens:
		if token.global_position.is_equal_approx(original_position):
			return false
		if token.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = token
	var marker: Dictionary = hud.minimap._active_badge_marker("acorn_badge")
	return (
		GameState.checkpoint_id == "school" and world.current_region_name == "Glade High School"
		and player.spawn_position.is_equal_approx(player.global_position)
		and marker.position.is_equal_approx(nearest.global_position)
		and hud.objective_label.text == "RED ACORNS: 1 / 9"
	)


static func overlapping_level_ups(overlay: Control) -> bool:
	overlay.present(2, 24, 5)
	overlay.dismiss()
	overlay.present(3, 36, 7)
	overlay.dismiss()
	await overlay.get_tree().create_timer(0.35).timeout
	return not overlay.visible and not overlay.get_tree().paused


static func platform_controls(player: CharacterBody3D) -> Dictionary:
	var tree := player.get_tree()
	var origin := player.global_position
	var platform := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 1, 6)
	collision.shape = box
	platform.add_child(collision)
	platform.position = Vector3(1000, 20, 1000)
	tree.current_scene.add_child(platform)
	player.global_position = platform.position + Vector3.UP
	player.velocity = Vector3.ZERO
	for frame in range(30):
		await tree.physics_frame

	Input.action_press("move_right", 0.55)
	for frame in range(18):
		await tree.physics_frame
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var analog_walk: bool = speed > 0.0 and speed < player.move_speed * 0.8

	Input.action_press("move_right", 1.0)
	for frame in range(90):
		await tree.physics_frame
		if not player.is_on_floor():
			break
	Input.action_release("move_right")
	var left_ledge := not player.is_on_floor()
	Input.action_press("jump")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release("jump")
	var late_jump := left_ledge and player.velocity.y > 0.0

	# Approach the same platform from above with a jump pressed before landing.
	player.global_position = platform.position + Vector3.UP * 0.95
	player.velocity = Vector3.DOWN * 5.0
	await tree.physics_frame
	var above_floor := not player.is_on_floor()
	Input.action_press("jump")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release("jump")
	var still_falling := player.velocity.y < 0.0
	for frame in range(7):
		await tree.physics_frame
	var buffered_jump := above_floor and still_falling and player.velocity.y > 0.0
	player.global_position = origin
	player.velocity = Vector3.ZERO
	platform.queue_free()
	return {"analog_walk": analog_walk, "late_jump": late_jump, "buffered_jump": buffered_jump}
