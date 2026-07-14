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
@export var has_beard := false
@export var long_hair := false
@export var heroic_proportions := false

var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var wing_root: Node3D
var head_root: Node3D
var torso_root: Node3D
var weapon_root: Node3D
var weapon_blade: MeshInstance3D
var weapon_core: MeshInstance3D
var current_weapon_id: StringName = &"fists"
var animation_time := 0.0
var attack_time := 0.0
var hit_time := 0.0
var defeated_pose := false
var head_rest_y := 2.1
var materials: Array[StandardMaterial3D] = []
var original_colors: Array[Color] = []


func _ready() -> void:
	_build_character()
	scale = Vector3.ONE * character_scale
	set_wings_visible(show_wings)


func _process(delta: float) -> void:
	animation_time += delta
	attack_time = maxf(0.0, attack_time - delta)
	hit_time = maxf(0.0, hit_time - delta)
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
	# Breathing and a small counter-rotation keep the upgraded silhouette alive
	# even when the player is standing still.
	head_root.position.y = head_rest_y + sin(animation_time * 2.2) * 0.018
	head_root.rotation.z = sin(animation_time * 1.25) * 0.012
	if defeated_pose:
		rotation.z = lerp_angle(rotation.z, 1.32, minf(1.0, delta * 7.0))
	elif hit_time > 0.0:
		rotation.z = sin(hit_time * 42.0) * 0.075
	else:
		rotation.z = lerp_angle(rotation.z, 0.0, minf(1.0, delta * 10.0))
	if wing_root.visible:
		var flap := sin(animation_time * 8.0) * 0.28
		wing_root.get_node("LeftWing").rotation.z = -0.28 - flap
		wing_root.get_node("RightWing").rotation.z = 0.28 + flap


func play_attack() -> void:
	attack_time = 0.42


func play_hit() -> void:
	hit_time = 0.28


func play_defeat() -> void:
	defeated_pose = true


func play_recover() -> void:
	defeated_pose = false
	rotation.z = 0.0


func set_wings_visible(value: bool) -> void:
	show_wings = value
	if wing_root != null:
		wing_root.visible = value


func set_silver(value: bool) -> void:
	for index in range(materials.size()):
		materials[index].albedo_color = (
			Color(0.72, 0.76, 0.82) if value else original_colors[index]
		)


func set_weapon(weapon_id: StringName) -> void:
	current_weapon_id = weapon_id
	if not is_instance_valid(weapon_root):
		return
	weapon_root.visible = weapon_id != &"fists"
	if not weapon_root.visible:
		return
	var blade_color := Color(0.68, 0.82, 0.9)
	var core_color := Color(0.12, 0.62, 1.0)
	if weapon_id == &"crystal_sword":
		blade_color = Color(0.82, 0.9, 1.0)
		core_color = Color(0.58, 0.22, 1.0)
	weapon_blade.material_override = _material(blade_color, "metal")
	weapon_core.material_override = _material(core_color, "energy")


