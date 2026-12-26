extends "res://src/combat/enemy.gd"

const GIN_SCENE := preload("res://src/combat/enemy.tscn")

var invulnerable := false
var phase_timer := 4.0
var active_gins := 0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if invulnerable or health <= 0:
		return
	phase_timer -= delta
	if phase_timer <= 0.0:
		summon_gins()


func take_damage(amount: int) -> int:
	if invulnerable:
		AudioManager.play_sfx("locked", 0.78, -1.0)
		return 0
	return super.take_damage(amount)


func summon_gins() -> void:
	if invulnerable or health <= 0:
		return
	invulnerable = true
	AudioManager.play_sfx("portal", 0.82, 1.0)
	active_gins = 2
	$Visual.set_silver(true)
	$Health.text = "INVULNERABLE"
	for index in range(2):
		var gin = GIN_SCENE.instantiate()
		gin.enemy_id = &"cypher_gin"
		gin.defeated_flag = &""
		gin.defeat_message = ""
		gin.max_health = 68
		gin.damage = 8
		gin.position = global_position + Vector3(-2.5 if index == 0 else 2.5, 0, 1.5)
		gin.defeated.connect(_on_gin_defeated)
		get_parent().add_child(gin)


func _on_gin_defeated(enemy_id_value: StringName) -> void:
	if enemy_id_value != &"cypher_gin":
		return
	active_gins = maxi(0, active_gins - 1)
	if active_gins == 0:
		invulnerable = false
		phase_timer = 4.0
		$Visual.set_silver(false)
		_update_health_label()
