extends CharacterBody3D

signal message_requested(message: String)
signal defeated(enemy_id: StringName)

@export var max_health := 100
@export var move_speed := 2.8
@export var detection_range := 12.0
@export var attack_range := 1.7
@export var damage := 10
@export var enemy_id: StringName = &"enemy"
@export var defeated_flag: StringName = &"first_shade_defeated"
@export var quest_to_complete: StringName
@export var experience_reward := 0
@export var gold_reward := 10
@export_multiline var defeat_message := "The forest shade is defeated. Return to Lep."

var health := 100
var attack_cooldown := 0.0
var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))
@onready var health_label: Label3D = get_node_or_null("Health")
@onready var creature_visual: Node3D = get_node_or_null("Visual")


func _ready() -> void:
	health = max_health
	add_to_group("enemy")
	_update_health_label()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		move_and_slide()
		_update_visual_movement()
		return
	var player := players[0] as Node3D
	var offset := player.global_position - global_position
	var flat_distance := Vector2(offset.x, offset.z).length()
	if flat_distance <= detection_range and flat_distance > attack_range:
		var direction := Vector3(offset.x, 0, offset.z).normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		rotation.y = atan2(direction.x, direction.z)
	elif flat_distance <= attack_range:
		velocity.x = 0
		velocity.z = 0
		if offset.length() <= attack_range and attack_cooldown <= 0.0 and player.has_method("take_damage"):
			var visual := get_node_or_null("Visual")
			if visual != null and visual.has_method("play_attack"):
				visual.play_attack()
			player.take_damage(damage)
			attack_cooldown = 1.1
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 3.0)
	move_and_slide()
	_update_visual_movement()


func take_damage(amount: int) -> int:
	if amount <= 0 or health <= 0 or is_queued_for_deletion():
		return 0
	var dealt := mini(amount, health)
	health -= dealt
	var pitch_variation := float(abs(String(enemy_id).hash()) % 7) * 0.012
	AudioManager.play_sfx("enemy_hit", 0.96 + pitch_variation)
	if is_instance_valid(creature_visual) and creature_visual.has_method("play_hit"):
		creature_visual.play_hit()
	_update_health_label()
	if health <= 0:
		if not defeated_flag.is_empty():
			GameState.set_story_flag(defeated_flag, true)
		if not quest_to_complete.is_empty():
			GameState.set_quest_state(quest_to_complete, "complete")
		if experience_reward > 0:
			GameState.add_experience(experience_reward)
		if gold_reward > 0:
			GameState.add_gold(gold_reward)
			AudioManager.play_sfx("coin", 0.96 + randf_range(-0.025, 0.035))
		defeated.emit(enemy_id)
		if not defeat_message.is_empty():
			message_requested.emit(defeat_message)
		queue_free()
	return dealt


func _update_health_label() -> void:
	if health_label != null:
		health_label.text = "%d / %d" % [health, max_health]


func _update_visual_movement() -> void:
	if is_instance_valid(creature_visual) and creature_visual.has_method("set_movement"):
		creature_visual.set_movement(Vector2(velocity.x, velocity.z).length())
