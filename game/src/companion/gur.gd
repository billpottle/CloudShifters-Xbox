extends CharacterBody3D

@export var follow_distance := 3.0
@export var move_speed := 5.5
@export var catch_up_speed := 14.0
@export var attack_range := 3.0

var attack_cooldown := 0.0
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))


func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player := players[0] as Node3D
	var enemy := _nearest_enemy(player.global_position, 9.0)
	var target_position := enemy.global_position if is_instance_valid(enemy) else player.global_position
	var offset := target_position - global_position
	var distance := Vector2(offset.x, offset.z).length()
	var desired_distance := attack_range if is_instance_valid(enemy) else follow_distance
	var current_speed := (
		catch_up_speed
		if not is_instance_valid(enemy) and distance > follow_distance * 3.0
		else move_speed
	)
	if distance > desired_distance:
		var direction := Vector3(offset.x, 0, offset.z).normalized()
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 4.0)
		if is_instance_valid(enemy) and attack_cooldown <= 0.0:
			enemy.take_damage(12)
			attack_cooldown = 1.0
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()


func _nearest_enemy(origin: Vector3, radius: float) -> Node3D:
	var nearest: Node3D
	var nearest_distance := radius
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node3D:
			continue
		var distance := origin.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	return nearest
