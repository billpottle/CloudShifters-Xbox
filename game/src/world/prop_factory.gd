class_name PropFactory
extends RefCounted

const GRASS_TEXTURE := "res://assets/textures/glade_grass.png"
const STONE_TEXTURE := "res://assets/textures/castle_stone.png"
const WOOD_TEXTURE := "res://assets/textures/dark_timber.png"
const SAND_TEXTURE := "res://assets/textures/tiberius_sand.png"

var _materials: Dictionary = {}


func material(
	key: String,
	color: Color = Color.WHITE,
	texture_path: String = "",
	uv_scale := 0.3,
	emission := Color.BLACK
) -> StandardMaterial3D:
	var cache_key := "%s:%s:%s:%s" % [key, color, texture_path, emission]
	if _materials.has(cache_key):
		return _materials[cache_key]
	var result := StandardMaterial3D.new()
	result.resource_name = key
	result.albedo_color = color
	result.roughness = 0.84
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		result.albedo_texture = load(texture_path)
		result.uv1_triplanar = true
		result.uv1_world_triplanar = true
		result.uv1_scale = Vector3.ONE * uv_scale
	if emission != Color.BLACK:
		result.emission_enabled = true
		result.emission = emission
		result.emission_energy_multiplier = 1.7
	_materials[cache_key] = result
	return result


func create_from_source(
	parent: Node3D,
	prop_name: String,
	source_url: String,
	kind: String,
	position_value: Vector3,
	uniform_scale := 1.0
) -> Node3D:
	var url := source_url.to_lower()
	var scale_value := clampf(uniform_scale, 0.45, 2.4)
	if kind == "CHAR":
		return create_figure(parent, prop_name, position_value, scale_value)
	if "house" in url:
		return create_house(parent, prop_name, position_value, maxf(scale_value, 0.7))
	if "door" in url or "portcullis" in url or "gate" in url:
		return create_door(parent, prop_name, position_value, scale_value)
	if "window" in url or "dormer" in url:
		return create_window(parent, prop_name, position_value, scale_value)
	if "chimney" in url or "pillar" in url or "column" in url:
		return create_pillar(parent, prop_name, position_value, scale_value)
	if "fence" in url or "wall" in url or "railing" in url or "metal_bar" in url:
		return create_fence(parent, prop_name, position_value, scale_value)
	if "beam" in url:
		return create_beam(parent, prop_name, position_value, scale_value)
	if "lamp" in url or "light_prop" in url:
		return create_lamp(parent, prop_name, position_value, scale_value)
	if "sign" in url:
		return create_sign(parent, prop_name, position_value, scale_value)
	if "tree" in url or "trunk" in url or "broadleaf" in url:
		return create_tree(parent, prop_name, position_value, scale_value)
	if "flower" in url or "/plant" in url or "grasses" in url or "shore" in url:
		return create_flower(parent, prop_name, position_value, scale_value)
	if "shroom" in url or "mushroom" in url or "glow_stalk" in url:
		return create_mushroom(parent, prop_name, position_value, scale_value)
	if "/rock/" in url or "stone_loose" in url or "rootrock" in url or "peak_" in url:
		return create_rock(parent, prop_name, position_value, scale_value)
	if "crate" in url:
		return create_crate(parent, prop_name, position_value, scale_value)
	if "barrel" in url:
		return create_barrel(parent, prop_name, position_value, scale_value)
	if "banner" in url:
		return create_banner(parent, prop_name, position_value, scale_value)
	if "apple" in url:
		return create_apple(parent, prop_name, position_value, scale_value)
	if "cloud" in url:
		return create_cloud(parent, prop_name, position_value, scale_value)
	if "arch" in url or "balcony" in url or "floor_square" in url or "stairs" in url:
		return create_dungeon_piece(parent, prop_name, position_value, scale_value)
	return create_relic(parent, prop_name, position_value, scale_value)


