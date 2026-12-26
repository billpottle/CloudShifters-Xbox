extends Control

const MAP_CENTER := Vector2(110, 111)
const MAP_RADIUS := 82.0
const BADGE_POSITIONS := {
	"rat_badge": Vector3(0, 0, -43),
	"acorn_badge": Vector3(-34, 0, -64),
	"wrath_egg_badge": Vector3(34, 0, -64),
	"monster_badge": Vector3(-46, 0, -106),
	"cave_badge": Vector3(46, 0, -106),
	"tower_badge": Vector3(-42, 0, -150),
	"path_badge": Vector3(42, 0, -150),
	"fire_ball_badge": Vector3(0, 0, -181),
}

var player: Node3D
var world: Node3D
var region_name := "Glade"
var attacked := false
var target_label := ""
var redraw_accumulator := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)


func bind(player_node: Node3D, world_node: Node3D) -> void:
	player = player_node
	world = world_node
	queue_redraw()


func set_region(value: String) -> void:
	region_name = value
	queue_redraw()


func set_attacked(value: bool) -> void:
	attacked = value
	queue_redraw()


func minimap_snapshot() -> Dictionary:
	return {
		"ready": is_instance_valid(player) and is_instance_valid(world),
		"region": region_name,
		"target": target_label,
	}


func _process(delta: float) -> void:
	redraw_accumulator += delta
	if redraw_accumulator >= 0.08:
		redraw_accumulator = 0.0
		queue_redraw()


func _draw() -> void:
	var palette := _palette()
	_draw_frame(palette)
	if not is_instance_valid(player) or not is_instance_valid(world):
		return
	var map_range := _map_range()
	_draw_land_shape(map_range, palette)
	_draw_grid(palette)
	_draw_region_geometry(map_range, palette)
	var landmarks := _landmarks()
	_draw_dynamic_enemies(map_range)
	for landmark in landmarks:
		_draw_landmark(landmark, map_range)
	_draw_player()
	_draw_labels(palette)


func _draw_frame(palette: Dictionary) -> void:
	draw_circle(MAP_CENTER + Vector2(3, 5), MAP_RADIUS + 12.0, Color(0.0, 0.0, 0.0, 0.42))
	draw_circle(MAP_CENTER, MAP_RADIUS + 11.0, Color(0.055, 0.075, 0.105, 0.96))
	draw_circle(MAP_CENTER, MAP_RADIUS + 8.0, palette.border)
	draw_circle(MAP_CENTER, MAP_RADIUS + 4.0, Color(0.025, 0.04, 0.06, 0.98))
	draw_circle(MAP_CENTER, MAP_RADIUS, palette.void)
	draw_arc(MAP_CENTER, MAP_RADIUS + 8.0, 0.0, TAU, 96, Color(0.78, 0.9, 1.0, 0.65), 1.2, true)
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		var direction := Vector2(sin(angle), -cos(angle))
		draw_line(
			MAP_CENTER + direction * (MAP_RADIUS + 3.0),
			MAP_CENTER + direction * (MAP_RADIUS + 10.0),
			Color(0.88, 0.94, 1.0, 0.85),
			2.0
		)


func _draw_land_shape(map_range: float, palette: Dictionary) -> void:
	if not _is_school_region() and not _is_tiberius_region():
		# The expanded Glade is now much larger than the local minimap view. A
		# local terrain disc stays valid at the outer forests and cloud shelves,
		# where clamping the old global outline produced self-intersections.
		draw_circle(MAP_CENTER, MAP_RADIUS - 2.5, palette.ground)
		draw_arc(MAP_CENTER, MAP_RADIUS - 2.5, 0.0, TAU, 80, palette.shore, 2.0, true)
		return
	var mapped_points := PackedVector2Array()
	for authored_point in _land_outline():
		mapped_points.append(
			_map_world(world.authored_to_world(authored_point), map_range, 1.5)
		)
	if mapped_points.size() < 3:
		return
	draw_colored_polygon(mapped_points, palette.ground)
	var closed_outline := PackedVector2Array(mapped_points)
	closed_outline.append(mapped_points[0])
	draw_polyline(closed_outline, palette.shore_shadow, 5.0, true)
	draw_polyline(closed_outline, palette.shore, 2.0, true)


