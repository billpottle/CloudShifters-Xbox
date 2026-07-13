extends Control
class_name PlayerStatusPanel

const PANEL_SIZE := Vector2(350, 118)

var level := 1
var experience := 0
var experience_target := 100
var health := 100
var max_health := 100
var aura := 10
var max_aura := 10
var rescues := 0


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
	rescues_value: int
) -> void:
	level = maxi(1, level_value)
	experience = maxi(0, experience_value)
	experience_target = maxi(1, experience_target_value)
	health = clampi(health_value, 0, maxi(1, max_health_value))
	max_health = maxi(1, max_health_value)
	aura = clampi(aura_value, 0, maxi(1, max_aura_value))
	max_aura = maxi(1, max_aura_value)
	rescues = maxi(0, rescues_value)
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
		"layered": true,
	}


func _draw() -> void:
	_draw_cluster_backplate()
	_draw_bar(
		Rect2(104, 29, 236, 17),
		float(experience) / float(experience_target),
		Color(0.25, 0.84, 0.34),
		Color(0.48, 1.0, 0.56),
		"%s / %s" % [_format_number(experience), _format_number(experience_target)],
		13
	)
	_draw_bar(
		Rect2(98, 49, 246, 29),
		float(health) / float(max_health),
		Color(0.79, 0.035, 0.055),
		Color(1.0, 0.18, 0.16),
		"%s / %s" % [_format_number(health), _format_number(max_health)],
		16
	)
	_draw_bar(
		Rect2(107, 82, 229, 17),
		float(aura) / float(max_aura),
		Color(0.04, 0.32, 0.82),
		Color(0.12, 0.64, 1.0),
		"%s / %s" % [_format_number(aura), _format_number(max_aura)],
		13
	)
	_draw_nameplate()
	_draw_portrait_and_level()


func _draw_cluster_backplate() -> void:
	var panel := PackedVector2Array([
		Vector2(66, 12), Vector2(336, 12), Vector2(348, 24),
		Vector2(348, 102), Vector2(338, 111), Vector2(70, 111),
		Vector2(59, 99), Vector2(59, 28),
	])
	var shadow := PackedVector2Array()
	for point in panel:
		shadow.append(point + Vector2(3, 4))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.48))
	draw_colored_polygon(panel, Color(0.012, 0.027, 0.052, 0.9))
	var outline := PackedVector2Array(panel)
	outline.append(panel[0])
	draw_polyline(outline, Color(0.08, 0.35, 0.57, 0.84), 1.5, true)
	draw_line(Vector2(105, 106), Vector2(335, 106), Color(0.28, 0.66, 0.9, 0.22), 1.0)


func _draw_portrait_and_level() -> void:
	var shield := PackedVector2Array([
		Vector2(3, 24), Vector2(18, 9), Vector2(49, 9), Vector2(65, 24),
		Vector2(59, 66), Vector2(34, 91), Vector2(9, 66),
	])
	var shield_shadow := PackedVector2Array()
	for point in shield:
		shield_shadow.append(point + Vector2(2.5, 3.5))
	draw_colored_polygon(shield_shadow, Color(0.0, 0.0, 0.0, 0.5))
	draw_colored_polygon(shield, Color(0.14, 0.35, 0.62, 0.98))
	var shield_inner := PackedVector2Array([
		Vector2(9, 27), Vector2(21, 15), Vector2(46, 15), Vector2(59, 27),
		Vector2(53, 62), Vector2(34, 82), Vector2(15, 62),
	])
	draw_colored_polygon(shield_inner, Color(0.78, 0.82, 0.86, 1.0))
	var shield_face := PackedVector2Array([
		Vector2(16, 30), Vector2(25, 21), Vector2(43, 21), Vector2(52, 30),
		Vector2(48, 57), Vector2(34, 72), Vector2(20, 57),
	])
	draw_colored_polygon(shield_face, Color(0.39, 0.29, 0.19, 1.0))
	_draw_centered_text(str(level), Vector2(34, 49), 25, Color.WHITE)

	var portrait_center := Vector2(83, 61)
	draw_circle(portrait_center + Vector2(3, 4), 47.0, Color(0.0, 0.0, 0.0, 0.52))
	draw_circle(portrait_center, 46.5, Color(0.025, 0.1, 0.17, 1.0))
	draw_circle(portrait_center, 45.0, Color(0.12, 0.43, 0.68, 1.0))
	draw_arc(portrait_center, 44.0, 0, TAU, 48, Color(0.78, 0.9, 0.86), 3.0, true)
	draw_circle(portrait_center, 37.0, Color(0.035, 0.11, 0.2, 1.0))
	# Original vector portrait: Cadin's white-and-blue shoulders, face, and dark hair.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(49, 94), Vector2(58, 76), Vector2(78, 70), Vector2(101, 76),
			Vector2(115, 95), Vector2(105, 105), Vector2(58, 105),
		]),
		Color(0.78, 0.9, 0.93)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(64, 84), Vector2(82, 75), Vector2(103, 85), Vector2(96, 104), Vector2(69, 104),
		]),
		Color(0.12, 0.47, 0.74)
	)
	_draw_ellipse_shape(Vector2(83, 52), Vector2(18, 25), Color(0.69, 0.43, 0.28))
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(64, 51), Vector2(67, 31), Vector2(81, 24), Vector2(101, 33),
			Vector2(104, 48), Vector2(95, 41), Vector2(91, 54), Vector2(84, 38),
			Vector2(77, 52), Vector2(71, 41),
		]),
		Color(0.025, 0.03, 0.045)
	)
	draw_circle(Vector2(76.5, 53), 1.6, Color(0.02, 0.02, 0.025))
	draw_circle(Vector2(90.5, 53), 1.6, Color(0.02, 0.02, 0.025))
	draw_line(Vector2(79, 65), Vector2(88, 65), Color(0.3, 0.08, 0.06), 1.5, true)


