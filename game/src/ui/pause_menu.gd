class_name PauseMenu
extends Control

var bound_player: Node3D
var bound_world: Node3D
var objective_source: Label
var previous_mouse_mode := Input.MOUSE_MODE_CAPTURED
var selected_button := 0
var action_buttons: Array[Button] = []
var value_labels: Dictionary = {}
var control_binding_labels: Dictionary = {}
var health_bar: ProgressBar
var aura_bar: ProgressBar
var experience_bar: ProgressBar
var feedback_label: Label
var footer_keys: RichTextLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_interface()
	InputPrompts.mode_changed.connect(_on_input_mode_changed)
	_refresh_control_prompts()
	visible = false
	GameState.progression_changed.connect(_refresh)


func bind_context(player: Node3D, world: Node3D, objective: Label) -> void:
	bound_player = player
	bound_world = world
	objective_source = objective
	_refresh()


func toggle_menu() -> void:
	if visible:
		close_menu()
	else:
		open_menu()


func open_menu() -> void:
	if visible:
		return
	previous_mouse_mode = Input.mouse_mode
	visible = true
	selected_button = 0
	feedback_label.text = "Journey paused"
	_refresh()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_focus_selected()


func close_menu() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func menu_snapshot() -> Dictionary:
	return {
		"ready": is_instance_valid(feedback_label),
		"visible": visible,
		"button_count": action_buttons.size(),
		"keyboard_navigation": (
			InputMap.has_action(&"pause_menu")
			and InputMap.has_action(&"menu_up")
			and InputMap.has_action(&"menu_down")
			and InputMap.has_action(&"menu_confirm")
			and InputMap.has_action(&"menu_back")
		),
		"controller_navigation": (
			_action_has_joy_button(&"pause_menu", JOY_BUTTON_START)
			and _action_has_joy_button(&"menu_confirm", JOY_BUTTON_A)
			and _action_has_joy_button(&"menu_back", JOY_BUTTON_B)
			and _action_has_joy_axis(&"menu_up", JOY_AXIS_LEFT_Y, -1.0)
			and _action_has_joy_axis(&"menu_down", JOY_AXIS_LEFT_Y, 1.0)
		),
		"input_mode": "controller" if InputPrompts.using_controller else "keyboard_mouse",
	}


func _input(event: InputEvent) -> void:
	InputPrompts.observe_event(event)
	if event.is_action_pressed(&"pause_menu"):
		toggle_menu()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if event.is_action_pressed(&"menu_back"):
		close_menu()
	elif event.is_action_pressed(&"menu_up"):
		selected_button = wrapi(selected_button - 1, 0, action_buttons.size())
		_focus_selected()
	elif event.is_action_pressed(&"menu_down"):
		selected_button = wrapi(selected_button + 1, 0, action_buttons.size())
		_focus_selected()
	elif event.is_action_pressed(&"menu_confirm"):
		action_buttons[selected_button].pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _build_interface() -> void:
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.008, 0.018, 0.032, 0.78)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)

	var shell := PanelContainer.new()
	shell.name = "StormforgedMenuShell"
	shell.set_anchors_preset(Control.PRESET_CENTER)
	shell.offset_left = -438
	shell.offset_top = -320
	shell.offset_right = 438
	shell.offset_bottom = 320
	shell.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.025, 0.055, 0.085, 0.985), Color(0.12, 0.7, 0.94), 3, 16)
	)
	add_child(shell)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	shell.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)
	var sigil := Label.new()
	sigil.text = "✦"
	sigil.add_theme_font_size_override("font_size", 38)
	sigil.add_theme_color_override("font_color", Color(0.22, 0.84, 1.0))
	header.add_child(sigil)
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var title := Label.new()
	title.text = "CLOUD SHIFTERS"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color(0.93, 0.98, 1.0))
	_outline_label(title, 4)
	heading.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "FIELD CONSOLE  //  CADIN"
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.25, 0.78, 0.98))
	heading.add_child(subtitle)
	var pause_mark := Label.new()
	pause_mark.text = "JOURNEY PAUSED"
	pause_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pause_mark.add_theme_font_size_override("font_size", 14)
	pause_mark.add_theme_color_override("font_color", Color(1.0, 0.65, 0.2))
	header.add_child(pause_mark)

	var rule := HSeparator.new()
	rule.modulate = Color(0.2, 0.72, 0.95, 0.7)
	root.add_child(rule)

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 20)
	root.add_child(content)
	content.add_child(_build_status_column())
	content.add_child(_build_controls_column())

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	root.add_child(footer)
	feedback_label = Label.new()
	feedback_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feedback_label.text = "Journey paused"
	feedback_label.add_theme_font_size_override("font_size", 13)
	feedback_label.add_theme_color_override("font_color", Color(0.64, 0.78, 0.88))
	footer.add_child(feedback_label)
	footer_keys = RichTextLabel.new()
	footer_keys.bbcode_enabled = true
	footer_keys.fit_content = false
	footer_keys.scroll_active = false
	footer_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_keys.custom_minimum_size = Vector2(490, 27)
	footer_keys.add_theme_font_size_override("font_size", 12)
	footer_keys.add_theme_color_override("font_color", Color(0.78, 0.88, 0.94))
	footer.add_child(footer_keys)