func _build_character() -> void:
	var torso := Node3D.new()
	torso_root = torso
	torso.name = "Torso"
	torso.position = Vector3(0, 1.72 if heroic_proportions else 1.38, 0)
	add_child(torso)
	var tunic_height := 1.08 if heroic_proportions else 0.9
	var tunic_top := 0.43 if heroic_proportions else 0.47
	var tunic_bottom := 0.34 if heroic_proportions else 0.38
	_tapered(
		torso, "Tunic", Vector3(0, -0.02, 0),
		tunic_top * broadness, tunic_bottom * broadness, tunic_height, 0.68,
		tunic_color, "cloth"
	)
	_capsule(
		torso, "Shoulders", Vector3(0, 0.32, 0),
		0.19 if heroic_proportions else 0.22,
		0.94 * broadness if heroic_proportions else 1.04 * broadness,
		tunic_color.lightened(0.05), "cloth",
		Vector3(0, 0, PI * 0.5)
	)
	# Split armor plates and cyan seams catch the stronger directional lighting.
	for side in [-1.0, 1.0]:
		_sphere(
			torso, "ShoulderPlate_%s" % side, Vector3(side * 0.43 * broadness, 0.33, 0.015),
			Vector3(0.22, 0.085, 0.25) if heroic_proportions else Vector3(0.25, 0.095, 0.27),
			boot_color.lightened(0.12), "leather"
		)
		if heroic_proportions:
			_box(
				torso, "NavyVest_%s" % side, Vector3(side * 0.265, 0.03, 0.32),
				Vector3(0.23, 0.86, 0.045), trouser_color.lightened(0.08), "cloth",
				Vector3(0, 0, side * 0.1)
			)
		else:
			_box(
				torso, "ChestSeam_%s" % side, Vector3(side * 0.2, 0.03, 0.34),
				Vector3(0.035, 0.64, 0.025), accent_color, "energy", Vector3(0, 0, side * 0.18)
			)
	# Practical diagonal harnessing is the common silhouette shared by Cadin and
	# the encyclopedia's Glade adventurers.
	_box(torso, "LeftHarness", Vector3(-0.18, 0.03, 0.365 if heroic_proportions else 0.315), Vector3(0.12 if heroic_proportions else 0.13, 0.94 if heroic_proportions else 0.82, 0.055), boot_color.lightened(0.06) if heroic_proportions else boot_color, "leather", Vector3(0, 0, -0.42))
	_box(torso, "RightHarness", Vector3(0.18, 0.03, 0.36 if heroic_proportions else 0.315), Vector3(0.065 if heroic_proportions else 0.13, 0.76 if heroic_proportions else 0.82, 0.045 if heroic_proportions else 0.055), trouser_color.lightened(0.12) if heroic_proportions else boot_color.darkened(0.06), "leather", Vector3(0, 0, 0.42))
	_box(torso, "Belt", Vector3(0, -0.4, 0.01), Vector3(0.76 * broadness, 0.13, 0.46), boot_color, "leather")
	_box(torso, "Buckle", Vector3(0, -0.4, 0.25), Vector3(0.18, 0.16, 0.06), Color(0.62, 0.68, 0.7), "metal")
	_tapered(torso, "Collar", Vector3(0, 0.5 if heroic_proportions else 0.44, 0.06), 0.25, 0.31, 0.22 if heroic_proportions else 0.17, 0.72, trouser_color.lightened(0.12), "cloth")
	_tapered(torso, "Medallion", Vector3(0, -0.04, 0.382), 0.145, 0.145, 0.055, 1.0, Color(0.68, 0.74, 0.78), "metal", Vector3(PI * 0.5, 0, 0))
	_sphere(torso, "CloudStone", Vector3(0, -0.04, 0.422), Vector3.ONE * 0.065, accent_color, "energy", Vector3.ZERO, 12, 6)

	_build_head()
	var arm_y := 2.04 if heroic_proportions else 1.68
	var leg_y := 1.14 if heroic_proportions else 0.92
	left_arm = _limb_pivot("LeftArm", Vector3(-0.52 * broadness, arm_y, 0), -1.0)
	right_arm = _limb_pivot("RightArm", Vector3(0.52 * broadness, arm_y, 0), 1.0)
	_build_weapon()
	left_leg = _leg_pivot("LeftLeg", Vector3(-0.2, leg_y, 0))
	right_leg = _leg_pivot("RightLeg", Vector3(0.2, leg_y, 0))

	wing_root = Node3D.new()
	wing_root.name = "Wings"
	wing_root.position = Vector3(0, 1.86 if heroic_proportions else 1.55, -0.25)
	add_child(wing_root)
	_build_wing("LeftWing", -1.0)
	_build_wing("RightWing", 1.0)


