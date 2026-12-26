extends CharacterBody3D

signal interaction_target_changed(prompt: String)
signal health_changed(current: int, maximum: int)
signal message_requested(message: String)
signal combat_state_changed(active: bool)
signal aura_charge_changed(portion: float, charging: bool)

const JUMP_BUFFER_SECONDS := 0.12
const LEDGE_GRACE_SECONDS := 0.10

@export var move_speed := 8.5
@export var sprint_multiplier := 1.75
@export var flight_move_multiplier := 1.45
@export var wade_speed_multiplier := 0.78
@export var swim_speed_multiplier := 0.68
@export var acceleration := 24.0
@export var jump_velocity := 8.0
@export var mouse_sensitivity := 0.0025
@export var controller_camera_speed := 2.4
@export var camera_smoothing := 13.0
@export var camera_zoom_smoothing := 10.0
@export var camera_min_distance := 3.4
@export var camera_max_distance := 10.5
@export var camera_zoom_step := 0.85
@export var flight_velocity := 5.0
@export var attack_range := 3.7
@export var aura_charge_minimum := 0.42
@export var aura_charge_maximum := 1.65
@export var aura_burst_cost := 4
@export var hit_invulnerability := 0.72
@export var respawn_invulnerability := 2.0
@export var respawn_delay := 0.85
@export var fall_rescue_height := -12.0
@export var winged_fall_rescue_height := -32.0

@onready var visuals: Node3D = $Visuals
@onready var camera_yaw: Node3D = $CameraYaw
@onready var spring_arm: SpringArm3D = $CameraYaw/SpringArm3D
@onready var camera: Camera3D = $CameraYaw/SpringArm3D/Camera3D
@onready var wings: Node3D = $Visuals

var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 18.0))
var current_interactable: Node
var attack_cooldown := 0.0
var spawn_position := Vector3.ZERO
var target_camera_yaw := 0.0
var target_camera_pitch := deg_to_rad(-20.0)
var target_camera_distance := 7.0
var invulnerability_time := 0.0
var recovering_from_defeat := false
var combat_active := false
var sprinting := false
var base_camera_fov := 65.0
var aura_charging := false
var aura_charge_time := 0.0
var aura_charge_effect: MeshInstance3D
var equipped_weapon_id: StringName = &"fists"
var water_contacts: Dictionary = {}
var swimming := false
var jump_buffer := 0.0
var ledge_grace := 0.0
var water_splash_cooldown := 0.0
var fall_warning_cooldown := 0.0


func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	_update_wings(GameState.get_story_flag(&"has_wings"))
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	GameState.progression_changed.connect(_sync_equipped_weapon)
	_sync_equipped_weapon()
	target_camera_yaw = camera_yaw.rotation.y
	target_camera_pitch = spring_arm.rotation.x
	target_camera_distance = spring_arm.spring_length
	base_camera_fov = camera.fov
	spring_arm.add_excluded_object(get_rid())
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		target_camera_yaw = wrapf(
			target_camera_yaw - event.relative.x * mouse_sensitivity, -PI, PI
		)
		target_camera_pitch = clamp(
			target_camera_pitch - event.relative.y * mouse_sensitivity,
			deg_to_rad(-65.0),
			deg_to_rad(-6.0)
		)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(-camera_zoom_step)
			get_viewport().set_input_as_handled()
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(camera_zoom_step)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)
	elif event.is_action_pressed("camera_reset"):
		reset_camera()
	elif event.is_action_pressed("interact"):
		if is_instance_valid(current_interactable) and current_interactable.has_method("interact"):
			AudioManager.play_sfx("interact", 1.0 + randf_range(-0.025, 0.025))
			current_interactable.interact(self)
	elif event.is_action_pressed("aura_burst"):
		_begin_aura_charge()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("aura_burst"):
		_release_aura_burst()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("attack"):
		_attack()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var camera_blend := 1.0 - exp(-camera_smoothing * delta)
	var zoom_blend := 1.0 - exp(-camera_zoom_smoothing * delta)
	camera_yaw.rotation.y = lerp_angle(camera_yaw.rotation.y, target_camera_yaw, camera_blend)
	spring_arm.rotation.x = lerp_angle(
		spring_arm.rotation.x, target_camera_pitch, camera_blend
	)
	spring_arm.spring_length = lerpf(
		spring_arm.spring_length, target_camera_distance, zoom_blend
	)
	camera.fov = lerpf(camera.fov, base_camera_fov + (5.0 if sprinting else 0.0), camera_blend)


