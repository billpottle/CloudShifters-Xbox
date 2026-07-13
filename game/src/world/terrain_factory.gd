extends RefCounted
class_name TerrainFactory


func create_heightfield(
	parent: Node3D,
	terrain_name: String,
	center: Vector3,
	size: Vector2,
	segments: Vector2i,
	material: Material,
	height_map: Callable,
	with_collision := true
) -> Node3D:
	var root: Node3D = StaticBody3D.new() if with_collision else Node3D.new()
	root.name = terrain_name
	root.position = center
	root.add_to_group("terrain_surface")
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var columns := maxi(2, segments.x)
	var rows := maxi(2, segments.y)
	var step_x := size.x / float(columns)
	var step_z := size.y / float(rows)
	var normal_sample := maxf(0.35, minf(step_x, step_z) * 0.45)
	for row in range(rows):
		var z0 := -size.y * 0.5 + float(row) * step_z
		var z1 := z0 + step_z
		for column in range(columns):
			var x0 := -size.x * 0.5 + float(column) * step_x
			var x1 := x0 + step_x
			var p00 := Vector3(x0, float(height_map.call(x0, z0)), z0)
			var p10 := Vector3(x1, float(height_map.call(x1, z0)), z0)
			var p01 := Vector3(x0, float(height_map.call(x0, z1)), z1)
			var p11 := Vector3(x1, float(height_map.call(x1, z1)), z1)
			_add_height_vertex(surface, p00, size, height_map, normal_sample)
			_add_height_vertex(surface, p10, size, height_map, normal_sample)
			_add_height_vertex(surface, p01, size, height_map, normal_sample)
			_add_height_vertex(surface, p10, size, height_map, normal_sample)
			_add_height_vertex(surface, p11, size, height_map, normal_sample)
			_add_height_vertex(surface, p01, size, height_map, normal_sample)
	var mesh := surface.commit()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mesh_instance)
	if with_collision and mesh != null:
		var collision := CollisionShape3D.new()
		collision.shape = mesh.create_trimesh_shape()
		root.add_child(collision)
	parent.add_child(root)
	return root


func create_path_ribbon(
	parent: Node3D,
	path_name: String,
	control_points: PackedVector3Array,
	width: float,
	material: Material,
	samples_per_span := 7,
	edge_variation := 0.09
) -> Node3D:
	var root := Node3D.new()
	root.name = path_name
	root.add_to_group("terrain_surface")
	if control_points.size() < 2:
		parent.add_child(root)
		return root
	var points := _sample_curve(control_points, maxi(2, samples_per_span))
	var left_edge := PackedVector3Array()
	var right_edge := PackedVector3Array()
	var distances := PackedFloat32Array()
	var distance_total := 0.0
	for index in range(points.size()):
		var previous: Vector3 = points[maxi(0, index - 1)]
		var next: Vector3 = points[mini(points.size() - 1, index + 1)]
		var tangent := next - previous
		tangent.y = 0.0
		if tangent.length_squared() < 0.001:
			tangent = Vector3.FORWARD
		tangent = tangent.normalized()
		var side := Vector3(-tangent.z, 0.0, tangent.x)
		var organic_width := width * (
			1.0
			+ sin(float(index) * 1.731) * edge_variation
			+ sin(float(index) * 0.419 + 1.7) * edge_variation * 0.55
		)
		left_edge.append(points[index] - side * organic_width * 0.5)
		right_edge.append(points[index] + side * organic_width * 0.5)
		if index > 0:
			distance_total += points[index - 1].distance_to(points[index])
		distances.append(distance_total)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for index in range(points.size() - 1):
		var uv0 := distances[index] / maxf(1.0, width)
		var uv1 := distances[index + 1] / maxf(1.0, width)
		_add_surface_vertex(surface, left_edge[index], Vector3.UP, Vector2(0.0, uv0))
		_add_surface_vertex(surface, left_edge[index + 1], Vector3.UP, Vector2(0.0, uv1))
		_add_surface_vertex(surface, right_edge[index], Vector3.UP, Vector2(1.0, uv0))
		_add_surface_vertex(surface, right_edge[index], Vector3.UP, Vector2(1.0, uv0))
		_add_surface_vertex(surface, left_edge[index + 1], Vector3.UP, Vector2(0.0, uv1))
		_add_surface_vertex(surface, right_edge[index + 1], Vector3.UP, Vector2(1.0, uv1))
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = surface.commit()
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh_instance)
	parent.add_child(root)
	return root


