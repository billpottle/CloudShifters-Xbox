extends CanvasLayer

const STATUS_PANEL_SCRIPT := preload("res://src/ui/player_status_panel.gd")
const MINIMAP_SCRIPT := preload("res://src/ui/minimap.gd")
const PAUSE_MENU_SCRIPT := preload("res://src/ui/pause_menu.gd")

var status_panel: Control
var objective_label: Label
var interaction_panel: PanelContainer
var interaction_label: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label
var toast_panel: PanelContainer
var toast_label: Label
var combat_help_panel: PanelContainer
var combat_help_label: Label
var minimap: Control
var pause_menu: Control
var bound_player: Node3D
var bound_world: Node3D
var message_serial := 0
var toast_serial := 0


func _ready() -> void:
	_build_status_panel()
	_build_objective_counter()
	_build_dialogue_panel()
	_build_interaction_prompt()
	_build_toast()
	_build_combat_help()
	_build_minimap()
	_build_help_hint()
	_build_pause_menu()
	GameState.progression_changed.connect(_refresh_status)
	GameState.quest_changed.connect(_update_quest)
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	_refresh_status()
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))


func _build_status_panel() -> void:
	status_panel = STATUS_PANEL_SCRIPT.new()
	status_panel.name = "PlayerStatusPanel"
	status_panel.position = Vector2(18, 14)
	add_child(status_panel)


func _build_objective_counter() -> void:
	objective_label = Label.new()
	objective_label.name = "ObjectiveCounter"
	objective_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	objective_label.offset_left = -280
	objective_label.offset_top = 20
	objective_label.offset_right = 280
	objective_label.offset_bottom = 52
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size", 19)
	objective_label.add_theme_color_override("font_color", Color(0.78, 0.035, 0.06))
	_outline_label(objective_label, 5)
	add_child(objective_label)


func _build_dialogue_panel() -> void:
	dialogue_panel = PanelContainer.new()
	dialogue_panel.name = "DialoguePanel"
	dialogue_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dialogue_panel.offset_left = -440
	dialogue_panel.offset_top = 24
	dialogue_panel.offset_right = -24
	dialogue_panel.offset_bottom = 130
	dialogue_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.025, 0.035, 0.055, 0.88), Color(0.12, 0.5, 0.8, 0.95), 2)
	)
	add_child(dialogue_panel)
	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dialogue_label.add_theme_font_size_override("font_size", 17)
	dialogue_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	dialogue_label.add_theme_constant_override("line_spacing", 3)
	dialogue_panel.add_child(dialogue_label)
	dialogue_panel.visible = false


func _build_interaction_prompt() -> void:
	interaction_panel = PanelContainer.new()
	interaction_panel.name = "InteractionPrompt"
	interaction_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_panel.offset_left = -210
	interaction_panel.offset_top = -112
	interaction_panel.offset_right = 210
	interaction_panel.offset_bottom = -72
	interaction_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.02, 0.05, 0.09, 0.84), Color(0.18, 0.62, 0.9, 0.9), 2)
	)
	add_child(interaction_panel)
	interaction_label = Label.new()
	interaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interaction_label.add_theme_font_size_override("font_size", 17)
	interaction_label.add_theme_color_override("font_color", Color(0.8, 0.96, 1.0))
	interaction_panel.add_child(interaction_label)
	interaction_panel.visible = false


func _build_toast() -> void:
	toast_panel = PanelContainer.new()
	toast_panel.name = "ToastPanel"
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.offset_left = -260
	toast_panel.offset_top = -62
	toast_panel.offset_right = 260
	toast_panel.offset_bottom = -24
	toast_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.03, 0.04, 0.06, 0.82), Color(0.45, 0.58, 0.72, 0.8), 1)
	)
	add_child(toast_panel)
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color(0.9, 0.93, 0.96))
	toast_panel.add_child(toast_label)
	toast_panel.visible = false


func _build_combat_help() -> void:
	combat_help_panel = PanelContainer.new()
	combat_help_panel.name = "CombatHelp"
	combat_help_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	combat_help_panel.offset_left = 18
	combat_help_panel.offset_top = -54
	combat_help_panel.offset_right = 382
	combat_help_panel.offset_bottom = -18
	combat_help_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.018, 0.04, 0.065, 0.82), Color(0.15, 0.5, 0.72, 0.82), 1)
	)
	add_child(combat_help_panel)
	combat_help_label = Label.new()
	combat_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_help_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	combat_help_label.text = "ATTACK  LMB / F / B     •     JUMP  SPACE / A"
	combat_help_label.add_theme_font_size_override("font_size", 13)
	combat_help_label.add_theme_color_override("font_color", Color(0.78, 0.9, 0.97, 0.9))
	combat_help_panel.add_child(combat_help_label)