func _build_weapon() -> void:
	weapon_root = Node3D.new()
	weapon_root.name = "EquippedWeapon"
	weapon_root.position = Vector3(0, -1.02 if heroic_proportions else -0.84, 0.04)
	weapon_root.rotation = Vector3(0.04, 0, 0.02)
	right_arm.add_child(weapon_root)
	var grip := Color(0.16, 0.07, 0.025)
	var guard := Color(0.72, 0.54, 0.16)
	_box(weapon_root, "Grip", Vector3(0, -0.18, 0), Vector3(0.13, 0.46, 0.13), grip, "leather")
	_box(weapon_root, "Guard", Vector3(0, -0.42, 0), Vector3(0.72, 0.11, 0.17), guard, "metal")
	weapon_blade = _box(
		weapon_root,
		"Blade",
		Vector3(0, -1.25, 0),
		Vector3(0.2, 1.58, 0.075),
		Color(0.68, 0.82, 0.9),
		"metal"
	)
	weapon_core = _box(
		weapon_root,
		"BladeCore",
		Vector3(0, -1.22, 0.042),
		Vector3(0.042, 1.3, 0.025),
		Color(0.12, 0.62, 1.0),
		"energy"
	)
	_tapered(
		weapon_root,
		"BladeTip",
		Vector3(0, -2.09, 0),
		0.0,
		0.12,
		0.34,
		0.34,
		Color(0.68, 0.82, 0.9),
		"metal"
	)
	weapon_root.visible = current_weapon_id != &"fists"


