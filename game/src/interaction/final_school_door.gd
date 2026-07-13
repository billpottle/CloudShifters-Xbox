extends StaticBody3D

signal message_requested(message: String)
signal challenge_requested

var opened := false


func _ready() -> void:
	add_to_group("interactable")
	if GameState.get_quest_state(&"wings_final") in ["active", "complete"]:
		_open()


func interaction_text() -> String:
	return "Enter the big green door"


func interact(_player: Node) -> void:
	if opened:
		message_requested.emit("The final challenge waits beyond the green door.")
		return
	var badges := GameState.get_school_badge_count()
	if badges < 8:
		AudioManager.play_sfx("locked")
		message_requested.emit("Master Tripharin: You still need %d more badges." % (8 - badges))
		return
	AudioManager.play_sfx("gate_open", 1.0, 1.0)
	GameState.set_quest_state(&"wings_final", "active")
	_open()
	challenge_requested.emit()
	message_requested.emit("Master Tripharin: Congrats! Now prove yourself against Ins Kade to earn your wings!")


func _open() -> void:
	opened = true
	$Door.visible = false
	$CollisionShape3D.set_deferred("disabled", true)
	$Label.text = "FINAL CHALLENGE OPEN"
