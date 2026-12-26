extends "res://src/combat/enemy.gd"

const GIN_SCENE := preload("res://src/combat/enemy.tscn")

var invulnerable := false
var active_gins := 0
var phase_timer := 5.5
var phase_count := 0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if invulnerable or health <= 0:
		return
	phase_timer -= delta
	if phase_timer <= 0.0 and phase_count < 3:
		summon_gins()


func take_damage(amount: int) -> int:
	if invulnerable:
		AudioManager.play_sfx("locked", 0.72, 0.5)
		return 0
	return super.take_damage(amount)


func summon_gins() -> void:
	if invulnerable or health <= 0:
		return
	invulnerable = true
	AudioManager.play_sfx("portal", 0.72, 1.5)
	phase_count += 1
	active_gins = 3
	$Visual.set_silver(true)
	$Health.text = "GIN SHIELD"
	for index in range(3):
		var angle := TAU * float(index) / 3.0
		var gin = GIN_SCENE.instantiate()
		gin.enemy_id = &"tiberius_gin"
		gin.defeated_flag = &""
		gin.defeat_message = ""
		gin.max_health = 82
		gin.damage = 12
		gin.position = global_position + Vector3(cos(angle) * 4.5, 0, sin(angle) * 4.5)
		gin.defeated.connect(_on_gin_defeated)
		get_parent().add_child(gin)


func _on_gin_defeated(enemy_id_value: StringName) -> void:
	if enemy_id_value != &"tiberius_gin":
		return
	active_gins = maxi(0, active_gins - 1)
	if active_gins == 0:
		invulnerable = false
		phase_timer = 6.5
		$Visual.set_silver(false)
		_update_health_label()
