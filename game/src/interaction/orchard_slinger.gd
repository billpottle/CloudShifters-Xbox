extends Node3D

const WINDUP := 0.95
const FLIGHT := 1.15
const REST := 2.1
const SPAN := 20.0

var clock := 0.0
var warning: MeshInstance3D
var seed: MeshInstance3D
var hit_this_shot := false


func build(props: PropFactory, delay: float) -> void:
	clock = -delay
	var wood := props.material("slinger_timber", Color("#815132"), PropFactory.WOOD_TEXTURE)
	var amber := props.material("slinger_glass", Color("#ffbb43"), "", 1, Color("#cb741d"))
	props._cylinder(self, Vector3.UP * 0.63, 0.48, 0.72, 1.3, wood, 8)
	props._box(self, Vector3(0.38, 1.18, 0), Vector3(1.18, 0.45, 0.56), wood)
	warning = props._box(self, Vector3(SPAN / 2, 0.32, 0), Vector3(SPAN, 0.06, 0.13), amber)
	seed = props._sphere(self, Vector3.ZERO, Vector3(0.55, 0.36, 0.36), amber)
	warning.hide()
	seed.hide()


func _physics_process(delta: float) -> void:
	if GameState.get_quest_state(&"acorn_badge") != "active":
		queue_free()
		return
	clock += delta
	if clock >= WINDUP + FLIGHT + REST:
		clock = 0.0
		hit_this_shot = false
	warning.visible = clock >= 0 and clock < WINDUP
	if warning.visible:
		warning.scale.z = 1.0 + 2.0 * clock / WINDUP
	seed.visible = clock >= WINDUP and clock < WINDUP + FLIGHT
	if not seed.visible:
		return
	seed.position = Vector3(SPAN * (clock - WINDUP) / FLIGHT, 1.05, 0)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if not hit_this_shot and player and seed.global_position.distance_to(player.global_position + Vector3.UP * 0.85) < 0.95:
		hit_this_shot = true
		player.take_damage(5)