func _build_status_column() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(405, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.012, 0.035, 0.06, 0.82), Color(0.08, 0.36, 0.55, 0.9), 1, 9)
	)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var section := Label.new()
	section.text = "SHIFT STATUS"
	section.add_theme_font_size_override("font_size", 15)
	section.add_theme_color_override("font_color", Color(0.28, 0.82, 1.0))
	column.add_child(section)
	column.add_child(_value_row("level", "LEVEL"))
	column.add_child(_value_row("gold", "CLOUD COINS"))
	column.add_child(_value_row("weapon", "EQUIPPED"))
	health_bar = _progress_row(column, "HEALTH", Color(0.9, 0.075, 0.11), "health")
	aura_bar = _progress_row(column, "AURA", Color(0.05, 0.5, 1.0), "aura")
	experience_bar = _progress_row(column, "EXPERIENCE", Color(0.16, 0.84, 0.54), "experience")
	var separator := HSeparator.new()
	column.add_child(separator)
	column.add_child(_value_row("rescued", "RESCUED"))
	column.add_child(_value_row("badges", "TROPHIES"))
	column.add_child(_value_row("region", "REGION"))
	var objective_heading := Label.new()
	objective_heading.text = "CURRENT OBJECTIVE"
	objective_heading.add_theme_font_size_override("font_size", 11)
	objective_heading.add_theme_color_override("font_color", Color(0.45, 0.67, 0.78))
	column.add_child(objective_heading)
	var objective := Label.new()
	objective.name = "MenuObjective"
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.custom_minimum_size.y = 44
	objective.add_theme_font_size_override("font_size", 17)
	objective.add_theme_color_override("font_color", Color(1.0, 0.7, 0.25))
	_outline_label(objective, 3)
	value_labels["objective"] = objective
	column.add_child(objective)
	return panel


