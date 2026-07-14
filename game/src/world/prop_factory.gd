class_name PropFactory
extends RefCounted

const GRASS_TEXTURE := "res://assets/textures/glade_grass.png"
const STONE_TEXTURE := "res://assets/textures/castle_stone.png"
const WOOD_TEXTURE := "res://assets/textures/dark_timber.png"
const SAND_TEXTURE := "res://assets/textures/tiberius_sand.png"
const SMALL_PROP_VISIBILITY_RANGE := 82.0
const TREE_VISIBILITY_RANGE := 125.0
const DEFAULT_PROP_VISIBILITY_RANGE := 165.0
const LARGE_PROP_VISIBILITY_RANGE := 285.0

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
	result.roughness = 0.78
	if "metal" in key or "ring" in key or "trim" in key or "buckle" in key:
		result.metallic = 0.72
		result.roughness = 0.3
	elif "glass" in key or "glow" in key:
		result.metallic = 0.12
		result.roughness = 0.16
	elif "stone" in key or "granite" in key or "roof" in key:
		result.metallic = 0.04
		result.roughness = 0.68
	elif "wood" in key or "timber" in key or "bark" in key or "door" in key:
		result.metallic = 0.0
		result.roughness = 0.62
	elif "cloth" in key or "banner" in key:
		result.metallic = 0.0
		result.roughness = 0.7
	if not texture_path.is_empty() and ResourceLoader.exists(texture_path):
		result.albedo_texture = load(texture_path)
		result.uv1_triplanar = true
		result.uv1_world_triplanar = true
		result.uv1_scale = Vector3.ONE * uv_scale
		result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var normal_path := "%s_normal.png" % texture_path.get_basename()
		if ResourceLoader.exists(normal_path):
			result.normal_enabled = true
			result.normal_texture = load(normal_path)
			result.normal_scale = _normal_strength(texture_path)
	if emission != Color.BLACK:
		result.emission_enabled = true
		result.emission = emission
		result.emission_energy_multiplier = 2.1
	_materials[cache_key] = result
	return result