func create_house(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var plaster := material("house_plaster", Color(0.82, 0.72, 0.54))
	var timber := material("timber", Color(0.78, 0.68, 0.58), WOOD_TEXTURE, 0.42)
	var stone := material("roof_stone", Color(0.72, 0.8, 0.9), STONE_TEXTURE, 0.34)
	_box(root, Vector3(0, 2.0, 0), Vector3(6.8, 4.0, 5.6), plaster)
	_box(root, Vector3(-1.9, 4.1, 0), Vector3(4.1, 0.42, 6.2), stone, Vector3(0, 0, -0.52))
	_box(root, Vector3(1.9, 4.1, 0), Vector3(4.1, 0.42, 6.2), stone, Vector3(0, 0, 0.52))
	for x in [-3.1, 0.0, 3.1]:
		_box(root, Vector3(x, 2.05, 2.86), Vector3(0.28, 4.1, 0.28), timber)
	for y in [0.2, 3.85]:
		_box(root, Vector3(0, y, 2.86), Vector3(6.4, 0.25, 0.25), timber)
	_add_door_parts(root, Vector3(0, 1.25, 2.91), 1.0)
	_add_window_parts(root, Vector3(-2.05, 2.15, 2.91), 0.8)
	_add_window_parts(root, Vector3(2.05, 2.15, 2.91), 0.8)
	_cylinder(root, Vector3(2.25, 5.05, -0.7), 0.42, 0.5, 2.2, stone, 7)
	_collision_box(root, Vector3(0, 2.0, 0), Vector3(6.8, 4.0, 5.6))
	return root


func create_school_wing(
	parent: Node3D,
	prop_name: String,
	position_value: Vector3,
	facing_center: float
) -> Node3D:
	var root := _root(parent, prop_name, position_value, 1.0, true)
	var stone := material("academy_stone", Color(0.58, 0.66, 0.76), STONE_TEXTURE, 0.2)
	var plaster := material("academy_plaster", Color(0.74, 0.75, 0.68))
	var timber := material("academy_timber", Color(0.25, 0.18, 0.15), WOOD_TEXTURE, 0.5)
	var roof := material("academy_roof", Color(0.22, 0.31, 0.42), STONE_TEXTURE, 0.31)
	_box(root, Vector3(0, 0.35, 0), Vector3(15.0, 0.7, 43.0), stone)
	_box(root, Vector3(0, 3.7, 0), Vector3(13.5, 6.7, 41.0), plaster)
	_box(root, Vector3(-4.0, 7.55, 0), Vector3(8.7, 0.58, 43.0), roof, Vector3(0, 0, -0.52))
	_box(root, Vector3(4.0, 7.55, 0), Vector3(8.7, 0.58, 43.0), roof, Vector3(0, 0, 0.52))
	for z in [-17.5, -8.8, 0.0, 8.8, 17.5]:
		_box(root, Vector3(facing_center * 6.85, 3.7, z), Vector3(0.35, 7.2, 0.5), timber)
		var window_root := Node3D.new()
		window_root.position = Vector3(facing_center * 6.92, 3.8, z + 3.2)
		window_root.rotation.y = facing_center * PI * 0.5
		root.add_child(window_root)
		_add_window_parts(window_root, Vector3.ZERO, 1.15)
	for z in [-19.5, 19.5]:
		_box(root, Vector3(0, 3.5, z), Vector3(15.2, 7.4, 0.7), stone)
	_collision_box(root, Vector3(0, 3.7, 0), Vector3(13.5, 7.4, 41.0))
	return root


func create_school_tower(
	parent: Node3D,
	prop_name: String,
	position_value: Vector3,
	scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var stone := material("academy_tower_stone", Color(0.56, 0.64, 0.75), STONE_TEXTURE, 0.22)
	var inset := material("academy_tower_inset", Color(0.72, 0.72, 0.66))
	var roof := material("academy_tower_roof", Color(0.16, 0.29, 0.38), STONE_TEXTURE, 0.3)
	var glow := material("academy_window_glow", Color(0.17, 0.68, 0.78), "", 0.3, Color(0.02, 0.24, 0.34))
	_box(root, Vector3(0, 0.4, 0), Vector3(17.0, 0.8, 14.5), stone)
	_box(root, Vector3(0, 7.2, 0), Vector3(15.2, 13.6, 12.8), stone)
	_box(root, Vector3(0, 7.4, 6.5), Vector3(11.2, 10.7, 0.45), inset)
	_add_door_parts(root, Vector3(0, 2.0, 6.82), 1.45)
	for x in [-4.0, 4.0]:
		_box(root, Vector3(x, 8.2, 6.82), Vector3(2.0, 3.2, 0.18), glow)
		_box(root, Vector3(x, 8.2, 6.95), Vector3(0.18, 3.6, 0.28), stone)
		_box(root, Vector3(x, 8.2, 6.95), Vector3(2.35, 0.18, 0.28), stone)
	_cylinder(root, Vector3(0, 16.5, 0), 0.0, 9.3, 6.2, roof, 4, Vector3(0, PI * 0.25, 0))
	_cylinder(root, Vector3(0, 20.1, 0), 0.05, 0.1, 2.4, stone, 6)
	_sphere(root, Vector3(0, 21.5, 0), Vector3.ONE * 0.26, glow)
	_collision_box(root, Vector3(0, 7.2, 0), Vector3(15.2, 14.4, 12.8))
	return root


func create_tree(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var bark := material("bark", Color(0.66, 0.48, 0.32), WOOD_TEXTURE, 0.6)
	var leaves := material("leaves", Color(0.16, 0.42, 0.1), GRASS_TEXTURE, 0.72)
	_cylinder(root, Vector3(0, 2.15, 0), 0.42, 0.66, 4.3, bark, 7)
	_cylinder(root, Vector3(-0.7, 3.65, 0), 0.18, 0.3, 2.4, bark, 6, Vector3(0, 0, -0.62))
	_cylinder(root, Vector3(0.85, 3.45, 0.25), 0.16, 0.28, 2.2, bark, 6, Vector3(0.38, 0, 0.72))
	_sphere(root, Vector3(0, 5.15, 0), Vector3(2.3, 1.65, 2.1), leaves)
	_sphere(root, Vector3(-1.45, 4.75, 0.1), Vector3(1.4, 1.25, 1.5), leaves)
	_sphere(root, Vector3(1.45, 4.7, 0.2), Vector3(1.55, 1.2, 1.35), leaves)
	_collision_cylinder(root, Vector3(0, 2.1, 0), 0.72, 4.2)
	return root


func create_rock(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var stone := material("granite", Color(0.72, 0.76, 0.82), STONE_TEXTURE, 0.55)
	_sphere(root, Vector3(0, 0.65, 0), Vector3(1.25, 0.75, 1.0), stone, Vector3(0.1, 0.35, -0.12))
	_sphere(root, Vector3(0.62, 0.42, -0.35), Vector3(0.62, 0.48, 0.72), stone)
	_collision_box(root, Vector3(0, 0.55, 0), Vector3(2.25, 1.1, 1.8))
	return root


func create_mushroom(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	var stem := material("mushroom_stem", Color(0.86, 0.76, 0.56))
	var cap := material("mushroom_cap", Color(0.52, 0.16, 0.62), "", 0.3, Color(0.18, 0.02, 0.24))
	_cylinder(root, Vector3(0, 0.55, 0), 0.15, 0.28, 1.1, stem, 7)
	_sphere(root, Vector3(0, 1.18, 0), Vector3(0.75, 0.28, 0.75), cap)
	for angle in [0.0, 2.1, 4.2]:
		_sphere(root, Vector3(cos(angle) * 0.38, 1.34, sin(angle) * 0.38), Vector3.ONE * 0.07, stem)
	return root


func create_flower(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	var green := material("flower_stem", Color(0.2, 0.56, 0.18))
	var petal := material("flower_petal", Color(0.96, 0.32, 0.52))
	var center := material("flower_center", Color(1.0, 0.72, 0.1), "", 0.3, Color(0.28, 0.12, 0.0))
	_cylinder(root, Vector3(0, 0.4, 0), 0.035, 0.055, 0.8, green, 6)
	for angle in [0.0, 1.256, 2.512, 3.768, 5.024]:
		_sphere(root, Vector3(cos(angle) * 0.18, 0.84, sin(angle) * 0.18), Vector3(0.16, 0.06, 0.11), petal)
	_sphere(root, Vector3(0, 0.85, 0), Vector3.ONE * 0.1, center)
	return root


func create_beam(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	_box(root, Vector3(0, 0.22, 0), Vector3(0.5, 0.44, 4.6), material("beam", Color(0.72, 0.62, 0.52), WOOD_TEXTURE, 0.6))
	_collision_box(root, Vector3(0, 0.22, 0), Vector3(0.5, 0.44, 4.6))
	return root


func create_door(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	_add_door_parts(root, Vector3(0, 1.25, 0), 1.0)
	_collision_box(root, Vector3(0, 1.25, 0), Vector3(1.6, 2.5, 0.35))
	return root


func create_window(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	_add_window_parts(root, Vector3.ZERO, 1.0)
	return root


func create_pillar(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var stone := material("pillar_stone", Color(0.68, 0.72, 0.8), STONE_TEXTURE, 0.45)
	_cylinder(root, Vector3(0, 1.9, 0), 0.48, 0.62, 3.8, stone, 8)
	_box(root, Vector3(0, 0.18, 0), Vector3(1.4, 0.36, 1.4), stone)
	_box(root, Vector3(0, 3.82, 0), Vector3(1.4, 0.36, 1.4), stone)
	_collision_cylinder(root, Vector3(0, 1.9, 0), 0.68, 3.8)
	return root


func create_fence(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var timber := material("fence_timber", Color(0.68, 0.58, 0.48), WOOD_TEXTURE, 0.55)
	for x in [-2.2, 0.0, 2.2]:
		_box(root, Vector3(x, 1.0, 0), Vector3(0.28, 2.0, 0.3), timber)
	for y in [0.65, 1.35]:
		_box(root, Vector3(0, y, 0), Vector3(4.8, 0.25, 0.25), timber)
	_collision_box(root, Vector3(0, 1.0, 0), Vector3(4.8, 2.0, 0.35))
	return root


func create_lamp(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	var metal := material("lamp_metal", Color(0.12, 0.16, 0.18))
	var glow := material("lamp_glow", Color(1.0, 0.65, 0.2), "", 0.3, Color(1.0, 0.28, 0.04))
	_cylinder(root, Vector3(0, 1.6, 0), 0.08, 0.11, 3.2, metal, 7)
	_box(root, Vector3(0.38, 3.05, 0), Vector3(0.85, 0.09, 0.09), metal)
	_sphere(root, Vector3(0.75, 2.72, 0), Vector3(0.26, 0.38, 0.26), glow)
	var light := OmniLight3D.new()
	light.position = Vector3(0.75, 2.72, 0)
	light.light_color = Color(1.0, 0.52, 0.2)
	light.light_energy = 1.7
	light.omni_range = 7.0
	root.add_child(light)
	return root


func create_sign(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var timber := material("sign_timber", Color(0.82, 0.72, 0.58), WOOD_TEXTURE, 0.5)
	_cylinder(root, Vector3(0, 0.8, 0), 0.1, 0.13, 1.6, timber, 6)
	_box(root, Vector3(0, 1.65, 0), Vector3(2.2, 0.8, 0.22), timber)
	_collision_box(root, Vector3(0, 1.25, 0), Vector3(2.2, 2.5, 0.3))
	return root


func create_crate(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var timber := material("crate", Color(0.78, 0.62, 0.44), WOOD_TEXTURE, 0.75)
	_box(root, Vector3(0, 0.55, 0), Vector3(1.1, 1.1, 1.1), timber)
	for angle in [-0.72, 0.72]:
		_box(root, Vector3(0, 0.55, 0.57), Vector3(0.14, 1.35, 0.08), timber, Vector3(0, 0, angle))
	_collision_box(root, Vector3(0, 0.55, 0), Vector3(1.1, 1.1, 1.1))
	return root


func create_barrel(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var timber := material("barrel", Color(0.66, 0.46, 0.28), WOOD_TEXTURE, 0.7)
	var metal := material("barrel_ring", Color(0.14, 0.16, 0.18))
	_cylinder(root, Vector3(0, 0.72, 0), 0.52, 0.62, 1.44, timber, 10)
	for y in [0.22, 0.72, 1.22]:
		_torus(root, Vector3(0, y, 0), 0.47, 0.6, metal)
	_collision_cylinder(root, Vector3(0, 0.72, 0), 0.62, 1.44)
	return root


func create_apple(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	_sphere(root, Vector3(0, 0.24, 0), Vector3(0.28, 0.25, 0.28), material("apple", Color(0.82, 0.08, 0.05)))
	_cylinder(root, Vector3(0, 0.5, 0), 0.025, 0.035, 0.25, material("apple_stem", Color(0.22, 0.1, 0.04)), 5)
	return root


func create_cloud(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var cloud := material("cloud", Color(0.82, 0.9, 1.0), "", 0.3, Color(0.08, 0.14, 0.22))
	_sphere(root, Vector3(0, 0.25, 0), Vector3(1.55, 0.55, 1.15), cloud)
	_sphere(root, Vector3(-1.15, 0.18, 0.1), Vector3(0.95, 0.42, 0.82), cloud)
	_sphere(root, Vector3(1.12, 0.2, -0.08), Vector3(0.9, 0.44, 0.8), cloud)
	_sphere(root, Vector3(0.1, 0.55, 0.05), Vector3(0.88, 0.55, 0.78), cloud)
	_collision_box(root, Vector3(0, 0.18, 0), Vector3(3.8, 0.55, 2.4))
	return root


func create_throne(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var stone := material("throne_stone", Color(0.26, 0.18, 0.3), STONE_TEXTURE, 0.45)
	var red := material("throne_red", Color(0.48, 0.03, 0.05), "", 0.3, Color(0.18, 0.01, 0.02))
	_box(root, Vector3(0, 2.6, 0.45), Vector3(3.8, 5.2, 0.8), stone)
	_box(root, Vector3(0, 1.0, -0.35), Vector3(3.0, 0.65, 2.2), red)
	for x in [-1.65, 1.65]:
		_box(root, Vector3(x, 1.75, -0.25), Vector3(0.55, 2.3, 2.0), stone)
		_cylinder(root, Vector3(x, 5.35, 0.45), 0.03, 0.34, 1.45, stone, 7)
	_collision_box(root, Vector3(0, 2.5, 0.35), Vector3(4.2, 5.0, 1.4))
	return root


func create_brazier(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var metal := material("brazier_metal", Color(0.1, 0.08, 0.14))
	var flame := material("brazier_flame", Color(1.0, 0.35, 0.04), "", 0.3, Color(1.0, 0.08, 0.01))
	_cylinder(root, Vector3(0, 0.9, 0), 0.18, 0.35, 1.8, metal, 8)
	_sphere(root, Vector3(0, 1.85, 0), Vector3(0.8, 0.24, 0.8), metal)
	_sphere(root, Vector3(-0.18, 2.25, 0), Vector3(0.28, 0.65, 0.28), flame, Vector3(0, 0, -0.2))
	_sphere(root, Vector3(0.22, 2.18, 0.08), Vector3(0.22, 0.52, 0.22), flame, Vector3(0, 0, 0.22))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.2, 0)
	light.light_color = Color(1.0, 0.24, 0.05)
	light.light_energy = 2.5
	light.omni_range = 10.0
	root.add_child(light)
	_collision_cylinder(root, Vector3(0, 0.9, 0), 0.42, 1.8)
	return root


func create_palace_tower(
	parent: Node3D,
	prop_name: String,
	position_value: Vector3,
	scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var stone := material("palace_tower_stone", Color(0.3, 0.24, 0.39), STONE_TEXTURE, 0.34)
	var trim := material("palace_tower_trim", Color(0.12, 0.075, 0.18), STONE_TEXTURE, 0.4)
	var roof := material("palace_tower_roof", Color(0.18, 0.035, 0.26), "", 0.3, Color(0.08, 0.01, 0.14))
	var eye_glow := material("palace_tower_glow", Color(0.92, 0.2, 0.54), "", 0.3, Color(0.52, 0.02, 0.18))
	_cylinder(root, Vector3(0, 8.6, 0), 4.9, 5.7, 17.2, stone, 10)
	_cylinder(root, Vector3(0, 1.2, 0), 5.8, 6.3, 2.4, trim, 10)
	_cylinder(root, Vector3(0, 16.7, 0), 5.55, 5.2, 1.1, trim, 10)
	_cylinder(root, Vector3(0, 21.0, 0), 0.0, 7.4, 7.8, roof, 8, Vector3(0, PI * 0.125, 0))
	for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
		_sphere(
			root,
			Vector3(sin(angle) * 5.05, 10.5, cos(angle) * 5.05),
			Vector3(0.52, 1.05, 0.18),
			eye_glow,
			Vector3(0, angle, 0)
		)
	_collision_cylinder(root, Vector3(0, 8.6, 0), 5.8, 17.2)
	return root


func create_banner(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	var pole := material("banner_pole", Color(0.12, 0.09, 0.16))
	var cloth := material("banner_cloth", Color(0.46, 0.02, 0.08), "", 0.3, Color(0.1, 0.0, 0.02))
	_cylinder(root, Vector3(0, 2.8, 0), 0.07, 0.09, 5.6, pole, 7)
	_box(root, Vector3(1.0, 3.8, 0), Vector3(1.9, 2.5, 0.12), cloth)
	_sphere(root, Vector3(1.0, 4.0, -0.08), Vector3(0.38, 0.38, 0.08), material("banner_crest", Color(0.94, 0.56, 0.08)))
	return root


func create_dungeon_piece(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var stone := material("dungeon_stone", Color(0.54, 0.58, 0.66), STONE_TEXTURE, 0.42)
	_box(root, Vector3(0, 0.25, 0), Vector3(3.5, 0.5, 3.5), stone)
	for x in [-1.45, 1.45]:
		_cylinder(root, Vector3(x, 1.65, 0), 0.3, 0.42, 3.3, stone, 7)
	_box(root, Vector3(0, 3.1, 0), Vector3(3.5, 0.55, 0.7), stone)
	_collision_box(root, Vector3(0, 0.25, 0), Vector3(3.5, 0.5, 3.5))
	return root


func create_figure(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	var cloth := material("figure_cloth", Color(0.5, 0.18, 0.66))
	var skin := material("figure_skin", Color(0.68, 0.48, 0.34))
	_box(root, Vector3(0, 1.25, 0), Vector3(0.72, 1.05, 0.4), cloth)
	_sphere(root, Vector3(0, 2.0, 0), Vector3(0.38, 0.44, 0.36), skin)
	for x in [-0.52, 0.52]:
		_cylinder(root, Vector3(x, 1.25, 0), 0.1, 0.13, 1.05, skin, 6, Vector3(0, 0, x * 0.42))
	for x in [-0.22, 0.22]:
		_cylinder(root, Vector3(x, 0.48, 0), 0.12, 0.15, 0.95, cloth, 6)
	return root


func create_relic(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, false)
	var dark := material("relic_dark", Color(0.18, 0.12, 0.26))
	var glow := material("relic_glow", Color(0.44, 0.24, 0.72), "", 0.3, Color(0.18, 0.05, 0.4))
	_box(root, Vector3(0, 0.28, 0), Vector3(0.65, 0.56, 0.65), dark, Vector3(0.2, 0.42, 0.1))
	_sphere(root, Vector3(0, 0.74, 0), Vector3.ONE * 0.24, glow)
	return root


func _add_door_parts(parent: Node3D, center: Vector3, scale_value: float) -> void:
	var timber := material("door", Color(0.76, 0.66, 0.58), WOOD_TEXTURE, 0.58)
	var metal := material("door_metal", Color(0.16, 0.2, 0.24))
	_box(parent, center, Vector3(1.6, 2.5, 0.28) * scale_value, timber)
	_box(parent, center + Vector3(0, 1.32, 0), Vector3(2.0, 0.18, 0.4) * scale_value, metal)
	for x in [-0.78, 0.78]:
		_box(parent, center + Vector3(x, 0, 0), Vector3(0.18, 2.8, 0.4) * scale_value, metal)
	_sphere(parent, center + Vector3(0.52, 0, 0.2), Vector3.ONE * 0.1 * scale_value, metal)


func _add_window_parts(parent: Node3D, center: Vector3, scale_value: float) -> void:
	var frame := material("window_frame", Color(0.72, 0.62, 0.52), WOOD_TEXTURE, 0.7)
	var glass := material("window_glass", Color(0.16, 0.58, 0.76), "", 0.3, Color(0.04, 0.18, 0.34))
	_box(parent, center, Vector3(1.25, 1.2, 0.12) * scale_value, glass)
	_box(parent, center, Vector3(0.12, 1.4, 0.2) * scale_value, frame)
	_box(parent, center, Vector3(1.45, 0.12, 0.2) * scale_value, frame)


func _root(
	parent: Node3D,
	root_name: String,
	position_value: Vector3,
	scale_value: float,
	static_body: bool
) -> Node3D:
	var root: Node3D = StaticBody3D.new() if static_body else Node3D.new()
	root.name = root_name
	root.position = position_value
	root.scale = Vector3.ONE * scale_value
	parent.add_child(root)
	return root


func _box(
	parent: Node3D,
	position_value: Vector3,
	size: Vector3,
	material_value: Material,
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position_value
	instance.rotation = rotation_value
	instance.material_override = material_value
	parent.add_child(instance)
	return instance


func _cylinder(
	parent: Node3D,
	position_value: Vector3,
	top_radius: float,
	bottom_radius: float,
	height: float,
	material_value: Material,
	segments: int,
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	instance.mesh = mesh
	instance.position = position_value
	instance.rotation = rotation_value
	instance.material_override = material_value
	parent.add_child(instance)
	return instance


func _sphere(
	parent: Node3D,
	position_value: Vector3,
	scale_value: Vector3,
	material_value: Material,
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 5
	instance.mesh = mesh
	instance.position = position_value
	instance.scale = scale_value * 2.0
	instance.rotation = rotation_value
	instance.material_override = material_value
	parent.add_child(instance)
	return instance


func _torus(
	parent: Node3D,
	position_value: Vector3,
	inner_radius: float,
	outer_radius: float,
	material_value: Material
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 12
	mesh.ring_segments = 6
	instance.mesh = mesh
	instance.position = position_value
	instance.material_override = material_value
	parent.add_child(instance)
	return instance


func _collision_box(parent: Node3D, position_value: Vector3, size: Vector3) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = position_value
	parent.add_child(collision)


func _collision_cylinder(
	parent: Node3D, position_value: Vector3, radius: float, height: float
) -> void:
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	collision.position = position_value
	parent.add_child(collision)