func _land_outline() -> Array:
	if _is_tiberius_region():
		return [
			Vector3(190, 0, 88), Vector3(225, 0, 96), Vector3(260, 0, 92),
			Vector3(300, 0, 96), Vector3(332, 0, 82), Vector3(340, 0, 38),
			Vector3(336, 0, -20), Vector3(326, 0, -94), Vector3(298, 0, -118),
			Vector3(260, 0, -124), Vector3(220, 0, -118), Vector3(194, 0, -96),
			Vector3(184, 0, -24), Vector3(180, 0, 42),
		]
	if _is_school_region():
		return [
			Vector3(-82, 0, -35), Vector3(82, 0, -35), Vector3(94, 0, -76),
			Vector3(92, 0, -130), Vector3(82, 0, -190), Vector3(62, 0, -240),
			Vector3(25, 0, -253), Vector3(-25, 0, -253), Vector3(-62, 0, -240),
			Vector3(-82, 0, -190), Vector3(-92, 0, -130), Vector3(-94, 0, -76),
		]
	return [
		Vector3(-62, 0, 45), Vector3(-22, 0, 53), Vector3(20, 0, 50),
		Vector3(58, 0, 41), Vector3(67, 0, 12), Vector3(61, 0, -22),
		Vector3(54, 0, -48), Vector3(22, 0, -57), Vector3(-18, 0, -60),
		Vector3(-55, 0, -50), Vector3(-68, 0, -18), Vector3(-70, 0, 18),
	]


func _draw_grid(palette: Dictionary) -> void:
	for radius in [MAP_RADIUS * 0.34, MAP_RADIUS * 0.67]:
		draw_arc(MAP_CENTER, radius, 0.0, TAU, 72, palette.grid, 1.0, true)
	draw_line(
		MAP_CENTER + Vector2(-MAP_RADIUS, 0),
		MAP_CENTER + Vector2(MAP_RADIUS, 0),
		palette.grid,
		1.0
	)
	draw_line(
		MAP_CENTER + Vector2(0, -MAP_RADIUS),
		MAP_CENTER + Vector2(0, MAP_RADIUS),
		palette.grid,
		1.0
	)


func _draw_region_geometry(map_range: float, palette: Dictionary) -> void:
	if _is_tiberius_region():
		_draw_authored_route([
			Vector3(260, 0, 78), Vector3(260, 0, 35), Vector3(260, 0, -8),
			Vector3(260, 0, -55), Vector3(260, 0, -112),
		], map_range, Color(0.42, 0.25, 0.31, 0.9), palette.path)
		_draw_authored_route([
			Vector3(222, 0, 78), Vector3(222, 0, -4),
		], map_range, Color(0.18, 0.015, 0.28, 0.92), Color(0.48, 0.08, 0.68, 0.72), 5.0)
		_draw_authored_route([
			Vector3(298, 0, 78), Vector3(298, 0, -4),
		], map_range, Color(0.18, 0.015, 0.28, 0.92), Color(0.48, 0.08, 0.68, 0.72), 5.0)
		return
	if _is_school_region():
		_draw_authored_route([
			Vector3(0, 0, -35), Vector3(0, 0, -82), Vector3(0, 0, -126),
			Vector3(0, 0, -174), Vector3(0, 0, -234),
		], map_range, Color(0.21, 0.15, 0.09, 0.9), palette.path)
		for z in [-64.0, -106.0, -150.0]:
			_draw_authored_route([
				Vector3(-58, 0, z), Vector3(0, 0, z), Vector3(58, 0, z),
			], map_range, Color(0.21, 0.15, 0.09, 0.9), palette.path, 3.5)
		_draw_feature(Vector3(28, 0, -87), map_range, Color(0.12, 0.52, 0.78, 0.72), 8.0)
		return
	_draw_authored_route([
		Vector3(0, 0, 28), Vector3(0, 0, 6), Vector3(0, 0, -20),
		Vector3(0, 0, -40), Vector3(0, 0, -62),
	], map_range, Color(0.22, 0.13, 0.07, 0.9), palette.path)
	_draw_authored_route([
		Vector3(-28, 0, 31), Vector3(-43, 0, 35), Vector3(-67, 0, 37),
		Vector3(-80, 0, 52), Vector3(-67, 0, 67), Vector3(-48, 0, 59),
		Vector3(-53, 0, 44), Vector3(-70, 0, 47), Vector3(-61, 0, 54),
	], map_range, Color(0.18, 0.13, 0.08, 0.88), Color(0.78, 0.54, 0.26, 0.9), 3.5)
	_draw_feature(Vector3(-40, 0, 40), map_range, Color(0.68, 0.88, 1.0, 0.88), 6.0)
	_draw_authored_route([
		Vector3(94, 0, 45), Vector3(66, 0, 31), Vector3(38, 0, 13),
		Vector3(10, 0, -4), Vector3(-20, 0, -14), Vector3(-46, 0, -18),
	], map_range, Color(0.025, 0.18, 0.28, 0.95), Color(0.1, 0.68, 0.74, 0.92), 5.5)
	_draw_feature(Vector3(-53, 0, -18), map_range, Color(0.08, 0.53, 0.69, 0.8), 13.0)