func _build_head() -> void:
	head_root = Node3D.new()
	head_root.name = "Head"
	head_rest_y = 2.57 if heroic_proportions else 2.1
	head_root.position = Vector3(0, head_rest_y, 0)
	if heroic_proportions:
		head_root.scale = Vector3.ONE * 0.86
	add_child(head_root)
	_sphere(head_root, "Face", Vector3.ZERO, Vector3(0.34, 0.415, 0.34), skin_color, "skin", Vector3.ZERO, 16, 8)
	_sphere(head_root, "Jaw", Vector3(0, -0.17, 0.015), Vector3(0.28, 0.245, 0.31), skin_color.darkened(0.025), "skin", Vector3.ZERO, 14, 7)
	_sphere(head_root, "LeftEar", Vector3(-0.335, -0.015, 0), Vector3(0.052, 0.095, 0.05), skin_color.darkened(0.05), "skin")
	_sphere(head_root, "RightEar", Vector3(0.335, -0.015, 0), Vector3(0.052, 0.095, 0.05), skin_color.darkened(0.05), "skin")
	for side in [-1.0, 1.0]:
		if heroic_proportions:
			_sphere(
				head_root, "EyeWhite_%s" % side, Vector3(side * 0.125, 0.052, 0.325),
				Vector3(0.067, 0.027, 0.016), Color(0.9, 0.92, 0.89), "eye", Vector3.ZERO, 14, 7
			)
			_sphere(
				head_root, "Iris_%s" % side, Vector3(side * 0.125, 0.052, 0.344),
				Vector3(0.019, 0.021, 0.01), eye_color.lightened(0.08), "eye", Vector3.ZERO, 12, 6
			)
			_sphere(
				head_root, "Pupil_%s" % side, Vector3(side * 0.125, 0.052, 0.354),
				Vector3(0.008, 0.012, 0.007), Color(0.008, 0.012, 0.018), "eye", Vector3.ZERO, 10, 5
			)
		else:
			_sphere(
				head_root, "Eye_%s" % side, Vector3(side * 0.125, 0.055, 0.323),
				Vector3(0.043, 0.026, 0.017), eye_color, "eye", Vector3.ZERO, 12, 6
			)
		_box(
			head_root, "Brow_%s" % side, Vector3(side * 0.125, 0.125, 0.322),
			Vector3(0.145, 0.034, 0.021), hair_color, "hair", Vector3(0, 0, -side * 0.18)
		)
	_tapered(
		head_root, "Nose", Vector3(0, -0.045, 0.352),
		0.018, 0.047, 0.115, 0.72, skin_color.lightened(0.035), "skin",
		Vector3(PI * 0.5, 0, 0)
	)
	_box(head_root, "Mouth", Vector3(0.018, -0.225, 0.301), Vector3(0.145, 0.015, 0.018), Color(0.24, 0.045, 0.045), "skin", Vector3(0, 0, -0.035))

	# A rounded cap plus overlapping locks creates Cadin's tousled, side-swept
	# silhouette from the encyclopedia without becoming a crown of rigid spikes.
	_sphere(head_root, "HairCap", Vector3(0, 0.225, -0.045), Vector3(0.37, 0.285, 0.35), hair_color, "hair", Vector3.ZERO, 14, 7)
	if heroic_proportions:
		var layered_locks := [
			[Vector3(-0.3, 0.34, 0.17), Vector3(0.11, 0.3, 0.12), 0.96],
			[Vector3(-0.16, 0.42, 0.2), Vector3(0.115, 0.33, 0.13), 0.67],
			[Vector3(0.0, 0.46, 0.18), Vector3(0.12, 0.34, 0.13), 0.36],
			[Vector3(0.16, 0.43, 0.17), Vector3(0.115, 0.32, 0.12), 0.05],
			[Vector3(0.3, 0.35, 0.13), Vector3(0.105, 0.27, 0.12), -0.3],
			[Vector3(-0.32, 0.32, 0.2), Vector3(0.085, 0.17, 0.085), 0.42],
			[Vector3(-0.2, 0.35, 0.285), Vector3(0.085, 0.2, 0.075), 0.54],
			[Vector3(-0.05, 0.37, 0.3), Vector3(0.08, 0.18, 0.07), 0.38],
			[Vector3(0.11, 0.37, 0.285), Vector3(0.075, 0.17, 0.07), 0.18],
			[Vector3(0.27, 0.33, 0.21), Vector3(0.075, 0.16, 0.08), -0.35],
			[Vector3(-0.36, 0.02, -0.03), Vector3(0.095, 0.25, 0.11), 0.28],
			[Vector3(0.36, 0.08, -0.04), Vector3(0.09, 0.23, 0.105), -0.32],
		]
		for index in range(layered_locks.size()):
			var lock: Array = layered_locks[index]
			_sphere(
				head_root, "LayeredHair_%02d" % index, lock[0], lock[1],
				hair_color.lightened(0.025 + float(index % 3) * 0.018), "hair",
				Vector3(0, 0, float(lock[2])), 12, 6
			)
	else:
		var locks := [
			[Vector3(-0.29, 0.37, 0.22), Vector3(0.42, 0, 0.32)],
			[Vector3(-0.12, 0.45, 0.27), Vector3(0.28, 0, 0.18)],
			[Vector3(0.08, 0.46, 0.26), Vector3(0.08, 0, -0.05)],
			[Vector3(0.27, 0.38, 0.2), Vector3(-0.38, 0, -0.26)],
			[Vector3(0.34, 0.27, 0.08), Vector3(-0.58, 0, -0.36)],
		]
		for index in range(locks.size()):
			var lock: Array = locks[index]
			_tapered(
				head_root, "HairLock_%02d" % index, lock[0],
				0.025, 0.12, 0.38, 0.76, hair_color.lightened(0.035), "hair", lock[1]
			)
	_sphere(head_root, "HairBack", Vector3(0, 0.07, -0.31), Vector3(0.31, 0.35, 0.135), hair_color, "hair")
	if long_hair:
		_sphere(head_root, "LongHairMass", Vector3(0, -0.14, -0.34), Vector3(0.39, 0.62, 0.2), hair_color, "hair", Vector3.ZERO, 14, 7)
		for side in [-1.0, 1.0]:
			_tapered(
				head_root, "LongHairLock_%s" % side, Vector3(side * 0.31, -0.32, -0.15),
				0.035, 0.105, 0.58, 0.72, hair_color.lightened(0.025), "hair",
				Vector3(0, 0, side * 0.12)
			)
	if has_beard:
		_sphere(head_root, "Beard", Vector3(0, -0.25, 0.22), Vector3(0.32, 0.25, 0.19), hair_color, "hair", Vector3.ZERO, 14, 6)
		_tapered(head_root, "BeardPoint", Vector3(0, -0.43, 0.18), 0.025, 0.17, 0.28, 0.72, hair_color, "hair")