func _draw_nameplate() -> void:
	draw_rect(Rect2(112, 3, 78, 25), Color(0.025, 0.035, 0.052, 1.0))
	draw_rect(Rect2(112, 3, 78, 25), Color(0.72, 0.76, 0.78), false, 2.0)
	_draw_centered_text("Cadin", Vector2(151, 20), 15, Color(0.93, 0.94, 0.94))
	draw_rect(Rect2(198, 4, 142, 23), Color(0.025, 0.035, 0.052, 0.96))
	draw_rect(Rect2(198, 4, 142, 23), Color(0.34, 0.12, 0.16, 0.92), false, 1.5)
	_draw_text_with_shadow(
		"Rescues: %d" % rescues, Vector2(213, 21), 15, Color(1.0, 0.25, 0.28)
	)


func _draw_bar(
	rect: Rect2,
	portion: float,
	fill_color: Color,
	highlight_color: Color,
	text: String,
	font_size: int
) -> void:
	var frame := PackedVector2Array([
		rect.position + Vector2(-7, rect.size.y * 0.5),
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.position + Vector2(rect.size.x + 7, rect.size.y * 0.5),
		rect.position + rect.size,
		rect.position + Vector2(0, rect.size.y),
	])
	var frame_shadow := PackedVector2Array()
	for point in frame:
		frame_shadow.append(point + Vector2(2, 2.5))
	draw_colored_polygon(frame_shadow, Color(0.0, 0.0, 0.0, 0.52))
	draw_colored_polygon(frame, Color(0.025, 0.19, 0.34, 1.0))
	var frame_outline := PackedVector2Array(frame)
	frame_outline.append(frame[0])
	draw_polyline(frame_outline, Color(0.42, 0.79, 1.0, 1.0), 2.0, true)
	var inner := rect.grow(-3.0)
	draw_rect(inner, Color(0.008, 0.016, 0.032, 1.0))
	var clamped_portion := clampf(portion, 0.0, 1.0)
	if clamped_portion > 0.0:
		var fill_rect := Rect2(inner.position, Vector2(inner.size.x * clamped_portion, inner.size.y))
		draw_rect(fill_rect, Color(fill_color.r, fill_color.g, fill_color.b, 1.0))
		draw_rect(
			Rect2(fill_rect.position, Vector2(fill_rect.size.x, fill_rect.size.y * 0.36)),
			Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.58)
		)
		draw_rect(
			Rect2(
				fill_rect.position + Vector2(0, fill_rect.size.y * 0.78),
				Vector2(fill_rect.size.x, fill_rect.size.y * 0.22)
			),
			Color(0.0, 0.0, 0.0, 0.18)
		)
		if clamped_portion < 0.995:
			draw_line(
				Vector2(fill_rect.end.x, fill_rect.position.y),
				Vector2(fill_rect.end.x, fill_rect.end.y),
				Color(0.8, 0.94, 1.0, 0.72),
				1.0
			)
	_draw_centered_text(text, rect.get_center() + Vector2(0, font_size * 0.32), font_size, Color(0.94, 0.95, 0.96))


func _draw_ellipse_shape(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(30):
		var angle := TAU * float(index) / 30.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)


func _draw_centered_text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	_draw_text_with_shadow(text, center - Vector2(text_size.x * 0.5, 0), font_size, color)


func _draw_text_with_shadow(text: String, position: Vector2, font_size: int, color: Color) -> void:
	var font := ThemeDB.fallback_font
	draw_string(font, position + Vector2(1.5, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.9))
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
