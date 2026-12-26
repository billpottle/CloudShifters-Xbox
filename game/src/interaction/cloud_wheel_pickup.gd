class_name CloudWheelPickup
extends Area3D

signal stage_collected(stage_flag: StringName)
signal message_requested(message: String)

@export var stage_flag: StringName
@export var prerequisite_flag: StringName
@export var item_name := "Gale Key"
@export var final_heart := false

var base_height := 0.0


func _ready() -> void:
	add_to_group("cloud_wheel_stage")
	if GameState.get_story_flag(stage_flag):
		queue_free()
		return
	base_height = position.y
	_build_collision()
	_build_visual()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(delta * (1.45 if final_heart else 1.05))
	position.y = base_height + sin(Time.get_ticks_msec() * 0.0024 + float(abs(String(stage_flag).hash()) % 9)) * 0.12


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player") or GameState.get_story_flag(stage_flag):
		return
	if GameState.get_quest_state(&"wrath_egg_badge") != "active":
		message_requested.emit("The Cloud Wheel is dormant. Speak with the Maze Instructor first.")
		return
	if not prerequisite_flag.is_empty() and not GameState.get_story_flag(prerequisite_flag):
		AudioManager.play_sfx("locked")
		message_requested.emit("A sealed current keeps %s out of reach." % item_name)
		return
	GameState.set_story_flag(stage_flag, true)
	GameState.add_gold(5 if final_heart else 3)
	AudioManager.play_sfx("pickup", 1.12 if final_heart else 1.02, 1.5)
	stage_collected.emit(stage_flag)
	queue_free()


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.85 if final_heart else 0.68
	collision.shape = shape
	add_child(collision)


func _build_visual() -> void:
	var visual := Node3D.new()
	visual.name = "PickupVisual"
	add_child(visual)
	if final_heart:
		_add_sphere(visual, Vector3.ZERO, Vector3.ONE * 0.62, Color(0.16, 0.72, 1.0), true)
		_add_torus(visual, Vector3.ZERO, 0.74, 0.9, Color(0.78, 0.94, 1.0))
		for index in range(6):
			var angle := TAU * float(index) / 6.0
			_add_box(
				visual,
				Vector3(cos(angle) * 0.82, sin(angle) * 0.82, 0),
				Vector3(0.12, 0.52, 0.12),
				Color(0.96, 0.7, 0.16),
				Vector3(0, 0, -angle)
			)
	else:
		var key_color := (
			Color(0.25, 0.86, 1.0)
			if "gale" in String(stage_flag)
			else Color(0.72, 0.28, 1.0)
		)
		_add_torus(visual, Vector3(0, 0.36, 0), 0.32, 0.48, key_color)
		_add_box(visual, Vector3(0, -0.3, 0), Vector3(0.16, 1.15, 0.16), key_color)
		_add_box(visual, Vector3(0.28, -0.78, 0), Vector3(0.7, 0.16, 0.16), key_color)
		_add_box(visual, Vector3(0.42, -0.58, 0), Vector3(0.14, 0.4, 0.16), key_color)

	var label := Label3D.new()
	label.text = item_name.to_upper()
	label.position = Vector3(0, 1.35 if final_heart else 1.15, 0)
	label.font_size = 36
	label.modulate = Color(0.84, 0.95, 1.0)
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)


func _add_sphere(parent: Node3D, at: Vector3, scale_value: Vector3, color: Color, glow: bool) -> void:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 18
	mesh.rings = 9
	instance.mesh = mesh
	instance.position = at
	instance.scale = scale_value * 2.0
	instance.material_override = _material(color, glow)
	parent.add_child(instance)


func _add_torus(parent: Node3D, at: Vector3, inner: float, outer: float, color: Color) -> void:
	var instance := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 8
	instance.mesh = mesh
	instance.position = at
	instance.rotation.x = PI * 0.5
	instance.material_override = _material(color, true)
	parent.add_child(instance)


func _add_box(
	parent: Node3D,
	at: Vector3,
	size_value: Vector3,
	color: Color,
	rotation_value := Vector3.ZERO
) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_value
	instance.mesh = mesh
	instance.position = at
	instance.rotation = rotation_value
	instance.material_override = _material(color, true)
	parent.add_child(instance)


func _material(color: Color, glow: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.45
	material.roughness = 0.24
	if glow:
		material.emission_enabled = true
		material.emission = color.darkened(0.16)
		material.emission_energy_multiplier = 2.5
	return material
