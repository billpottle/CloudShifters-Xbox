extends CharacterBody3D

signal interaction_target_changed(prompt: String)
signal health_changed(current: int, maximum: int)
signal message_requested(message: String)
signal combat_state_changed(active: bool)

@export var move_speed := 8.5
@export var sprint_multiplier := 1.75
@export var flight_move_multiplier := 1.45
@export var acceleration := 24.0
@export var jump_velocity := 8.0
@export var mouse_sensitivity := 0.0025
@export var controller_camera_speed := 2.4
@export var camera_smoothing := 13.0
@export var camera_zoom_smoothing := 10.0
@export var camera_min_distance := 3.4
@export var camera_max_distance := 10.5
@export var camera_zoom_step := 0.85
@export var flight_velocity := 5.0
@export var attack_range := 3.4
@export var hit_invulnerability := 0.72
@export var respawn_invulnerability := 2.0
@export var respawn_delay := 0.85

@onready var visuals: Node3D = $Visuals
@onready var camera_yaw: Node3D = $CameraYaw
@onready var spring_arm: SpringArm3D = $CameraYaw/SpringArm3D
@onready var camera: Camera3D = $CameraYaw/SpringArm3D/Camera3D
@onready var wings: Node3D = $Visuals

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))
var current_interactable: Node
var attack_cooldown := 0.0
var spawn_position := Vector3.ZERO
var target_camera_yaw := 0.0
var target_camera_pitch := deg_to_rad(-20.0)
var target_camera_distance := 7.0
var invulnerability_time := 0.0
var recovering_from_defeat := false
var combat_active := false
var sprinting := false
var base_camera_fov := 65.0


func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	_update_wings(GameState.get_story_flag(&"has_wings"))
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	target_camera_yaw = camera_yaw.rotation.y
	target_camera_pitch = spring_arm.rotation.x
	target_camera_distance = spring_arm.spring_length
	base_camera_fov = camera.fov
	spring_arm.add_excluded_object(get_rid())
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		target_camera_yaw = wrapf(
			target_camera_yaw - event.relative.x * mouse_sensitivity, -PI, PI
		)
		target_camera_pitch = clamp(
			target_camera_pitch - event.relative.y * mouse_sensitivity,
			deg_to_rad(-65.0),
			deg_to_rad(-6.0)
		)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(-camera_zoom_step)
			get_viewport().set_input_as_handled()
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(camera_zoom_step)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)
	elif event.is_action_pressed("camera_reset"):
		reset_camera()
	elif event.is_action_pressed("interact"):
		if is_instance_valid(current_interactable) and current_interactable.has_method("interact"):
			AudioManager.play_sfx("interact", 1.0 + randf_range(-0.025, 0.025))
			current_interactable.interact(self)
	elif event.is_action_pressed("attack"):
		_attack()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var camera_blend := 1.0 - exp(-camera_smoothing * delta)
	var zoom_blend := 1.0 - exp(-camera_zoom_smoothing * delta)
	camera_yaw.rotation.y = lerp_angle(camera_yaw.rotation.y, target_camera_yaw, camera_blend)
	spring_arm.rotation.x = lerp_angle(
		spring_arm.rotation.x, target_camera_pitch, camera_blend
	)
	spring_arm.spring_length = lerpf(
		spring_arm.spring_length, target_camera_distance, zoom_blend
	)
	camera.fov = lerpf(camera.fov, base_camera_fov + (5.0 if sprinting else 0.0), camera_blend)


func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	invulnerability_time = maxf(0.0, invulnerability_time - delta)
	_update_interaction_target()
	_update_combat_state()
	_update_controller_camera(delta)
	if recovering_from_defeat:
		sprinting = false
		velocity = Vector3.ZERO
		return
	var flying := GameState.get_story_flag(&"has_wings") and Input.is_action_pressed("flight")
	if flying:
		velocity.y = move_toward(velocity.y, flight_velocity, 18.0 * delta)
	elif not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		AudioManager.play_sfx("jump", 1.0 + randf_range(-0.035, 0.035))

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	sprinting = (
		Input.is_action_pressed("sprint")
		and input_vector.length_squared() > 0.01
		and not flying
	)
	var forward := -camera_yaw.global_transform.basis.z
	var right := camera_yaw.global_transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_vector.x + forward * -input_vector.y).normalized()
	var target_speed := move_speed
	if flying:
		target_speed *= flight_move_multiplier
	elif sprinting:
		target_speed *= sprint_multiplier
	var target_velocity := direction * target_speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	if direction.length_squared() > 0.01:
		visuals.rotation.y = lerp_angle(
			visuals.rotation.y,
			atan2(direction.x, direction.z),
			min(1.0, delta * 10.0)
		)
	move_and_slide()


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"has_wings":
		_update_wings(value)
		if value:
			message_requested.emit("Wings earned! You can fly now.")


func _update_wings(visible: bool) -> void:
	wings.set_wings_visible(visible)


func _update_interaction_target() -> void:
	var nearest: Node
	var nearest_distance := 3.2
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest == current_interactable:
		return
	current_interactable = nearest
	var prompt := ""
	if is_instance_valid(current_interactable) and current_interactable.has_method("interaction_text"):
		prompt = current_interactable.interaction_text()
	interaction_target_changed.emit(prompt)


