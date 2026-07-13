extends Node3D

@export var body_color := Color(0.9, 0.25, 0.06)
@export var belly_color := Color(1.0, 0.68, 0.18)
@export var horn_color := Color(0.94, 0.86, 0.62)

var left_wing: Node3D
var right_wing: Node3D
var animation_time := 0.0


func _ready() -> void:
	_build_dragon()


func _process(delta: float) -> void:
	animation_time += delta
	var flap := sin(animation_time * 7.0) * 0.35
	left_wing.rotation.z = -0.35 - flap
	right_wing.rotation.z = 0.35 + flap
	position.y = sin(animation_time * 2.5) * 0.035


func _build_dragon() -> void:
	_sphere("Body", self, Vector3(0, 0.72, 0), Vector3(0.48, 0.38, 0.68), body_color)
	_sphere("Belly", self, Vector3(0, 0.68, 0.43), Vector3(0.3, 0.27, 0.2), belly_color)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.18, 0.48)
	add_child(head)
	_sphere("Skull", head, Vector3.ZERO, Vector3(0.36, 0.32, 0.4), body_color.lightened(0.06))
	_box("Snout", head, Vector3(0, -0.08, 0.4), Vector3(0.42, 0.24, 0.42), body_color.lightened(0.12))
	_box("LeftEye", head, Vector3(-0.18, 0.08, 0.32), Vector3(0.09, 0.12, 0.06), Color(0.06, 0.08, 0.04))
	_box("RightEye", head, Vector3(0.18, 0.08, 0.32), Vector3(0.09, 0.12, 0.06), Color(0.06, 0.08, 0.04))
	_box("LeftHorn", head, Vector3(-0.2, 0.31, -0.05), Vector3(0.12, 0.38, 0.12), horn_color, Vector3(0, 0, -0.35))
	_box("RightHorn", head, Vector3(0.2, 0.31, -0.05), Vector3(0.12, 0.38, 0.12), horn_color, Vector3(0, 0, 0.35))
	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			_box(
				"Leg",
				self,
				Vector3(side * 0.32, 0.3, front * 0.35),
				Vector3(0.18, 0.48, 0.2),
				body_color.darkened(0.08)
			)
	var tail_parent := Node3D.new()
	tail_parent.name = "Tail"
	tail_parent.position = Vector3(0, 0.72, -0.62)
	add_child(tail_parent)
	for index in range(4):
		_box(
			"Tail_%02d" % index,
			tail_parent,
			Vector3(0, -index * 0.06, -0.28 - index * 0.34),
			Vector3(0.3 - index * 0.05, 0.24 - index * 0.035, 0.5),
			body_color.darkened(float(index) * 0.04)
		)
	left_wing = _wing("LeftWing", -1.0)
	right_wing = _wing("RightWing", 1.0)


func _wing(node_name: String, side: float) -> Node3D:
	var wing := Node3D.new()
	wing.name = node_name
	wing.position = Vector3(side * 0.38, 0.9, -0.05)
	add_child(wing)
	_box("WingArm", wing, Vector3(side * 0.36, 0, 0), Vector3(0.75, 0.12, 0.16), body_color)
	_box("Membrane", wing, Vector3(side * 0.5, -0.2, -0.08), Vector3(0.85, 0.08, 0.72), belly_color.darkened(0.18), Vector3(0, 0, side * 0.18))
	return wing


func _box(
	node_name: String,
	parent: Node3D,
	location: Vector3,
	size: Vector3,
	color: Color,
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.rotation = rotation_value
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _sphere(
	node_name: String, parent: Node3D, location: Vector3, size: Vector3, color: Color
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.scale = size
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	instance.mesh = mesh
	instance.material_override = _material(color)
	parent.add_child(instance)
	return instance


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material

