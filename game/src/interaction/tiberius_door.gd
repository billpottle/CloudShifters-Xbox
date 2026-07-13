extends StaticBody3D

signal message_requested(message: String)
signal opened


func _ready() -> void:
	add_to_group("interactable")
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	_apply_state()


func interaction_text() -> String:
	return "Unlock the palace door"


func interact(_player: Node) -> void:
	if GameState.get_story_flag(&"tiberius_door_open"):
		message_requested.emit("The way to Tiberius is open.")
		return
	if not GameState.get_story_flag(&"tiberius_key_found"):
		AudioManager.play_sfx("locked")
		message_requested.emit("The palace door is sealed. Find Tiberius's hidden key.")
		return
	AudioManager.play_sfx("gate_open", 0.82, 1.5)
	GameState.set_story_flag(&"tiberius_door_open", true)
	GameState.set_quest_state(&"unlock_tiberius_door", "complete")
	GameState.set_quest_state(&"defeat_tiberius", "active")
	message_requested.emit("The palace opens. Ready yourself for the final showdown.")
	_apply_state()
	opened.emit()


func _apply_state() -> void:
	var is_open := GameState.get_story_flag(&"tiberius_door_open")
	$DoorVisual.visible = not is_open
	$CollisionShape3D.disabled = is_open
	$Label.text = "PALACE OPEN" if is_open else "TIBERIUS'S PALACE"


func _on_story_flag_changed(flag_name: StringName, _value: bool) -> void:
	if flag_name == &"tiberius_door_open":
		_apply_state()
