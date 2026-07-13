extends StaticBody3D

signal message_requested(message: String)


func _ready() -> void:
	add_to_group("interactable")


func interaction_text() -> String:
	return "Talk to the lunch master"


func interact(_player: Node) -> void:
	if not GameState.get_story_flag(&"gregor_defeated"):
		message_requested.emit("Lunch Master: School challenges begin after the road is cleared.")
		return
	var state := GameState.get_quest_state(&"rat_badge")
	if state == "locked" or state == "not_started":
		GameState.set_quest_state(&"rat_badge", "active")
		message_requested.emit(
			"Lunch Master: Catch 7 giant rats to earn this badge. It has noth'n to do with me being the lunch man!"
		)
	elif state == "active":
		var remaining := maxi(0, 7 - GameState.get_quest_progress(&"rat_badge"))
		message_requested.emit("Lunch Master: %d more rats to catch." % remaining)
	else:
		message_requested.emit("Lunch Master: Badge earned. Seven challenges remain before the green door.")