func _draw_authored_route(
	authored_points: Array,
	map_range: float,
	under_color: Color,
	path_color: Color,
	width := 4.5
) -> void:
	for index in range(authored_points.size() - 1):
		var start := _map_authored(authored_points[index], map_range)
		var finish := _map_authored(authored_points[index + 1], map_range)
		draw_line(start, finish, under_color, width + 3.0, true)
		draw_line(start, finish, path_color, width, true)


func _draw_feature(authored_position: Vector3, map_range: float, color: Color, radius: float) -> void:
	var position_2d := _map_authored(authored_position, map_range)
	draw_circle(position_2d, radius, Color(0.015, 0.03, 0.05, 0.65))
	draw_circle(position_2d, radius - 2.0, color)


func _draw_dynamic_enemies(map_range: float) -> void:
	var drawn := 0
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node3D or not candidate.visible:
			continue
		var enemy: Node3D = candidate
		var delta: Vector3 = enemy.global_position - player.global_position
		if Vector2(delta.x, delta.z).length() > map_range * 1.05:
			continue
		var point := _map_world(enemy.global_position, map_range, 5.0)
		draw_circle(point, 3.5, Color(0.12, 0.015, 0.025, 0.95))
		draw_circle(point, 2.2, Color(1.0, 0.12, 0.16, 1.0))
		drawn += 1
		if drawn >= 14:
			break


func _draw_landmark(landmark: Dictionary, map_range: float) -> void:
	var primary := bool(landmark.get("primary", false))
	var kind := str(landmark.get("kind", "place"))
	var point := _map_world(landmark.position, map_range, 8.0)
	var color := _marker_color(kind)
	if primary:
		var pulse := 7.5 + sin(Time.get_ticks_msec() * 0.006) * 1.8
		draw_arc(point, pulse, 0.0, TAU, 28, Color(1.0, 0.83, 0.22, 0.92), 2.0, true)
		var diamond := PackedVector2Array([
			point + Vector2(0, -5.5), point + Vector2(5.5, 0),
			point + Vector2(0, 5.5), point + Vector2(-5.5, 0),
		])
		draw_colored_polygon(diamond, Color(1.0, 0.72, 0.08, 1.0))
		target_label = str(landmark.get("label", "OBJECTIVE"))
	else:
		draw_circle(point, 4.2, Color(0.015, 0.025, 0.04, 0.9))
		draw_circle(point, 2.8, color)