func _build_minimap() -> void:
	minimap = MINIMAP_SCRIPT.new()
	minimap.name = "Minimap"
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.offset_left = -240
	minimap.offset_top = -268
	minimap.offset_right = -18
	minimap.offset_bottom = -38
	add_child(minimap)


func _build_help_hint() -> void:
	var hint := Label.new()
	hint.name = "StatsHelpHint"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -145
	hint.offset_top = -34
	hint.offset_right = -18
	hint.offset_bottom = -12
	hint.text = "M / Esc  Menu"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.84, 0.86, 0.9, 0.82))
	_outline_label(hint, 3)
	add_child(hint)


func _build_pause_menu() -> void:
	pause_menu = PAUSE_MENU_SCRIPT.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	_bind_pause_menu()


func set_world_state(attacked: bool) -> void:
	if is_instance_valid(minimap):
		minimap.set_attacked(attacked)


func set_region(region_name: String) -> void:
	if is_instance_valid(minimap):
		minimap.set_region(region_name)


func _on_story_flag_changed(_flag_name: StringName, _value: bool) -> void:
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))


func bind_player(player: Node) -> void:
	bound_player = player
	player.health_changed.connect(set_health)
	player.interaction_target_changed.connect(set_interaction_prompt)
	player.message_requested.connect(show_message)
	player.combat_state_changed.connect(set_combat_state)
	_bind_minimap()
	_bind_pause_menu()
	_refresh_status()


func bind_world(world: Node3D) -> void:
	bound_world = world
	_bind_minimap()
	_bind_pause_menu()


func _bind_minimap() -> void:
	if is_instance_valid(minimap) and is_instance_valid(bound_player) and is_instance_valid(bound_world):
		minimap.bind(bound_player, bound_world)


func _bind_pause_menu() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.bind_context(bound_player, bound_world, objective_label)


func toggle_pause_menu() -> void:
	if is_instance_valid(pause_menu):
		pause_menu.toggle_menu()


func set_health(_current: int, _maximum: int) -> void:
	_refresh_status()


func set_interaction_prompt(prompt: String) -> void:
	interaction_label.text = prompt
	interaction_panel.visible = not prompt.is_empty()


func set_combat_state(active: bool) -> void:
	if not is_instance_valid(combat_help_panel):
		return
	combat_help_label.text = (
		"COMBAT  •  ATTACK NOW:  LMB / F / B"
		if active
		else "ATTACK  LMB / F / B     •     JUMP  SPACE / A"
	)
	combat_help_label.add_theme_color_override(
		"font_color", Color(1.0, 0.82, 0.38) if active else Color(0.78, 0.9, 0.97, 0.9)
	)
	combat_help_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(
			Color(0.1, 0.025, 0.025, 0.9) if active else Color(0.018, 0.04, 0.065, 0.82),
			Color(0.95, 0.28, 0.18, 0.94) if active else Color(0.15, 0.5, 0.72, 0.82),
			2 if active else 1
		)
	)


func _refresh_status() -> void:
	if not is_instance_valid(status_panel):
		return
	var level := int(GameState.player.get("level", 1))
	status_panel.set_stats(
		level,
		int(GameState.player.get("experience", 0)),
		GameState.experience_target_for_level(level),
		int(GameState.player.get("health", 100)),
		int(GameState.player.get("max_health", 100)),
		int(GameState.player.get("aura", 10)),
		int(GameState.player.get("max_aura", 10)),
		GameState.get_rescue_count()
	)


