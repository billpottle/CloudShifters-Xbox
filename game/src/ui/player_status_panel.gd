extends Control
class_name PlayerStatusPanel

const PANEL_SIZE := Vector2(450, 176)
const PORTRAIT_TEXTURE := preload("res://assets/ui/cadin_portrait_canonical.png")

const INK := Color(0.018, 0.035, 0.072, 0.97)
const DEEP_BLUE := Color(0.025, 0.12, 0.24, 0.96)
const EDGE_BLUE := Color(0.18, 0.69, 0.94, 0.96)
const ICE := Color(0.76, 0.95, 1.0, 0.95)

var level := 1
var experience := 0
var experience_target := 100
var health := 100
var max_health := 100
var aura := 10
var max_aura := 10
var rescues := 0
var gold := 0
var weapon_name := "STORMFORGED FISTS"


func _ready() -> void:
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("player_status_panel")
	queue_redraw()


func set_stats(
	level_value: int,
	experience_value: int,
	experience_target_value: int,
	health_value: int,
	max_health_value: int,
	aura_value: int,
	max_aura_value: int,
	rescues_value: int,
	gold_value: int,
	weapon_name_value: String
) -> void:
	level = maxi(1, level_value)
	experience = maxi(0, experience_value)
	experience_target = maxi(1, experience_target_value)
	health = clampi(health_value, 0, maxi(1, max_health_value))
	max_health = maxi(1, max_health_value)
	aura = clampi(aura_value, 0, maxi(1, max_aura_value))
	max_aura = maxi(1, max_aura_value)
	rescues = maxi(0, rescues_value)
	gold = maxi(0, gold_value)
	weapon_name = weapon_name_value.to_upper()
	queue_redraw()


func status_snapshot() -> Dictionary:
	return {
		"level": level,
		"experience": experience,
		"experience_target": experience_target,
		"health": health,
		"max_health": max_health,
		"aura": aura,
		"max_aura": max_aura,
		"rescues": rescues,
		"gold": gold,
		"weapon": weapon_name,
		"layered": true,
		"visual_style": "stormforged_v3",
	}


func _draw() -> void:
	# Every layer is authored separately so the HUD reads as one dimensional
	# artifact instead of a stack of unrelated rectangles.
	_draw_soft_shadow()
	_draw_crystal_backplate()
	_draw_level_crest()
	_draw_resource_bar(
		Rect2(145, 43, 281, 18),
		float(experience) / float(experience_target),
		Color(0.14, 0.59, 0.42),
		Color(0.48, 1.0, 0.72),
		"EXPERIENCE",
		"%s / %s" % [_format_number(experience), _format_number(experience_target)],
		false
	)
	_draw_resource_bar(
		Rect2(135, 65, 303, 34),
		float(health) / float(max_health),
		Color(0.65, 0.025, 0.075),
		Color(1.0, 0.24, 0.24),
		"HEALTH",
		"%s / %s" % [_format_number(health), _format_number(max_health)],
		true
	)
	_draw_resource_bar(
		Rect2(147, 104, 279, 23),
		float(aura) / float(max_aura),
		Color(0.025, 0.31, 0.78),
		Color(0.12, 0.78, 1.0),
		"AURA",
		"%s / %s" % [_format_number(aura), _format_number(max_aura)],
		false
	)
	_draw_header()
	_draw_equipment_strip()
	_draw_portrait_medallion()


func _draw_equipment_strip() -> void:
	var plate := PackedVector2Array([
		Vector2(118, 140), Vector2(425, 140), Vector2(442, 154),
		Vector2(425, 171), Vector2(118, 171), Vector2(105, 155),
	])
	draw_colored_polygon(_offset_polygon(plate, Vector2(2, 3)), Color(0, 0, 0, 0.36))
	draw_colored_polygon(plate, Color(0.025, 0.08, 0.14, 0.94))
	draw_polyline(_closed(plate), Color(0.2, 0.62, 0.86, 0.75), 1.5, true)
	draw_circle(Vector2(128, 155), 9.0, Color(0.96, 0.69, 0.12))
	draw_circle(Vector2(128, 155), 5.8, Color(0.52, 0.25, 0.035))
	_draw_text(str(gold), Vector2(143, 161), 16, Color(1.0, 0.84, 0.37))
	_draw_text("EQUIPPED", Vector2(214, 151), 8, Color(0.42, 0.76, 0.94))
	_draw_right_text(weapon_name, Vector2(424, 166), 13, Color(0.92, 0.96, 1.0))


