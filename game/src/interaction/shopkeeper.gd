class_name Shopkeeper
extends StaticBody3D

signal message_requested(message: String)
signal shop_requested

const HUMANOID_VISUAL := preload("res://src/characters/humanoid_visual.tscn")


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("shopkeeper")
	_build_collision()
	_build_visual()


func interaction_text() -> String:
	return "Browse Nim's weapon shop"


func interact(_player: Node) -> void:
	message_requested.emit("Nim: Spend cloud coins on weapons, then equip them here anytime.")
	shop_requested.emit()


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 2.7
	collision.shape = shape
	collision.position = Vector3(0, 1.35, 0)
	add_child(collision)


func _build_visual() -> void:
	var visual = HUMANOID_VISUAL.instantiate()
	visual.name = "NimVisual"
	visual.skin_color = Color(0.54, 0.31, 0.18)
	visual.hair_color = Color(0.08, 0.035, 0.018)
	visual.tunic_color = Color(0.12, 0.28, 0.48)
	visual.trouser_color = Color(0.09, 0.08, 0.11)
	visual.boot_color = Color(0.2, 0.08, 0.035)
	visual.accent_color = Color(1.0, 0.56, 0.08)
	visual.has_beard = true
	visual.heroic_proportions = true
	visual.rotation.y = PI
	add_child(visual)

	var sign := Label3D.new()
	sign.text = "NIM'S ARMORY\nWEAPONS  •  CLOUD COINS"
	sign.position = Vector3(0, 3.75, 0)
	sign.font_size = 46
	sign.modulate = Color(1.0, 0.76, 0.3)
	sign.outline_size = 9
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)

	var coin := MeshInstance3D.new()
	var coin_mesh := CylinderMesh.new()
	coin_mesh.top_radius = 0.24
	coin_mesh.bottom_radius = 0.24
	coin_mesh.height = 0.08
	coin_mesh.radial_segments = 16
	coin.mesh = coin_mesh
	coin.position = Vector3(0.78, 2.85, 0)
	coin.rotation.x = PI * 0.5
	coin.material_override = _material(Color(0.96, 0.66, 0.08), true)
	add_child(coin)


func _material(color: Color, metallic: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.78 if metallic else 0.0
	material.roughness = 0.28 if metallic else 0.72
	return material
