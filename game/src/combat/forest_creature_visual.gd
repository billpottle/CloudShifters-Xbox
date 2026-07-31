class_name ForestCreatureVisual
extends Node3D

@export_enum("stormbird", "bramble_boar") var creature_kind := "stormbird"

var movement_speed := 0.0
var animation_time := 0.0
var attack_time := 0.0
var hit_time := 0.0
var body: Node3D
var head: Node3D
var left_wing: Node3D
var right_wing: Node3D
var legs: Array[Node3D] = []
var body_base_position := Vector3.ZERO
var head_base_rotation := Vector3.ZERO
var left_wing_base_rotation := Vector3.ZERO
var right_wing_base_rotation := Vector3.ZERO
var leg_base_rotations: Array[Vector3] = []


func _ready() -> void:
	body = find_child("Body", true, false) as Node3D
	if not is_instance_valid(body):
		for candidate in find_children("Body*", "Node3D", true, false):
			if candidate is Node3D:
				body = candidate
				break
	head = find_child("Head", true, false) as Node3D
	left_wing = find_child("Wing_L", true, false) as Node3D
	right_wing = find_child("Wing_R", true, false) as Node3D
	for candidate in find_children("Leg_*", "Node3D", true, false):
		if candidate is Node3D:
			legs.append(candidate)
	if is_instance_valid(body):
		body_base_position = body.position
	if is_instance_valid(head):
		head_base_rotation = head.rotation
	if is_instance_valid(left_wing):
		left_wing_base_rotation = left_wing.rotation
	if is_instance_valid(right_wing):
		right_wing_base_rotation = right_wing.rotation
	for leg in legs:
		leg_base_rotations.append(leg.rotation)
	set_process(true)


func _process(delta: float) -> void:
	animation_time += delta * (1.0 + movement_speed * 0.22)
	attack_time = maxf(0.0, attack_time - delta)
	hit_time = maxf(0.0, hit_time - delta)
	if creature_kind == "stormbird":
		_animate_stormbird()
	else:
		_animate_bramble_boar()
	var hit_shudder := sin(hit_time * 72.0) * hit_time * 0.28 if hit_time > 0.0 else 0.0
	rotation.z = hit_shudder


func set_movement(speed: float) -> void:
	movement_speed = move_toward(movement_speed, maxf(0.0, speed), 0.35)


func play_attack() -> void:
	attack_time = 0.48


func play_hit() -> void:
	hit_time = 0.24


func visual_state() -> Dictionary:
	return {
		"creature_kind": creature_kind,
		"body": is_instance_valid(body),
		"head": is_instance_valid(head) if creature_kind == "bramble_boar" else true,
		"animated_wings": is_instance_valid(left_wing) and is_instance_valid(right_wing),
		"leg_count": legs.size(),
	}


func _animate_stormbird() -> void:
	var active := clampf(movement_speed / 3.2, 0.0, 1.0)
	var flap_speed := lerpf(2.2, 6.2, active)
	var flap := sin(animation_time * flap_speed) * lerpf(0.11, 0.48, active)
	if attack_time > 0.0:
		flap += sin((0.48 - attack_time) / 0.48 * PI) * 0.62
	if is_instance_valid(left_wing):
		left_wing.rotation = left_wing_base_rotation + Vector3(0.0, 0.0, flap)
	if is_instance_valid(right_wing):
		right_wing.rotation = right_wing_base_rotation + Vector3(0.0, 0.0, -flap)
	if is_instance_valid(body):
		var attack_lunge := sin((0.48 - attack_time) / 0.48 * PI) * 0.34 if attack_time > 0.0 else 0.0
		body.position = body_base_position + Vector3(
			0.0,
			0.12 + sin(animation_time * 2.6) * 0.1,
			-attack_lunge
		)
	for index in range(legs.size()):
		legs[index].rotation.x = leg_base_rotations[index].x + sin(animation_time * 3.2 + index * PI) * 0.08


func _animate_bramble_boar() -> void:
	var pace := clampf(movement_speed / 3.0, 0.0, 1.0)
	if is_instance_valid(body):
		body.position = body_base_position + Vector3(0.0, sin(animation_time * 5.5) * 0.055 * pace, 0.0)
	if is_instance_valid(head):
		var charge := sin((0.48 - attack_time) / 0.48 * PI) * 0.5 if attack_time > 0.0 else 0.0
		head.rotation = head_base_rotation + Vector3(-charge + sin(animation_time * 1.8) * 0.035, 0.0, 0.0)
	for index in range(legs.size()):
		var stride := sin(animation_time * 7.0 + (index % 2) * PI) * 0.34 * pace
		legs[index].rotation = leg_base_rotations[index] + Vector3(stride, 0.0, 0.0)
