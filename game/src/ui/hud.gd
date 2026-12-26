extends CanvasLayer

const STATUS_PANEL_SCRIPT := preload("res://src/ui/player_status_panel.gd")
const MINIMAP_SCRIPT := preload("res://src/ui/minimap.gd")
const PAUSE_MENU_SCRIPT := preload("res://src/ui/pause_menu.gd")
const LEVEL_UP_OVERLAY_SCRIPT := preload("res://src/ui/level_up_overlay.gd")
const SHOP_MENU_SCRIPT := preload("res://src/ui/shop_menu.gd")

var status_panel: Control
var objective_label: Label
var interaction_panel: PanelContainer
var interaction_label: RichTextLabel
var dialogue_panel: PanelContainer
var dialogue_label: Label
var toast_panel: PanelContainer
var toast_label: Label
var combat_help_panel: PanelContainer
var combat_help_label: RichTextLabel
var help_hint: RichTextLabel
var minimap: Control
var pause_menu: Control
var level_up_overlay: Control
var shop_menu: Control
var loading_overlay: Control
var loading_title: Label
var loading_detail: Label
var loading_progress: ProgressBar
var bound_player: Node3D
var bound_world: Node3D
var message_serial := 0
var toast_serial := 0
var interaction_action_text := ""
var combat_active := false
var aura_charging := false
var aura_charge_portion := 0.0


func _ready() -> void:
	_build_status_panel()
	_build_objective_counter()
	_build_dialogue_panel()
	_build_interaction_prompt()
	_build_toast()
	_build_combat_help()
	_build_minimap()
	_build_help_hint()
	_build_shop_menu()
	_build_pause_menu()
	_build_level_up_overlay()
	_build_loading_overlay()
	InputPrompts.mode_changed.connect(_on_input_mode_changed)
	GameState.progression_changed.connect(_refresh_status)
	GameState.level_increased.connect(_on_level_increased)
	GameState.quest_changed.connect(_update_quest)
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	_refresh_input_prompts()
	_refresh_status()
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))


func _process(delta: float) -> void:
	if is_instance_valid(loading_overlay) and loading_overlay.visible:
		loading_progress.value = minf(92.0, loading_progress.value + delta * 58.0)


func _build_loading_overlay() -> void:
	loading_overlay = Control.new()
	loading_overlay.name = "RegionLoadingOverlay"
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	loading_overlay.z_index = 500
	add_child(loading_overlay)

	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.008, 0.025, 0.055, 0.985)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loading_overlay.add_child(veil)

	for index in range(5):
		var shard := Polygon2D.new()
		var x := -180.0 + float(index) * 360.0
		shard.polygon = PackedVector2Array([
			Vector2(x, -80), Vector2(x + 250, -80),
			Vector2(x - 130, 900), Vector2(x - 380, 900),
		])
		shard.color = Color(0.02, 0.2 + float(index % 2) * 0.08, 0.38, 0.12)
		loading_overlay.add_child(shard)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -330
	panel.offset_top = -135
	panel.offset_right = 330
	panel.offset_bottom = 135
	panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.018, 0.045, 0.085, 0.97), Color(0.15, 0.66, 0.95, 0.95), 3)
	)
	loading_overlay.add_child(panel)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)

	var eyebrow := Label.new()
	eyebrow.text = "CLOUD SHIFTING"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 17)
	eyebrow.add_theme_color_override("font_color", Color(0.25, 0.78, 1.0))
	_outline_label(eyebrow, 4)
	content.add_child(eyebrow)

	loading_title = Label.new()
	loading_title.text = "THE GLADE"
	loading_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_title.add_theme_font_size_override("font_size", 38)
	loading_title.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
	_outline_label(loading_title, 7)
	content.add_child(loading_title)

	loading_detail = Label.new()
	loading_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_detail.add_theme_font_size_override("font_size", 17)
	loading_detail.add_theme_color_override("font_color", Color(0.66, 0.78, 0.9))
	content.add_child(loading_detail)

	loading_progress = ProgressBar.new()
	loading_progress.custom_minimum_size = Vector2(520, 12)
	loading_progress.min_value = 0.0
	loading_progress.max_value = 100.0
	loading_progress.value = 18.0
	loading_progress.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.01, 0.02, 0.035, 0.9)
	track.set_corner_radius_all(6)
	loading_progress.add_theme_stylebox_override("background", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.06, 0.66, 0.94, 1.0)
	fill.set_corner_radius_all(6)
	loading_progress.add_theme_stylebox_override("fill", fill)
	content.add_child(loading_progress)
	loading_overlay.visible = false


func show_loading_screen(region_title: String, detail: String) -> void:
	loading_title.text = region_title
	loading_detail.text = "%s…" % detail
	loading_progress.value = 18.0
	loading_overlay.visible = true


