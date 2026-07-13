extends StaticBody3D

signal message_requested(message: String)
signal enter_requested


func _ready() -> void:
	add_to_group("interactable")


func _process(delta: float) -> void:
	$OuterRing.rotation.y += delta * 0.7
	$InnerRing.rotation.z -= delta * 1.1


func interaction_text() -> String:
	return "Enter Tiberius's portal"


func interact(_player: Node) -> void:
	if not GameState.get_story_flag(&"cypher_defeated"):
		AudioManager.play_sfx("locked")
		message_requested.emit("Tiberius's will holds the portal closed.")
		return
	AudioManager.play_sfx("portal", 0.86, 1.0)
	enter_requested.emit()
