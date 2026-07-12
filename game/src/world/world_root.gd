extends Node3D

signal world_state_changed(attacked: bool)

var current_region_name := "Glade"
var base_region: Node3D
var attacked_overlay: Node3D
var ground_material: StandardMaterial3D


func _ready() -> void:
	_build_environment()
	base_region = Node3D.new()
	base_region.name = "GladeBase"
	add_child(base_region)
	attacked_overlay = Node3D.new()
	attacked_overlay.name = "GladeAttackedOverlay"
	add_child(attacked_overlay)
	_build_glade_base()
	_build_attacked_overlay()
	_apply_story_state(GameState.get_story_flag("glade_attacked"))
	GameState.story_flag_changed.connect(_on_story_flag_changed)


func toggle_glade_state() -> void:
	GameState.toggle_story_flag("glade_attacked")


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"glade_attacked":
		_apply_story_state(value)


func _apply_story_state(attacked: bool) -> void:
	attacked_overlay.visible = attacked
	ground_material.albedo_color = (
		Color(0.23, 0.32, 0.18) if attacked else Color(0.28, 0.56, 0.22)
	)
	world_state_changed.emit(attacked)


func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.22, 0.52, 0.82)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.76, 0.9)
	environment.ambient_light_energy = 0.75
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _build_glade_base() -> void:
	ground_material = _material(Color(0.28, 0.56, 0.22))
	_create_box(base_region, "GladeGround", Vector3(0, -0.5, 0), Vector3(70, 1, 70), ground_material)

	var path_material := _material(Color(0.55, 0.42, 0.24))
	_create_box(base_region, "VillagePath", Vector3(0, 0.03, -5), Vector3(7, 0.12, 55), path_material)

	var stone := _material(Color(0.42, 0.48, 0.52))
	var wood := _material(Color(0.38, 0.22, 0.11))
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		var z := -18.0 + float(index) * 7.0
		_create_box(base_region, "House_%02d" % index, Vector3(side * 9.0, 1.5, z), Vector3(6, 3, 5), wood)
		_create_box(base_region, "Roof_%02d" % index, Vector3(side * 9.0, 3.4, z), Vector3(6.8, 0.8, 5.8), stone, false)

	_create_box(base_region, "SchoolFoundation", Vector3(0, 1.0, -31), Vector3(20, 2, 9), stone)
	_create_box(base_region, "SchoolTower", Vector3(0, 6.0, -34), Vector3(7, 10, 5), stone)
	_create_box(base_region, "ForestRise", Vector3(24, 2.0, 8), Vector3(18, 4, 25), ground_material)
	_create_box(base_region, "CloudRoad", Vector3(-22, 4.0, -5), Vector3(15, 1, 7), _material(Color(0.8, 0.88, 0.95)))

	_create_label(base_region, "GLADE", Vector3(0, 5.5, 9), Color(0.85, 1.0, 0.82))
	_create_label(base_region, "SCHOOL", Vector3(0, 11.5, -34), Color(0.9, 0.94, 1.0))
	_create_label(base_region, "FOREST", Vector3(24, 6.0, 8), Color(0.78, 0.94, 0.7))


func _build_attacked_overlay() -> void:
	var ash := _material(Color(0.17, 0.14, 0.13))
	var danger := _material(Color(0.72, 0.16, 0.08))
	for index in range(12):
		var x := -16.0 + float((index * 7) % 32)
		var z := -24.0 + float((index * 11) % 44)
		_create_box(
			attacked_overlay,
			"Debris_%02d" % index,
			Vector3(x, 0.35, z),
			Vector3(1.4 + (index % 3), 0.7, 0.9),
			ash,
			false
		)
	_create_box(attacked_overlay, "BurningBarricade", Vector3(0, 1.0, -12), Vector3(8, 2, 1.2), danger)
	_create_label(attacked_overlay, "GLADE ATTACKED", Vector3(0, 7.0, 8), Color(1.0, 0.36, 0.2))


func _create_box(
	parent: Node3D,
	box_name: String,
	position_value: Vector3,
	size: Vector3,
	material: Material,
	with_collision := true
) -> Node3D:
	var root: Node3D
	if with_collision:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		root = body
	else:
		root = Node3D.new()
	root.name = box_name
	root.position = position_value
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	root.add_child(mesh_instance)
	parent.add_child(root)
	return root


func _create_label(parent: Node3D, text: String, position_value: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = position_value
	label.font_size = 64
	label.modulate = color
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material
