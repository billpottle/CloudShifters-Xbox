extends Node3D

@onready var world: Node3D = $World
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	_ensure_input_map()
	world.world_state_changed.connect(hud.set_world_state)
	hud.set_world_state(GameState.get_story_flag("glade_attacked"))
	if "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("_run_smoke_test")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_world_state"):
		world.toggle_glade_state()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("save_game"):
		var error := GameState.save_game()
		hud.show_status("Game saved" if error == OK else "Save failed: %s" % error_string(error))
		get_viewport().set_input_as_handled()


func _run_smoke_test() -> void:
	await get_tree().process_frame
	var player_nodes := get_tree().get_nodes_in_group("player")
	var source_region_count := _read_source_region_count()
	var result := {
		"project": ProjectSettings.get_setting("application/config/name"),
		"player_count": player_nodes.size(),
		"region": world.current_region_name,
		"glade_attacked": GameState.get_story_flag("glade_attacked"),
		"source_region_count": source_region_count,
	}
	print("CLOUD_SHIFTERS_SMOKE ", JSON.stringify(result))
	get_tree().quit(0 if player_nodes.size() == 1 and source_region_count == 4 else 1)


func _read_source_region_count() -> int:
	var path := "res://data/source/source_manifest.json"
	if not FileAccess.file_exists(path):
		return 0
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return 0
	return int(parsed.get("campaign", {}).get("source_region_count", 0))


func _ensure_input_map() -> void:
	_add_key_action("move_forward", KEY_W)
	_add_key_action("move_back", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("toggle_world_state", KEY_T)
	_add_key_action("save_game", KEY_F5)
	_add_key_action("release_mouse", KEY_ESCAPE)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button("jump", JOY_BUTTON_A)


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
