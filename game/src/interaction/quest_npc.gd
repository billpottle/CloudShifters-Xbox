extends StaticBody3D

signal message_requested(message: String)

@export var character_name := "Lep"


func _ready() -> void:
	add_to_group("interactable")


func interaction_text() -> String:
	return "Talk to %s" % character_name


func interact(_player: Node) -> void:
	var state := GameState.get_quest_state(&"help_lep")
	if state == "not_started":
		GameState.set_quest_state(&"help_lep", "active")
		message_requested.emit(
			"Lep: Something strange is prowling beyond the houses. Drive it away, then come back to me."
		)
	elif state == "active" and GameState.get_story_flag(&"first_shade_defeated"):
		GameState.set_quest_state(&"help_lep", "complete")
		GameState.add_experience(50)
		GameState.set_quest_state(&"clear_school_road", "active")
		message_requested.emit(
			"Lep: You did it! Take 50 experience. But Gregor is blocking the school road—show him we won't be bullied."
		)
	elif state == "active":
		message_requested.emit("Lep: The shade is still nearby. Use your aura strike and keep moving.")
	elif GameState.get_quest_state(&"clear_school_road") == "active":
		message_requested.emit("Lep: Gregor is waiting at the red barrier along the school road.")
	elif GameState.get_story_flag(&"gregor_defeated"):
		message_requested.emit("Lep: The road is clear. Glade High School is ahead of you now.")
	else:
		message_requested.emit("Lep: Good work. We should find out what is happening near the school road.")