func create_organic_patch(
	parent: Node3D,
	patch_name: String,
	center: Vector3,
	radius: Vector2,
	material: Material,
	edge_seed := 0.0,
	segments := 36
) -> Node3D:
	var root := Node3D.new()
	root.name = patch_name
	root.position = center
	root.add_to_group("terrain_surface")
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var count := maxi(12, segments)
	for index in range(count):
		var angle0 := TAU * float(index) / float(count)
		var angle1 := TAU * float(index + 1) / float(count)
		var edge0 := 1.0 + sin(angle0 * 5.0 + edge_seed) * 0.065 + sin(angle0 * 9.0) * 0.025
		var edge1 := 1.0 + sin(angle1 * 5.0 + edge_seed) * 0.065 + sin(angle1 * 9.0) * 0.025
		var p0 := Vector3(cos(angle0) * radius.x * edge0, 0.0, sin(angle0) * radius.y * edge0)
		var p1 := Vector3(cos(angle1) * radius.x * edge1, 0.0, sin(angle1) * radius.y * edge1)
		_add_surface_vertex(surface, Vector3(0, 0.045, 0), Vector3.UP, Vector2(0.5, 0.5))
		_add_surface_vertex(surface, p0, Vector3.UP, Vector2(0.5 + p0.x / radius.x * 0.5, 0.5 + p0.z / radius.y * 0.5))
		_add_surface_vertex(surface, p1, Vector3.UP, Vector2(0.5 + p1.x / radius.x * 0.5, 0.5 + p1.z / radius.y * 0.5))
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = surface.commit()
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mesh_instance)
	parent.add_child(root)
	return root


func _sample_curve(control_points: PackedVector3Array, samples_per_span: int) -> PackedVector3Array:
	var sampled := PackedVector3Array()
	for span in range(control_points.size() - 1):
		var p0: Vector3 = control_points[maxi(0, span - 1)]
		var p1: Vector3 = control_points[span]
		var p2: Vector3 = control_points[span + 1]
		var p3: Vector3 = control_points[mini(control_points.size() - 1, span + 2)]
		for sample in range(samples_per_span):
			var t := float(sample) / float(samples_per_span)
			sampled.append(_catmull_rom(p0, p1, p2, p3, t))
	sampled.append(control_points[control_points.size() - 1])
	return sampled


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		2.0 * p1
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _add_height_vertex(
	surface: SurfaceTool,
	point: Vector3,
	size: Vector2,
	height_map: Callable,
	normal_sample: float
) -> void:
	var height_left := float(height_map.call(point.x - normal_sample, point.z))
	var height_right := float(height_map.call(point.x + normal_sample, point.z))
	var height_back := float(height_map.call(point.x, point.z - normal_sample))
	var height_front := float(height_map.call(point.x, point.z + normal_sample))
	var normal := Vector3(
		height_left - height_right,
		normal_sample * 2.0,
		height_back - height_front
	).normalized()
	var uv := Vector2(point.x / maxf(1.0, size.x), point.z / maxf(1.0, size.y)) + Vector2(0.5, 0.5)
	_add_surface_vertex(surface, point, normal, uv)


func _add_surface_vertex(
	surface: SurfaceTool, point: Vector3, normal: Vector3, uv: Vector2
) -> void:
	surface.set_normal(normal)
	surface.set_uv(uv)
	surface.add_vertex(point)