func _draw_player() -> void:
	var yaw := 0.0
	var visuals := player.get_node_or_null("Visuals")
	if visuals is Node3D:
		yaw = visuals.global_rotation.y
	var forward := Vector2(sin(yaw), cos(yaw)).normalized()
	var right := Vector2(-forward.y, forward.x)
	var arrow := PackedVector2Array([
		MAP_CENTER + forward * 11.0,
		MAP_CENTER - forward * 6.5 + right * 6.0,
		MAP_CENTER - forward * 3.0,
		MAP_CENTER - forward * 6.5 - right * 6.0,
	])
	draw_colored_polygon(arrow, Color(0.22, 0.82, 1.0, 1.0))
	var outline := PackedVector2Array(arrow)
	outline.append(arrow[0])
	draw_polyline(outline, Color(0.01, 0.06, 0.11, 1.0), 2.0, true)
	draw_circle(MAP_CENTER, 2.0, Color.WHITE)


func _draw_labels(palette: Dictionary) -> void:
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		Vector2(15, 20),
		_region_title(),
		HORIZONTAL_ALIGNMENT_LEFT,
		150,
		14,
		palette.text
	)
	draw_string(
		font,
		Vector2(103, 37),
		"N",
		HORIZONTAL_ALIGNMENT_CENTER,
		14,
		12,
		Color(0.96, 0.98, 1.0, 0.92)
	)
	var footer := target_label if not target_label.is_empty() else "EXPLORE"
	draw_string(
		font,
		Vector2(16, 215),
		footer.to_upper(),
		HORIZONTAL_ALIGNMENT_CENTER,
		188,
		12,
		Color(0.92, 0.94, 0.97, 0.9)
	)


func _landmarks() -> Array:
	target_label = ""
	if _is_tiberius_region():
		return _tiberius_landmarks()
	if _is_school_region():
		return _school_landmarks()
	return _glade_landmarks()


func _glade_landmarks() -> Array:
	var landmarks := [
		_marker(Vector3(8, 0, 5), "LEP", "friend"),
		_marker(Vector3(0, 0, -35), "SCHOOL", "school"),
		_marker(Vector3(69, 0, 8), "DEEP FOREST", "place"),
		_marker(Vector3(-53, 0, -18), "MIST LAKE", "place"),
		_marker(Vector3(-40, 0, 40), "SKYREACH", "place"),
	]
	if attacked or region_name.contains("Attacked"):
		if GameState.get_story_flag(&"campaign_complete"):
			return landmarks
		if GameState.get_quest_state(&"attacked_return") == "active":
			landmarks.append(_marker(Vector3(3, 0, 7), "FIND TAL", "quest", true))
		elif GameState.get_quest_state(&"village_defense") == "active":
			landmarks.append(_marker(Vector3(0, 0, -9), "DEFEND GLADE", "quest", true))
		elif GameState.get_quest_state(&"defeat_cypher") == "active":
			landmarks.append(_marker(Vector3(24, 0, 8), "CYPHER", "danger", true))
		elif GameState.get_story_flag(&"cypher_defeated"):
			landmarks.append(_marker(Vector3(29, 0, 12), "TIBERIUS PORTAL", "portal", true))
		return landmarks
	var help_state := GameState.get_quest_state(&"help_lep")
	if help_state != "complete":
		if help_state == "active" and not GameState.get_story_flag(&"first_shade_defeated"):
			landmarks.append(_marker(Vector3(18, 0, -5), "FOREST SHADE", "danger", true))
		else:
			landmarks.append(_marker(Vector3(8, 0, 5), "SPEAK WITH LEP", "quest", true))
	elif GameState.get_quest_state(&"clear_school_road") == "active":
		landmarks.append(_marker(Vector3(7, 0, -20), "GREGOR", "danger", true))
	else:
		landmarks.append(_marker(Vector3(0, 0, -36), "GLADE HIGH SCHOOL", "school", true))
	return landmarks


