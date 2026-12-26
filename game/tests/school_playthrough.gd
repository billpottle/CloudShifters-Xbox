extends RefCounted

var player: CharacterBody3D
var world: Node3D
var tree: SceneTree


func _init(hero: CharacterBody3D, campus: Node3D) -> void:
	player = hero
	world = campus
	tree = world.get_tree()


# Start at each district entrance; within it use Cadin's movement, interaction
# and attack inputs so geometry, prompts and normal pickup collision are tested.
func play() -> bool:
	for badge in [&"acorn_badge", &"monster_badge", &"cave_badge", &"tower_badge", &"path_badge", &"fire_ball_badge", &"wrath_egg_badge"]:
		for frame in range(360):
			if not tree.paused:
				break
			await tree.physics_frame
		var station: Node3D
		for node in tree.get_nodes_in_group("badge_station"):
			if node.badge_id == badge:
				station = node
		player.global_position = station.global_position + Vector3(0, 0.3, -1.9)
		player.velocity = Vector3.ZERO
		await _frames(8)
		if player.current_interactable != station:
			return _failed(badge, "instructor outside interaction range")
		await _press("interact")
		var passed := false
		match badge:
			&"acorn_badge": passed = await _collect_acorns()
			&"monster_badge", &"cave_badge": passed = await fight(badge)
			&"tower_badge": passed = await _climb_tower()
			&"path_badge": passed = await _solve_crossings()
			&"fire_ball_badge": passed = await _kick_goals()
			&"wrath_egg_badge": passed = await _cloud_wheel()
		_steer(Vector3.ZERO)
		if not passed or GameState.get_quest_state(badge) != "complete":
			return _failed(badge, "trial incomplete")
		print("SCHOOL PLAYTHROUGH ", badge, " complete")
	return true


func _collect_acorns() -> bool:
	for token in tree.get_nodes_in_group("challenge_target"):
		if token.badge_id == &"acorn_badge":
			var destination: Vector3 = token.global_position
			if not await _walk(destination, 0.5):
				return false
	return true


func fight(badge: StringName) -> bool:
	var enemy_id: StringName = {&"rat_badge": &"school_rat", &"wings_final": &"ins_kade"}.get(badge, badge)
	for tick in range(3600):
		if GameState.get_quest_state(badge) == "complete":
			return true
		var target: Node3D
		for node in tree.get_nodes_in_group("enemy"):
			if node.enemy_id == enemy_id and not node.is_queued_for_deletion():
				if not target or node.global_position.distance_to(player.global_position) < target.global_position.distance_to(player.global_position):
					target = node
		if not target and badge == &"cave_badge":
			for token in tree.get_nodes_in_group("challenge_target"):
				if token.badge_id == badge:
					return await _walk(token.global_position, 0.4)
		if target:
			var offset := target.global_position - player.global_position
			offset.y = 0
			if badge == &"wings_final" and GameState.player.aura >= player.aura_burst_cost:
				_steer(offset.normalized() * clampf(offset.length() - 4.25, -1.0, 1.0))
				if not player.aura_charging and player.attack_cooldown <= 0:
					_action("aura_burst", true)
				elif player.aura_charge_time >= player.aura_charge_maximum and offset.length() <= 5.3:
					_action("aura_burst", false)
				await tree.physics_frame
				continue
			_steer(offset.normalized() if offset.length() > 2.0 else Vector3.ZERO)
			if offset.length() < 2.8 and tick % 5 == 0:
				_action("attack", true)
				_action("attack", false)
			if tick == 3599:
				print("Encounter stalled at ", player.global_position, " targeting ", target.global_position, " hp ", target.health)
		await tree.physics_frame
	return false


func _climb_tower() -> bool:
	var course: Node3D = world.school_courses
	for i in range(course.steps.size()):
		var step: Node3D = course.steps[i]
		# Approach the first cloud from the base; the other steps start from rest.
		if i == 0 and not await _walk(step.global_position + Vector3.BACK * 2.5, 0.6):
			return false
		if not await _land_on(step):
			return _failed(&"tower_badge", "missed step %d" % i)
		if i in [3, 7]:
			await _press("interact")
	await _frames(5)
	return GameState.get_quest_state(&"tower_badge") == "complete"


func _land_on(step: Node3D) -> bool:
	await _frames(3)
	Input.action_press("jump")
	for tick in range(90):
		var offset := step.global_position - player.global_position
		offset.y = 0
		_steer((offset * 0.62 - player.velocity.slide(Vector3.UP) * 0.075).limit_length(1.0))
		if tick == 3:
			Input.action_release("jump")
		await tree.physics_frame
		if GameState.get_quest_state(&"tower_badge") == "complete":
			_steer(Vector3.ZERO)
			return true
		if tick > 10 and player.is_on_floor() and offset.length() < 0.85 and player.global_position.y >= step.global_position.y + 0.65:
			_steer(Vector3.ZERO)
			return true
	_steer(Vector3.ZERO)
	return false


func _cloud_wheel() -> bool:
	var landings: Array = [
		0, 1, 2, 3, 4, 5, 6, 17, 6, 7, 8, 9, 31, 10, 11, 12, 13, 18,
		13, 12, 11, 10, 31, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30,
	]
	for i in landings:
		var step: Node3D = world.school_region.get_node("CloudWheelPlatform_%02d" % i)
		if i == 0:
			if not await _walk(step.global_position + Vector3.BACK * 2.8, 0.4):
				return false
		if not await _running_jump(step):
			return _failed(&"wrath_egg_badge", "missed cloud %d near %s" % [i, step.global_position])
		if i in [18, 26]:
			await _press("interact")
	await _frames(6)
	return true