func _limb_pivot(node_name: String, location: Vector3, side: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = location
	add_child(pivot)
	_capsule(pivot, "Sleeve", Vector3(0, -0.25 if heroic_proportions else -0.19, 0), 0.145 if heroic_proportions else 0.16, 0.54 if heroic_proportions else 0.43, tunic_color, "cloth")
	_capsule(pivot, "Forearm", Vector3(0, -0.68 if heroic_proportions else -0.55, 0), 0.105 if heroic_proportions else 0.115, 0.5 if heroic_proportions else 0.43, skin_color, "skin")
	_sphere(pivot, "Hand", Vector3(0, -0.99 if heroic_proportions else -0.82, 0), Vector3(0.125, 0.16, 0.12) if heroic_proportions else Vector3(0.14, 0.17, 0.13), skin_color, "skin")
	if has_armguard and side > 0:
		var guard_y := -0.68 if heroic_proportions else -0.51
		_tapered(pivot, "Armguard", Vector3(0, guard_y, 0.08), 0.13, 0.17, 0.46 if heroic_proportions else 0.42, 0.72, boot_color.lightened(0.12), "leather")
		_box(pivot, "ArmguardSeam", Vector3(0, guard_y, 0.22), Vector3(0.035, 0.3, 0.025), accent_color, "energy")
		if heroic_proportions:
			_sphere(pivot, "CloudBadge", Vector3(0, guard_y + 0.08, 0.245), Vector3(0.105, 0.075, 0.018), Color(0.62, 0.68, 0.69), "metal", Vector3.ZERO, 12, 6)
			_sphere(pivot, "CloudBadgeStone", Vector3(0, guard_y - 0.085, 0.248), Vector3(0.07, 0.06, 0.02), accent_color, "energy", Vector3.ZERO, 12, 6)
	return pivot


func _leg_pivot(node_name: String, location: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = location
	add_child(pivot)
	_capsule(pivot, "Trouser", Vector3(0, -0.38 if heroic_proportions else -0.31, 0), 0.135 if heroic_proportions else 0.145, 0.78 if heroic_proportions else 0.6, trouser_color, "cloth")
	_capsule(pivot, "Boot", Vector3(0, -0.88 if heroic_proportions else -0.72, 0.075), 0.145 if heroic_proportions else 0.155, 0.54 if heroic_proportions else 0.43, boot_color, "leather")
	_sphere(
		pivot,
		"BootToe",
		Vector3(0, -1.08 if heroic_proportions else -0.86, 0.18),
		Vector3(0.17, 0.12, 0.26) if heroic_proportions else Vector3(0.18, 0.12, 0.25),
		boot_color,
		"leather",
		Vector3(-0.08, 0, 0),
		16,
		8
	)
	return pivot


func _build_wing(node_name: String, side: float) -> void:
	var wing := Node3D.new()
	wing.name = node_name
	wing.position = Vector3(side * 0.38, 0.05, 0)
	wing.rotation.z = side * 0.28
	wing_root.add_child(wing)
	for index in range(6):
		var feather_length := 1.28 - float(index) * 0.12
		var sweep := side * (0.04 + float(index) * 0.075)
		var location := Vector3(
			side * (0.17 + index * 0.155),
			-0.12 - index * 0.105,
			-float(index) * 0.012
		)
		var feather := _feather(
			wing,
			"Feather_%02d" % index,
			location,
			0.27 - float(index) * 0.012,
			feather_length,
			Color(0.76, 0.83, 0.88),
			Color(0.94, 0.97, 1.0)
		)
		feather.rotation.z = sweep
		_box(
			wing,
			"EnergyShaft_%02d" % index,
			location + Vector3(0, feather_length * 0.02, 0.026),
			Vector3(0.022, feather_length * 0.64, 0.018),
			accent_color,
			"energy",
			Vector3(0, 0, sweep)
		)


func _feather(
	parent: Node3D,
	node_name: String,
	location: Vector3,
	width: float,
	length: float,
	base_color: Color,
	highlight_color: Color
) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [
		Vector3(0, length * 0.5, 0),
		Vector3(-width * 0.48, length * 0.18, 0),
		Vector3(-width * 0.38, -length * 0.24, 0),
		Vector3(0, -length * 0.5, 0),
		Vector3(width * 0.38, -length * 0.24, 0),
		Vector3(width * 0.48, length * 0.18, 0),
	]
	var colors := [
		highlight_color,
		base_color.lightened(0.06),
		base_color.darkened(0.07),
		base_color.darkened(0.14),
		base_color.darkened(0.04),
		highlight_color.darkened(0.03),
	]
	var front_triangles := [[0, 1, 5], [1, 2, 5], [2, 4, 5], [2, 3, 4]]
	for triangle in front_triangles:
		for point_index in triangle:
			surface.set_normal(Vector3(0, 0, 1))
			surface.set_color(colors[point_index])
			surface.add_vertex(points[point_index])
	for triangle in front_triangles:
		for reverse_index in range(2, -1, -1):
			var point_index: int = triangle[reverse_index]
			surface.set_normal(Vector3(0, 0, -1))
			surface.set_color(colors[point_index].darkened(0.035))
			surface.add_vertex(points[point_index] + Vector3(0, 0, -0.003))
	var feather_material := _material(base_color.lightened(0.08), "metal")
	feather_material.vertex_color_use_as_albedo = true
	# Vertex shading supplies the feather gradient; unshaded rendering keeps the
	# back-facing flight silhouette silver in both sunny Glade and the palace.
	feather_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(feather_material)
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.mesh = surface.commit()
	parent.add_child(instance)
	return instance


func _box(
	parent: Node3D,
	node_name: String,
	location: Vector3,
	size: Vector3,
	color: Color,
	surface := "matte",
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.rotation = rotation_value
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _sphere(
	parent: Node3D,
	node_name: String,
	location: Vector3,
	size: Vector3,
	color: Color,
	surface := "matte",
	rotation_value := Vector3.ZERO,
	segments := 18,
	ring_count := 9
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.rotation = rotation_value
	instance.scale = size
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = segments
	mesh.rings = ring_count
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _capsule(
	parent: Node3D,
	node_name: String,
	location: Vector3,
	radius: float,
	height: float,
	color: Color,
	surface := "matte",
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.rotation = rotation_value
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.05)
	mesh.radial_segments = 16
	mesh.rings = 8
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _tapered(
	parent: Node3D,
	node_name: String,
	location: Vector3,
	top_radius: float,
	bottom_radius: float,
	height: float,
	depth_scale: float,
	color: Color,
	surface := "matte",
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.position = location
	instance.rotation = rotation_value
	instance.scale.z = depth_scale
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 14
	instance.mesh = mesh
	instance.material_override = _material(color, surface)
	parent.add_child(instance)
	return instance


func _material(color: Color, surface: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	match surface:
		"skin":
			material.roughness = 0.56
			material.metallic = 0.0
		"hair":
			material.roughness = 0.48
			material.metallic = 0.04
		"cloth":
			material.roughness = 0.72
			material.metallic = 0.0
		"leather":
			material.roughness = 0.58
			material.metallic = 0.02
		"metal":
			material.roughness = 0.27
			material.metallic = 0.72
		"energy":
			material.roughness = 0.18
			material.metallic = 0.25
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = 1.05
		"eye":
			material.roughness = 0.16
			material.metallic = 0.08
		_:
			material.roughness = 0.78
	materials.append(material)
	original_colors.append(color)
	return material
