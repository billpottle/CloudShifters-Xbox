extends CharacterBody3D

@export var move_speed := 7.0
@export var acceleration := 24.0
@export var jump_velocity := 8.0
@export var mouse_sensitivity := 0.0025
@export var controller_camera_speed := 2.4

@onready var visuals: Node3D = $Visuals
@onready var camera_yaw: Node3D = $CameraYaw
@onready var spring_arm: SpringArm3D = $CameraYaw/SpringArm3D

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))


func _ready() -> void:
	add_to_group("player")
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


func _physics_process(delta: float) -> void:
	_update_controller_camera(delta)
	if not is_on_floor():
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