func _school_landmarks() -> Array:
	var landmarks := []
	var active_badge := GameState.active_school_badge()
	var nearest_station: Dictionary = {}
	var nearest_distance := INF
	for badge_id in BADGE_POSITIONS:
		var complete := GameState.get_quest_state(StringName(badge_id)) == "complete"
		var station := _marker(BADGE_POSITIONS[badge_id], _badge_label(badge_id), "complete" if complete else "badge")
		landmarks.append(station)
		var distance := player.global_position.distance_squared_to(station.position)
		if not complete and distance < nearest_distance:
			nearest_distance = distance
			nearest_station = station
	if not active_badge.is_empty():
		landmarks.append(_active_badge_marker(active_badge))
		return landmarks
	if GameState.get_quest_state(&"wings_final") == "active":
		landmarks.append(_marker(Vector3(0, 0, -216), "INS KADE", "danger", true))
	elif GameState.get_story_flag(&"has_wings"):
		landmarks.append(_marker(Vector3(0, 0, -234), "RETURN PORTAL", "portal", true))
	elif GameState.get_school_badge_count() >= 8:
		landmarks.append(_marker(Vector3(0, 0, -197), "BIG GREEN DOOR", "quest", true))
	elif not nearest_station.is_empty():
		nearest_station.primary = true
	return landmarks


