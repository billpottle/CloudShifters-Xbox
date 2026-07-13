extends Node3D

@export var skin_color := Color(0.82, 0.62, 0.43)
@export var hair_color := Color(0.18, 0.1, 0.05)
@export var tunic_color := Color(0.12, 0.42, 0.78)
@export var trouser_color := Color(0.12, 0.16, 0.24)
@export var boot_color := Color(0.18, 0.09, 0.04)
@export var accent_color := Color(0.9, 0.7, 0.16)
@export var eye_color := Color(0.08, 0.12, 0.16)
@export var character_scale := 1.0
@export var broadness := 1.0
@export var has_armguard := false
@export var show_wings := false

var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var wing_root: Node3D
var head_root: Node3D
var animation_time := 0.0
var attack_time := 0.0
var materials: Array[StandardMaterial3D] = []
var original_colors: Array[Color] = []


func _ready() -> void:
	_build_character()
	scale = Vector3.ONE * character_scale
	set_wings_visible(show_wings)


func _process(delta: float) -> void:
	animation_time += delta
	attack_time = maxf(0.0, attack_time - delta)
	var speed := 0.0
	if get_parent() is CharacterBody3D:
		var body := get_parent() as CharacterBody3D
		speed = Vector2(body.velocity.x, body.velocity.z).length()
	var movement_weight := clampf(speed / 4.0, 0.0, 1.0)
	var stride := sin(animation_time * 9.0) * 0.68 * movement_weight
	left_leg.rotation.x = stride
	right_leg.rotation.x = -stride
	left_arm.rotation.x = -stride * 0.72
	right_arm.rotation.x = stride * 0.72
	if attack_time > 0.0:
		right_arm.rotation.x = -1.35 + sin(attack_time * 18.0) * 0.25
	head_root.position.y = 2.1 + sin(animation_time * 2.2) * 0.018
	if wing_root.visible:
		var flap := sin(animation_time * 8.0) * 0.28
		wing_root.get_node("LeftWing").rotation.z = -0.28 - flap
		wing_root.get_node("RightWing").rotation.z = 0.28 + flap


func play_attack() -> void:
	attack_time = 0.42


func set_wings_visible(value: bool) -> void:
	show_wings = value
	if wing_root != null:
		wing_root.visible = value


func set_silver(value: bool) -> void:
	for index in range(materials.size()):
		materials[index].albedo_color = (
			Color(0.72, 0.76, 0.82) if value else original_colors[index]
		)


func _build_character() -> void:
	var torso := Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0, 1.38, 0)
	add_child(torso)
	_box(torso, "Tunic", Vector3.ZERO, Vector3(0.72 * broadness, 0.92, 0.42), tunic_color)
	_box(torso, "Shoulders", Vector3(0, 0.34, 0), Vector3(0.92 * broadness, 0.22, 0.48), tunic_color.lightened(0.08))
	_box(torso, "Belt", Vector3(0, -0.38, 0.01), Vector3(0.76 * broadness, 0.13, 0.46), boot_color)
	_box(torso, "Buckle", Vector3(0, -0.38, 0.25), Vector3(0.18, 0.16, 0.06), accent_color)
	_box(torso, "Collar", Vector3(0, 0.46, 0.17), Vector3(0.38, 0.12, 0.12), accent_color)

	head_root = Node3D.new()
	head_root.name = "Head"
	head_root.position = Vector3(0, 2.1, 0)
	add_child(head_root)
	_sphere(head_root, "Face", Vector3.ZERO, Vector3(0.42, 0.48, 0.4), skin_color)
	_box(head_root, "LeftEye", Vector3(-0.15, 0.05, 0.355), Vector3(0.1, 0.11, 0.055), eye_color)
	_box(head_root, "RightEye", Vector3(0.15, 0.05, 0.355), Vector3(0.1, 0.11, 0.055), eye_color)
	_box(head_root, "Nose", Vector3(0, -0.07, 0.405), Vector3(0.09, 0.12, 0.1), skin_color.lightened(0.06))
	_box(head_root, "Mouth", Vector3(0, -0.23, 0.385), Vector3(0.18, 0.045, 0.04), Color(0.34, 0.08, 0.06))
	_box(head_root, "HairTop", Vector3(0, 0.38, -0.02), Vector3(0.78, 0.25, 0.68), hair_color)
	_box(head_root, "HairFringe", Vector3(-0.14, 0.25, 0.34), Vector3(0.46, 0.22, 0.12), hair_color)
	_box(head_root, "HairBack", Vector3(0, 0.12, -0.36), Vector3(0.68, 0.48, 0.15), hair_color)

	left_arm = _limb_pivot("LeftArm", Vector3(-0.56 * broadness, 1.68, 0), -1.0)
	right_arm = _limb_pivot("RightArm", Vector3(0.56 * broadness, 1.68, 0), 1.0)
	left_leg = _leg_pivot("LeftLeg", Vector3(-0.22, 0.92, 0))
	right_leg = _leg_pivot("RightLeg", Vector3(0.22, 0.92, 0))

	wing_root = Node3D.new()
	wing_root.name = "Wings"
	wing_root.position = Vector3(0, 1.55, -0.25)
	add_child(wing_root)
	_build_wing("LeftWing", -1.0)
	_build_wing("RightWing", 1.0)


func _limb_pivot(node_name: String, location: Vector3, side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = location
	add_child(pivot)
	_box(pivot, "Sleeve", Vector3(0, -0.18, 0), Vector3(0.28, 0.42, 0.32), tunic_color)
	_box(pivot, "Forearm", Vector3(0, -0.55, 0), Vector3(0.22, 0.42, 0.24), skin_color)
	_sphere(pivot, "Hand", Vector3(0, -0.82, 0), Vector3(0.15, 0.17, 0.14), skin_color)
	if has_armguard and side > 0:
		_box(pivot, "Armguard", Vector3(0, -0.5, 0.14), Vector3(0.3, 0.44, 0.12), accent_color)
	return pivot


func _leg_pivot(node_name: String, location: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = location
	add_child(pivot)
	_box(pivot, "Trouser", Vector3(0, -0.32, 0), Vector3(0.28, 0.58, 0.34), trouser_color)
	_box(pivot, "Boot", Vector3(0, -0.72, 0.08), Vector3(0.32, 0.34, 0.5), boot_color)
	return pivot


func _build_wing(node_name: String, side: float) -> void:
	var wing := Node3D.new()
	wing.name = node_name
	wing.position = Vector3(side * 0.38, 0.05, 0)
	wing.rotation.z = side * 0.28
	wing_root.add_child(wing)
	for index in range(4):
		var feather_length := 1.05 - float(index) * 0.12
		_box(
			wing,
			"Feather_%02d" % index,
			Vector3(side * (0.22 + index * 0.19), -0.08 - index * 0.13, 0),
			Vector3(0.28, feather_length, 0.12),
			Color(0.94, 0.88, 0.58)
		)


func _box(parent: Node3D, node_name: String, location: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = location
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	return mesh_instance


func _sphere(parent: Node3D, node_name: String, location: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = location
	mesh_instance.scale = size
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	return mesh_instance


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	materials.append(material)
	original_colors.append(color)
	return material

