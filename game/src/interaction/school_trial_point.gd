extends Node3D

signal used(player: Node3D)

var prompt := ""
var token_name := ""
var badge_id: StringName


func interaction_text() -> String:
	return prompt


func interact(player: Node3D) -> void:
	if is_in_group("interactable") and GameState.get_quest_state(badge_id) == "active":
		used.emit(player)
