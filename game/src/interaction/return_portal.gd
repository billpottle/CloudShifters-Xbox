extends StaticBody3D

signal message_requested(message: String)
signal return_requested


func _ready() -> void:
	add_to_group("interactable")


func interaction_text() -> String:
	return "Return to Glade"


func interact(_player: Node) -> void:
	if not GameState.get_story_flag(&"has_wings"):
		message_requested.emit("You must earn your wings before returning home.")
		return
	return_requested.emit()