func _normal_strength(texture_path: String) -> float:
	if "castle_stone" in texture_path:
		return 0.78
	if "dark_timber" in texture_path:
		return 0.62
	if "glade_path" in texture_path:
		return 0.7
	if "glade_grass" in texture_path:
		return 0.42
	return 0.5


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
	var foundation := material("house_foundation", Color(0.38, 0.43, 0.48), STONE_TEXTURE, 0.3)
	_box(root, Vector3(0, 0.28, 0), Vector3(7.2, 0.56, 6.0), foundation)
	_box(root, Vector3(0, 2.0, 0), Vector3(6.8, 4.0, 5.6), plaster)
	_prism(root, Vector3(0, 4.85, 0), Vector3(7.8, 2.25, 6.5), stone)
	for x in [-3.38, 3.38]:
		_cylinder(root, Vector3(x, 2.08, 2.82), 0.11, 0.15, 4.15, timber, 8)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(side * 1.86, 4.32, 2.92), Vector3(4.25, 0.22, 0.24), timber, Vector3(0, 0, side * 0.5))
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
	_prism(root, Vector3(0, 8.15, 0), Vector3(15.6, 3.1, 43.8), roof)
	for z in [-20.45, 20.45]:
		for side in [-1.0, 1.0]:
			_box(root, Vector3(side * 3.75, 7.78, z), Vector3(8.1, 0.25, 0.26), timber, Vector3(0, 0, side * 0.39))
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
	root.add_to_group("detailed_tree")
	var bark := material("glade_bark", Color(0.29, 0.15, 0.065), WOOD_TEXTURE, 0.52)
	var bark_light := material("glade_bark_light", Color(0.46, 0.25, 0.09), WOOD_TEXTURE, 0.5)
	var bark_shadow := material("glade_bark_shadow", Color(0.105, 0.045, 0.018), WOOD_TEXTURE, 0.44)
	var leaves := material("glade_leaves", Color(0.075, 0.3, 0.055), GRASS_TEXTURE, 0.6)
	var leaf_light := material("glade_leaf_light", Color(0.15, 0.46, 0.085), GRASS_TEXTURE, 0.58)
	var leaf_shadow := material("glade_leaf_shadow", Color(0.025, 0.145, 0.038), GRASS_TEXTURE, 0.62)
	_cylinder(root, Vector3(0, 2.35, 0), 0.5, 0.86, 4.7, bark, 14, Vector3(0.035, 0, -0.04))
	for groove in [
		[Vector3(0.48, 2.32, 0.17), 0.02],
		[Vector3(-0.35, 2.18, 0.39), -0.055],
		[Vector3(0.08, 2.5, -0.53), 0.04],
	]:
		_cylinder(root, groove[0], 0.02, 0.055, 3.7, bark_shadow, 8, Vector3(0, 0, float(groove[1])))
	_sphere(root, Vector3(0.18, 2.72, 0.47), Vector3(0.2, 0.27, 0.075), bark_shadow, Vector3(-0.12, 0.22, 0))
	_sphere(root, Vector3(0.18, 2.72, 0.505), Vector3(0.09, 0.13, 0.035), bark_light)
	_cylinder(root, Vector3(-0.62, 4.35, 0), 0.2, 0.4, 3.2, bark_light, 11, Vector3(0, 0, -0.56))
	_cylinder(root, Vector3(0.8, 4.15, 0.2), 0.18, 0.36, 3.0, bark, 11, Vector3(0.34, 0, 0.62))
	_cylinder(root, Vector3(0.1, 4.75, -0.62), 0.15, 0.29, 2.45, bark_light, 10, Vector3(-0.58, 0.12, 0.08))
	for root_definition in [
		[Vector3(0.85, 0.28, 0), Vector3(1.55, 0.24, 0.42), Vector3(0, 0, PI * 0.5)],
		[Vector3(-0.72, 0.24, 0.52), Vector3(1.38, 0.2, 0.34), Vector3(PI * 0.5, 0, PI * 0.38)],
		[Vector3(-0.18, 0.22, -0.82), Vector3(1.42, 0.2, 0.32), Vector3(PI * 0.5, 0, 0.1)],
	]:
		var root_position: Vector3 = root_definition[0]
		var root_size: Vector3 = root_definition[1]
		var root_rotation: Vector3 = root_definition[2]
		_cylinder(
			root,
			root_position,
			0.08,
			0.28,
			root_size.x,
			bark,
			9,
			root_rotation
		)
	# Layered, vertically rounded crowns avoid the flat "umbrella" silhouette of
	# the early proxy trees while preserving Project Spark's bold shapes.
	_sphere(root, Vector3(0, 6.25, 0), Vector3(2.55, 1.32, 2.28), leaves, Vector3.ZERO, 24, 12)
	_sphere(root, Vector3(-1.92, 5.98, 0.16), Vector3(1.72, 1.08, 1.58), leaves, Vector3.ZERO, 22, 11)
	_sphere(root, Vector3(1.9, 5.9, -0.18), Vector3(1.75, 1.12, 1.55), leaves, Vector3.ZERO, 22, 11)
	_sphere(root, Vector3(-0.72, 7.1, -0.42), Vector3(1.5, 1.02, 1.4), leaf_light, Vector3.ZERO, 22, 11)
	_sphere(root, Vector3(1.08, 6.92, 0.38), Vector3(1.6, 1.06, 1.34), leaf_light, Vector3.ZERO, 22, 11)
	_sphere(root, Vector3(-2.62, 5.72, -0.48), Vector3(1.05, 0.76, 0.98), leaf_shadow, Vector3.ZERO, 18, 9)
	_sphere(root, Vector3(2.52, 5.68, 0.42), Vector3(1.08, 0.78, 0.94), leaf_shadow, Vector3.ZERO, 18, 9)
	_sphere(root, Vector3(-1.62, 7.18, 0.7), Vector3(0.94, 0.72, 0.88), leaf_light, Vector3.ZERO, 18, 9)
	_sphere(root, Vector3(1.82, 7.05, -0.74), Vector3(0.98, 0.74, 0.84), leaf_light, Vector3.ZERO, 18, 9)
	_sphere(root, Vector3(0.18, 7.48, 0.22), Vector3(1.08, 0.72, 1.0), leaf_light, Vector3.ZERO, 20, 10)
	_collision_cylinder(root, Vector3(0, 2.35, 0), 0.9, 4.7)
	return root


