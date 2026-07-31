class_name WorldVisualFactory
extends RefCounted

const CLOUD_TEXTURE := "res://assets/textures/soft_cloud_sprite.png"


func create_cloud_layer(
	parent: Node3D,
	layer_name: String,
	definitions: Array,
	tint := Color.WHITE
) -> Node3D:
	var root := Node3D.new()
	root.name = layer_name
	root.add_to_group("world_visual")
	parent.add_child(root)
	if not ResourceLoader.exists(CLOUD_TEXTURE):
		return root
	var texture: Texture2D = load(CLOUD_TEXTURE)
	for index in range(definitions.size()):
		var definition: Array = definitions[index]
		if definition.size() < 2:
			continue
		var sprite := Sprite3D.new()
		sprite.name = "Cloud_%02d" % index
		sprite.texture = texture
		sprite.position = definition[0]
		sprite.pixel_size = 0.027
		var scale_value := float(definition[1])
		var mirror := -1.0 if index % 2 == 1 else 1.0
		sprite.scale = Vector3(scale_value * mirror, scale_value, scale_value)
		sprite.rotation.z = sin(float(index) * 2.17) * 0.035
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.shaded = false
		sprite.modulate = tint
		sprite.modulate.a *= float(definition[2]) if definition.size() > 2 else 1.0
		sprite.render_priority = -1
		root.add_child(sprite)
	return root


