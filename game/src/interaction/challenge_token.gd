extends Area3D

signal collected(badge_id: StringName)

@export var badge_id: StringName
@export var token_name := "Challenge Target"
var collected_flag: StringName


func _ready() -> void:
	add_to_group("challenge_target")
	$Label.text = token_name.to_upper()
	_build_visual()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(delta * 1.4)


func _on_body_entered(body: Node3D) -> void:
	if is_queued_for_deletion() or not body.is_in_group("player"):
		return
	if (
		not GameState.get_story_flag(&"gregor_defeated")
		or GameState.get_quest_state(badge_id) != "active"
	):
		return
	if GameState.get_story_flag(collected_flag):
		return
	GameState.set_story_flag(collected_flag, true)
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
		_:
			var gold := Color(0.92, 0.62, 0.08)
			_add_cylinder(visual, Vector3(0, -0.2, 0), 0.18, 0.65, gold)
			_add_sphere(visual, Vector3(0, 0.28, 0), Vector3(0.55, 0.42, 0.55), Color(0.55, 0.19, 0.75), Color(0.14, 0.03, 0.23))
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