func _draw_soft_shadow() -> void:
	var shadow := PackedVector2Array([
		Vector2(63, 34), Vector2(420, 29), Vector2(449, 53),
		Vector2(442, 128), Vector2(420, 143), Vector2(86, 143),
		Vector2(61, 119),
	])
	draw_colored_polygon(_offset_polygon(shadow, Vector2(4, 5)), Color(0.0, 0.0, 0.0, 0.38))
	draw_polyline(_closed(shadow), Color(0.0, 0.0, 0.0, 0.28), 7.0, true)


func _draw_crystal_backplate() -> void:
	# Offset translucent fins echo the wing-shaped Project Spark frame without
	# allowing it to compete with the resource data.
	var top_wing := PackedVector2Array([
		Vector2(71, 42), Vector2(109, 24), Vector2(401, 25), Vector2(447, 49),
		Vector2(417, 61), Vector2(103, 56),
	])
	draw_colored_polygon(top_wing, Color(0.08, 0.42, 0.69, 0.54))
	draw_polyline(_closed(top_wing), Color(0.38, 0.81, 1.0, 0.68), 1.5, true)

	var lower_wing := PackedVector2Array([
		Vector2(77, 104), Vector2(417, 101), Vector2(445, 124),
		Vector2(417, 139), Vector2(91, 137), Vector2(65, 117),
	])
	draw_colored_polygon(lower_wing, Color(0.025, 0.22, 0.43, 0.78))
	draw_polyline(_closed(lower_wing), Color(0.18, 0.62, 0.88, 0.7), 1.5, true)

	var body := PackedVector2Array([
		Vector2(92, 32), Vector2(414, 32), Vector2(441, 51),
		Vector2(435, 124), Vector2(415, 136), Vector2(88, 134),
		Vector2(67, 115), Vector2(68, 54),
	])
	draw_colored_polygon(body, Color(0.018, 0.065, 0.125, 0.88))
	draw_polyline(_closed(body), Color(0.22, 0.66, 0.9, 0.72), 2.0, true)

	# Faceted pieces at the far edge give the silhouette some sculpted depth.
	var upper_facet := PackedVector2Array([
		Vector2(407, 33), Vector2(441, 51), Vector2(425, 61), Vector2(397, 53),
	])
	draw_colored_polygon(upper_facet, Color(0.18, 0.63, 0.88, 0.23))
	var lower_facet := PackedVector2Array([
		Vector2(426, 102), Vector2(445, 124), Vector2(416, 138), Vector2(398, 124),
	])
	draw_colored_polygon(lower_facet, Color(0.18, 0.66, 0.94, 0.22))
	draw_line(Vector2(102, 132), Vector2(408, 132), Color(0.58, 0.89, 1.0, 0.27), 1.0)


func _draw_level_crest() -> void:
	var crest := PackedVector2Array([
		Vector2(4, 26), Vector2(21, 8), Vector2(52, 8), Vector2(68, 25),
		Vector2(62, 78), Vector2(36, 109), Vector2(10, 78),
	])
	crest = _offset_polygon(crest, Vector2(-13, 0))
	draw_colored_polygon(_offset_polygon(crest, Vector2(3, 4)), Color(0, 0, 0, 0.43))
	draw_colored_polygon(crest, Color(0.12, 0.34, 0.61, 1.0))
	draw_polyline(_closed(crest), Color(0.37, 0.75, 1.0, 0.9), 2.0, true)

	var silver := PackedVector2Array([
		Vector2(11, 29), Vector2(25, 15), Vector2(49, 15), Vector2(61, 29),
		Vector2(55, 72), Vector2(36, 98), Vector2(17, 72),
	])
	silver = _offset_polygon(silver, Vector2(-13, 0))
	draw_colored_polygon(silver, Color(0.79, 0.88, 0.93, 1.0))
	draw_polyline(_closed(silver), Color(1.0, 1.0, 1.0, 0.72), 1.2, true)

	var face := PackedVector2Array([
		Vector2(18, 31), Vector2(28, 21), Vector2(46, 21), Vector2(54, 31),
		Vector2(50, 66), Vector2(36, 87), Vector2(22, 66),
	])
	face = _offset_polygon(face, Vector2(-13, 0))
	draw_colored_polygon(face, Color(0.37, 0.25, 0.13, 1.0))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(8, 31), Vector2(16, 23), Vector2(32, 23),
			Vector2(36, 29), Vector2(9, 54),
		]),
		Color(0.68, 0.49, 0.24, 0.32)
	)
	_draw_centered_text("LEVEL", Vector2(23, 38), 8, Color(0.82, 0.91, 0.96))
	_draw_centered_text(str(level), Vector2(23, 67), 28, Color(1.0, 0.96, 0.82))
	draw_line(Vector2(14, 75), Vector2(32, 75), Color(0.95, 0.77, 0.35, 0.7), 1.0)


