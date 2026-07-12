extends CanvasLayer

var world_state_label: Label
var status_label: Label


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
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = _source_summary()
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.84, 0.95))
	layout.add_child(subtitle)

	world_state_label = Label.new()
	world_state_label.add_theme_font_size_override("font_size", 18)
	layout.add_child(world_state_label)

	status_label = Label.new()
	status_label.text = "WASD / left stick: move   Space / A: jump   T: story-state preview   F5: save"
	status_label.add_theme_font_size_override("font_size", 14)
	layout.add_child(status_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(spacer)

	var preservation := Label.new()
	preservation.text = "One campaign • Open formats • Offline-first"
	preservation.add_theme_font_size_override("font_size", 14)
	preservation.add_theme_color_override("font_color", Color(0.75, 0.85, 0.72))
	layout.add_child(preservation)


func _source_summary() -> String:
	var fallback := "Unified world prototype • Glade source region"
	var path := "res://data/source/source_manifest.json"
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
	return "Unified campaign • %d recovered regions • %d/%d source asset IDs named" % [
		int(campaign.get("source_region_count", 0)),
		int(catalog.get("mapped_unique_urids", 0)),
		int(catalog.get("unique_referenced_urids", 0)),
	]


func set_world_state(attacked: bool) -> void:
	if world_state_label == null:
		return
	world_state_label.text = "Glade state: %s" % ("AFTER THE ATTACK" if attacked else "BEFORE THE ATTACK")
	world_state_label.add_theme_color_override(
		"font_color", Color(1.0, 0.55, 0.42) if attacked else Color(0.55, 1.0, 0.66)
	)


func show_status(message: String) -> void:
	status_label.text = message
	await get_tree().create_timer(2.0).timeout
	status_label.text = "WASD / left stick: move   Space / A: jump   T: story-state preview   F5: save"
