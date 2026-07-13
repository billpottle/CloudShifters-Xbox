extends StaticBody3D

signal message_requested(message: String)

@export var checkpoint_global := Vector3.ZERO
@export var detection_range := 24.0
@export_range(10.0, 120.0) var field_of_view := 52.0
@export var scan_degrees := 72.0
@export var scan_speed := 0.75
@export var exposure_required := 0.7

var _base_rotation := 0.0
var _phase := 0.0
var _exposure := 0.0


func _ready() -> void:
	_base_rotation = rotation.y
	_phase = float(get_instance_id() % 13) * 0.43


func _physics_process(delta: float) -> void:
	_phase += delta * scan_speed
	rotation.y = _base_rotation + sin(_phase) * deg_to_rad(scan_degrees)
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var player := players[0] as Node3D
	if _can_see(player):
		_exposure += delta
		$SightLight.light_energy = 3.2
	else:
		_exposure = maxf(0.0, _exposure - delta * 1.7)
		$SightLight.light_energy = 1.25
	if _exposure >= exposure_required:
		_exposure = 0.0
		AudioManager.play_sfx("sentry_alert", 1.0 + randf_range(-0.025, 0.025), 1.5)
		if player.has_method("take_damage"):
			player.take_damage(12)
		player.global_position = checkpoint_global
		if player is CharacterBody3D:
			player.velocity = Vector3.ZERO
		message_requested.emit("A sentry eye caught your gaze and drove you back.")


func _can_see(player: Node3D) -> bool:
	var eye_position := global_position + Vector3(0, 2.3, 0)
	var target_position := player.global_position + Vector3(0, 1.1, 0)
	var offset := target_position - eye_position
	if offset.length() > detection_range:
		return false
	var forward := -global_transform.basis.z.normalized()
	if forward.dot(offset.normalized()) < cos(deg_to_rad(field_of_view * 0.5)):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye_position, target_position)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == player
