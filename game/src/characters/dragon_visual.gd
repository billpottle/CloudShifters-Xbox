extends Node3D

@export var body_color := Color(0.36, 0.48, 0.58)
@export var belly_color := Color(0.52, 0.56, 0.58)
@export var horn_color := Color(0.78, 0.76, 0.68)
@export var eye_color := Color(0.95, 0.55, 0.06)

var left_wing: Node3D
var right_wing: Node3D
var head_root: Node3D
var animation_time := 0.0


func _ready() -> void:
	_build_dragon()


func _process(delta: float) -> void:
	animation_time += delta
	var flap := sin(animation_time * 7.0) * 0.35
	left_wing.rotation.z = -0.35 - flap
	right_wing.rotation.z = 0.35 + flap
	position.y = sin(animation_time * 2.5) * 0.035
	head_root.rotation.y = sin(animation_time * 1.7) * 0.06


func _build_dragon() -> void:
	_sphere("Body", self, Vector3(0, 0.72, 0), Vector3(0.48, 0.38, 0.68), body_color, "scale")
	_sphere("Belly", self, Vector3(0, 0.67, 0.43), Vector3(0.3, 0.27, 0.2), belly_color, "belly")
	for index in range(5):
		_tapered(
			"BackSpike_%02d" % index,
			self,
			Vector3(0, 1.02 - index * 0.055, 0.2 - index * 0.27),
			0.015,
			0.075 - index * 0.006,
			0.31 - index * 0.025,
			horn_color,
			"horn",
			Vector3(0.16, 0, 0)
		)

	head_root = Node3D.new()
	head_root.name = "Head"
	head_root.position = Vector3(0, 1.18, 0.48)
	add_child(head_root)
	_sphere("Skull", head_root, Vector3.ZERO, Vector3(0.37, 0.32, 0.4), body_color.lightened(0.045), "scale")
	_sphere("Snout", head_root, Vector3(0, -0.09, 0.37), Vector3(0.25, 0.15, 0.28), body_color.lightened(0.09), "scale")
	for side in [-1.0, 1.0]:
		_sphere(
			"Eye_%s" % side, head_root, Vector3(side * 0.175, 0.07, 0.34),
			Vector3(0.075, 0.105, 0.035), eye_color, "eye"
		)
		_sphere(
			"Pupil_%s" % side, head_root, Vector3(side * 0.175, 0.07, 0.372),
			Vector3(0.022, 0.055, 0.012), Color(0.015, 0.012, 0.01), "eye"
		)
		_tapered(
			"BrowHorn_%s" % side, head_root, Vector3(side * 0.245, 0.24, 0.14),
			0.012, 0.09, 0.42, horn_color, "horn", Vector3(0, 0, -side * 0.5)
		)
		for index in range(3):
			_tapered(
				"CheekSpike_%s_%02d" % [side, index], head_root,
				Vector3(side * (0.32 + index * 0.018), 0.04 - index * 0.1, 0.04),
				0.01, 0.05, 0.19 - index * 0.02, horn_color, "horn",
				Vector3(0, 0, -side * 0.72)
			)
	for index in range(4):
		_tapered(
			"CrownSpike_%02d" % index, head_root,
			Vector3(-0.2 + index * 0.13, 0.31 + sin(index * 1.5) * 0.035, -0.08),
			0.012, 0.07, 0.28, horn_color, "horn",
			Vector3(0, 0, 0.38 - index * 0.25)
		)
	_sphere("LeftNostril", head_root, Vector3(-0.08, -0.1, 0.605), Vector3.ONE * 0.018, Color(0.035, 0.04, 0.04), "eye")
	_sphere("RightNostril", head_root, Vector3(0.08, -0.1, 0.605), Vector3.ONE * 0.018, Color(0.035, 0.04, 0.04), "eye")

	for side in [-1.0, 1.0]:
		for front in [-1.0, 1.0]:
			_capsule(
				"Leg_%s_%s" % [side, front], self,
				Vector3(side * 0.32, 0.3, front * 0.35),
				0.105, 0.46, body_color.darkened(0.055), "scale"
			)
			for claw_index in range(2):
				_tapered(
					"Claw_%s_%s_%02d" % [side, front, claw_index], self,
					Vector3(side * (0.27 + claw_index * 0.1), 0.08, front * 0.5),
					0.008, 0.025, 0.16, horn_color, "horn", Vector3(PI * 0.5, 0, 0)
				)

	var tail_parent := Node3D.new()
	tail_parent.name = "Tail"
	tail_parent.position = Vector3(0, 0.72, -0.62)
	add_child(tail_parent)
	for index in range(5):
		var portion := float(index) / 4.0
		_sphere(
			"Tail_%02d" % index,
			tail_parent,
			Vector3(sin(index * 0.55) * 0.13, -index * 0.055, -0.22 - index * 0.27),
			Vector3(0.16 - portion * 0.075, 0.13 - portion * 0.055, 0.28),
			body_color.darkened(portion * 0.08),
			"scale"
		)

	left_wing = _wing("LeftWing", -1.0)
	right_wing = _wing("RightWing", 1.0)


func _wing(node_name: String, side: float) -> Node3D:
	var wing := Node3D.new()
	wing.name = node_name
	wing.position = Vector3(side * 0.35, 0.91, -0.05)
	add_child(wing)
	_wing_membrane(wing, side)
	_tapered(
		"WingArm", wing, Vector3(side * 0.47, 0.08, 0),
		0.045, 0.09, 0.94, horn_color.darkened(0.12), "horn",
		Vector3(0, 0, side * PI * 0.5)
	)
	for index in range(3):
		_tapered(
			"WingFinger_%02d" % index, wing,
			Vector3(side * (0.48 + index * 0.13), -0.17 - index * 0.12, -0.035),
			0.018, 0.045, 0.7 - index * 0.1, horn_color.darkened(0.18), "horn",
			Vector3(0.18 + index * 0.16, 0, side * (0.62 - index * 0.13))
		)
	return wing


func _wing_membrane(parent: Node3D, side: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [
		Vector3(side * 0.02, 0.1, 0),
		Vector3(side * 0.94, 0.16, -0.02),
		Vector3(side * 0.8, -0.54, -0.05),
		Vector3(side * 0.28, -0.68, 0.02),
	]
	for index in [0, 1, 2, 0, 2, 3]:
		surface.set_normal(Vector3(0, 0, 1))
		surface.add_vertex(points[index])
	var mesh := surface.commit()
	var instance := MeshInstance3D.new()
	instance.name = "Membrane"
	instance.mesh = mesh
	instance.material_override = _material(belly_color.darkened(0.08), "membrane")
	parent.add_child(instance)


func _sphere(
	node_name: String,
	parent: Node3D,
	location: Vector3,
	size: Vector3,
	color: Color,
	surface := "scale"
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.scale = size
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _capsule(
	node_name: String,
	parent: Node3D,
	location: Vector3,
	radius: float,
	height: float,
	color: Color,
	surface := "scale"
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.05)
	mesh.radial_segments = 12
	mesh.rings = 5
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _tapered(
	node_name: String,
	parent: Node3D,
	location: Vector3,
	top_radius: float,
	bottom_radius: float,
	height: float,
	color: Color,
	surface := "horn",
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.rotation = rotation_value
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 9
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _material(color: Color, surface: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	match surface:
		"eye":
			material.roughness = 0.12
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = 0.55
		"horn":
			material.roughness = 0.42
			material.metallic = 0.08
		"belly":
			material.roughness = 0.66
		"membrane":
			material.roughness = 0.74
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			material.roughness = 0.58
			material.metallic = 0.06
	return material