func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	invulnerability_time = maxf(0.0, invulnerability_time - delta)
	_update_aura_charge(delta)
	_update_interaction_target()
	_update_combat_state()
	_update_controller_camera(delta)
	fall_warning_cooldown = maxf(0.0, fall_warning_cooldown - delta)
	if not recovering_from_defeat:
		_check_world_fall()
	if recovering_from_defeat:
		jump_buffer = 0.0
		ledge_grace = 0.0
		_cancel_aura_charge()
		sprinting = false
		velocity = Vector3.ZERO
		return
	water_splash_cooldown = maxf(0.0, water_splash_cooldown - delta)
	var water_state := _current_water_state()
	var in_water := not water_state.is_empty()
	var water_surface := float(water_state.get("surface_height", -1000.0))
	swimming = (
		in_water
		and bool(water_state.get("deep_water", false))
		and global_position.y < water_surface - 0.52
	)
	var flying := GameState.get_story_flag(&"has_wings") and Input.is_action_pressed("flight")
	if flying:
		velocity.y = move_toward(velocity.y, flight_velocity, 18.0 * delta)
	elif swimming:
		var swim_height := water_surface - 1.02
		var buoyancy_target := clampf((swim_height - global_position.y) * 3.2, -1.8, 2.4)
		velocity.y = move_toward(velocity.y, buoyancy_target, 7.5 * delta)
	elif not is_on_floor():
		velocity.y -= gravity * delta
	_update_jump(delta, flying, water_surface)

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	sprinting = (
		Input.is_action_pressed("sprint")
		and input_vector.length_squared() > 0.01
		and not flying
		and not in_water
	)
	var forward := -camera_yaw.global_transform.basis.z
	var right := camera_yaw.global_transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := right * input_vector.x - forward * input_vector.y
	var target_speed := move_speed
	if flying:
		target_speed *= flight_move_multiplier
	elif swimming:
		target_speed *= swim_speed_multiplier
	elif in_water:
		target_speed *= wade_speed_multiplier
	elif sprinting:
		target_speed *= sprint_multiplier
	var target_velocity := direction * target_speed
	velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
	if direction.length_squared() > 0.01:
		visuals.rotation.y = lerp_angle(
			visuals.rotation.y,
			atan2(direction.x, direction.z),
			min(1.0, delta * 10.0)
		)
	move_and_slide()
	_update_water_splashes(direction, in_water, swimming, water_surface)


func _update_jump(delta: float, flying: bool, water_surface: float) -> void:
	var pressed := Input.is_action_just_pressed("jump")
	if swimming or (flying and not is_on_floor()):
		jump_buffer = 0.0
		ledge_grace = 0.0
		if pressed and swimming:
			velocity.y = 3.1
			_spawn_water_splash(water_surface, true)
		return
	jump_buffer = JUMP_BUFFER_SECONDS if pressed else maxf(0.0, jump_buffer - delta)
	ledge_grace = LEDGE_GRACE_SECONDS if is_on_floor() else maxf(0.0, ledge_grace - delta)
	if jump_buffer > 0.0 and ledge_grace > 0.0:
		jump_buffer = 0.0
		ledge_grace = 0.0
		velocity.y = jump_velocity
		AudioManager.play_sfx("jump", 1.0 + randf_range(-0.035, 0.035))


func enter_water(
	volume: Area3D, surface_height: float, deep_water: bool, water_label: String
) -> void:
	var was_dry := water_contacts.is_empty()
	water_contacts[volume.get_instance_id()] = {
		"volume": volume,
		"surface_height": surface_height,
		"deep_water": deep_water,
		"water_label": water_label,
	}
	if was_dry:
		_spawn_water_splash(surface_height, true)


func exit_water(volume: Area3D) -> void:
	water_contacts.erase(volume.get_instance_id())
	if water_contacts.is_empty():
		swimming = false


