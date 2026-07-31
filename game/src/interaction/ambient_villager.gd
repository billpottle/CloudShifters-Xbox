class_name AmbientVillager
extends StaticBody3D

signal message_requested(message: String)

const HUMANOID_VISUAL := preload("res://src/characters/humanoid_visual.tscn")

@export var character_name := "Villager"
@export var dialogue_lines := PackedStringArray(["A fine day for cloud watching."])
@export var attacked_line := "Stay close to the village path until the danger passes."
@export var winged_line := "Those wings suit you. The whole Glade must look tiny from above."
@export var skin_color := Color(0.74, 0.48, 0.3)
@export var hair_color := Color(0.12, 0.055, 0.025)
@export var tunic_color := Color(0.2, 0.48, 0.24)
@export var trouser_color := Color(0.13, 0.16, 0.12)
@export var boot_color := Color(0.2, 0.09, 0.035)
@export var accent_color := Color(0.95, 0.63, 0.12)
@export var has_beard := false
@export var long_hair := false
@export var show_wings := false
@export var hide_when_attacked := false

var dialogue_index := 0
var winged_line_used := false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("village_npc")
	add_to_group("ambient_villager")
	_build_collision()
	_build_visual()
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	_apply_story_visibility(GameState.get_story_flag(&"glade_attacked"))


func interaction_text() -> String:
	return "Talk to %s" % character_name


func interact(_player: Node) -> void:
	var line := "Welcome to the Glade."
	if GameState.get_story_flag(&"glade_attacked"):
		line = attacked_line
	elif GameState.get_story_flag(&"has_wings") and not winged_line_used:
		line = winged_line
		winged_line_used = true
	elif not dialogue_lines.is_empty():
		line = dialogue_lines[dialogue_index % dialogue_lines.size()]
		dialogue_index += 1
	message_requested.emit("%s: %s" % [character_name, line])


func ambient_summary() -> Dictionary:
	return {
		"name": character_name,
		"dialogue_count": dialogue_lines.size(),
		"interactable": is_in_group("interactable"),
	}


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"glade_attacked":
		_apply_story_visibility(value)


func _apply_story_visibility(attacked: bool) -> void:
	var available := not (hide_when_attacked and attacked)
	visible = available
	collision_layer = 1 if available else 0
	if available and not is_in_group("interactable"):
		add_to_group("interactable")
	elif not available and is_in_group("interactable"):
		remove_from_group("interactable")


func _build_collision() -> void:
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.46
	shape.height = 2.65
	collision.shape = shape
	collision.position = Vector3(0, 1.32, 0)
	add_child(collision)


func _build_visual() -> void:
	var visual = HUMANOID_VISUAL.instantiate()
	visual.name = "%sVisual" % character_name
	visual.skin_color = skin_color
	visual.hair_color = hair_color
	visual.tunic_color = tunic_color
	visual.trouser_color = trouser_color
	visual.boot_color = boot_color
	visual.accent_color = accent_color
	visual.has_beard = has_beard
	visual.long_hair = long_hair
	visual.show_wings = show_wings
	visual.rotation.y = PI
	add_child(visual)

	var nameplate := Label3D.new()
	nameplate.name = "Nameplate"
	nameplate.text = character_name.to_upper()
	nameplate.position = Vector3(0, 3.15, 0)
	nameplate.font_size = 34
	nameplate.modulate = Color(0.92, 1.0, 0.82)
	nameplate.outline_size = 8
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(nameplate)
