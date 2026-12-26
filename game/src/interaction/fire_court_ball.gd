extends Node3D

signal scored(badge_id: StringName)
signal message_requested(message: String)

const badge_id := &"fire_ball_badge"
const SHOT_DISTANCE := 22.0
const CATCH_RADIUS := 1.65

var token_name: String
var collected_flag: StringName
var goals: Array[Node3D]
var matching_goal: Node3D
var ball_mesh: MeshInstance3D
var aim: MeshInstance3D
var in_flight := false


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("school_waypoint")


func interaction_text() -> String:
	return "Kick %s" % token_name


func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var offset := global_position - player.global_position
	aim.visible = not in_flight and offset.length() < 3.2
	if aim.visible:
		aim.rotation.y = atan2(offset.x, offset.z)
		aim.position = Vector3(offset.x, 0, offset.z).normalized() * 1.75


func interact(player: Node3D) -> void:
	if in_flight or GameState.get_quest_state(badge_id) != "active":
		return
	var offset := global_position - player.global_position
	var direction := Vector3(offset.x, 0, offset.z).normalized()
	if direction.length_squared() < 0.5:
		message_requested.emit("Stand behind the ball to aim your kick.")
		return
	var travel := SHOT_DISTANCE
	var hit: Node3D
	for goal in goals:
		var to_goal := goal.global_position - global_position
		to_goal.y = 0
		var along := to_goal.dot(direction)
		if along > 0 and along < travel and (to_goal - direction * along).length() <= CATCH_RADIUS:
			hit = goal
			travel = along
	in_flight = true
	aim.hide()
	AudioManager.play_sfx("melee_swing")
	var destination := direction * travel
	if hit:
		destination = to_local(hit.global_position) + Vector3.UP * 0.6
	var tween := create_tween()
	tween.tween_method(_move_ball.bind(destination), 0.0, 1.0, travel / 17.0)
	await tween.finished
	if hit == matching_goal:
		GameState.set_story_flag(collected_flag, true)
		matching_goal.get_node("Flame").hide()
		AudioManager.play_sfx("switch")
		GameState.add_gold(2)
		scored.emit(badge_id)
		queue_free()
	else:
		message_requested.emit("Wrong hearth. Match the crest on your ball." if hit else "Wide! Circle behind the ball and line up the aim stripe.")
		AudioManager.play_sfx("locked")
		var recall := create_tween()
		recall.tween_property(ball_mesh, "position", Vector3.ZERO, 0.45).set_trans(Tween.TRANS_QUAD)
		await recall.finished
		in_flight = false


func _move_ball(portion: float, destination: Vector3) -> void:
	ball_mesh.position = destination * portion + Vector3.UP * sin(portion * PI) * 1.3
	ball_mesh.rotation.x = portion * TAU * 2.0
