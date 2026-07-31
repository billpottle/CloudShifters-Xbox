class_name ShopMenu
extends Control

signal closed

const WEAPON_IDS: Array[StringName] = [&"fists", &"basic_sword", &"crystal_sword"]
const WEAPON_ART := {
	&"fists": preload("res://assets/ui/weapons/stormforged_fists.png"),
	&"basic_sword": preload("res://assets/ui/weapons/basic_sword.png"),
	&"crystal_sword": preload("res://assets/ui/weapons/crystal_sword.png"),
}

var balance_label: Label
var feedback_label: Label
var footer_label: RichTextLabel
var weapon_buttons: Array[Button] = []
var selected_button := 0
var previous_tree_paused := false
var previous_mouse_mode := Input.MOUSE_MODE_CAPTURED


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_interface()
	InputPrompts.mode_changed.connect(_on_input_mode_changed)
	GameState.progression_changed.connect(_refresh)
	visible = false


func open_menu() -> void:
	if visible:
		return
	previous_tree_paused = get_tree().paused
	previous_mouse_mode = Input.mouse_mode
	visible = true
	selected_button = 0
	feedback_label.text = "Choose a weapon to purchase or equip."
	_refresh()
	get_tree().paused = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_focus_selected()


func close_menu() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = previous_tree_paused
	if DisplayServer.get_name() != "headless" and not previous_tree_paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func shop_snapshot() -> Dictionary:
	var illustrated_cards := 0
	for button in weapon_buttons:
		if button.icon != null:
			illustrated_cards += 1
	return {
		"ready": weapon_buttons.size() == WEAPON_IDS.size(),
		"weapon_count": weapon_buttons.size(),
		"weapon_images": illustrated_cards,
		"illustrated_cards": illustrated_cards == WEAPON_IDS.size(),
		"currency_visible": is_instance_valid(balance_label),
		"controller_navigation": (
			_action_has_joy_button(&"menu_confirm", JOY_BUTTON_A)
			and _action_has_joy_button(&"menu_back", JOY_BUTTON_B)
		),
	}


func _input(event: InputEvent) -> void:
	if not visible:
		return
	InputPrompts.observe_event(event)
	if event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"pause_menu"):
		close_menu()
	elif event.is_action_pressed(&"menu_up"):
		selected_button = wrapi(selected_button - 1, 0, weapon_buttons.size())
		_focus_selected()
	elif event.is_action_pressed(&"menu_down"):
		selected_button = wrapi(selected_button + 1, 0, weapon_buttons.size())
		_focus_selected()
	elif event.is_action_pressed(&"menu_confirm"):
		_on_weapon_pressed(WEAPON_IDS[selected_button])
	else:
		return
	get_viewport().set_input_as_handled()


func _build_interface() -> void:
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.004, 0.012, 0.025, 0.88)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)

	var shell := PanelContainer.new()
	shell.set_anchors_preset(Control.PRESET_CENTER)
	shell.offset_left = -470
	shell.offset_top = -305
	shell.offset_right = 470
	shell.offset_bottom = 305
	shell.add_theme_stylebox_override("panel", _panel_style())
	add_child(shell)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	shell.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_stack)
	var kicker := Label.new()
	kicker.text = "GLADE VILLAGE  •  EST. IN THE FIRST SHIFT"
	kicker.add_theme_font_size_override("font_size", 12)
	kicker.add_theme_color_override("font_color", Color(0.42, 0.72, 0.9))
	title_stack.add_child(kicker)
	var title := Label.new()
	title.text = "ARTHUR'S GLADE OUTFITTER"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.31))
	_outline_label(title, 6)
	title_stack.add_child(title)
	balance_label = Label.new()
	balance_label.custom_minimum_size.x = 190
	balance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	balance_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	balance_label.add_theme_font_size_override("font_size", 24)
	balance_label.add_theme_color_override("font_color", Color(1.0, 0.81, 0.28))
	header.add_child(balance_label)

	var rule := HSeparator.new()
	column.add_child(rule)
	var instruction := Label.new()
	instruction.text = "Regular attacks use your equipped weapon. Every hit restores Aura for your charged Burst."
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size", 15)
	instruction.add_theme_color_override("font_color", Color(0.7, 0.86, 0.95))
	column.add_child(instruction)

	for index in range(WEAPON_IDS.size()):
		var weapon_id := WEAPON_IDS[index]
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 112)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.icon = WEAPON_ART.get(weapon_id)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 17)
		button.add_theme_color_override("font_color", Color(0.9, 0.95, 0.98))
		button.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.42))
		button.add_theme_color_override("font_focus_color", Color(1.0, 0.86, 0.42))
		button.add_theme_stylebox_override(
			"normal", _weapon_style(Color(0.018, 0.055, 0.095, 0.95), Color(0.08, 0.32, 0.48))
		)
		button.add_theme_stylebox_override(
			"hover", _weapon_style(Color(0.035, 0.1, 0.15, 0.98), Color(0.3, 0.76, 0.96))
		)
		button.add_theme_stylebox_override(
			"focus", _weapon_style(Color(0.07, 0.095, 0.13, 0.98), Color(1.0, 0.67, 0.18))
		)
		button.pressed.connect(_on_weapon_pressed.bind(weapon_id))
		button.focus_entered.connect(_on_button_focused.bind(index))
		weapon_buttons.append(button)
		column.add_child(button)

	feedback_label = Label.new()
	feedback_label.custom_minimum_size.y = 32
	feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feedback_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	feedback_label.add_theme_font_size_override("font_size", 16)
	feedback_label.add_theme_color_override("font_color", Color(0.58, 0.9, 1.0))
	column.add_child(feedback_label)

	footer_label = RichTextLabel.new()
	footer_label.bbcode_enabled = true
	footer_label.fit_content = false
	footer_label.scroll_active = false
	footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_label.custom_minimum_size.y = 28
	footer_label.add_theme_font_size_override("font_size", 13)
	footer_label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.9))
	column.add_child(footer_label)
	_refresh_prompt()