func hide_loading_screen() -> void:
	loading_overlay.visible = false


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
	interaction_label = RichTextLabel.new()
	interaction_label.bbcode_enabled = true
	interaction_label.fit_content = false
	interaction_label.scroll_active = false
	interaction_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_label.custom_minimum_size.y = 24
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
	combat_help_panel.offset_right = 548
	combat_help_panel.offset_bottom = -18
	combat_help_panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.018, 0.04, 0.065, 0.82), Color(0.15, 0.5, 0.72, 0.82), 1)
	)
	add_child(combat_help_panel)
	combat_help_label = RichTextLabel.new()
	combat_help_label.bbcode_enabled = true
	combat_help_label.fit_content = false
	combat_help_label.scroll_active = false
	combat_help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_help_label.custom_minimum_size.y = 22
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
	help_hint = RichTextLabel.new()
	help_hint.name = "StatsHelpHint"
	help_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	help_hint.offset_left = -190
	help_hint.offset_top = -42
	help_hint.offset_right = -18
	help_hint.offset_bottom = -12
	help_hint.bbcode_enabled = true
	help_hint.fit_content = false
	help_hint.scroll_active = false
	help_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_hint.add_theme_font_size_override("font_size", 12)
	help_hint.add_theme_color_override("font_color", Color(0.84, 0.86, 0.9, 0.82))
	add_child(help_hint)


func _build_pause_menu() -> void:
	pause_menu = PAUSE_MENU_SCRIPT.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	_bind_pause_menu()


func _build_shop_menu() -> void:
	shop_menu = SHOP_MENU_SCRIPT.new()
	shop_menu.name = "ShopMenu"
	add_child(shop_menu)


func open_shop() -> void:
	if is_instance_valid(pause_menu) and pause_menu.visible:
		pause_menu.close_menu()
	shop_menu.open_menu()


func _build_level_up_overlay() -> void:
	level_up_overlay = LEVEL_UP_OVERLAY_SCRIPT.new()
	level_up_overlay.name = "LevelUpOverlay"
	add_child(level_up_overlay)


func _on_level_increased(new_level: int, health_gain: int, aura_gain: int) -> void:
	level_up_overlay.present(new_level, health_gain, aura_gain)


func set_world_state(attacked: bool) -> void:
	if is_instance_valid(minimap):
		minimap.set_attacked(attacked)


func set_region(region_name: String) -> void:
	if is_instance_valid(minimap):
		minimap.set_region(region_name)
	_update_quest(&"", "")


func _on_story_flag_changed(_flag_name: StringName, _value: bool) -> void:
	_update_quest(&"help_lep", GameState.get_quest_state(&"help_lep"))


func bind_player(player: Node) -> void:
	bound_player = player
	player.health_changed.connect(set_health)
	player.interaction_target_changed.connect(set_interaction_prompt)
	player.message_requested.connect(show_message)
	player.combat_state_changed.connect(set_combat_state)
	player.aura_charge_changed.connect(_on_aura_charge_changed)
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
	interaction_action_text = prompt
	_refresh_interaction_prompt()


func set_combat_state(active: bool) -> void:
	if not is_instance_valid(combat_help_panel):
		return
	combat_active = active
	_refresh_combat_help()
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


func _on_aura_charge_changed(portion: float, charging: bool) -> void:
	aura_charge_portion = clampf(portion, 0.0, 1.0)
	aura_charging = charging
	_refresh_combat_help()
	if not charging:
		set_combat_state(combat_active)
		return
	combat_help_panel.add_theme_stylebox_override(
		"panel",
		_panel_style(
			Color(0.025, 0.08, 0.14, 0.94),
			Color(0.18, 0.82, 1.0, 0.98),
			2
		)
	)


func _on_input_mode_changed(_using_controller: bool) -> void:
	_refresh_input_prompts()


func _refresh_input_prompts() -> void:
	_refresh_interaction_prompt()
	_refresh_combat_help()
	if is_instance_valid(help_hint):
		help_hint.text = (
			"[right]%s  MENU[/right]" % _controller_icon("xbox_menu", 19)
			if InputPrompts.using_controller
			else "[right][b]M / ESC[/b]  MENU[/right]"
		)


func _refresh_interaction_prompt() -> void:
	if not is_instance_valid(interaction_label):
		return
	interaction_panel.visible = not interaction_action_text.is_empty()
	if interaction_action_text.is_empty():
		interaction_label.text = ""
		return
	interaction_label.text = (
		"[center]%s  %s[/center]" % [
			_controller_icon("xbox_x", 24), interaction_action_text
		]
		if InputPrompts.using_controller
		else "[center][b]E[/b]  %s[/center]" % interaction_action_text
	)


