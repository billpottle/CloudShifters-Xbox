extends Node3D

@export var use_authored_model := true
@export var show_wings := false

@onready var authored_model: Node3D = $CadenModel
@onready var legacy_wings: Node3D = $LegacyWings

var animation_player: AnimationPlayer
var equipped_weapon_mesh: MeshInstance3D
# Compatibility aliases retained for gameplay/tests that used HumanoidVisual directly.
var weapon_root: Node3D
var weapon_blade: MeshInstance3D
var current_animation: StringName = &""
var current_weapon_id: StringName = &"fists"
var action_time := 0.0
var hit_time := 0.0
var defeated := false
var aura_charging := false


func _ready() -> void:
	authored_model.visible = use_authored_model
	if use_authored_model:
		_hide_legacy_body()
	animation_player = authored_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	equipped_weapon_mesh = authored_model.find_child("EquippedWeapon", true, false) as MeshInstance3D
	weapon_root = equipped_weapon_mesh
	weapon_blade = equipped_weapon_mesh
	_configure_animation_loops()
	set_wings_visible(show_wings)
	set_weapon(GameState.get_equipped_weapon_id())
	_play_animation(&"Idle")


func _process(delta: float) -> void:
	if not use_authored_model:
		return
	hit_time = maxf(0.0, hit_time - delta)
	if defeated:
		rotation.z = lerp_angle(rotation.z, 1.30, minf(1.0, delta * 7.0))
		return
	if hit_time > 0.0:
		rotation.z = sin(hit_time * 42.0) * 0.07
	else:
		rotation.z = lerp_angle(rotation.z, 0.0, minf(1.0, delta * 10.0))
	if action_time > 0.0:
		action_time = maxf(0.0, action_time - delta)
		if action_time <= 0.0:
			current_animation = &""
		return
	if aura_charging:
		_play_animation(&"AuraCharge")
		return
	var body := get_parent() as CharacterBody3D
	if body == null:
		_play_animation(&"Idle")
		return
	if not body.is_on_floor():
		_play_animation(&"Jump")
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	if speed < 0.15:
		_play_animation(&"Idle")
	elif bool(body.get("sprinting")) or speed > 10.0:
		_play_animation(&"Sprint", clampf(speed / 14.875, 0.82, 1.35))
	else:
		_play_animation(&"Run", clampf(speed / 8.5, 0.72, 1.28))


func play_attack() -> void:
	if not use_authored_model:
		legacy_wings.call("play_attack")
		return
	action_time = 0.52
	_play_animation(&"Punch" if current_weapon_id == &"fists" else &"WeaponAttack", 1.0, 0.04)


func play_aura_burst() -> void:
	if not use_authored_model:
		legacy_wings.call("play_attack")
		return
	aura_charging = false
	action_time = 0.56
	_play_animation(&"AuraBurst", 1.0, 0.03)


func set_aura_charging(value: bool) -> void:
	aura_charging = value
	if not use_authored_model:
		return
	if value:
		action_time = 0.0
		_play_animation(&"AuraCharge", 1.0, 0.10)
	elif current_animation == &"AuraCharge":
		current_animation = &""


func play_hit() -> void:
	if not use_authored_model:
		legacy_wings.call("play_hit")
		return
	hit_time = 0.28


func play_defeat() -> void:
	defeated = true
	aura_charging = false
	if not use_authored_model:
		legacy_wings.call("play_defeat")
	elif animation_player != null:
		animation_player.pause()


func play_recover() -> void:
	defeated = false
	rotation.z = 0.0
	if not use_authored_model:
		legacy_wings.call("play_recover")
	else:
		current_animation = &""
		_play_animation(&"Idle")


func set_wings_visible(value: bool) -> void:
	show_wings = value
	if legacy_wings.has_method("set_wings_visible"):
		legacy_wings.set_wings_visible(value)


func set_weapon(weapon_id: StringName) -> void:
	current_weapon_id = weapon_id
	if legacy_wings.has_method("set_weapon"):
		legacy_wings.set_weapon(weapon_id)
	if not is_instance_valid(equipped_weapon_mesh):
		return
	equipped_weapon_mesh.visible = use_authored_model and weapon_id != &"fists"
	for surface_index in equipped_weapon_mesh.mesh.get_surface_count():
		equipped_weapon_mesh.set_surface_override_material(surface_index, null)
	if weapon_id != &"crystal_sword":
		return
	for surface_index in equipped_weapon_mesh.mesh.get_surface_count():
		var source := equipped_weapon_mesh.mesh.surface_get_material(surface_index)
		if source == null:
			continue
		var source_name := source.resource_name
		if source_name.contains("Green_Stone"):
			var crystal := StandardMaterial3D.new()
			crystal.albedo_color = Color(0.45, 0.10, 0.95)
			crystal.emission_enabled = true
			crystal.emission = Color(0.52, 0.12, 1.0)
			crystal.emission_energy_multiplier = 3.2
			crystal.metallic = 0.22
			crystal.roughness = 0.16
			equipped_weapon_mesh.set_surface_override_material(surface_index, crystal)
		elif source_name.contains("Silver"):
			var silver := StandardMaterial3D.new()
			silver.albedo_color = Color(0.72, 0.84, 1.0)
			silver.metallic = 0.88
			silver.roughness = 0.18
			equipped_weapon_mesh.set_surface_override_material(surface_index, silver)


func visual_summary() -> Dictionary:
	var animations: Array[String] = []
	if animation_player != null:
		for animation_name in animation_player.get_animation_list():
			if animation_name != &"RESET":
				animations.append(String(animation_name))
	animations.sort()
	return {
		"part_count": 8,
		"authored_model": use_authored_model and authored_model.visible,
		"animation_count": animations.size(),
		"animations": animations,
		"weapon_socket": authored_model.find_child("WeaponSocket", true, false) != null,
		"weapon_mesh": is_instance_valid(equipped_weapon_mesh),
	}


func animation_runtime_summary() -> Dictionary:
	return {
		"current_animation": String(current_animation),
		"weapon_id": String(current_weapon_id),
		"weapon_visible": is_instance_valid(equipped_weapon_mesh) and equipped_weapon_mesh.visible,
		"aura_charging": aura_charging,
	}


func _configure_animation_loops() -> void:
	if animation_player == null:
		return
	for animation_name in [&"Idle", &"Run", &"Sprint", &"AuraCharge"]:
		if animation_player.has_animation(animation_name):
			animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR


func _play_animation(name: StringName, speed: float = 1.0, blend: float = 0.12) -> void:
	if animation_player == null or not animation_player.has_animation(name):
		return
	animation_player.speed_scale = speed
	if current_animation == name and animation_player.is_playing():
		return
	animation_player.play(name, blend)
	current_animation = name


func _hide_legacy_body() -> void:
	var wing_root := legacy_wings.get_node_or_null("Wings")
	for child in legacy_wings.get_children():
		if child is Node3D and child != wing_root:
			(child as Node3D).visible = false
