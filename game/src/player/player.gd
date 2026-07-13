extends CharacterBody3D

signal interaction_target_changed(prompt: String)
signal health_changed(current: int, maximum: int)
signal message_requested(message: String)

@export var move_speed := 8.5
@export var acceleration := 24.0
@export var jump_velocity := 8.0
@export var mouse_sensitivity := 0.0025
@export var controller_camera_speed := 2.4
@export var flight_velocity := 5.0

@onready var visuals: Node3D = $Visuals
@onready var camera_yaw: Node3D = $CameraYaw
@onready var spring_arm: SpringArm3D = $CameraYaw/SpringArm3D
@onready var wings: Node3D = $Visuals

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))
var current_interactable: Node
var attack_cooldown := 0.0
var spawn_position := Vector3.ZERO


func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	_update_wings(GameState.get_story_flag(&"has_wings"))
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw.rotation.y -= event.relative.x * mouse_sensitivity
		spring_arm.rotation.x = clamp(
			spring_arm.rotation.x - event.relative.y * mouse_sensitivity,
			deg_to_rad(-65.0),
			deg_to_rad(-8.0)
		)
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)
	elif event.is_action_pressed("interact"):
		if is_instance_valid(current_interactable) and current_interactable.has_method("interact"):
			current_interactable.interact(self)
	elif event.is_action_pressed("attack"):
		_attack()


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
	if look.length() < 0.18:
		return
	camera_yaw.rotation.y -= look.x * controller_camera_speed * delta
	spring_arm.rotation.x = clamp(
		spring_arm.rotation.x - look.y * controller_camera_speed * delta,
		deg_to_rad(-65.0),
		deg_to_rad(-8.0)
	)
