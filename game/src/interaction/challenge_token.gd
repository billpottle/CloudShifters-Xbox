extends Area3D

signal collected(badge_id: StringName)

@export var badge_id: StringName
@export var token_name := "Challenge Target"


func _ready() -> void:
	add_to_group("challenge_target")
	$Label.text = token_name.to_upper()
	_build_visual()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(delta * 1.4)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if (
		not GameState.get_story_flag(&"gregor_defeated")
		or GameState.get_quest_state(badge_id) != "active"
	):
		return
	AudioManager.play_sfx("pickup", 1.0 + float(abs(String(badge_id).hash()) % 5) * 0.018)
	GameState.add_gold(2)
	collected.emit(badge_id)
	queue_free()


func _build_visual() -> void:
	var visual := Node3D.new()
	visual.name = "TokenVisual"
	add_child(visual)
	match String(badge_id):
		"acorn_badge":
			_add_sphere(visual, Vector3(0, -0.05, 0), Vector3(0.48, 0.62, 0.48), Color(0.82, 0.08, 0.06))
			_add_cylinder(visual, Vector3(0, 0.38, 0), 0.42, 0.16, Color(0.28, 0.12, 0.04))
			_add_cylinder(visual, Vector3(0, 0.62, 0), 0.08, 0.35, Color(0.2, 0.08, 0.03))
		"wrath_egg_badge":
			_add_sphere(
				visual,
				Vector3.ZERO,
				Vector3(0.46, 0.72, 0.46),
				Color(0.48, 0.1, 0.68),
				Color(0.18, 0.02, 0.36)
			)
			for angle in [0.0, 2.1, 4.2]:
				_add_sphere(
					visual,
					Vector3(cos(angle) * 0.32, 0.08, sin(angle) * 0.32),
					Vector3.ONE * 0.08,
					Color(0.86, 0.4, 1.0),
					Color(0.3, 0.05, 0.5)
				)
		"fire_ball_badge":
			_add_sphere(
				visual,
				Vector3.ZERO,
				Vector3.ONE * 0.52,
				Color(0.95, 0.24, 0.04),
				Color(0.9, 0.08, 0.01)
			)
			for angle in [0.0, 1.57, 3.14, 4.71]:
				_add_sphere(
					visual,
					Vector3(cos(angle) * 0.58, 0.18, sin(angle) * 0.58),
					Vector3.ONE * 0.14,
					Color(1.0, 0.68, 0.05),
					Color(1.0, 0.2, 0.0)
				)
		_:
			var gold := Color(0.92, 0.62, 0.08)
			_add_cylinder(visual, Vector3(0, -0.2, 0), 0.18, 0.65, gold)
			_add_sphere(visual, Vector3(0, 0.28, 0), Vector3(0.55, 0.42, 0.55), gold, Color(0.38, 0.14, 0.01))
			_add_cylinder(visual, Vector3(0, -0.55, 0), 0.46, 0.16, Color(0.3, 0.12, 0.04))


func _add_sphere(
	parent: Node3D,
	position_value: Vector3,
	scale_value: Vector3,
	color: Color,
	emission := Color.BLACK
) -> void:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 5
	instance.mesh = mesh
	instance.position = position_value
	instance.scale = scale_value * 2.0
	instance.material_override = _token_material(color, emission)
	parent.add_child(instance)


func _add_cylinder(
	parent: Node3D, position_value: Vector3, radius: float, height: float, color: Color
) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.82
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	instance.mesh = mesh
	instance.position = position_value
	instance.material_override = _token_material(color)
	parent.add_child(instance)


func _token_material(color: Color, emission := Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.55
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = 1.6
	return material