func _current_water_state() -> Dictionary:
	var state: Dictionary = {}
	var expired: Array[int] = []
	for contact_id in water_contacts:
		var contact: Dictionary = water_contacts[contact_id]
		if not is_instance_valid(contact.get("volume")):
			expired.append(int(contact_id))
			continue
		var contact_surface := float(contact.get("surface_height", -1000.0))
		var current_surface := float(state.get("surface_height", -1000.0))
		if (
			state.is_empty()
			or contact_surface > current_surface + 0.001
			or (
				absf(contact_surface - current_surface) <= 0.001
				and bool(contact.get("deep_water", false))
				and not bool(state.get("deep_water", false))
			)
		):
			state = contact
	for contact_id in expired:
		water_contacts.erase(contact_id)
	return state


func _update_water_splashes(
	direction: Vector3, in_water: bool, is_swimming: bool, water_surface: float
) -> void:
	if not in_water or direction.length_squared() <= 0.04 or water_splash_cooldown > 0.0:
		return
	water_splash_cooldown = 0.32 if is_swimming else 0.46
	_spawn_water_splash(water_surface, is_swimming)


func _spawn_water_splash(surface_height: float, large: bool) -> void:
	if surface_height < -100.0 or not is_inside_tree():
		return
	water_splash_cooldown = maxf(water_splash_cooldown, 0.26)
	AudioManager.play_sfx("splash", 0.94 + randf_range(-0.06, 0.08), -1.0)
	var splash := Node3D.new()
	splash.name = "WaterSplash"
	splash.add_to_group("water_splash")
	get_parent().add_child(splash)
	splash.global_position = Vector3(global_position.x, surface_height + 0.035, global_position.z)
	var tween := splash.create_tween().set_parallel(true)
	for index in range(2 if large else 1):
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.44 + float(index) * 0.13
		mesh.outer_radius = 0.5 + float(index) * 0.16
		mesh.rings = 24
		mesh.ring_segments = 6
		ring.mesh = mesh
		ring.scale = Vector3.ONE * (0.45 + float(index) * 0.12)
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.64, 0.94, 1.0, 0.7 - float(index) * 0.16)
		material.emission_enabled = true
		material.emission = Color(0.12, 0.62, 0.9)
		material.emission_energy_multiplier = 1.6
		ring.material_override = material
		splash.add_child(ring)
		tween.tween_property(ring, "scale", Vector3.ONE * (2.0 + float(index) * 0.5), 0.48)
		tween.tween_property(material, "albedo_color", Color(0.64, 0.94, 1.0, 0.0), 0.48)
	tween.chain().tween_callback(splash.queue_free)


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"has_wings":
		_update_wings(value)
		if value:
			message_requested.emit("Wings earned! You can fly now.")


func _update_wings(visible: bool) -> void:
	wings.set_wings_visible(visible)


func _update_interaction_target() -> void:
	var nearest: Node
	var nearest_distance := 3.2
	for candidate in get_tree().get_nodes_in_group("interactable"):
		if not candidate is Node3D or candidate.is_queued_for_deletion() or not candidate.is_visible_in_tree():
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest == current_interactable:
		return
	current_interactable = nearest
	var prompt := ""
	if is_instance_valid(current_interactable) and current_interactable.has_method("interaction_text"):
		prompt = current_interactable.interaction_text()
	interaction_target_changed.emit(prompt)


func _attack() -> void:
	if attack_cooldown > 0.0 or recovering_from_defeat:
		return
	if aura_charging:
		return
	var weapon: Dictionary = GameState.get_equipped_weapon_data()
	var weapon_name := str(weapon.get("name", "Stormforged Fists"))
	var damage := int(weapon.get("damage", 8))
	var effective_range := minf(attack_range, float(weapon.get("range", 2.35)))
	attack_cooldown = float(weapon.get("cooldown", 0.36))
	visuals.play_attack()
	AudioManager.play_sfx("melee_swing", 1.0 + randf_range(-0.05, 0.05))
	var nearest: Node
	var nearest_distance := effective_range
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node3D or candidate.is_queued_for_deletion() or not candidate.is_visible_in_tree():
			continue
		var offset: Vector3 = candidate.global_position - global_position
		var distance := Vector2(offset.x, offset.z).length()
		if absf(offset.y) < 2.4 and distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	_spawn_melee_swing(is_instance_valid(nearest), effective_range)
	if is_instance_valid(nearest) and nearest.has_method("take_damage"):
		var dealt: int = nearest.take_damage(damage)
		if dealt == 0:
			message_requested.emit("Shielded! Defeat the gins to break the shield.")
			return
		var previous_aura := int(GameState.player.aura)
		var gained := GameState.add_aura(1) - previous_aura
		var feedback := "%s: %d damage" % [weapon_name, dealt]
		message_requested.emit(feedback + ("  •  Aura +1" if gained > 0 else ""))


