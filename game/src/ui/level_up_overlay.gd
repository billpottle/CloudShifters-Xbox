class_name LevelUpOverlay
extends Control

signal dismissed

const DISPLAY_SECONDS := 4.8
const MINIMUM_DISMISS_SECONDS := 0.75

var title_label: Label
var level_label: Label
var growth_label: Label
var weapon_label: Label
var prompt_label: RichTextLabel
var elapsed := 0.0
var animation: Tween
var previous_tree_paused := false
var previous_mouse_mode := Input.MOUSE_MODE_CAPTURED
var dismissing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_interface()
	InputPrompts.mode_changed.connect(_on_input_mode_changed)
	visible = false


func present(new_level: int, health_gain: int, aura_gain: int) -> void:
	if not visible:
		previous_tree_paused = get_tree().paused
		previous_mouse_mode = Input.mouse_mode
	if animation != null:
		animation.kill()
	elapsed = 0.0
	dismissing = false
	get_tree().paused = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title_label.text = "LEVEL UP"
	level_label.text = str(new_level)
	growth_label.text = "+%d MAX HEALTH     •     +%d MAX AURA" % [health_gain, aura_gain]
	var weapon: Dictionary = GameState.get_equipped_weapon_data()
	weapon_label.text = "%s  •  POWER %d" % [
		str(weapon.get("name", "Stormforged Fists")).to_upper(),
		int(weapon.get("damage", 8)),
	]
	_refresh_prompt()
	visible = true
	modulate = Color(1, 1, 1, 0)
	scale = Vector2(0.93, 0.93)
	pivot_offset = size * 0.5
	animation = create_tween().set_parallel(true)
	animation.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.tween_property(self, "modulate", Color.WHITE, 0.28).set_trans(Tween.TRANS_QUAD)
	animation.tween_property(self, "scale", Vector2.ONE, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func dismiss() -> void:
	if not visible or dismissing:
		return
	dismissing = true
	if animation != null:
		animation.kill()
	animation = create_tween().set_parallel(true)
	animation.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	animation.tween_property(self, "modulate", Color(1, 1, 1, 0), 0.18)
	animation.tween_property(self, "scale", Vector2(1.035, 1.035), 0.18)
	animation.chain().tween_callback(_finish_dismissal)


func _finish_dismissal() -> void:
	visible = false
	dismissing = false
	modulate = Color.WHITE
	scale = Vector2.ONE
	get_tree().paused = previous_tree_paused
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = previous_mouse_mode
	dismissed.emit()


func presentation_snapshot() -> Dictionary:
	return {
		"ready": is_instance_valid(level_label),
		"visible": visible,
		"has_growth_summary": is_instance_valid(growth_label),
		"dismissible": true,
	}


func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta
	queue_redraw()
	level_label.scale = Vector2.ONE * (1.0 + sin(elapsed * 4.2) * 0.035)
	level_label.pivot_offset = level_label.size * 0.5
	if elapsed >= DISPLAY_SECONDS:
		dismiss()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	InputPrompts.observe_event(event)
	if elapsed < MINIMUM_DISMISS_SECONDS:
		get_viewport().set_input_as_handled()
		return
	var pressed: bool = (
		(event is InputEventKey and event.pressed and not event.echo)
		or (event is InputEventJoypadButton and event.pressed)
		or (event is InputEventMouseButton and event.pressed)
	)
	if pressed:
		dismiss()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if not visible:
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.43
	for index in range(28):
		var angle := TAU * float(index) / 28.0 + elapsed * 0.055
		var half_width := 0.035
		var inner := radius * 0.34
		var outer := radius * (0.92 if index % 2 == 0 else 0.76)
		var points := PackedVector2Array([
			center + Vector2(cos(angle - half_width), sin(angle - half_width)) * inner,
			center + Vector2(cos(angle), sin(angle)) * outer,
			center + Vector2(cos(angle + half_width), sin(angle + half_width)) * inner,
		])
		var color := (
			Color(0.16, 0.78, 1.0, 0.1)
			if index % 2 == 0
			else Color(1.0, 0.67, 0.15, 0.075)
		)
		draw_colored_polygon(points, color)
	for ring in range(4):
		var ring_radius := radius * (0.28 + float(ring) * 0.13) + sin(elapsed * 2.0 + ring) * 3.0
		draw_arc(
			center,
			ring_radius,
			0.0,
			TAU,
			96,
			Color(0.35, 0.85, 1.0, 0.2 - float(ring) * 0.03),
			2.0,
			true
		)
	for index in range(18):
		var shard_angle := float(index) * 2.39996 + elapsed * (0.16 if index % 2 == 0 else -0.1)
		var shard_radius := radius * (0.43 + float(index % 5) * 0.095)
		var shard := center + Vector2(cos(shard_angle), sin(shard_angle)) * shard_radius
		var glow := 2.5 + float(index % 3) * 1.4
		draw_circle(
			shard,
			glow,
			Color(0.48, 0.9, 1.0, 0.4 + sin(elapsed * 3.0 + index) * 0.12)
		)


func _build_interface() -> void:
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.005, 0.015, 0.035, 0.84)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)

	var shell := PanelContainer.new()
	shell.set_anchors_preset(Control.PRESET_CENTER)
	shell.offset_left = -390
	shell.offset_top = -225
	shell.offset_right = 390
	shell.offset_bottom = 225
	shell.add_theme_stylebox_override("panel", _panel_style())
	add_child(shell)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	shell.add_child(column)

	var kicker := Label.new()
	kicker.text = "CLOUD SHIFTER ASCENSION"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 16)
	kicker.add_theme_color_override("font_color", Color(0.42, 0.84, 1.0))
	column.add_child(kicker)

	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 58)
	title_label.add_theme_constant_override("outline_size", 12)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.25))
	title_label.add_theme_color_override("font_outline_color", Color(0.05, 0.12, 0.22, 0.96))
	column.add_child(title_label)

	var level_caption := Label.new()
	level_caption.text = "LEVEL"
	level_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_caption.add_theme_font_size_override("font_size", 18)
	level_caption.add_theme_color_override("font_color", Color(0.72, 0.9, 1.0))
	column.add_child(level_caption)

	level_label = Label.new()
	level_label.custom_minimum_size.y = 128
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	level_label.add_theme_font_size_override("font_size", 110)
	level_label.add_theme_constant_override("outline_size", 16)
	level_label.add_theme_color_override("font_color", Color(0.94, 0.99, 1.0))
	level_label.add_theme_color_override("font_outline_color", Color(0.0, 0.36, 0.65, 0.92))
	column.add_child(level_label)

	growth_label = Label.new()
	growth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	growth_label.add_theme_font_size_override("font_size", 20)
	growth_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.66))
	column.add_child(growth_label)

	weapon_label = Label.new()
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon_label.add_theme_font_size_override("font_size", 14)
	weapon_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.94))
	column.add_child(weapon_label)

	prompt_label = RichTextLabel.new()
	prompt_label.bbcode_enabled = true
	prompt_label.fit_content = false
	prompt_label.scroll_active = false
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_label.custom_minimum_size.y = 32
	prompt_label.add_theme_font_size_override("font_size", 13)
	prompt_label.add_theme_color_override("font_color", Color(0.68, 0.78, 0.86))
	column.add_child(prompt_label)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.018, 0.07, 0.14, 0.96)
	style.border_color = Color(0.22, 0.78, 1.0, 0.96)
	style.set_border_width_all(4)
	style.set_corner_radius_all(22)
	style.shadow_color = Color(0.0, 0.5, 0.9, 0.42)
	style.shadow_size = 28
	style.content_margin_left = 42
	style.content_margin_right = 42
	style.content_margin_top = 25
	style.content_margin_bottom = 20
	return style


func _on_input_mode_changed(_using_controller: bool) -> void:
	_refresh_prompt()


func _refresh_prompt() -> void:
	if not is_instance_valid(prompt_label):
		return
	prompt_label.text = (
		"[center]PRESS ANY CONTROLLER BUTTON TO CONTINUE[/center]"
		if InputPrompts.using_controller
		else "[center]PRESS ANY KEY TO CONTINUE[/center]"
	)