func _active_badge_marker(badge_id: String) -> Dictionary:
	var target := _marker(BADGE_POSITIONS[badge_id], _badge_label(badge_id), "quest", true)
	if badge_id == "wrath_egg_badge":
		for stage in get_tree().get_nodes_in_group("cloud_wheel_stage"):
			if GameState.get_story_flag(stage.stage_flag):
				continue
			if not stage.prerequisite_flag.is_empty() and not GameState.get_story_flag(stage.prerequisite_flag):
				continue
			target.position = stage.global_position
			target.label = stage.switch_name if stage is CloudWheelSwitch else stage.item_name
			break
		return target

	if badge_id == "path_badge":
		var clue := get_tree().get_first_node_in_group("pete_clue") as Node3D
		if clue:
			target.position = clue.global_position
			target.label = "Pete's three claims"
			return target
	var combat_trial := badge_id in ["rat_badge", "monster_badge"] or (badge_id == "cave_badge" and GameState.get_quest_progress(&"cave_badge") < 2)
	var enemy_id := "school_rat" if badge_id == "rat_badge" else badge_id
	var nearest_distance := INF
	var candidates := get_tree().get_nodes_in_group("enemy" if combat_trial else "challenge_target")
	if not combat_trial:
		candidates.append_array(get_tree().get_nodes_in_group("school_waypoint"))
	for node in candidates:
		if node.is_queued_for_deletion() or not node.is_visible_in_tree():
			continue
		if combat_trial and node.enemy_id != enemy_id:
			continue
		if not combat_trial and node.badge_id != badge_id:
			continue
		var distance := player.global_position.distance_squared_to(node.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			target.position = node.global_position
			target.label = _badge_label(badge_id) if combat_trial else node.token_name
	return target


func _tiberius_landmarks() -> Array:
	var landmarks := [
		_marker(Vector3(260, 0, 72), "ENTRY", "portal"),
		_marker(Vector3(260, 0, -55), "PALACE", "place"),
	]
	if not GameState.get_story_flag(&"tiberius_key_found"):
		landmarks.append(_marker(Vector3(300, 0, -24), "TIBERIUS'S KEY", "quest", true))
	elif not GameState.get_story_flag(&"tiberius_door_open"):
		landmarks.append(_marker(Vector3(260, 0, -55), "PALACE DOOR", "quest", true))
	elif not GameState.get_story_flag(&"tiberius_defeated"):
		landmarks.append(_marker(Vector3(260, 0, -99), "TIBERIUS", "danger", true))
	else:
		landmarks.append(_marker(Vector3(260, 0, 68), "RETURN TO GLADE", "portal", true))
	return landmarks


func _marker(authored_position: Vector3, label: String, kind: String, primary := false) -> Dictionary:
	return {
		"position": world.authored_to_world(authored_position),
		"label": label,
		"kind": kind,
		"primary": primary,
	}


func _map_authored(authored_position: Vector3, map_range: float) -> Vector2:
	return _map_world(world.authored_to_world(authored_position), map_range, 0.0)


func _map_world(world_position: Vector3, map_range: float, edge_margin: float) -> Vector2:
	var delta_3d := world_position - player.global_position
	var delta := Vector2(delta_3d.x, delta_3d.z) * (MAP_RADIUS / map_range)
	var limit := MAP_RADIUS - edge_margin
	if delta.length() > limit:
		delta = delta.normalized() * limit
	return MAP_CENTER + delta


func _map_range() -> float:
	if _is_tiberius_region():
		return 145.0
	if _is_school_region():
		# The academy grounds are long and broad. Pull back far enough that the
		# campus shoreline remains visible from its central play area.
		return 195.0
	return 185.0


func _palette() -> Dictionary:
	if _is_tiberius_region():
		return {
			"ground": Color(0.22, 0.105, 0.15, 0.98),
			"void": Color(0.035, 0.008, 0.07, 0.99),
			"shore": Color(0.72, 0.24, 0.67, 0.9),
			"shore_shadow": Color(0.055, 0.01, 0.09, 0.98),
			"path": Color(0.72, 0.47, 0.38, 0.88),
			"grid": Color(0.76, 0.3, 0.58, 0.18),
			"border": Color(0.43, 0.12, 0.52, 0.98),
			"text": Color(1.0, 0.76, 0.9, 0.95),
		}
	if attacked or region_name.contains("Attacked"):
		return {
			"ground": Color(0.12, 0.17, 0.09, 0.98),
			"void": Color(0.025, 0.045, 0.06, 0.99),
			"shore": Color(0.63, 0.35, 0.16, 0.88),
			"shore_shadow": Color(0.015, 0.025, 0.035, 0.98),
			"path": Color(0.48, 0.25, 0.15, 0.9),
			"grid": Color(0.94, 0.29, 0.12, 0.16),
			"border": Color(0.58, 0.16, 0.08, 0.98),
			"text": Color(1.0, 0.76, 0.62, 0.95),
		}
	return {
		"ground": Color(0.075, 0.25, 0.13, 0.98),
		"void": Color(0.025, 0.16, 0.25, 0.99),
		"shore": Color(0.48, 0.76, 0.66, 0.9),
		"shore_shadow": Color(0.015, 0.055, 0.08, 0.98),
		"path": Color(0.68, 0.48, 0.25, 0.92),
		"grid": Color(0.65, 0.9, 0.74, 0.16),
		"border": Color(0.08, 0.34, 0.54, 0.98),
		"text": Color(0.78, 0.96, 1.0, 0.95),
	}


func _marker_color(kind: String) -> Color:
	match kind:
		"friend": return Color(0.35, 1.0, 0.54)
		"school": return Color(0.2, 0.82, 1.0)
		"badge": return Color(0.69, 0.42, 1.0)
		"complete": return Color(0.35, 0.52, 0.48)
		"danger": return Color(1.0, 0.14, 0.18)
		"portal": return Color(0.9, 0.28, 1.0)
		"quest": return Color(1.0, 0.76, 0.12)
		_: return Color(0.84, 0.9, 0.96)


func _region_title() -> String:
	if _is_tiberius_region():
		return "TIBERIUS"
	if _is_school_region():
		return "GLADE HIGH"
	return "GLADE — ALERT" if attacked or region_name.contains("Attacked") else "GLADE"


func _badge_label(badge_id: String) -> String:
	match badge_id:
		"rat_badge": return "RAT BADGE"
		"acorn_badge": return "ACORN GROVE"
		"wrath_egg_badge": return "CLOUD MAZE"
		"monster_badge": return "MONSTER ARENA"
		"cave_badge": return "UNDER-LAKE CAVE"
		"tower_badge": return "TOWER"
		"path_badge": return "PETE'S PATH"
		"fire_ball_badge": return "FIRE COURT"
		_: return "BADGE"


func _is_school_region() -> bool:
	return region_name.contains("School")


func _is_tiberius_region() -> bool:
	return region_name.contains("Tiberius")
