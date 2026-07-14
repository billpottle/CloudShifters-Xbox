class_name CloudWheelSwitch
extends StaticBody3D

signal activated(stage_flag: StringName)
signal message_requested(message: String)

@export var stage_flag: StringName
@export var prerequisite_flag: StringName
@export var switch_name := "Gale Switch"

var lever: Node3D
var glow_material: StandardMaterial3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("cloud_wheel_stage")
	_build_collision()
	_build_visual()
	_update_visual(false)


func interaction_text() -> String:
	return "Inspect %s" % switch_name if GameState.get_story_flag(stage_flag) else "Activate %s" % switch_name


func interact(_player: Node) -> void:
	if GameState.get_quest_state(&"wrath_egg_badge") != "active":
		message_requested.emit("The Cloud Wheel controls are dormant. Speak with the Maze Instructor.")
		return
	if GameState.get_story_flag(stage_flag):
		message_requested.emit("%s is already channeling the wheel." % switch_name)
		return
	if not prerequisite_flag.is_empty() and not GameState.get_story_flag(prerequisite_flag):
		AudioManager.play_sfx("locked")
		message_requested.emit("%s requires its matching key." % switch_name)
		return
	GameState.set_story_flag(stage_flag, true)
	AudioManager.play_sfx("switch", 1.0, 1.5)
	_update_visual(true)
	activated.emit(stage_flag)


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, 2.0, 1.25)
	collision.shape = shape
	collision.position = Vector3(0, 1.0, 0)
	add_child(collision)


func _build_visual() -> void:
	_add_cylinder(Vector3(0, 0.5, 0), 0.72, 1.0, Color(0.11, 0.17, 0.23), false)
	_add_cylinder(Vector3(0, 1.05, 0), 0.5, 0.22, Color(0.38, 0.48, 0.58), false)
	glow_material = _material(Color(0.08, 0.34, 0.5), true)
	var crystal := MeshInstance3D.new()
	var crystal_mesh := SphereMesh.new()
	crystal_mesh.radius = 0.34
	crystal_mesh.height = 0.68
	crystal_mesh.radial_segments = 12
	crystal_mesh.rings = 6
	crystal.mesh = crystal_mesh
	crystal.position = Vector3(0, 1.38, 0)
	crystal.material_override = glow_material
	add_child(crystal)
	lever = Node3D.new()
	lever.name = "Lever"
	lever.position = Vector3(0, 1.25, 0)
	add_child(lever)
	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.1
	handle_mesh.bottom_radius = 0.12
	handle_mesh.height = 1.05
	handle_mesh.radial_segments = 8
	handle.mesh = handle_mesh
	handle.position = Vector3(0, 0.45, 0)
	handle.material_override = _material(Color(0.75, 0.58, 0.18), false)
	lever.add_child(handle)

	var label := Label3D.new()
	label.text = switch_name.to_upper()
	label.position = Vector3(0, 2.35, 0)
	label.font_size = 36
	label.modulate = Color(0.72, 0.9, 1.0)
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)


func _update_visual(animated: bool) -> void:
	var active := GameState.get_story_flag(stage_flag)
	if is_instance_valid(glow_material):
		glow_material.albedo_color = Color(0.22, 1.0, 0.62) if active else Color(0.08, 0.34, 0.5)
		glow_material.emission = Color(0.08, 0.78, 0.4) if active else Color(0.02, 0.2, 0.4)
	if not is_instance_valid(lever):
		return
	var target := -0.72 if active else 0.55
	if animated:
		lever.create_tween().tween_property(lever, "rotation:x", target, 0.42).set_trans(Tween.TRANS_BACK)
	else:
		lever.rotation.x = target


func _add_cylinder(at: Vector3, radius: float, height: float, color: Color, glow: bool) -> void:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.88
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	instance.mesh = mesh
	instance.position = at
	instance.material_override = _material(color, glow)
	add_child(instance)


func _material(color: Color, glow: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.48
	material.roughness = 0.3
	if glow:
		material.emission_enabled = true
		material.emission = color.darkened(0.2)
		material.emission_energy_multiplier = 2.4
	return material