func _update_quest(_quest_id: StringName, _state: String) -> void:
	_refresh_status()
	if GameState.get_story_flag(&"tiberius_region_entered"):
		if GameState.get_story_flag(&"campaign_complete"):
			objective_label.text = "THE GLADE IS SAFE"
		elif GameState.get_quest_state(&"defeat_tiberius") == "active":
			objective_label.text = "DEFEAT TIBERIUS"
		elif GameState.get_quest_state(&"unlock_tiberius_door") == "active":
			objective_label.text = "UNLOCK THE PALACE"
		else:
			objective_label.text = "FIND TIBERIUS'S KEY"
		return
	var help_state := GameState.get_quest_state(&"help_lep")
	var road_state := GameState.get_quest_state(&"clear_school_road")
	if help_state != "complete":
		if help_state == "active":
			objective_label.text = (
				"RETURN TO LEP"
				if GameState.get_story_flag(&"first_shade_defeated")
				else "DEFEAT THE FOREST SHADE"
			)
		else:
			objective_label.text = "SPEAK WITH LEP"
		return
	if road_state != "complete":
		objective_label.text = "DEFEAT GREGOR" if road_state == "active" else "SCHOOL ROAD"
		return
	if GameState.get_story_flag(&"glade_attacked"):
		if GameState.get_quest_state(&"attacked_return") == "active":
			objective_label.text = "FIND TAL"
		elif GameState.get_quest_state(&"village_defense") == "active":
			objective_label.text = "ATTACKERS: %d / 5" % GameState.get_quest_progress(&"village_defense")
		elif GameState.get_quest_state(&"defeat_cypher") == "active":
			objective_label.text = "DEFEAT CYPHER"
		else:
			objective_label.text = "ENTER TIBERIUS'S PORTAL"
		return
	var active_badge := ""
	for badge_id in GameState.SCHOOL_BADGE_TARGETS:
		if GameState.get_quest_state(StringName(badge_id)) == "active":
			active_badge = badge_id
			break
	var badge_count := GameState.get_school_badge_count()
	if not active_badge.is_empty():
		objective_label.text = "%s: %d / %d" % [
			_badge_title(active_badge),
			GameState.get_quest_progress(StringName(active_badge)),
			int(GameState.SCHOOL_BADGE_TARGETS[active_badge]),
		]
	elif GameState.get_quest_state(&"wings_final") == "active":
		objective_label.text = "DEFEAT INS KADE"
	elif GameState.get_story_flag(&"has_wings"):
		objective_label.text = "RETURN TO GLADE"
	elif badge_count >= 8:
		objective_label.text = "ENTER THE BIG GREEN DOOR"
	else:
		objective_label.text = "TROPHIES: %d / 8" % badge_count


func _badge_title(badge_id: String) -> String:
	match badge_id:
		"rat_badge": return "RATS"
		"acorn_badge": return "RED ACORNS"
		"wrath_egg_badge": return "WRATH EGGS"
		"monster_badge": return "MONSTERS"
		"cave_badge": return "CAVE GUARDIANS"
		"fire_ball_badge": return "FIRE BALLS"
		"tower_badge": return "TOWER TROPHY"
		"path_badge": return "PATH TROPHY"
		_: return "BADGE"


func show_message(message: String) -> void:
	message_serial += 1
	var serial := message_serial
	dialogue_label.text = message
	dialogue_panel.visible = true
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))
	await get_tree().create_timer(4.5).timeout
	if serial == message_serial:
		dialogue_panel.visible = false
		dialogue_label.text = ""


func show_status(message: String) -> void:
	toast_serial += 1
	var serial := toast_serial
	toast_label.text = message
	toast_panel.visible = true
	await get_tree().create_timer(2.0).timeout
	if serial == toast_serial:
		toast_panel.visible = false
		toast_label.text = ""


func hud_summary() -> Dictionary:
	var snapshot: Dictionary = status_panel.status_snapshot() if is_instance_valid(status_panel) else {}
	var map_snapshot: Dictionary = minimap.minimap_snapshot() if is_instance_valid(minimap) else {}
	var menu_snapshot: Dictionary = pause_menu.menu_snapshot() if is_instance_valid(pause_menu) else {}
	return {
		"status_panel": is_instance_valid(status_panel),
		"debug_overlay_removed": (
			get_node_or_null("CloudShiftersTitle") == null
			and get_node_or_null("SourceSummary") == null
			and get_node_or_null("RegionLabel") == null
		),
		"objective": objective_label.text if is_instance_valid(objective_label) else "",
		"level": int(snapshot.get("level", 0)),
		"experience_target": int(snapshot.get("experience_target", 0)),
		"health": int(snapshot.get("health", 0)),
		"max_health": int(snapshot.get("max_health", 0)),
		"aura": int(snapshot.get("aura", 0)),
		"max_aura": int(snapshot.get("max_aura", 0)),
		"status_layered": bool(snapshot.get("layered", false)),
		"status_visual_style": str(snapshot.get("visual_style", "")),
		"minimap": bool(map_snapshot.get("ready", false)),
		"minimap_region": str(map_snapshot.get("region", "")),
		"minimap_target": str(map_snapshot.get("target", "")),
		"pause_menu": bool(menu_snapshot.get("ready", false)),
		"combat_help": is_instance_valid(combat_help_panel),
		"combat_help_text": combat_help_label.text if is_instance_valid(combat_help_label) else "",
		"menu_button_count": int(menu_snapshot.get("button_count", 0)),
		"menu_keyboard_navigation": bool(menu_snapshot.get("keyboard_navigation", false)),
		"menu_controller_navigation": bool(menu_snapshot.get("controller_navigation", false)),
	}


func _panel_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _outline_label(label: Label, size: int) -> void:
	label.add_theme_constant_override("outline_size", size)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.04, 0.92))