func create_ancient_tree(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	root.add_to_group("world_visual")
	root.add_to_group("ancient_tree")
	root.add_to_group("detailed_tree")
	var bark := material("ancient_bark", Color(0.3, 0.13, 0.038), WOOD_TEXTURE, 0.46)
	var bark_ridge := material("ancient_bark_ridge", Color(0.5, 0.22, 0.06), WOOD_TEXTURE, 0.43)
	var bark_cleft := material("ancient_bark_cleft", Color(0.075, 0.02, 0.008), WOOD_TEXTURE, 0.38)
	var leaves := material("ancient_leaves", Color(0.065, 0.29, 0.05), GRASS_TEXTURE, 0.54)
	var leaf_light := material("ancient_leaf_light", Color(0.16, 0.47, 0.085), GRASS_TEXTURE, 0.52)
	var leaf_deep := material("ancient_leaf_deep", Color(0.018, 0.125, 0.032), GRASS_TEXTURE, 0.6)
	_cylinder(root, Vector3(0, 3.45, 0), 0.86, 1.42, 6.9, bark, 16, Vector3(0.04, 0, -0.08))
	for groove in [
		[Vector3(0.8, 3.35, 0.28), 0.03],
		[Vector3(-0.62, 3.15, 0.62), -0.045],
		[Vector3(0.22, 3.55, -0.94), 0.07],
		[Vector3(-0.94, 3.45, -0.12), -0.02],
	]:
		_cylinder(root, groove[0], 0.025, 0.075, 5.65, bark_cleft, 8, Vector3(0, 0, float(groove[1])))
	_sphere(root, Vector3(-0.3, 4.25, 1.02), Vector3(0.31, 0.4, 0.105), bark_cleft, Vector3(0.08, -0.18, 0))
	_sphere(root, Vector3(-0.3, 4.25, 1.07), Vector3(0.14, 0.19, 0.045), bark_ridge)
	_cylinder(root, Vector3(-1.15, 6.05, 0.08), 0.34, 0.7, 4.7, bark_ridge, 12, Vector3(0, 0, -0.68))
	_cylinder(root, Vector3(1.35, 5.85, -0.1), 0.32, 0.66, 4.5, bark, 12, Vector3(-0.08, 0, 0.7))
	_cylinder(root, Vector3(0.15, 6.65, -1.15), 0.26, 0.52, 3.8, bark_ridge, 10, Vector3(-0.7, 0.2, 0.05))
	_cylinder(root, Vector3(-0.05, 6.45, 1.1), 0.25, 0.5, 3.65, bark, 10, Vector3(0.7, -0.15, -0.04))
	for angle in [0.0, 1.25, 2.5, 3.75, 5.0]:
		var direction := Vector3(cos(angle), 0, sin(angle))
		var root_rotation := Vector3(direction.z * PI * 0.5, angle, -direction.x * PI * 0.5)
		_cylinder(root, direction * 1.05 + Vector3(0, 0.32, 0), 0.1, 0.38, 2.6, bark, 10, root_rotation)
	_sphere(root, Vector3(0, 8.65, 0), Vector3(4.7, 2.15, 4.25), leaves, Vector3.ZERO, 26, 13)
	_sphere(root, Vector3(-3.45, 8.18, 0.3), Vector3(2.95, 1.72, 2.68), leaves, Vector3.ZERO, 24, 12)
	_sphere(root, Vector3(3.38, 8.12, -0.34), Vector3(2.9, 1.68, 2.62), leaves, Vector3.ZERO, 24, 12)
	_sphere(root, Vector3(-1.2, 10.05, -0.78), Vector3(2.5, 1.48, 2.3), leaf_light, Vector3.ZERO, 22, 11)
	_sphere(root, Vector3(1.92, 9.78, 0.7), Vector3(2.55, 1.5, 2.2), leaf_light, Vector3.ZERO, 22, 11)
	_sphere(root, Vector3(-3.18, 9.1, -0.45), Vector3(1.58, 1.02, 1.48), leaf_light, Vector3.ZERO, 20, 10)
	_sphere(root, Vector3(3.28, 9.0, 0.28), Vector3(1.55, 1.0, 1.43), leaf_light, Vector3.ZERO, 20, 10)
	_sphere(root, Vector3(-4.28, 7.55, -0.55), Vector3(1.72, 1.08, 1.58), leaf_deep, Vector3.ZERO, 20, 10)
	_sphere(root, Vector3(4.16, 7.5, 0.5), Vector3(1.68, 1.05, 1.52), leaf_deep, Vector3.ZERO, 20, 10)
	_sphere(root, Vector3(-2.2, 10.15, 1.3), Vector3(1.46, 0.96, 1.4), leaf_light, Vector3.ZERO, 20, 10)
	_sphere(root, Vector3(2.62, 10.0, -1.2), Vector3(1.5, 0.98, 1.35), leaf_light, Vector3.ZERO, 20, 10)
	_collision_cylinder(root, Vector3(0, 3.45, 0), 1.46, 6.9)
	return root


func create_hedge(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var dark := material("hedge_dark", Color(0.035, 0.18, 0.045), GRASS_TEXTURE, 0.62)
	var light := material("hedge_light", Color(0.09, 0.34, 0.07), GRASS_TEXTURE, 0.58)
	_box(root, Vector3(0, 0.75, 0), Vector3(5.2, 1.5, 1.45), dark)
	for index in range(5):
		_sphere(
			root,
			Vector3(-2.05 + float(index) * 1.02, 1.48 + sin(float(index) * 1.7) * 0.08, 0),
			Vector3(0.72, 0.58, 0.82),
			light if index % 2 == 0 else dark
		)
	_collision_box(root, Vector3(0, 0.86, 0), Vector3(5.2, 1.72, 1.45))
	return root


func create_stone_arch(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	root.add_to_group("world_visual")
	root.add_to_group("stone_arch")
	var stone := material("glade_arch_stone", Color(0.28, 0.34, 0.42), STONE_TEXTURE, 0.3)
	var inset := material("glade_arch_inset", Color(0.12, 0.18, 0.24), STONE_TEXTURE, 0.26)
	for x in [-4.55, 4.55]:
		_box(root, Vector3(x, 2.4, 0), Vector3(1.55, 4.8, 2.0), stone)
		_box(root, Vector3(x, 4.85, 0), Vector3(1.9, 0.38, 2.25), inset)
		_collision_box(root, Vector3(x, 2.4, 0), Vector3(1.55, 4.8, 2.0))
	for index in range(9):
		var angle := PI * float(index) / 8.0
		var block_position := Vector3(cos(angle) * 4.55, 4.7 + sin(angle) * 4.55, 0)
		var block_rotation := Vector3(0, 0, angle - PI * 0.5)
		_box(root, block_position, Vector3(1.7, 1.2, 2.0), stone, block_rotation)
		_collision_box(root, block_position, Vector3(1.7, 1.2, 2.0), block_rotation)
	return root


func create_portcullis(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var metal := material("portcullis_metal", Color(0.055, 0.085, 0.11))
	var edge := material("portcullis_edge", Color(0.16, 0.28, 0.34), "", 0.3, Color(0.01, 0.04, 0.06))
	for index in range(7):
		var x := -3.45 + float(index) * 1.15
		_cylinder(root, Vector3(x, 2.2, 0), 0.11, 0.15, 4.4, metal, 6)
		_cylinder(root, Vector3(x, 4.65, 0), 0.0, 0.22, 0.55, edge, 5)
	for y in [1.05, 2.45, 3.85]:
		_box(root, Vector3(0, y, 0), Vector3(7.5, 0.2, 0.25), edge)
	_collision_box(root, Vector3(0, 2.2, 0), Vector3(7.7, 4.5, 0.45))
	return root


func create_fallen_log(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	var bark := material("fallen_bark", Color(0.22, 0.095, 0.035), WOOD_TEXTURE, 0.48)
	var cut := material("fallen_cut", Color(0.54, 0.3, 0.1), WOOD_TEXTURE, 0.42)
	_cylinder(root, Vector3(0, 0.7, 0), 0.62, 0.72, 6.2, bark, 9, Vector3(0, 0, PI * 0.5))
	_cylinder(root, Vector3(-3.12, 0.7, 0), 0.0, 0.58, 0.12, cut, 12, Vector3(0, 0, PI * 0.5))
	for side in [-1.0, 1.0]:
		_cylinder(root, Vector3(side * 1.5, 1.15, 0), 0.08, 0.2, 1.45, bark, 6, Vector3(0, 0, side * 0.72))
	_collision_box(root, Vector3(0, 0.7, 0), Vector3(6.2, 1.35, 1.4))
	return root


func create_rock(
	parent: Node3D, prop_name: String, position_value: Vector3, scale_value := 1.0
) -> Node3D:
	var root := _root(parent, prop_name, position_value, scale_value, true)
	root.add_to_group("detailed_rock")
	var stone := material("granite", Color(0.28, 0.35, 0.42), STONE_TEXTURE, 0.46)
	var stone_light := material("granite_highlight", Color(0.43, 0.5, 0.56), STONE_TEXTURE, 0.42)
	var stone_dark := material("granite_cleft", Color(0.095, 0.13, 0.17), STONE_TEXTURE, 0.38)
	var lichen := material("granite_lichen", Color(0.35, 0.5, 0.16), GRASS_TEXTURE, 0.65)
	_sphere(root, Vector3(0, 0.65, 0), Vector3(1.25, 0.75, 1.0), stone, Vector3(0.1, 0.35, -0.12))
	_sphere(root, Vector3(0.62, 0.42, -0.35), Vector3(0.62, 0.48, 0.72), stone_dark, Vector3(-0.12, 0.22, 0.08))
	_sphere(root, Vector3(-0.48, 0.75, 0.25), Vector3(0.65, 0.44, 0.57), stone_light, Vector3(0.18, -0.3, -0.08))
	_sphere(root, Vector3(0.08, 1.03, -0.12), Vector3(0.58, 0.22, 0.52), stone_light, Vector3(-0.08, 0.2, 0.04))
	_box(root, Vector3(-0.16, 0.78, 0.94), Vector3(0.055, 0.54, 0.035), stone_dark, Vector3(0, 0, -0.42))
	_box(root, Vector3(0.18, 0.72, 0.97), Vector3(0.04, 0.35, 0.03), stone_dark, Vector3(0, 0, 0.5))
	_sphere(root, Vector3(-0.35, 1.0, 0.28), Vector3(0.3, 0.035, 0.24), lichen, Vector3(0.08, 0, -0.08))
	_sphere(root, Vector3(0.36, 0.83, 0.48), Vector3(0.2, 0.025, 0.16), lichen, Vector3(-0.15, 0.18, 0.05))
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
	root.add_to_group("cloud_terrain")
	root.add_to_group("terrain_surface")
	root.set_meta("walkable", true)
	var underside := material(
		"cloud_underside", Color(0.44, 0.65, 0.86), "", 0.3, Color(0.025, 0.055, 0.09)
	)
	var body := material(
		"cloud_body", Color(0.72, 0.84, 0.96), "", 0.3, Color(0.035, 0.07, 0.11)
	)
	var crown := material(
		"cloud_crown", Color(0.93, 0.97, 1.0), "", 0.3, Color(0.055, 0.085, 0.12)
	)
	underside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crown.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_puff(root, Vector3(0, 0.03, 0), Vector3(1.65, 0.34, 1.18), underside)
	_cloud_puff(root, Vector3(-1.12, 0.27, 0.08), Vector3(0.92, 0.46, 0.8), body)
	_cloud_puff(root, Vector3(1.08, 0.3, -0.1), Vector3(0.9, 0.48, 0.78), body)
	_cloud_puff(root, Vector3(0, 0.32, 0), Vector3(1.48, 0.48, 1.06), body)
	_cloud_puff(root, Vector3(-0.52, 0.65, 0.05), Vector3(0.72, 0.55, 0.68), crown)
	_cloud_puff(root, Vector3(0.4, 0.72, -0.04), Vector3(0.82, 0.62, 0.72), crown)
	_cloud_puff(root, Vector3(0.02, 0.77, 0.34), Vector3(0.68, 0.54, 0.62), crown)
	_collision_box(root, Vector3(0, 0.68, 0), Vector3(3.8, 0.42, 2.4))
	return root


func _cloud_puff(
	parent: Node3D,
	position_value: Vector3,
	scale_value: Vector3,
	material_value: Material
) -> MeshInstance3D:
	var puff := _sphere(parent, position_value, scale_value, material_value)
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puff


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
	root.set_meta("visibility_range", _visibility_range_for_prop(root_name))
	root.set_meta("cast_shadows", _prop_casts_shadows(root_name))
	parent.add_child(root)
	return root


func _visibility_range_for_prop(root_name: String) -> float:
	var normalized := root_name.to_lower()
	for keyword in ["rock", "stone", "flower", "mushroom", "apple", "crate", "barrel"]:
		if keyword in normalized:
			return SMALL_PROP_VISIBILITY_RANGE
	for keyword in ["tree", "hedge", "log", "fence"]:
		if keyword in normalized:
			return TREE_VISIBILITY_RANGE
	for keyword in ["house", "school", "tower", "arch", "palace", "throne", "gate"]:
		if keyword in normalized:
			return LARGE_PROP_VISIBILITY_RANGE
	return DEFAULT_PROP_VISIBILITY_RANGE


func _prop_casts_shadows(root_name: String) -> bool:
	var normalized := root_name.to_lower()
	for keyword in ["rock", "stone", "flower", "mushroom", "apple"]:
		if keyword in normalized:
			return false
	return true


func _configure_geometry(instance: GeometryInstance3D, parent: Node3D) -> void:
	var owner := parent
	while is_instance_valid(owner) and not owner.has_meta("visibility_range"):
		owner = owner.get_parent_node_3d()
	if not is_instance_valid(owner):
		return
	var visibility_distance := float(owner.get_meta("visibility_range", DEFAULT_PROP_VISIBILITY_RANGE))
	instance.visibility_range_end = visibility_distance
	instance.visibility_range_end_margin = minf(18.0, visibility_distance * 0.18)
	instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if not bool(owner.get_meta("cast_shadows", true)):
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _prism(
	parent: Node3D,
	position_value: Vector3,
	size: Vector3,
	material_value: Material,
	rotation_value := Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = size
	mesh.left_to_right = 0.5
	instance.mesh = mesh
	instance.position = position_value
	instance.rotation = rotation_value
	instance.material_override = material_value
	_configure_geometry(instance, parent)
	parent.add_child(instance)
	return instance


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
	_configure_geometry(instance, parent)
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
	_configure_geometry(instance, parent)
	parent.add_child(instance)
	return instance


func _sphere(
	parent: Node3D,
	position_value: Vector3,
	scale_value: Vector3,
	material_value: Material,
	rotation_value := Vector3.ZERO,
	radial_segments := 16,
	ring_count := 8
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = radial_segments
	mesh.rings = ring_count
	instance.mesh = mesh
	instance.position = position_value
	instance.scale = scale_value * 2.0
	instance.rotation = rotation_value
	instance.material_override = material_value
	_configure_geometry(instance, parent)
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
	_configure_geometry(instance, parent)
	parent.add_child(instance)
	return instance


func _collision_box(
	parent: Node3D,
	position_value: Vector3,
	size: Vector3,
	rotation_value := Vector3.ZERO
) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = position_value
	collision.rotation = rotation_value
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