func _draw_header() -> void:
	var nameplate := PackedVector2Array([
		Vector2(139, 7), Vector2(267, 7), Vector2(277, 17),
		Vector2(267, 38), Vector2(139, 38), Vector2(130, 29), Vector2(130, 16),
	])
	draw_colored_polygon(_offset_polygon(nameplate, Vector2(2, 3)), Color(0, 0, 0, 0.4))
	draw_colored_polygon(nameplate, Color(0.018, 0.035, 0.065, 0.96))
	draw_polyline(_closed(nameplate), Color(0.68, 0.87, 0.94, 0.9), 1.5, true)
	_draw_text("CADIN", Vector2(147, 25), 17, Color(0.96, 0.98, 1.0))
	_draw_text("CLOUD SHIFTER", Vector2(148, 34), 7, Color(0.31, 0.74, 0.96))

	var rescue_plate := PackedVector2Array([
		Vector2(288, 11), Vector2(416, 11), Vector2(425, 20),
		Vector2(416, 36), Vector2(288, 36), Vector2(280, 28), Vector2(280, 19),
	])
	draw_colored_polygon(rescue_plate, Color(0.08, 0.018, 0.035, 0.92))
	draw_polyline(_closed(rescue_plate), Color(0.67, 0.14, 0.24, 0.9), 1.5, true)
	# Small rescue beacon: a person protected by two wings.
	draw_circle(Vector2(298, 22), 2.4, Color(1.0, 0.64, 0.48))
	draw_line(Vector2(298, 25), Vector2(298, 31), Color(1.0, 0.48, 0.39), 2.0, true)
	draw_line(Vector2(296, 27), Vector2(291, 24), Color(0.96, 0.31, 0.35), 1.5, true)
	draw_line(Vector2(300, 27), Vector2(305, 24), Color(0.96, 0.31, 0.35), 1.5, true)
	_draw_text("RESCUED", Vector2(311, 28), 10, Color(1.0, 0.55, 0.55))
	_draw_right_text(str(rescues), Vector2(415, 30), 18, Color(1.0, 0.86, 0.72))


func _draw_portrait_medallion() -> void:
	var center := Vector2(88, 77)
	# Broad shadow, outer metal, illuminated cyan channel, and inner dark bezel.
	draw_circle(center + Vector2(4, 5), 57.5, Color(0, 0, 0, 0.47))
	draw_circle(center, 57.0, Color(0.025, 0.13, 0.24, 1.0))
	draw_arc(center, 56.0, 0, TAU, 72, Color(0.2, 0.73, 0.98, 0.82), 3.0, true)
	draw_circle(center, 52.0, Color(0.66, 0.86, 0.91, 1.0))
	draw_circle(center, 49.0, Color(0.015, 0.065, 0.13, 1.0))
	draw_texture_rect(PORTRAIT_TEXTURE, Rect2(center - Vector2(47, 47), Vector2(94, 94)), false)
	draw_arc(center, 49.5, PI * 0.92, PI * 1.63, 38, Color(1.0, 1.0, 1.0, 0.74), 2.2, true)
	draw_arc(center, 53.5, PI * 0.08, PI * 0.76, 32, Color(0.0, 0.35, 0.7, 0.62), 2.4, true)

	# Three tiny crystal tabs visually lock the medallion into the wing plate.
	for angle in [-0.63, 0.0, 0.63]:
		var direction := Vector2(cos(angle), sin(angle))
		var tangent := Vector2(-direction.y, direction.x)
		var anchor := center + direction * 53.0
		var tab := PackedVector2Array([
			anchor - tangent * 3.5,
			anchor + direction * 8.0 - tangent * 2.0,
			anchor + direction * 8.0 + tangent * 2.0,
			anchor + tangent * 3.5,
		])
		draw_colored_polygon(tab, Color(0.25, 0.76, 1.0, 0.75))


