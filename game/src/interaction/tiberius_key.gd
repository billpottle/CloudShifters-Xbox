extends StaticBody3D

signal message_requested(message: String)


func _ready() -> void:
	add_to_group("interactable")
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	_apply_state()


func _process(delta: float) -> void:
	$Visual.rotation.y += delta * 1.4
	$Visual.position.y = 1.0 + sin(Time.get_ticks_msec() * 0.003) * 0.12


func interaction_text() -> String:
	return "Take Tiberius's key"


func interact(_player: Node) -> void:
	if GameState.get_story_flag(&"tiberius_key_found"):
		return
	AudioManager.play_sfx("pickup", 0.9, 1.5)
	GameState.set_story_flag(&"tiberius_key_found", true)
	GameState.set_quest_state(&"find_tiberius_key", "complete")
	GameState.set_quest_state(&"unlock_tiberius_door", "active")
	GameState.player["inventory"].append(GameState.TIBERIUS_KEY_ITEM)
	message_requested.emit("Tiberius's Key found. Reach the palace door without being seen.")
	_apply_state()


func _apply_state() -> void:
	visible = not GameState.get_story_flag(&"tiberius_key_found")
	$CollisionShape3D.disabled = not visible


func _on_story_flag_changed(flag_name: StringName, _value: bool) -> void:
	if flag_name == &"tiberius_key_found":
		_apply_state()
