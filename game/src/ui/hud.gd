extends CanvasLayer

var world_state_label: Label
var region_label: Label
var status_label: Label
var health_label: Label
var quest_label: Label
var interaction_label: Label
var dialogue_label: Label
var message_serial := 0


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var layout := VBoxContainer.new()
	margin.add_child(layout)

	var title := Label.new()
	title.text = "CLOUD SHIFTERS"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.9, 0.96, 1.0))
	_outline_label(title, 6)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = _source_summary()
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.84, 0.95))
	_outline_label(subtitle, 4)
	layout.add_child(subtitle)

	world_state_label = Label.new()
	world_state_label.add_theme_font_size_override("font_size", 18)
	_outline_label(world_state_label, 5)
	layout.add_child(world_state_label)

	region_label = Label.new()
	region_label.text = "Region: Glade"
	region_label.add_theme_font_size_override("font_size", 17)
	region_label.add_theme_color_override("font_color", Color(0.68, 0.9, 1.0))
	_outline_label(region_label, 5)
	layout.add_child(region_label)

	health_label = Label.new()
	health_label.add_theme_font_size_override("font_size", 17)
	health_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.72))
	_outline_label(health_label, 5)
	layout.add_child(health_label)

	quest_label = Label.new()
	quest_label.add_theme_font_size_override("font_size", 16)
	quest_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_outline_label(quest_label, 5)
	layout.add_child(quest_label)
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))
	GameState.quest_changed.connect(_update_quest)

	interaction_label = Label.new()
	interaction_label.add_theme_font_size_override("font_size", 17)
	interaction_label.add_theme_color_override("font_color", Color(0.72, 1.0, 0.9))
	_outline_label(interaction_label, 5)
	layout.add_child(interaction_label)

	dialogue_label = Label.new()
	dialogue_label.custom_minimum_size = Vector2(650, 0)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.add_theme_font_size_override("font_size", 18)
	dialogue_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	_outline_label(dialogue_label, 5)
	layout.add_child(dialogue_label)

	status_label = Label.new()
	status_label.text = "WASD / arrows: move   E: interact   F/click: strike   Space: jump   Shift/RB: fly"
	status_label.add_theme_font_size_override("font_size", 14)
	_outline_label(status_label, 4)
	layout.add_child(status_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(spacer)

	var preservation := Label.new()
	preservation.text = "One campaign • Open formats • Offline-first"
	preservation.add_theme_font_size_override("font_size", 14)
	preservation.add_theme_color_override("font_color", Color(0.75, 0.85, 0.72))
	_outline_label(preservation, 4)
	layout.add_child(preservation)


func _source_summary() -> String:
	var fallback := "Unified world prototype • Glade source region"
	var path := "res://data/runtime/recovered_layouts.json"
	if not FileAccess.file_exists(path):
		return fallback
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return fallback
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return fallback
	var campaign: Dictionary = parsed.get("campaign", {})
	var catalog: Dictionary = parsed.get("asset_catalog", {})
	var assembly_count := 0
	var resolved_count := 0
	for region in parsed.get("source_regions", []):
		if region is Dictionary and region.get("source_file", "") == "182738051.lvl":
			assembly_count = region.get("assembly_anchors", []).size()
			resolved_count = region.get("resolved_placements", []).size()
			break
	return "Unified campaign • %d regions • %d/%d IDs named • %d groups / %d objects placed" % [
		int(campaign.get("source_region_count", 0)),
		int(catalog.get("mapped_unique_urids", 0)),
		int(catalog.get("unique_referenced_urids", 0)),
		assembly_count,
		resolved_count,
	]


func set_world_state(attacked: bool) -> void:
	if world_state_label == null:
		return
	world_state_label.text = "Glade state: %s" % ("AFTER THE ATTACK" if attacked else "BEFORE THE ATTACK")
	world_state_label.add_theme_color_override(
		"font_color", Color(1.0, 0.55, 0.42) if attacked else Color(0.55, 1.0, 0.66)
	)


func set_region(region_name: String) -> void:
	region_label.text = "Region: %s" % region_name


func bind_player(player: Node) -> void:
	player.health_changed.connect(set_health)
	player.interaction_target_changed.connect(set_interaction_prompt)
	player.message_requested.connect(show_message)
	set_health(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)


func set_health(current: int, maximum: int) -> void:
	health_label.text = "Health: %d / %d" % [current, maximum]


func set_interaction_prompt(prompt: String) -> void:
	interaction_label.text = prompt


func _update_quest(_quest_id: StringName, state: String) -> void:
	if GameState.get_story_flag(&"tiberius_region_entered"):
		if GameState.get_story_flag(&"campaign_complete"):
			quest_label.text = "CAMPAIGN COMPLETE: The Glade is safe"
		elif GameState.get_quest_state(&"defeat_tiberius") == "active":
			quest_label.text = "Final Showdown: Defeat Tiberius and his gins"
		elif GameState.get_quest_state(&"unlock_tiberius_door") == "active":
			quest_label.text = "Objective: Unlock Tiberius's palace"
		else:
			quest_label.text = "Objective: Avoid the sentry eyes and find Tiberius's key"
		return
	var help_state := GameState.get_quest_state(&"help_lep")
	var road_state := GameState.get_quest_state(&"clear_school_road")
	if help_state != "complete":
		state = help_state
		match state:
			"active":
				quest_label.text = (
					"Objective: Return to Lep"
					if GameState.get_story_flag(&"first_shade_defeated")
					else "Objective: Defeat the forest shade"
				)
			_:
				quest_label.text = "Objective: Speak with Lep"
		return
	if road_state != "complete":
		match road_state:
			"active":
				quest_label.text = "Objective: Defeat Gregor at the school road"
			_:
				quest_label.text = "Objective complete: Help Lep"
		return
	if GameState.get_story_flag(&"glade_attacked"):
		if GameState.get_quest_state(&"attacked_return") == "active":
			quest_label.text = "Objective: Find Tal in the attacked village"
		elif GameState.get_quest_state(&"village_defense") == "active":
			quest_label.text = "VILLAGE ATTACKERS: %d / 5" % GameState.get_quest_progress(
				&"village_defense"
			)
		elif GameState.get_quest_state(&"defeat_cypher") == "active":
			quest_label.text = "Objective: Defeat Cypher and open Tiberius's portal"
		elif GameState.get_story_flag(&"cypher_defeated"):
			quest_label.text = "The purple portal is open"
		return
	var active_badge := ""
	for badge_id in GameState.SCHOOL_BADGE_TARGETS:
		if GameState.get_quest_state(StringName(badge_id)) == "active":
			active_badge = badge_id
			break
	var badge_count := GameState.get_school_badge_count()
	if not active_badge.is_empty():
		var target := int(GameState.SCHOOL_BADGE_TARGETS[active_badge])
		quest_label.text = "%s: %d / %d   •   TROPHIES: %d / 8" % [
			_badge_title(active_badge),
			GameState.get_quest_progress(StringName(active_badge)),
			target,
			badge_count,
		]
	elif GameState.get_quest_state(&"wings_final") == "active":
		quest_label.text = "Final Challenge: Defeat Ins Kade"
	elif GameState.get_story_flag(&"has_wings"):
		quest_label.text = "Wings earned: Return to Glade through the purple portal"
	elif badge_count >= 8:
		quest_label.text = "All 8 trophies activated: Enter the big green door"
	else:
		quest_label.text = "TROPHIES ACTIVATED: %d / 8 • Find a green awning" % badge_count


func _badge_title(badge_id: String) -> String:
	match badge_id:
		"rat_badge": return "RATS CAUGHT"
		"acorn_badge": return "RED ACORNS"
		"wrath_egg_badge": return "WRATH EGGS"
		"monster_badge": return "MONSTERS DEFEATED"
		"cave_badge": return "CAVE GUARDIANS"
		"fire_ball_badge": return "FIRE BALLS"
		"tower_badge": return "TOWER TROPHY"
		"path_badge": return "PATH TROPHY"
		_: return "BADGE PROGRESS"


func show_message(message: String) -> void:
	message_serial += 1
	var serial := message_serial
	dialogue_label.text = message
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))
	await get_tree().create_timer(4.5).timeout
	if serial == message_serial:
		dialogue_label.text = ""


func show_status(message: String) -> void:
	status_label.text = message
	await get_tree().create_timer(2.0).timeout
	status_label.text = "WASD / arrows: move   E: interact   F/click: strike   Space: jump   Shift/RB: fly"


func _outline_label(label: Label, size: int) -> void:
	label.add_theme_constant_override("outline_size", size)
	label.add_theme_color_override("font_outline_color", Color(0.035, 0.045, 0.075, 0.9))