func _refresh_combat_help() -> void:
	if not is_instance_valid(combat_help_label):
		return
	if aura_charging:
		var blocks := int(round(aura_charge_portion * 12.0))
		var charge_bar := "█".repeat(blocks) + "░".repeat(12 - blocks)
		combat_help_label.text = "[center][b]CHARGING AURA BURST[/b]  %s  %d%%  •  RELEASE TO FIRE[/center]" % [
			charge_bar, int(round(aura_charge_portion * 100.0))
		]
		return
	if InputPrompts.using_controller:
		combat_help_label.text = "[center]%s  STRIKE    •    HOLD %s  AURA BURST    •    %s  JUMP[/center]" % [
			_controller_icon("xbox_b", 20),
			_controller_icon("xbox_y", 20),
			_controller_icon("xbox_a", 20),
		]
	else:
		combat_help_label.text = (
			"[center][b]F / LMB[/b]  STRIKE    •    HOLD [b]G[/b]  AURA BURST"
			+ "    •    [b]SPACE[/b]  JUMP[/center]"
		)


func _controller_icon(asset_name: String, height: int) -> String:
	var width := height
	if asset_name == "xbox_rb":
		width = int(round(height * 1.75))
	return "[img=%dx%d]res://assets/ui/input/%s.svg[/img]" % [width, height, asset_name]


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
		GameState.get_rescue_count(),
		int(GameState.player.get("gold", 0))
	)


func _update_quest(_quest_id: StringName, _state: String) -> void:
	_refresh_status()
	var region := str(bound_world.current_region_name) if is_instance_valid(bound_world) else "Glade"
	if region == "Tiberius's Lair":
		if GameState.get_story_flag(&"campaign_complete"):
			objective_label.text = "RETURN TO GLADE"
		elif GameState.get_quest_state(&"defeat_tiberius") == "active":
			objective_label.text = "DEFEAT TIBERIUS"
		elif GameState.get_quest_state(&"unlock_tiberius_door") == "active":
			objective_label.text = "UNLOCK THE PALACE"
		else:
			objective_label.text = "FIND TIBERIUS'S KEY"
		return
	if GameState.get_story_flag(&"campaign_complete"):
		objective_label.text = "THE GLADE IS SAFE"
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
	if GameState.get_story_flag(&"glade_attacked") and region != "Glade High School":
		if GameState.get_quest_state(&"attacked_return") == "active":
			objective_label.text = "FIND TAL"
		elif GameState.get_quest_state(&"village_defense") == "active":
			objective_label.text = "ATTACKERS: %d / 5" % GameState.get_quest_progress(&"village_defense")
		elif GameState.get_quest_state(&"defeat_cypher") == "active":
			objective_label.text = "DEFEAT CYPHER"
		else:
			objective_label.text = "ENTER TIBERIUS'S PORTAL"
		return
	if region != "Glade High School":
		objective_label.text = "ENTER GLADE HIGH SCHOOL"
		return
	var active_badge := GameState.active_school_badge()
	var badge_count := GameState.get_school_badge_count()
	if active_badge == "tower_badge":
		if GameState.get_story_flag(&"tower_fan_stopped"):
			objective_label.text = "CLAIM THE SUMMIT TROPHY"
		elif GameState.get_story_flag(&"tower_winding_key"):
			objective_label.text = "BRAKE THE WINDMILL"
		else:
			objective_label.text = "FIND THE WINDING KEY"
	elif active_badge == "path_badge":
		var row := GameState.get_quest_progress(&"pete_crossings")
		objective_label.text = "PETE'S CROSSING %d / 3" % (row + 1) if row < 3 else "DROP TO THE TROPHY"
	elif active_badge == "cave_badge":
		var gates := GameState.get_quest_progress(&"cave_badge")
		objective_label.text = "CAVE GATES OPEN: %d / 2" % gates if gates < 2 else "CLAIM THE CAVE TROPHY"
	elif not active_badge.is_empty():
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
		"wrath_egg_badge": return "CLOUD WHEEL"
		"monster_badge": return "MONSTERS"
		"cave_badge": return "CAVE GUARDIANS"
		"fire_ball_badge": return "HEARTHS CLEARED"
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
	var level_up_snapshot: Dictionary = (
		level_up_overlay.presentation_snapshot()
		if is_instance_valid(level_up_overlay)
		else {}
	)
	var shop_snapshot: Dictionary = shop_menu.shop_snapshot() if is_instance_valid(shop_menu) else {}
	return {
		"status_panel": is_instance_valid(status_panel),
		"loading_screen": is_instance_valid(loading_overlay),
		"loading_visible": is_instance_valid(loading_overlay) and loading_overlay.visible,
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
		"level_up_screen": bool(level_up_snapshot.get("ready", false)),
		"level_up_growth_summary": bool(level_up_snapshot.get("has_growth_summary", false)),
		"weapon_shop": bool(shop_snapshot.get("ready", false)),
		"shop_weapon_count": int(shop_snapshot.get("weapon_count", 0)),
		"shop_weapon_images": int(shop_snapshot.get("weapon_images", 0)),
		"shop_illustrated_cards": bool(shop_snapshot.get("illustrated_cards", false)),
		"shop_currency_visible": bool(shop_snapshot.get("currency_visible", false)),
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
