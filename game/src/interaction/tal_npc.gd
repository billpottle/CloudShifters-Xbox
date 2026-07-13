extends StaticBody3D

signal message_requested(message: String)
signal defense_requested


func _ready() -> void:
	add_to_group("interactable")


func interaction_text() -> String:
	return "Talk to Tal"


func interact(_player: Node) -> void:
	var state := GameState.get_quest_state(&"attacked_return")
	if state == "active":
		GameState.set_quest_state(&"attacked_return", "complete")
		GameState.set_quest_state(&"village_defense", "active")
		defense_requested.emit()
		message_requested.emit(
			"Tal: Cadin, I'm so glad you are safe. The attack was sudden! Your mom took the survivors and fled. Clear the attackers from Glade."
		)
	elif GameState.get_quest_state(&"village_defense") == "active":
		var left := maxi(0, 5 - GameState.get_quest_progress(&"village_defense"))
		message_requested.emit("Tal: %d attackers remain in the village." % left)
	elif GameState.get_quest_state(&"defeat_cypher") == "active":
		message_requested.emit(
			"Tal: Cypher is on the mountain. When he sends his Gins out he turns silver and invulnerable."
		)
	else:
		message_requested.emit("Tal: Tiberius escaped through the purple portal. Cypher is the only one who can open it.")

