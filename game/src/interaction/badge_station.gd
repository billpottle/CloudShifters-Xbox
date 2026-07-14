extends StaticBody3D

signal message_requested(message: String)
signal challenge_requested(badge_id: StringName)

@export var badge_id: StringName
@export var station_name := "Badge Instructor"
@export_multiline var instruction := "Complete the challenge to earn this badge."


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("badge_station")
	$Name.text = station_name.to_upper()


func interaction_text() -> String:
	return "Ask about %s" % station_name


func interact(_player: Node) -> void:
	if not GameState.get_story_flag(&"gregor_defeated"):
		message_requested.emit(
			"%s: The academy trials are sealed until Gregor is defeated on the school road."
			% station_name
		)
		return
	var state := GameState.get_quest_state(badge_id)
	if state == "locked" or state == "not_started":
		GameState.set_quest_state(badge_id, "active")
		challenge_requested.emit(badge_id)
		message_requested.emit("%s: %s" % [station_name, instruction])
	elif state == "active":
		var target := int(GameState.SCHOOL_BADGE_TARGETS.get(String(badge_id), 1))
		var remaining := maxi(0, target - GameState.get_quest_progress(badge_id))
		message_requested.emit("%s: %d objectives remain." % [station_name, remaining])
	else:
		message_requested.emit("%s: Badge earned. Keep going!" % station_name)
