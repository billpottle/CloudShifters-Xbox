extends StaticBody3D

signal message_requested(message: String)
signal challenge_requested

var opened := false
var seals: Array[MeshInstance3D] = []
var lit: Material
var unlit: Material


func _ready() -> void:
	add_to_group("interactable")
	var props := PropFactory.new()
	var timber := props.material("palace_door_wood", Color("#1e593c"), PropFactory.WOOD_TEXTURE, 0.6)
	var iron := props.material("academy_iron_metal", Color("#344143"))
	var brass := props.material("academy_brass", Color("#b19864"))
	$Door.material_override = timber
	for side in [-1, 1]:
		for y in [-1.85, 1.85]:
			props._box($Door, Vector3(side * 2.0, y, 0.54), Vector3(3.78, 0.18, 0.10), brass)
		props._box($Door, Vector3(side * 0.12, 0, 0.55), Vector3(0.12, 6, 0.12), iron)
	lit = props.material("badge_glass", Color("#f5cd69"), "", 1, Color("#b57727"))
	unlit = props.material("badge_socket", Color("#273a36"))
	for i in range(8):
		var angle := TAU * i / 8
		var at := Vector3(cos(angle) * 1.45, sin(angle) * 1.45, 0.60)
		props._sphere($Door, at, Vector3(0.32, 0.32, 0.09), brass)
		seals.append(props._sphere($Door, at + Vector3.BACK * 0.09, Vector3(0.23, 0.23, 0.10), unlit))
	GameState.quest_changed.connect(_refresh_seals)
	_refresh_seals(&"", "")
	if GameState.get_quest_state(&"wings_final") in ["active", "complete"]:
		_open()


func _refresh_seals(_quest: StringName, _state: String) -> void:
	if opened:
		return
	var index := 0
	for badge in GameState.SCHOOL_BADGE_TARGETS:
		seals[index].material_override = lit if GameState.get_quest_state(badge) == "complete" else unlit
		index += 1
	$Label.text = "%d / 8 BADGES" % GameState.get_school_badge_count()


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
