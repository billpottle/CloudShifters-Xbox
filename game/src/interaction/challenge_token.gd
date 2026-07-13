extends Area3D

signal collected(badge_id: StringName)

@export var badge_id: StringName
@export var token_name := "Challenge Target"


func _ready() -> void:
	add_to_group("challenge_target")
	$Label.text = token_name.to_upper()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotate_y(delta * 1.4)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	collected.emit(badge_id)
	queue_free()