func _running_jump(step: Node3D) -> bool:
	var offset := step.global_position - player.global_position
	offset.y = 0
	var heading := offset.normalized()
	Input.action_press("sprint")
	# Take a short run-up on the departure cloud, then brake over the new one.
	var start := player.global_position
	for tick in range(30):
		_steer(heading)
		await tree.physics_frame
		if (player.global_position - start).dot(heading) > 0.65 or not player.is_on_floor():
			break
	Input.action_press("jump")
	for tick in range(100):
		offset = step.global_position - player.global_position
		offset.y = 0
		var speed := player.velocity.slide(Vector3.UP)
		# Brake within stopping distance at the player's normal acceleration.
		var desired := offset.normalized() * minf(14.8, sqrt(2 * 22.0 * offset.length()))
		_steer(((desired + (desired - speed) * 0.35) / 14.8).limit_length(1.0))
		if tick == 3:
			Input.action_release("jump")
		await tree.physics_frame
		var on_switch: bool = (
			player.current_interactable is CloudWheelSwitch
			and player.current_interactable.global_position.distance_to(step.global_position) < 1.0
		)
		var at_surface := absf(player.global_position.y - step.global_position.y - 0.89 * step.scale.y) < 0.18
		if tick > 8 and player.is_on_floor() and offset.length() < 1.25 and (at_surface or on_switch):
			Input.action_release("sprint")
			_steer(Vector3.ZERO)
			await _frames(5)
			return true
		if GameState.get_quest_state(&"wrath_egg_badge") == "complete":
			Input.action_release("sprint")
			_steer(Vector3.ZERO)
			return true
	Input.action_release("sprint")
	return false


func _solve_crossings() -> bool:
	for row in range(3):
		var course: Node3D = world.school_courses
		var plates: Array = course.seals[row]
		# Choose a contradiction first; it must leave this crossing available.
		for col in [(course.PETE_ANSWERS[row] + 1) % 3, course.PETE_ANSWERS[row]]:
			var point: Node3D = plates[col]
			if not await _walk(point.global_position, 0.95, true):
				return false
			if player.current_interactable != point:
				return false
			await _press("interact")
			var expected := row + int(col == course.PETE_ANSWERS[row])
			if GameState.get_quest_progress(&"pete_crossings") != expected:
				return false
		if row == 0 and not await _resume_at_trial():
			return false
	return await _walk(world.school_courses.path.to_global(Vector3(0, 0.9, -19.5)), 0.4)


func _kick_goals() -> bool:
	for i in range(3):
		var ball := tree.get_first_node_in_group("school_waypoint") as Node3D
		if not ball or ball.badge_id != &"fire_ball_badge":
			return false
		# The first ball is deliberately kicked toward a different hearth.
		var aims: Array = [ball.matching_goal]
		if GameState.get_quest_progress(&"fire_ball_badge") == 0:
			aims.push_front(ball.goals[1])
		for goal in aims:
			var direction: Vector3 = goal.global_position - ball.global_position
			direction.y = 0
			var behind: Vector3 = ball.global_position - direction.normalized() * 2.1
			if not await _walk(behind, 0.15):
				return false
			if player.current_interactable != ball:
				return false
			var before := GameState.get_quest_progress(&"fire_ball_badge")
			var expected := before + int(goal == ball.matching_goal)
			await _press("interact")
			await _frames(120)
			if GameState.get_quest_progress(&"fire_ball_badge") != expected:
				return false
		if i == 0 and not await _resume_at_trial():
			return false
	return true


func _resume_at_trial() -> bool:
	var location := player.global_position
	if GameState.save_game() != OK:
		return false
	await world._leave_school_region(player)
	if GameState.load_game() != OK:
		return false
	world.restore_checkpoint(player)
	# Return from the saved academy entrance to the district being exercised.
	player.global_position = location + Vector3.UP * 0.12
	player.velocity = Vector3.ZERO
	await _frames(5)
	return true


func _walk(at: Vector3, tolerance: float, jump_obstacles := false) -> bool:
	for tick in range(450):
		var offset := at - player.global_position
		offset.y = 0
		if offset.length() <= tolerance:
			_steer(Vector3.ZERO)
			await _frames(3)
			return true
		_steer((offset * 0.65 - player.velocity.slide(Vector3.UP) * 0.08).limit_length(1.0))
		if jump_obstacles and player.is_on_floor() and tick % 32 == 8:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await tree.physics_frame
	print("Walk stalled at ", player.global_position, " heading to ", at)
	return false


func _steer(direction: Vector3) -> void:
	var local: Vector3 = player.get_node("CameraYaw").global_basis.inverse() * direction
	var strengths := [maxf(-local.x, 0), maxf(local.x, 0), maxf(-local.z, 0), maxf(local.z, 0)]
	var actions := ["move_left", "move_right", "move_forward", "move_back"]
	for i in range(4):
		if strengths[i] > 0.01:
			# Input.get_vector applies a circular deadzone to raw actions.
			Input.action_press(actions[i], strengths[i] * 0.78 + 0.22)
		else:
			Input.action_release(actions[i])


func _action(action_name: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action_name
	event.pressed = pressed
	Input.parse_input_event(event)


func _press(action_name: String) -> void:
	_action(action_name, true)
	await _frames(2)
	_action(action_name, false)
	await _frames(2)


func _frames(count: int) -> void:
	for tick in range(count):
		await tree.physics_frame


func _failed(badge: StringName, reason: String) -> bool:
	print("SCHOOL PLAYTHROUGH FAILED ", badge, " ", reason, " at ", player.global_position)
	return false