func _begin_aura_charge() -> void:
	if aura_charging or recovering_from_defeat or attack_cooldown > 0.0:
		return
	if int(GameState.player.get("aura", 0)) < aura_burst_cost:
		AudioManager.play_sfx("locked")
		message_requested.emit("Not enough Aura. Land regular attacks to recharge it.")
		return
	aura_charging = true
	aura_charge_time = 0.0
	aura_charge_changed.emit(0.0, true)
	if visuals.has_method("set_aura_charging"):
		visuals.set_aura_charging(true)
	_spawn_aura_charge_effect()


func _update_aura_charge(delta: float) -> void:
	if not aura_charging:
		return
	aura_charge_time = minf(aura_charge_maximum, aura_charge_time + delta)
	var portion := clampf(aura_charge_time / aura_charge_maximum, 0.0, 1.0)
	aura_charge_changed.emit(portion, true)
	if is_instance_valid(aura_charge_effect):
		aura_charge_effect.scale = Vector3.ONE * lerpf(0.12, 0.72, portion)
		aura_charge_effect.rotation.y += delta * (2.0 + portion * 5.0)


func _release_aura_burst() -> void:
	if not aura_charging:
		return
	var held_time := aura_charge_time
	_cancel_aura_charge()
	if held_time < aura_charge_minimum:
		message_requested.emit("Hold Aura Burst longer, then release at full charge.")
		return
	if not GameState.spend_aura(aura_burst_cost):
		AudioManager.play_sfx("locked")
		return
	var charge := clampf(
		(held_time - aura_charge_minimum) / (aura_charge_maximum - aura_charge_minimum),
		0.0,
		1.0
	)
	var radius := lerpf(3.4, 5.8, charge)
	var damage := int(round(lerpf(52.0, 104.0, charge))) + int(GameState.player.get("level", 1)) * 2
	var hit_count := 0
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if not candidate is Node3D or not candidate.has_method("take_damage"):
			continue
		var offset: Vector3 = candidate.global_position - global_position
		if absf(offset.y) <= 3.4 and Vector2(offset.x, offset.z).length() <= radius:
			if candidate.take_damage(damage) > 0:
				hit_count += 1
	if visuals.has_method("play_aura_burst"):
		visuals.play_aura_burst()
	else:
		visuals.play_attack()
	AudioManager.play_sfx("aura_strike", 0.88 + charge * 0.22, 2.0)
	_spawn_aura_burst(hit_count, radius, charge)
	attack_cooldown = 0.7
	message_requested.emit(
		"AURA BURST: %d damage  •  %d target%s" % [
			damage,
			hit_count,
			"" if hit_count == 1 else "s",
		]
	)


func _cancel_aura_charge() -> void:
	if not aura_charging and not is_instance_valid(aura_charge_effect):
		return
	aura_charging = false
	aura_charge_time = 0.0
	aura_charge_changed.emit(0.0, false)
	if visuals.has_method("set_aura_charging"):
		visuals.set_aura_charging(false)
	if is_instance_valid(aura_charge_effect):
		aura_charge_effect.queue_free()
	aura_charge_effect = null


func take_damage(amount: int) -> void:
	if amount <= 0 or invulnerability_time > 0.0 or recovering_from_defeat:
		return
	invulnerability_time = hit_invulnerability
	AudioManager.play_sfx("player_hurt", 1.0 + randf_range(-0.03, 0.03))
	if visuals.has_method("play_hit"):
		visuals.play_hit()
	var health := int(GameState.player.get("health", 100)) - maxi(amount, 0)
	GameState.set_player_health(health)
	health_changed.emit(
		int(GameState.player.get("health", 0)), int(GameState.player.get("max_health", 100))
	)
	if health <= 0:
		call_deferred("_recover_from_defeat")


func set_checkpoint(position_value: Vector3) -> void:
	spawn_position = position_value
	jump_buffer = 0.0
	ledge_grace = 0.0