func _build_controls_column() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(405, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(
		"panel", _panel_style(Color(0.012, 0.035, 0.06, 0.82), Color(0.08, 0.36, 0.55, 0.9), 1, 9)
	)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	var section := Label.new()
	section.text = "FIELD CONTROLS"
	section.add_theme_font_size_override("font_size", 15)
	section.add_theme_color_override("font_color", Color(0.28, 0.82, 1.0))
	column.add_child(section)
	_add_control_row(column, "move", "MOVE")
	_add_control_row(column, "camera", "CAMERA")
	_add_control_row(column, "jump", "JUMP")
	_add_control_row(column, "interact", "INTERACT")
	_add_control_row(column, "attack", "REGULAR STRIKE")
	_add_control_row(column, "aura_burst", "AURA BURST")
	_add_control_row(column, "sprint", "SPRINT")
	_add_control_row(column, "flight", "FLIGHT")
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	_add_action_button(column, "RESUME JOURNEY", _on_resume_pressed)
	_add_action_button(column, "SAVE JOURNEY", _on_save_pressed)
	_add_action_button(column, "RESET CAMERA", _on_reset_camera_pressed)
	return panel


func _value_row(key: String, caption: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = caption
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", Color(0.52, 0.7, 0.8))
	row.add_child(name_label)
	var value := Label.new()
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 15)
	value.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
	value_labels[key] = value
	row.add_child(value)
	return row


func _progress_row(parent: VBoxContainer, caption: String, color: Color, key: String) -> ProgressBar:
	var header := HBoxContainer.new()
	var name_label := Label.new()
	name_label.text = caption
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_color", Color(0.52, 0.7, 0.8))
	header.add_child(name_label)
	var value := Label.new()
	value.add_theme_font_size_override("font_size", 12)
	value.add_theme_color_override("font_color", Color(0.93, 0.97, 1.0))
	value_labels[key] = value
	header.add_child(value)
	parent.add_child(header)
	var bar := ProgressBar.new()
	bar.custom_minimum_size.y = 13
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _bar_style(Color(0.015, 0.025, 0.04), 1))
	bar.add_theme_stylebox_override("fill", _bar_style(color, 0))
	parent.add_child(bar)
	return bar


func _add_control_row(parent: VBoxContainer, key: String, caption: String) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var name_label := Label.new()
	name_label.text = caption
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_color", Color(0.38, 0.75, 0.93))
	row.add_child(name_label)
	var binding_label := RichTextLabel.new()
	binding_label.bbcode_enabled = true
	binding_label.fit_content = false
	binding_label.scroll_active = false
	binding_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	binding_label.custom_minimum_size.y = 20
	binding_label.add_theme_font_size_override("font_size", 13)
	binding_label.add_theme_color_override("font_color", Color(0.9, 0.94, 0.98))
	control_binding_labels[key] = binding_label
	row.add_child(binding_label)
	parent.add_child(row)


func _on_input_mode_changed(using_controller: bool) -> void:
	_refresh_control_prompts()
	if using_controller and visible:
		_focus_selected()


func _refresh_control_prompts() -> void:
	if control_binding_labels.is_empty():
		return
	if InputPrompts.using_controller:
		control_binding_labels["move"].text = "[b]LEFT STICK[/b]"
		control_binding_labels["camera"].text = "[b]RIGHT STICK[/b]"
		control_binding_labels["jump"].text = _controller_icon("xbox_a", 20)
		control_binding_labels["interact"].text = _controller_icon("xbox_x", 20)
		control_binding_labels["attack"].text = "%s  REGULAR STRIKE" % _controller_icon("xbox_b", 20)
		control_binding_labels["aura_burst"].text = "HOLD %s  THEN RELEASE" % _controller_icon("xbox_y", 20)
		control_binding_labels["sprint"].text = _controller_icon("xbox_ls", 20)
		control_binding_labels["flight"].text = _controller_icon("xbox_rb", 20)
		footer_keys.text = "[right][b]LEFT STICK / D-PAD[/b] Navigate   •   %s Select   •   %s Back[/right]" % [
			_controller_icon("xbox_a", 18), _controller_icon("xbox_b", 18)
		]
	else:
		control_binding_labels["move"].text = "[b]WASD / ARROWS[/b]"
		control_binding_labels["camera"].text = "[b]MOUSE[/b]"
		control_binding_labels["jump"].text = "[b]SPACE[/b]"
		control_binding_labels["interact"].text = "[b]E[/b]"
		control_binding_labels["attack"].text = "[b]F / LEFT CLICK[/b]  REGULAR STRIKE"
		control_binding_labels["aura_burst"].text = "HOLD [b]G[/b]  THEN RELEASE"
		control_binding_labels["sprint"].text = "[b]CTRL[/b]"
		control_binding_labels["flight"].text = "[b]SHIFT[/b]"
		footer_keys.text = (
			"[right][b]W/S or ↑/↓[/b] Navigate   •   [b]E/ENTER[/b] Select"
			+ "   •   [b]ESC[/b] Back[/right]"
		)


