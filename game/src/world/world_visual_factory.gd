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
	instance.position = position_value
	var mesh := PlaneMesh.new()
	mesh.size = size
	mesh.subdivide_width = 48
	mesh.subdivide_depth = 48
	instance.mesh = mesh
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
	instance.material_override = shader_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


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
	field.position = center
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.roughness = 0.92
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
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
	field.visibility_range_end = 170.0
	field.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	parent.add_child(field)
	return field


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
	parent.add_child(particles)
	return particles


func _grass_clump_mesh(material: Material) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for angle in [0.0, PI * 0.5, PI * 0.25]:
		var right := Vector3(cos(angle), 0.0, sin(angle)) * 0.16
		var lean := Vector3(-sin(angle), 0.0, cos(angle)) * 0.055
		_add_grass_vertex(surface, -right, Color(0.78, 0.88, 0.72, 1.0))
		_add_grass_vertex(surface, right, Color(0.86, 0.96, 0.8, 1.0))
		_add_grass_vertex(surface, Vector3(0, 0.58, 0) + lean, Color(1.0, 1.0, 0.92, 1.0))
	return surface.commit()


func _add_grass_vertex(surface: SurfaceTool, point: Vector3, color: Color) -> void:
	surface.set_normal(Vector3.UP)
	surface.set_color(color)
	surface.add_vertex(point)