func combat_summary() -> Dictionary:
	var weapon: Dictionary = GameState.get_equipped_weapon_data()
	return {
		"attack_range": attack_range,
		"regular_attack_damage": int(weapon.get("damage", 8)),
		"equipped_weapon": String(GameState.get_equipped_weapon_id()),
		"aura_burst_is_charged": aura_charge_maximum > aura_charge_minimum,
		"aura_burst_cost": aura_burst_cost,
		"aura_burst_max_damage": 104 + int(GameState.player.get("level", 1)) * 2,
		"move_speed": move_speed,
		"sprint_speed": move_speed * sprint_multiplier,
		"wade_speed": move_speed * wade_speed_multiplier,
		"swim_speed": move_speed * swim_speed_multiplier,
		"water_contacts": water_contacts.size(),
		"swimming": swimming,
		"hit_invulnerability": hit_invulnerability,
		"respawn_invulnerability": respawn_invulnerability,
		"fall_rescue_height": fall_rescue_height,
		"winged_fall_rescue_height": winged_fall_rescue_height,
		"rescue_count": GameState.get_rescue_count(),
		"recovering": recovering_from_defeat,
	}


func rescue_from_fall(
	return_position := Vector3(INF, INF, INF),
	rescue_message := "Cadin fell beyond the cloud edge. A Glade rescue team is bringing him back…"
) -> void:
	if recovering_from_defeat:
		return
	recovering_from_defeat = true
	velocity = Vector3.ZERO
	_cancel_aura_charge()
	var rescue_number := GameState.record_rescue()
	AudioManager.play_sfx("portal", 0.82, -1.5)
	if visuals.has_method("play_defeat"):
		visuals.play_defeat()
	message_requested.emit("RESCUE %d — %s" % [rescue_number, rescue_message])
	await get_tree().create_timer(respawn_delay).timeout
	var destination := spawn_position
	if not is_inf(return_position.x) and not is_inf(return_position.y) and not is_inf(return_position.z):
		destination = return_position
	global_position = destination
	velocity = Vector3.ZERO
	water_contacts.clear()
	swimming = false
	GameState.set_player_health(int(GameState.player.get("max_health", 100)))
	health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	invulnerability_time = respawn_invulnerability
	recovering_from_defeat = false
	if visuals.has_method("play_recover"):
		visuals.play_recover()
	message_requested.emit("Rescued at the last safe point — protected briefly.")


func _check_world_fall() -> void:
	var has_wings := GameState.get_story_flag(&"has_wings")
	var rescue_height := winged_fall_rescue_height if has_wings else fall_rescue_height
	if global_position.y < rescue_height:
		var detail := (
			"Even with wings, Cadin fell below the recoverable cloud layer."
			if has_wings
			else "Without wings, Cadin could not recover from the cloud edge."
		)
		rescue_from_fall(spawn_position, detail)
	elif has_wings and global_position.y < fall_rescue_height and fall_warning_cooldown <= 0.0:
		fall_warning_cooldown = 3.0
		message_requested.emit("Wings can still save this fall — hold Shift or the right bumper to climb!")


func _recover_from_defeat() -> void:
	if recovering_from_defeat:
		return
	recovering_from_defeat = true
	velocity = Vector3.ZERO
	if visuals.has_method("play_defeat"):
		visuals.play_defeat()
	message_requested.emit("Cadin was overwhelmed. Returning to the last safe point…")
	await get_tree().create_timer(respawn_delay).timeout
	global_position = spawn_position
	velocity = Vector3.ZERO
	GameState.set_player_health(int(GameState.player.get("max_health", 100)))
	health_changed.emit(
		int(GameState.player.get("health", 100)), int(GameState.player.get("max_health", 100))
	)
	invulnerability_time = respawn_invulnerability
	recovering_from_defeat = false
	if visuals.has_method("play_recover"):
		visuals.play_recover()
	message_requested.emit("Recovered — you are protected briefly.")


func _update_combat_state() -> void:
	var active := false
	for candidate in get_tree().get_nodes_in_group("enemy"):
		if candidate is Node3D and global_position.distance_to(candidate.global_position) <= 11.0:
			active = true
			break
	if active != combat_active:
		combat_active = active
		combat_state_changed.emit(combat_active)