func _attack() -> void:
	if attack_cooldown > 0.0 or recovering_from_defeat:
		return
	attack_cooldown = 0.45
	visuals.play_attack()
	AudioManager.play_sfx("aura_strike", 1.0 + randf_range(-0.04, 0.04))
	var nearest: Node
	var nearest_distance := attack_range
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node3D:
			continue
		var offset: Vector3 = candidate.global_position - global_position
		var distance := Vector2(offset.x, offset.z).length()
		if absf(offset.y) < 2.4 and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	_spawn_aura_strike(is_instance_valid(nearest))
	if is_instance_valid(nearest) and nearest.has_method("take_damage"):
		nearest.take_damage(34)
		message_requested.emit("Aura strike: %d damage" % 34)


func take_damage(amount: int) -> void:
	if amount <= 0 or invulnerability_time > 0.0 or recovering_from_defeat:
		return
	invulnerability_time = hit_invulnerability
	AudioManager.play_sfx("player_hurt", 1.0 + randf_range(-0.03, 0.03))
	if visuals.has_method("play_hit"):
		visuals.play_hit()
	var health := int(GameState.player.get("health", 100)) - maxi(amount, 0)
	GameState.set_player_health(health)
	health_changed.emit(
		int(GameState.player.get("health", 0)), int(GameState.player.get("max_health", 100))
	)
	if health <= 0:
		call_deferred("_recover_from_defeat")


func set_checkpoint(position_value: Vector3) -> void:
	spawn_position = position_value


func combat_summary() -> Dictionary:
	return {
		"attack_range": attack_range,
		"move_speed": move_speed,
		"sprint_speed": move_speed * sprint_multiplier,
		"hit_invulnerability": hit_invulnerability,
		"respawn_invulnerability": respawn_invulnerability,
		"recovering": recovering_from_defeat,
	}


func _recover_from_defeat() -> void:
	if recovering_from_defeat:
		return
	recovering_from_defeat = true
	velocity = Vector3.ZERO
	if visuals.has_method("play_defeat"):
		visuals.play_defeat()
	message_requested.emit("Cadin was overwhelmed. Returning to the last safe point…")
	await get_tree().create_timer(respawn_delay).timeout
	global_position = spawn_position
	velocity = Vector3.ZERO
	GameState.set_player_health(int(GameState.player.get("max_health", 100)))
	health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	invulnerability_time = respawn_invulnerability
	recovering_from_defeat = false
	if visuals.has_method("play_recover"):
		visuals.play_recover()
	message_requested.emit("Recovered — you are protected briefly.")


func _update_combat_state() -> void:
	var active := false
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if candidate is Node3D and global_position.distance_to(candidate.global_position) <= 11.0:
			active = true
			break
	if active != combat_active:
		combat_active = active
		combat_state_changed.emit(combat_active)


func _spawn_aura_strike(hit: bool) -> void:
	var burst := MeshInstance3D.new()
	burst.name = "AuraStrikeBurst"
	burst.add_to_group("combat_effect")
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	burst.mesh = mesh
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_FRONT
	material.albedo_color = Color(0.28, 0.95, 0.55, 0.34 if hit else 0.2)
	material.emission_enabled = true
	material.emission = Color(0.06, 0.7, 0.32)
	material.emission_energy_multiplier = 2.4
	burst.material_override = material
	get_parent().add_child(burst)
	burst.global_position = global_position + Vector3(0, 1.25, 0)
	burst.scale = Vector3.ONE * 0.08
	var tween := burst.create_tween().set_parallel(true)
	tween.tween_property(
		burst, "scale", Vector3.ONE * (1.65 if hit else 1.15), 0.26
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color", Color(0.28, 0.95, 0.55, 0.0), 0.26)
	tween.chain().tween_callback(burst.queue_free)


func _update_controller_camera(delta: float) -> void:
	var look := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	if look.length() >= 0.18:
		target_camera_yaw = wrapf(
			target_camera_yaw - look.x * controller_camera_speed * delta, -PI, PI
		)
		target_camera_pitch = clamp(
			target_camera_pitch - look.y * controller_camera_speed * delta,
			deg_to_rad(-65.0),
			deg_to_rad(-6.0)
		)
	if Input.is_action_just_pressed("camera_zoom_in"):
		_zoom_camera(-camera_zoom_step)
	elif Input.is_action_just_pressed("camera_zoom_out"):
		_zoom_camera(camera_zoom_step)


func _zoom_camera(amount: float) -> void:
	target_camera_distance = clampf(
		target_camera_distance + amount, camera_min_distance, camera_max_distance
	)


func reset_camera() -> void:
	target_camera_yaw = wrapf(visuals.rotation.y - PI, -PI, PI)
	target_camera_pitch = deg_to_rad(-20.0)
	target_camera_distance = 7.0


func camera_control_summary() -> Dictionary:
	return {
		"orbit": mouse_sensitivity > 0.0 and controller_camera_speed > 0.0,
		"zoom_min": camera_min_distance,
		"zoom_max": camera_max_distance,
		"collision": spring_arm.collision_mask != 0,
	}