func _draw_resource_bar(
	rect: Rect2,
	portion: float,
	fill_color: Color,
	highlight_color: Color,
	label: String,
	value_text: String,
	is_primary: bool
) -> void:
	var frame := _bar_polygon(rect, 8.0)
	draw_colored_polygon(_offset_polygon(frame, Vector2(2, 2.5)), Color(0, 0, 0, 0.42))
	draw_colored_polygon(frame, DEEP_BLUE)
	draw_polyline(
		_closed(frame),
		Color(EDGE_BLUE.r, EDGE_BLUE.g, EDGE_BLUE.b, 1.0 if is_primary else 0.82),
		2.0 if is_primary else 1.5,
		true
	)

	var inner := rect.grow(-3.0)
	draw_colored_polygon(_bar_polygon(inner, 5.0), INK)
	var clamped_portion := clampf(portion, 0.0, 1.0)
	if clamped_portion > 0.0:
		var fill_width := maxf(3.0, inner.size.x * clamped_portion)
		var fill_rect := Rect2(inner.position, Vector2(fill_width, inner.size.y))
		var fill := _fill_polygon(fill_rect, clamped_portion > 0.985)
		draw_colored_polygon(fill, fill_color)
		# Two specular bands and a lower occlusion pass create the material depth.
		var highlight_height := maxf(1.0, inner.size.y * 0.3)
		draw_rect(
			Rect2(inner.position + Vector2(2, 1), Vector2(maxf(0.0, fill_width - 4), highlight_height)),
			Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.62)
		)
		draw_rect(
			Rect2(
				inner.position + Vector2(1, inner.size.y * 0.76),
				Vector2(maxf(0.0, fill_width - 2), inner.size.y * 0.24)
			),
			Color(0.0, 0.0, 0.0, 0.2)
		)
		if clamped_portion < 0.985:
			draw_line(
				Vector2(fill_rect.end.x, inner.position.y + 1),
				Vector2(fill_rect.end.x, inner.end.y - 1),
				Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.82),
				1.3,
				true
			)

	if is_primary:
		_draw_text(label, rect.position + Vector2(13, 13), 9, Color(1.0, 0.76, 0.76))
		_draw_right_text(value_text, rect.end - Vector2(12, 9), 18, Color.WHITE)
	else:
		_draw_text(label, rect.position + Vector2(12, rect.size.y * 0.68), 8, Color(0.78, 0.92, 0.98))
		_draw_right_text(value_text, rect.end - Vector2(11, rect.size.y * 0.28), 12, Color(0.96, 0.98, 1.0))


func _bar_polygon(rect: Rect2, point_depth: float) -> PackedVector2Array:
	return PackedVector2Array([
		rect.position + Vector2(-point_depth, rect.size.y * 0.5),
		rect.position,
		rect.position + Vector2(rect.size.x - point_depth, 0),
		rect.position + Vector2(rect.size.x, rect.size.y * 0.5),
		rect.end - Vector2(point_depth, 0),
		rect.position + Vector2(0, rect.size.y),
	])


func _fill_polygon(rect: Rect2, pointed_end: bool) -> PackedVector2Array:
	if pointed_end and rect.size.x > 9.0:
		return PackedVector2Array([
			rect.position,
			rect.position + Vector2(rect.size.x - 5.0, 0),
			rect.position + Vector2(rect.size.x, rect.size.y * 0.5),
			rect.end - Vector2(5.0, 0),
			rect.position + Vector2(0, rect.size.y),
		])
	return PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.end,
		rect.position + Vector2(0, rect.size.y),
	])


func _offset_polygon(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(point + offset)
	return result


func _closed(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array(points)
	if not result.is_empty():
		result.append(result[0])
	return result


func _draw_centered_text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	_draw_text(text, center - Vector2(text_size.x * 0.5, 0), font_size, color)


func _draw_right_text(text: String, right_baseline: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	_draw_text(text, right_baseline - Vector2(text_size.x, 0), font_size, color)


func _draw_text(text: String, position: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string(
		font,
		position + Vector2(1.4, 1.4),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color(0, 0, 0, 0.86)
	)
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _format_number(value: int) -> String:
	var source := str(value)
	var result := ""
	var digit_count := 0
	for index in range(source.length() - 1, -1, -1):
		if digit_count > 0 and digit_count % 3 == 0:
			result = "," + result
		result = source[index] + result
		digit_count += 1
	return result