func create_water(
	parent: Node3D,
	water_name: String,
	position_value: Vector3,
	size: Vector2,
	deep_color := Color(0.035, 0.2, 0.34),
	shallow_color := Color(0.1, 0.62, 0.68)
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = water_name
	instance.add_to_group("world_visual")
	instance.add_to_group("water_surface")
	instance.position = position_value
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = 48
	mesh.subdivide_depth = 48
	instance.mesh = mesh
	instance.material_override = _water_material(deep_color, shallow_color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func create_water_ellipse(
	parent: Node3D,
	water_name: String,
	position_value: Vector3,
	radius: Vector2,
	deep_color := Color(0.035, 0.2, 0.34),
	shallow_color := Color(0.1, 0.62, 0.68),
	segments := 64
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = water_name
	instance.add_to_group("world_visual")
	instance.add_to_group("water_surface")
	instance.position = position_value
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := maxi(24, segments)
	for index in range(count):
		var angle0 := TAU * float(index) / float(count)
		var angle1 := TAU * float(index + 1) / float(count)
		var edge0 := 1.0 + sin(angle0 * 5.0 + 0.7) * 0.035 + cos(angle0 * 9.0) * 0.018
		var edge1 := 1.0 + sin(angle1 * 5.0 + 0.7) * 0.035 + cos(angle1 * 9.0) * 0.018
		_add_water_vertex(surface, Vector3.ZERO, Vector2(0.5, 0.5))
		_add_water_vertex(
			surface,
			Vector3(cos(angle0) * radius.x * edge0, 0.0, sin(angle0) * radius.y * edge0),
			Vector2(0.5 + cos(angle0) * 0.5, 0.5 + sin(angle0) * 0.5)
		)
		_add_water_vertex(
			surface,
			Vector3(cos(angle1) * radius.x * edge1, 0.0, sin(angle1) * radius.y * edge1),
			Vector2(0.5 + cos(angle1) * 0.5, 0.5 + sin(angle1) * 0.5)
		)
	instance.mesh = surface.commit()
	instance.material_override = _water_material(deep_color, shallow_color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func create_water_ribbon(
	parent: Node3D,
	water_name: String,
	control_points: PackedVector3Array,
	width: float,
	deep_color := Color(0.035, 0.2, 0.34),
	shallow_color := Color(0.1, 0.62, 0.68),
	samples_per_span := 8
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = water_name
	instance.add_to_group("world_visual")
	instance.add_to_group("water_surface")
	if control_points.size() < 2:
		parent.add_child(instance)
		return instance
	var points := _sample_water_curve(control_points, maxi(3, samples_per_span))
	var left_edge := PackedVector3Array()
	var right_edge := PackedVector3Array()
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
			1.0 + sin(float(index) * 1.37) * 0.055 + sin(float(index) * 0.43) * 0.025
		)
		left_edge.append(points[index] - side * organic_width * 0.5)
		right_edge.append(points[index] + side * organic_width * 0.5)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(points.size() - 1):
		var v0 := float(index) / float(points.size() - 1)
		var v1 := float(index + 1) / float(points.size() - 1)
		_add_water_vertex(surface, left_edge[index], Vector2(0.0, v0))
		_add_water_vertex(surface, left_edge[index + 1], Vector2(0.0, v1))
		_add_water_vertex(surface, right_edge[index], Vector2(1.0, v0))
		_add_water_vertex(surface, right_edge[index], Vector2(1.0, v0))
		_add_water_vertex(surface, left_edge[index + 1], Vector2(0.0, v1))
		_add_water_vertex(surface, right_edge[index + 1], Vector2(1.0, v1))
	instance.mesh = surface.commit()
	instance.material_override = _water_material(deep_color, shallow_color)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _water_material(deep_color: Color, shallow_color: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.035, 0.20, 0.34, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.10, 0.62, 0.68, 1.0);
uniform float wave_height = 0.09;
varying float wave_mix;
varying vec3 world_vertex;

void vertex() {
	float broad = sin(VERTEX.x * 0.30 + TIME * 0.72) + cos(VERTEX.z * 0.39 - TIME * 0.58);
	float fine = sin((VERTEX.x + VERTEX.z) * 0.72 + TIME * 1.08);
	wave_mix = broad * 0.35 + fine * 0.18;
	VERTEX.y += wave_mix * wave_height;
	world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ripple = sin((world_vertex.x + world_vertex.z) * 1.45 + TIME * 1.6) * 0.5 + 0.5;
	vec3 water_color = mix(deep_color.rgb, shallow_color.rgb, clamp(0.34 + wave_mix * 0.22 + ripple * 0.12, 0.0, 1.0));
	ALBEDO = water_color;
	ROUGHNESS = 0.16;
	METALLIC = 0.06;
	SPECULAR = 0.92;
	EMISSION = shallow_color.rgb * (0.035 + ripple * 0.018);
	ALPHA = 0.84;
}
"""
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	shader_material.set_shader_parameter("deep_color", deep_color)
	shader_material.set_shader_parameter("shallow_color", shallow_color)
	return shader_material


func _add_water_vertex(surface: SurfaceTool, point: Vector3, uv: Vector2) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_uv(uv)
	surface.add_vertex(point)


func _sample_water_curve(
	control_points: PackedVector3Array, samples_per_span: int
) -> PackedVector3Array:
	var sampled := PackedVector3Array()
	for span in range(control_points.size() - 1):
		var p0: Vector3 = control_points[maxi(0, span - 1)]
		var p1: Vector3 = control_points[span]
		var p2: Vector3 = control_points[span + 1]
		var p3: Vector3 = control_points[mini(control_points.size() - 1, span + 2)]
		for sample in range(samples_per_span):
			var t := float(sample) / float(samples_per_span)
			var t2 := t * t
			var t3 := t2 * t
			sampled.append(
				0.5 * (
					2.0 * p1
					+ (-p0 + p2) * t
					+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
				)
			)
	sampled.append(control_points[control_points.size() - 1])
	return sampled


func create_grass_field(
	parent: Node3D,
	field_name: String,
	center: Vector3,
	extents: Vector2,
	count: int,
	seed: int,
	color := Color(0.28, 0.58, 0.16)
) -> MultiMeshInstance3D:
	var field := MultiMeshInstance3D.new()
	field.name = field_name
	field.add_to_group("world_visual")
	field.add_to_group("detailed_ground_cover")
	field.position = center
	var material := _ground_cover_material(Color.WHITE, 0.028, 1.45)
	var mesh := _grass_clump_mesh(material)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	var random := RandomNumberGenerator.new()
	random.seed = seed
	for index in range(count):
		var position_local := Vector3(
			random.randf_range(-extents.x, extents.x),
			0.0,
			random.randf_range(-extents.y, extents.y)
		)
		var scale_value := random.randf_range(0.55, 1.18)
		var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU))
		basis = basis.scaled(Vector3(scale_value, scale_value, scale_value))
		multimesh.set_instance_transform(index, Transform3D(basis, position_local))
		var color_shift := random.randf_range(0.86, 1.12)
		multimesh.set_instance_color(
			index,
			Color(
				clampf(color.r * color_shift, 0.0, 1.0),
				clampf(color.g * color_shift, 0.0, 1.0),
				clampf(color.b * color_shift, 0.0, 1.0),
				1.0
			)
		)
	field.multimesh = multimesh
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.visibility_range_end = 105.0
	field.visibility_range_end_margin = 18.0
	field.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(field)
	return field


func create_wildflower_field(
	parent: Node3D,
	field_name: String,
	center: Vector3,
	extents: Vector2,
	count: int,
	seed: int,
	petal_color := Color(0.94, 0.98, 0.9)
) -> MultiMeshInstance3D:
	var field := MultiMeshInstance3D.new()
	field.name = field_name
	field.add_to_group("world_visual")
	field.add_to_group("wildflower_field")
	field.add_to_group("detailed_ground_cover")
	field.position = center
	var material := _ground_cover_material(Color.WHITE, 0.018, 1.18)
	var mesh := _wildflower_mesh(material, petal_color)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	var random := RandomNumberGenerator.new()
	random.seed = seed
	for index in range(count):
		var position_local := Vector3(
			random.randf_range(-extents.x, extents.x),
			random.randf_range(-0.025, 0.045),
			random.randf_range(-extents.y, extents.y)
		)
		var scale_value := random.randf_range(0.45, 0.92)
		var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU))
		basis = basis.scaled(Vector3(scale_value, scale_value, scale_value))
		multimesh.set_instance_transform(index, Transform3D(basis, position_local))
		var tint := random.randf_range(0.88, 1.08)
		multimesh.set_instance_color(index, Color(tint, tint, tint, 1.0))
	field.multimesh = multimesh
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	field.visibility_range_end = 90.0
	field.visibility_range_end_margin = 16.0
	field.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(field)
	return field


func create_rainbow_arc(
	parent: Node3D,
	arc_name: String,
	center: Vector3,
	radius: float,
	rotation_y := 0.0
) -> Node3D:
	var root := Node3D.new()
	root.name = arc_name
	root.add_to_group("world_visual")
	root.add_to_group("rainbow_landmark")
	root.position = center
	root.rotation.y = rotation_y
	parent.add_child(root)
	var colors := [
		Color(0.95, 0.13, 0.18, 0.58),
		Color(1.0, 0.55, 0.08, 0.56),
		Color(1.0, 0.9, 0.18, 0.54),
		Color(0.18, 0.9, 0.36, 0.52),
		Color(0.1, 0.64, 1.0, 0.52),
		Color(0.5, 0.28, 0.95, 0.48),
	]
	for index in range(colors.size()):
		var color: Color = colors[index]
		var band := MeshInstance3D.new()
		band.name = "Band_%02d" % index
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius + float(index) * 0.72
		mesh.outer_radius = mesh.inner_radius + 0.62
		mesh.rings = 72
		mesh.ring_segments = 8
		band.mesh = mesh
		band.rotation.x = PI * 0.5
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var band_material := StandardMaterial3D.new()
		band_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		band_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		band_material.albedo_color = color
		band_material.emission_enabled = true
		band_material.emission = Color(color.r, color.g, color.b)
		band_material.emission_energy_multiplier = 1.35
		band.material_override = band_material
		root.add_child(band)
	return root


func create_sky_beacon(
	parent: Node3D,
	beacon_name: String,
	position_value: Vector3,
	height := 115.0
) -> Node3D:
	var root := Node3D.new()
	root.name = beacon_name
	root.add_to_group("world_visual")
	root.add_to_group("sky_beacon")
	root.position = position_value
	parent.add_child(root)
	for definition in [
		[1.8, Color(0.06, 0.48, 1.0, 0.12)],
		[0.72, Color(0.2, 0.88, 1.0, 0.3)],
		[0.22, Color(0.92, 1.0, 1.0, 0.78)],
	]:
		var beam_color: Color = definition[1]
		var beam := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = float(definition[0])
		mesh.bottom_radius = float(definition[0]) * 0.72
		mesh.height = height
		mesh.radial_segments = 12
		beam.mesh = mesh
		beam.position.y = height * 0.5
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var beam_material := StandardMaterial3D.new()
		beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_material.albedo_color = beam_color
		beam_material.emission_enabled = true
		beam_material.emission = Color(beam_color.r, beam_color.g, beam_color.b)
		beam_material.emission_energy_multiplier = 2.2
		beam.material_override = beam_material
		root.add_child(beam)
	return root


func create_cloud_sea(
	parent: Node3D,
	sea_name: String,
	position_value: Vector3,
	size: Vector2
) -> MeshInstance3D:
	var sea := MeshInstance3D.new()
	sea.name = sea_name
	sea.add_to_group("world_visual")
	sea.add_to_group("cloud_sea")
	sea.position = position_value
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = 48
	mesh.subdivide_depth = 48
	sea.mesh = mesh
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, unshaded;

varying float cloud_wave;

void vertex() {
	float broad = sin(VERTEX.x * 0.022 + TIME * 0.08) + cos(VERTEX.z * 0.018 - TIME * 0.06);
	float detail = sin((VERTEX.x + VERTEX.z) * 0.055 + TIME * 0.13);
	cloud_wave = broad * 0.5 + detail * 0.22;
	VERTEX.y += cloud_wave * 0.9;
}

void fragment() {
	float veil = smoothstep(-0.8, 1.1, cloud_wave);
	vec3 shadow_tint = vec3(0.38, 0.58, 0.82);
	vec3 crown_tint = vec3(0.88, 0.96, 1.0);
	vec3 color = mix(shadow_tint, crown_tint, veil);
	ALBEDO = color;
	EMISSION = color * (0.12 + veil * 0.08);
	ALPHA = 0.92;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	sea.material_override = material
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sea)
	return sea


func create_ambient_motes(
	parent: Node3D,
	effect_name: String,
	center: Vector3,
	extents: Vector3,
	amount: int,
	color: Color,
	upward_speed := 0.18,
	particle_size := 0.11
) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = effect_name
	particles.add_to_group("world_visual")
	particles.position = center
	particles.amount = amount
	particles.lifetime = 9.0
	particles.randomness = 0.86
	particles.visibility_aabb = AABB(-extents, extents * 2.0)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = extents
	process.direction = Vector3(0.25, 1.0, 0.15)
	process.spread = 180.0
	process.initial_velocity_min = upward_speed * 0.35
	process.initial_velocity_max = upward_speed
	process.gravity = Vector3(0.0, 0.018, 0.0)
	process.scale_min = 0.45
	process.scale_max = 1.45
	process.color = color
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * particle_size
	var mote_material := StandardMaterial3D.new()
	mote_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mote_material.albedo_color = color
	mote_material.emission_enabled = true
	mote_material.emission = Color(color.r, color.g, color.b)
	mote_material.emission_energy_multiplier = 2.2
	quad.material = mote_material
	particles.draw_pass_1 = quad
	particles.visibility_range_end = 125.0
	particles.visibility_range_end_margin = 20.0
	particles.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(particles)
	return particles


func _grass_clump_mesh(material: Material) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for index in range(6):
		var angle := float(index) * 1.047
		var origin := Vector3(cos(angle * 1.7), 0, sin(angle * 1.7)) * (0.025 + float(index % 2) * 0.018)
		var right := Vector3(-sin(angle), 0.0, cos(angle)) * (0.009 + float(index % 2) * 0.002)
		var lean := Vector3(cos(angle), 0.0, sin(angle)) * (0.018 + float(index % 3) * 0.008)
		var height := 0.14 + float(index % 4) * 0.022
		_add_grass_blade(surface, origin, right, lean, height, index)
	return surface.commit()


func _ground_cover_material(base_tint: Color, wind_strength: float, wind_speed: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;

uniform vec4 base_tint : source_color = vec4(1.0);
uniform float wind_strength = 0.025;
uniform float wind_speed = 1.4;

void vertex() {
	float world_phase = MODEL_MATRIX[3].x * 0.12 + MODEL_MATRIX[3].z * 0.09;
	float tip_weight = smoothstep(0.015, 0.24, VERTEX.y);
	float gust = sin(TIME * wind_speed + world_phase + VERTEX.y * 4.0);
	VERTEX.x += gust * wind_strength * tip_weight;
	VERTEX.z += cos(TIME * wind_speed * 0.73 + world_phase) * wind_strength * 0.55 * tip_weight;
}

void fragment() {
	ALBEDO = COLOR.rgb * base_tint.rgb;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("base_tint", base_tint)
	material.set_shader_parameter("wind_strength", wind_strength)
	material.set_shader_parameter("wind_speed", wind_speed)
	return material


func _wildflower_mesh(material: Material, petal_color: Color) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var stem_color := Color(0.16, 0.48, 0.09, 1.0)
	for angle in [0.0, PI * 0.5]:
		var right := Vector3(cos(angle), 0.0, sin(angle)) * 0.024
		_add_colored_quad(
			surface,
			-right,
			right,
			Vector3(0.02, 0.34, 0) + right * 0.45,
			Vector3(0.02, 0.34, 0) - right * 0.45,
			stem_color,
			stem_color.lightened(0.14)
		)
	# Two small leaves keep the flowers readable as plants rather than colored dots.
	_add_colored_vertex(surface, Vector3(0, 0.12, 0), stem_color)
	_add_colored_vertex(surface, Vector3(-0.13, 0.22, 0.025), stem_color.lightened(0.08))
	_add_colored_vertex(surface, Vector3(0.01, 0.2, 0), stem_color.lightened(0.02))
	_add_colored_vertex(surface, Vector3(0.01, 0.19, 0), stem_color)
	_add_colored_vertex(surface, Vector3(0.15, 0.27, -0.02), stem_color.lightened(0.1))
	_add_colored_vertex(surface, Vector3(0.015, 0.25, 0), stem_color.lightened(0.03))
	var blossom_center := Vector3(0.02, 0.37, 0)
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var radial := Vector3(cos(angle), sin(angle) * 0.42, sin(angle) * 0.28)
		var tangent := Vector3(-sin(angle), cos(angle) * 0.42, cos(angle) * 0.28) * 0.032
		var petal_tip := blossom_center + radial * 0.095
		_add_colored_vertex(surface, blossom_center - tangent, petal_color.darkened(0.09))
		_add_colored_vertex(surface, petal_tip, petal_color.lightened(0.08))
		_add_colored_vertex(surface, blossom_center + tangent, petal_color)
	var center_color := Color(1.0, 0.7, 0.08, 1.0)
	for angle in [0.0, PI * 0.5]:
		var right := Vector3(cos(angle), 0, sin(angle)) * 0.028
		_add_colored_vertex(surface, blossom_center - right, center_color.darkened(0.08))
		_add_colored_vertex(surface, blossom_center + right, center_color)
		_add_colored_vertex(surface, blossom_center + Vector3(0, 0.045, 0), center_color.lightened(0.12))
	return surface.commit()


func _add_grass_blade(
	surface: SurfaceTool,
	origin: Vector3,
	right: Vector3,
	lean: Vector3,
	height: float,
	index: int
) -> void:
	var base_color := Color(0.48, 0.66, 0.34, 1.0).darkened(float(index % 3) * 0.035)
	var mid_color := Color(0.72, 0.86, 0.54, 1.0).lightened(float(index % 2) * 0.025)
	var tip_color := Color(0.88, 0.96, 0.7, 1.0)
	var mid := origin + Vector3(0, height * 0.58, 0) + lean * 0.42
	var tip := origin + Vector3(0, height, 0) + lean
	_add_colored_quad(
		surface,
		origin - right,
		origin + right,
		mid + right * 0.56,
		mid - right * 0.56,
		base_color,
		mid_color
	)
	_add_colored_vertex(surface, mid - right * 0.56, mid_color.darkened(0.025))
	_add_colored_vertex(surface, mid + right * 0.56, mid_color)
	_add_colored_vertex(surface, tip, tip_color)


func _add_colored_quad(
	surface: SurfaceTool,
	bottom_left: Vector3,
	bottom_right: Vector3,
	top_right: Vector3,
	top_left: Vector3,
	bottom_color: Color,
	top_color: Color
) -> void:
	_add_colored_vertex(surface, bottom_left, bottom_color)
	_add_colored_vertex(surface, bottom_right, bottom_color.lightened(0.035))
	_add_colored_vertex(surface, top_right, top_color)
	_add_colored_vertex(surface, bottom_left, bottom_color)
	_add_colored_vertex(surface, top_right, top_color)
	_add_colored_vertex(surface, top_left, top_color.darkened(0.025))


func _add_grass_vertex(surface: SurfaceTool, point: Vector3, color: Color) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_color(color)
	surface.add_vertex(point)


func _add_colored_vertex(surface: SurfaceTool, point: Vector3, color: Color) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_color(color)
	surface.add_vertex(point)