func _controller_icon(asset_name: String, height: int) -> String:
	var width := height
	if asset_name == "xbox_rb":
		width = int(round(height * 1.75))
	return "[img=%dx%d]res://assets/ui/input/%s.svg[/img]" % [width, height, asset_name]


func _add_action_button(parent: VBoxContainer, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 39
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)
	button.add_theme_stylebox_override(
		"normal", _button_style(Color(0.03, 0.11, 0.17, 0.96), Color(0.08, 0.38, 0.58))
	)
	button.add_theme_stylebox_override(
		"hover", _button_style(Color(0.04, 0.25, 0.37, 0.98), Color(0.2, 0.78, 1.0))
	)
	button.add_theme_stylebox_override(
		"focus", _button_style(Color(0.045, 0.29, 0.42, 1.0), Color(1.0, 0.66, 0.2))
	)
	button.add_theme_stylebox_override(
		"pressed", _button_style(Color(0.08, 0.34, 0.46, 1.0), Color(0.42, 0.9, 1.0))
	)
	button.pressed.connect(callback)
	button.focus_entered.connect(_on_button_focused.bind(action_buttons.size()))
	action_buttons.append(button)
	parent.add_child(button)


func _refresh() -> void:
	if value_labels.is_empty():
		return
	var level := int(GameState.player.get("level", 1))
	var health := int(GameState.player.get("health", 100))
	var max_health := int(GameState.player.get("max_health", 100))
	var aura := int(GameState.player.get("aura", 10))
	var max_aura := int(GameState.player.get("max_aura", 10))
	var experience := int(GameState.player.get("experience", 0))
	var experience_target := GameState.experience_target_for_level(level)
	value_labels["level"].text = "%02d" % level
	value_labels["gold"].text = "%d" % int(GameState.player.get("gold", 0))
	value_labels["weapon"].text = str(
		GameState.get_equipped_weapon_data().get("name", "Stormforged Fists")
	).to_upper()
	value_labels["health"].text = "%d / %d" % [health, max_health]
	value_labels["aura"].text = "%d / %d" % [aura, max_aura]
	value_labels["experience"].text = "%d / %d" % [experience, experience_target]
	value_labels["rescued"].text = "%d" % GameState.get_rescue_count()
	value_labels["badges"].text = "%d / 8" % GameState.get_school_badge_count()
	value_labels["region"].text = bound_world.current_region_name if is_instance_valid(bound_world) else "GLADE"
	value_labels["objective"].text = (
		objective_source.text if is_instance_valid(objective_source) else "SPEAK WITH LEP"
	)
	health_bar.max_value = max_health
	health_bar.value = health
	aura_bar.max_value = max_aura
	aura_bar.value = aura
	experience_bar.max_value = experience_target
	experience_bar.value = experience


func _focus_selected() -> void:
	if action_buttons.is_empty():
		return
	action_buttons[selected_button].grab_focus()


func _on_button_focused(index: int) -> void:
	selected_button = index


func _on_resume_pressed() -> void:
	close_menu()


func _on_save_pressed() -> void:
	var error := GameState.save_game()
	feedback_label.text = "Journey saved" if error == OK else "Save failed: %s" % error_string(error)


func _on_reset_camera_pressed() -> void:
	if is_instance_valid(bound_player) and bound_player.has_method("reset_camera"):
		bound_player.reset_camera()
	close_menu()


func _action_has_joy_button(action: StringName, button: JoyButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button:
			return true
	return false


func _action_has_joy_axis(action: StringName, axis: JoyAxis, value: float) -> bool:
	for event in InputMap.action_get_events(action):
		if (
			event is InputEventJoypadMotion
			and event.axis == axis
			and is_equal_approx(event.axis_value, value)
		):
			return true
	return false


func _panel_style(background: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	style.shadow_size = 14
	return style


func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12
	style.content_margin_right = 12
	return style


func _bar_style(color: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.16, 0.42, 0.58, 0.8)
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(4)
	return style


func _outline_label(label: Label, size: int) -> void:
	label.add_theme_constant_override("outline_size", size)
	label.add_theme_color_override("font_outline_color", Color(0.005, 0.015, 0.025, 0.9))
