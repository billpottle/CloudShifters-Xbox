class_name WaterVolume
extends Area3D

@export var surface_height := 0.0
@export var deep_water := false
@export var water_label := "River"


func _ready() -> void:
	add_to_group("water_volume")
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("enter_water"):
		body.enter_water(self, surface_height, deep_water, water_label)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("exit_water"):
		body.exit_water(self)
