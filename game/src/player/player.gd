extends CharacterBody3D

signal interaction_target_changed(prompt: String)
signal health_changed(current: int, maximum: int)
signal message_requested(message: String)

@export var move_speed := 8.5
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

@onready var visuals: Node3D = $Visuals
@onready var camera_yaw: Node3D = $CameraYaw
@onready var spring_arm: SpringArm3D = $CameraYaw/SpringArm3D
@onready var wings: Node3D = $Visuals

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))
var current_interactable: Node
var attack_cooldown := 0.0
var spawn_position := Vector3.ZERO
var target_camera_yaw := 0.0
var target_camera_pitch := deg_to_rad(-20.0)
var target_camera_distance := 7.0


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
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(-camera_zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(camera_zoom_step)
	elif event.is_action_pressed("release_mouse"):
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


func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	_update_interaction_target()
	_update_controller_camera(delta)
	var flying := GameState.get_story_flag(&"has_wings") and Input.is_action_pressed("flight")
	if flying:
		velocity.y = move_toward(velocity.y, flight_velocity, 18.0 * delta)
	elif not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		AudioManager.play_sfx("jump", 1.0 + randf_range(-0.035, 0.035))

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -camera_yaw.global_transform.basis.z
	var right := camera_yaw.global_transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_vector.x + forward * -input_vector.y).normalized()
	var target_velocity := direction * move_speed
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
			message_requested.emit("Wings earned! Hold Shift or RB to fly.")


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
		prompt = "E / X: %s" % current_interactable.interaction_text()
	interaction_target_changed.emit(prompt)


func _attack() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.45
	visuals.play_attack()
	AudioManager.play_sfx("aura_strike", 1.0 + randf_range(-0.04, 0.04))
	var nearest: Node
	var nearest_distance := 2.8
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node3D:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if is_instance_valid(nearest) and nearest.has_method("take_damage"):
		nearest.take_damage(34)
		message_requested.emit("Aura strike: %d damage" % 34)


func take_damage(amount: int) -> void:
	if amount > 0:
		AudioManager.play_sfx("player_hurt", 1.0 + randf_range(-0.03, 0.03))
	var health := int(GameState.player.get("health", 100)) - maxi(amount, 0)
	GameState.set_player_health(health)
	health_changed.emit(
		int(GameState.player.get("health", 0)), int(GameState.player.get("max_health", 100))
	)
	if health <= 0:
		GameState.set_player_health(int(GameState.player.get("max_health", 100)))
		global_position = spawn_position
		velocity = Vector3.ZERO
		health_changed.emit(
			int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
		)
		message_requested.emit("You were overwhelmed and returned to Lep.")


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