func _spawn_aura_charge_effect() -> void:
	aura_charge_effect = MeshInstance3D.new()
	aura_charge_effect.name = "AuraCharge"
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.72
	mesh.outer_radius = 0.9
	mesh.rings = 24
	mesh.ring_segments = 8
	aura_charge_effect.mesh = mesh
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.14, 0.78, 1.0, 0.58)
	material.emission_enabled = true
	material.emission = Color(0.03, 0.52, 1.0)
	material.emission_energy_multiplier = 3.1
	aura_charge_effect.material_override = material
	aura_charge_effect.position = Vector3(0, 1.25, 0)
	aura_charge_effect.rotation.x = PI * 0.5
	aura_charge_effect.scale = Vector3.ONE * 0.12
	add_child(aura_charge_effect)


func _spawn_aura_burst(hit_count: int, radius: float, charge: float) -> void:
	var burst := MeshInstance3D.new()
	burst.name = "AuraBurst"
	burst.add_to_group("combat_effect")
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	burst.mesh = mesh
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_FRONT
	material.albedo_color = Color(0.12, 0.7, 1.0, 0.42 if hit_count > 0 else 0.28)
	material.emission_enabled = true
	material.emission = Color(0.02, 0.48, 1.0).lerp(Color(0.48, 0.94, 1.0), charge)
	material.emission_energy_multiplier = 3.2
	burst.material_override = material
	get_parent().add_child(burst)
	burst.global_position = global_position + Vector3(0, 1.25, 0)
	burst.scale = Vector3.ONE * 0.05
	var tween := burst.create_tween().set_parallel(true)
	tween.tween_property(
		burst, "scale", Vector3.ONE * radius, 0.34
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color", Color(0.12, 0.7, 1.0, 0.0), 0.34)
	tween.chain().tween_callback(burst.queue_free)


func _spawn_melee_swing(hit: bool, effective_range: float) -> void:
	var root := Node3D.new()
	root.name = "WeaponSwing"
	root.add_to_group("combat_effect")
	get_parent().add_child(root)
	root.global_position = global_position + Vector3(0, 1.25, 0)
	root.rotation.y = visuals.rotation.y
	for index in range(3):
		var slash := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.075, 0.075, effective_range * (0.72 + index * 0.08))
		slash.mesh = mesh
		slash.position = Vector3((index - 1) * 0.17, index * 0.12, effective_range * 0.34)
		slash.rotation = Vector3(0.0, (index - 1) * 0.1, -0.55 + index * 0.23)
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.88, 0.96, 1.0, 0.68 if hit else 0.4)
		material.emission_enabled = true
		material.emission = Color(0.22, 0.62, 0.92)
		material.emission_energy_multiplier = 2.0
		slash.material_override = material
		root.add_child(slash)
		root.create_tween().tween_property(material, "albedo_color", Color(0.5, 0.8, 1, 0), 0.2)
	var tween := root.create_tween()
	tween.tween_property(root, "rotation:y", root.rotation.y + 0.82, 0.2).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(root.queue_free)


func _sync_equipped_weapon() -> void:
	var next_weapon := GameState.get_equipped_weapon_id()
	if equipped_weapon_id == next_weapon and visuals.has_method("set_weapon"):
		return
	equipped_weapon_id = next_weapon
	if visuals.has_method("set_weapon"):
		visuals.set_weapon(equipped_weapon_id)


func _update_controller_camera(delta: float) -> void:
	var look := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	)
	if look.length() >= 0.18:
		target_camera_yaw = wrapf(
			target_camera_yaw - look.x * controller_camera_speed * delta, -PI, PI
		)
		target_camera_pitch = clamp(
			target_camera_pitch - look.y * controller_camera_speed * delta,
			deg_to_rad(-65.0),
			deg_to_rad(-6.0)
		)
	if Input.is_action_just_pressed("camera_zoom_in"):
		_zoom_camera(-camera_zoom_step)
	elif Input.is_action_just_pressed("camera_zoom_out"):
		_zoom_camera(camera_zoom_step)


func _zoom_camera(amount: float) -> void:
	target_camera_distance = clampf(
		target_camera_distance + amount, camera_min_distance, camera_max_distance
	)


func reset_camera() -> void:
	target_camera_yaw = wrapf(visuals.rotation.y - PI, -PI, PI)
	target_camera_pitch = deg_to_rad(-20.0)
	target_camera_distance = 7.0


func camera_control_summary() -> Dictionary:
	return {
		"orbit": mouse_sensitivity > 0.0 and controller_camera_speed > 0.0,
		"zoom_min": camera_min_distance,
		"zoom_max": camera_max_distance,
		"collision": spring_arm.collision_mask != 0,
	}