func _refresh() -> void:
	if weapon_buttons.is_empty():
		return
	balance_label.text = "◉  %d AROS" % int(GameState.player.get("gold", 0))
	var equipped := GameState.get_equipped_weapon_id()
	for index in range(WEAPON_IDS.size()):
		var weapon_id := WEAPON_IDS[index]
		var definition: Dictionary = GameState.get_weapon_data(weapon_id)
		var owned := GameState.owns_weapon(weapon_id)
		var state := "EQUIPPED" if weapon_id == equipped else ("OWNED — EQUIP" if owned else "%d AROS" % int(definition.get("cost", 0)))
		weapon_buttons[index].text = "  %s\n  POWER %d     REACH %.1f     •     %s\n  %s" % [
			str(definition.get("name", weapon_id)).to_upper(),
			int(definition.get("damage", 0)),
			float(definition.get("range", 0.0)),
			state,
			str(definition.get("description", "")),
		]


func _on_weapon_pressed(weapon_id: StringName) -> void:
	var result := GameState.purchase_or_equip_weapon(weapon_id)
	feedback_label.text = str(result.get("message", ""))
	if bool(result.get("success", false)):
		AudioManager.play_sfx("purchase" if bool(result.get("purchased", false)) else "interact")
	else:
		AudioManager.play_sfx("locked")
	_refresh()


func _on_button_focused(index: int) -> void:
	selected_button = index


func _focus_selected() -> void:
	if not weapon_buttons.is_empty():
		weapon_buttons[selected_button].grab_focus()


func _on_input_mode_changed(_using_controller: bool) -> void:
	_refresh_prompt()
	if visible and InputPrompts.using_controller:
		_focus_selected()


func _refresh_prompt() -> void:
	if not is_instance_valid(footer_label):
		return
	footer_label.text = (
		"[center][b]LEFT STICK / D-PAD[/b] Browse   •   %s Buy / Equip   •   %s Leave[/center]" % [
			_controller_icon("xbox_a", 19), _controller_icon("xbox_b", 19)
		]
		if InputPrompts.using_controller
		else "[center][b]W/S or ↑/↓[/b] Browse   •   [b]E / ENTER[/b] Buy / Equip   •   [b]ESC[/b] Leave[/center]"
	)


func _controller_icon(asset_name: String, height: int) -> String:
	return "[img=%dx%d]res://assets/ui/input/%s.svg[/img]" % [height, height, asset_name]


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.045, 0.075, 0.99)
	style.border_color = Color(0.16, 0.62, 0.9, 0.96)
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 22
	style.content_margin_bottom = 18
	style.shadow_color = Color(0, 0, 0, 0.65)
	style.shadow_size = 24
	return style


func _weapon_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _outline_label(label: Label, size_value: int) -> void:
	label.add_theme_constant_override("outline_size", size_value)
	label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.035, 0.96))


func _action_has_joy_button(action: StringName, button: JoyButton) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button:
			return true
	return false
