extends Node3D

const POINT := preload("res://src/interaction/school_trial_point.gd")
const BALL := preload("res://src/interaction/fire_court_ball.gd")
const TROPHY := preload("res://src/interaction/challenge_token.tscn")
const CRESTS := ["SUN", "MOON", "LEAF"]
const COLORS := [Color("#e59344"), Color("#4097bd"), Color("#69a769")]
const PETE_CLUES := [
	"Take the middle seal.\nStay left of the Moon.\nTake the Sun.",
	"Take the Moon.\nTake the left seal.\nStay right of the Leaf.",
	"Take the Leaf.\nTake the right seal.\nStay right of the Sun.",
]
# Viewed from the instructor, facing down the course.
const PETE_ROWS := [[2, 0, 1], [1, 2, 0], [0, 1, 2]]
const PETE_ANSWERS := [0, 2, 1]

var world: Node3D
var props: PropFactory
var fire: Node3D
var tower: Node3D
var path: Node3D
var hearths: Array[Node3D] = []
var steps: Array[Node3D] = []
var fan: Node3D
var seals: Array[Array] = []
var riddles: Array[Label3D] = []


func build(owner_world: Node3D) -> void:
	world = owner_world
	props = world.prop_factory
	fire = _district("FireCourt", &"fire_ball_badge", -13.0)
	tower = _district("WindTower", &"tower_badge", -11.0)
	path = _district("PetesCrossing", &"path_badge", -8.0)
	_build_hearths()
	_build_tower()
	_build_path()
	_build_cave()


func _district(title: String, badge: StringName, offset_z: float) -> Node3D:
	var district := Node3D.new()
	district.name = title
	var at: Vector3 = world.BADGE_CENTERS[String(badge)]
	district.position = world.authored_to_world(at) + Vector3(0, 0, offset_z)
	add_child(district)
	return district


func _label(parent: Node3D, words: String, at: Vector3, color: Color, reach := 18.0) -> Label3D:
	var label: Label3D = world._create_label(parent, words, at, color, false)
	label.font_size = 52
	label.pixel_size = 0.006
	label.visibility_range_end = reach
	return label


# A dark inlaid crest keeps the game pieces identifiable in bright sunlight
# and gives each color a silhouette that also reads in monochrome.
func _crest(parent: Node3D, index: int, at: Vector3, radius: float) -> MeshInstance3D:
	var outline := PackedVector2Array()
	match index:
		0:
			for i in range(24):
				outline.append(Vector2.from_angle(i * TAU / 24) * (1.0 if i % 2 == 0 else 0.62))
		1:
			for i in range(25):
				var angle := deg_to_rad(58.0 + 244.0 * i / 24)
				outline.append(Vector2(cos(angle), sin(angle)))
			for i in range(1, 16):
				var t := i / 16.0
				outline.append(Vector2(0.53 - 0.77 * sin(t * PI), lerpf(-0.848, 0.848, t)))
		2:
			outline = PackedVector2Array([
				Vector2(-0.78, -0.83), Vector2(-0.9, -0.12), Vector2(-0.55, 0.53),
				Vector2(0.16, 0.86), Vector2(0.92, 0.9), Vector2(0.65, 0.08),
				Vector2(0.25, -0.49), Vector2(-0.52, -0.67), Vector2(0.35, 0.38),
			])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in Geometry2D.triangulate_polygon(outline):
		var xy := outline[vertex] * radius
		surface.set_normal(Vector3.BACK)
		surface.add_vertex(Vector3(xy.x, xy.y, 0))
	var inlay := MeshInstance3D.new()
	inlay.mesh = surface.commit()
	var ink := props.material("crest_enamel", Color("#1d2a38"))
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	inlay.material_override = ink
	inlay.position = at
	parent.add_child(inlay)
	return inlay


func _point(parent: Node3D, badge: StringName, at: Vector3, prompt: String) -> Node3D:
	var point := POINT.new()
	point.position = at
	point.prompt = prompt
	point.token_name = prompt
	point.badge_id = badge
	parent.add_child(point)
	point.add_to_group("interactable")
	return point


func _trophy(parent: Node3D, badge: StringName, at: Vector3) -> void:
	var trophy := TROPHY.instantiate()
	trophy.badge_id = badge
	trophy.collected_flag = StringName("%s_pickup_0" % badge)
	trophy.token_name = "Purple Trophy"
	trophy.position = at
	trophy.collected.connect(world._advance_school_badge)
	parent.add_child(trophy)


func _build_hearths() -> void:
	var floor_mat := props.material("court_slate", Color("#4d5967"), PropFactory.STONE_TEXTURE, 0.5)
	var trim := props.material("court_brass", Color("#ad8751"))
	world._create_box(fire, "KickCourt", Vector3(0, 0.06, -1), Vector3(22, 0.25, 22), floor_mat, true, false)
	for side in [-1, 1]:
		var end_ramp: Node3D = world._create_box(fire, "CourtApron", Vector3(0, -0.07, -1 + side * 12.0), Vector3(22, 0.25, 2.3), floor_mat, true, false)
		end_ramp.rotation.x = side * 0.125
		var side_ramp: Node3D = world._create_box(fire, "CourtApron", Vector3(side * 12.0, -0.07, -1), Vector3(2.3, 0.25, 22), floor_mat, true, false)
		side_ramp.rotation.z = -side * 0.125
		props._box(fire, Vector3(side * 10.6, 0.20, -1), Vector3(0.13, 0.025, 21.4), trim)
		props._box(fire, Vector3(0, 0.20, -1 + side * 10.6), Vector3(21.3, 0.025, 0.13), trim)
	props._box(fire, Vector3(0, 0.20, 4.3), Vector3(21.2, 0.025, 0.09), trim)
	for i in range(3):
		var hearth := Node3D.new()
		hearth.position = Vector3((i - 1) * 6.2, 0.2, -9)
		fire.add_child(hearth)
		hearths.append(hearth)
		var rim := props.material("hearth_metal", Color("#425465"))
		props._cylinder(hearth, Vector3.UP * 0.32, 1.45, 1.05, 0.64, rim, 12)
		var enamel := props.material("hearth_glass", COLORS[i], "", 1, COLORS[i] * 0.3)
		props._cylinder(hearth, Vector3.UP * 0.7, 1.32, 1.44, 0.16, enamel, 12)
		var flames := Node3D.new()
		flames.name = "Flame"
		hearth.add_child(flames)
		for n in range(3):
			var angle := n * TAU / 3
			var tip := props._cylinder(flames, Vector3(cos(angle) * 0.42, 1.45, sin(angle) * 0.42), 0.04, 0.5, 1.45 + 0.3 * n, enamel, 7)
			tip.rotation.z = sin(angle) * 0.22
		# Keep the flame breathing until the matching ball extinguishes it.
		var flicker := flames.create_tween().set_loops()
		flicker.tween_property(flames, "scale:y", 0.84, 0.32 + i * 0.04).set_trans(Tween.TRANS_SINE)
		flicker.tween_property(flames, "scale:y", 1.0, 0.43).set_trans(Tween.TRANS_SINE)
		var flag := StringName("fire_ball_badge_pickup_%d" % i)
		flames.visible = not GameState.get_story_flag(flag) and GameState.get_quest_state(&"fire_ball_badge") != "complete"
		props._box(hearth, Vector3(0, 0.78, 1.25), Vector3(1.42, 1.18, 0.18), enamel)
		_crest(hearth, i, Vector3(0, 0.78, 1.36), 0.48)
		_label(hearth, CRESTS[i], Vector3.UP * 2.9, Color.WHITE, 30)


func start_fire() -> void:
	# Count-only saves used the first remaining pickup slots.
	var remaining := 3 - GameState.get_quest_progress(&"fire_ball_badge")
	for i in range(3):
		var flag := StringName("fire_ball_badge_pickup_%d" % i)
		if GameState.get_story_flag(flag) or remaining <= 0:
			hearths[i].get_node("Flame").hide()
			continue
		remaining -= 1
		var ball := BALL.new()
		ball.position = Vector3(([1, -1, 0][i]) * 5.0, 0.92, 5.5)
		ball.token_name = "%s ball" % CRESTS[i].capitalize()
		ball.collected_flag = flag
		ball.matching_goal = hearths[i]
		ball.goals = hearths
		var glaze := props.material("ball_glass", COLORS[i], "", 1, COLORS[i] * 0.25)
		ball.ball_mesh = props._sphere(ball, Vector3.ZERO, Vector3.ONE * 0.62, glaze)
		_crest(ball.ball_mesh, i, Vector3(0, 0, 0.51), 0.32)
		_label(ball, CRESTS[i], Vector3.UP * 1.05, Color.WHITE)
		props._cylinder(fire, Vector3(ball.position.x, 0.23, ball.position.z), 1.05, 1.18, 0.08, glaze, 16)
		ball.aim = props._box(ball, Vector3.ZERO, Vector3(0.12, 0.08, 2.3), glaze)
		ball.aim.hide()
		ball.scored.connect(world._advance_school_badge)
		ball.message_requested.connect(world.message_requested.emit)
		fire.add_child(ball)


func _build_tower() -> void:
	var stone := props.material("tower_stone", Color("#546683"), PropFactory.STONE_TEXTURE)
	var brass := props.material("ring_brass", Color("#cfaa58"))
	var axle := StaticBody3D.new()
	tower.add_child(axle)
	props._cylinder(axle, Vector3.UP * 4.85, 2.25, 2.7, 10.0, stone, 12)
	props._collision_cylinder(axle, Vector3.UP * 4.85, 2.45, 10.0)
	for band in [0.35, 3.1, 6.6, 9.8]:
		props._cylinder(tower, Vector3.UP * band, 2.68, 2.76, 0.24, brass, 12)
	var roof := props.material("tower_roof", Color("#235062"), PropFactory.STONE_TEXTURE)
	props._cylinder(tower, Vector3.UP * 10.72, 0.12, 3.15, 1.95, roof, 12)
	props._sphere(tower, Vector3.UP * 11.85, Vector3.ONE * 0.23, brass)
	for i in range(11):
		var angle := i * PI / 5.0
		var at := Vector3(sin(angle) * 5.4, 0.1 + i * 0.93, cos(angle) * 5.4)
		var step := props.create_cloud(tower, "WindStep%d" % i, at, 1.04)
		step.rotation.y = angle
		steps.append(step)
		props._box(tower, Vector3(at.x * 0.68, at.y + 0.06, at.z * 0.68), Vector3(0.45, 0.38, 2.5), brass, Vector3(0, angle, 0))
	fan = Node3D.new()
	fan.position = Vector3(0, 6.4, 2.65)
	tower.add_child(fan)
	for i in range(4):
		var blade := Node3D.new()
		blade.rotation.z = i * PI / 2
		fan.add_child(blade)
		props._box(blade, Vector3(0, 1.28, 0), Vector3(0.12, 2.56, 0.17), brass)
		var sail := props.material("sail_cloth", Color("#e6d4aa"))
		props._box(blade, Vector3(0.27, 1.64, 0.035), Vector3(0.57, 1.71, 0.09), sail)
	props._sphere(fan, Vector3.ZERO, Vector3.ONE * 0.32, brass)
	set_process(not GameState.get_story_flag(&"tower_fan_stopped"))


func _process(delta: float) -> void:
	if is_instance_valid(fan):
		fan.rotation.z += 2.8 * delta


func start_tower() -> void:
	if not GameState.get_story_flag(&"tower_winding_key"):
		_tower_control(3, "Take the winding key", true)
	elif not GameState.get_story_flag(&"tower_fan_stopped"):
		_tower_control(7, "Brake the windmill", false)
	else:
		_trophy(tower, &"tower_badge", steps.back().position + Vector3.UP * 1.65)


func _tower_control(index: int, prompt: String, key: bool) -> void:
	var point := _point(tower, &"tower_badge", steps[index].position + Vector3.UP * 1.5, prompt)
	point.add_to_group("school_waypoint")
	var gold := props.material("key_metal", Color("#ffbc4b"), "", 1, Color("#85500b"))
	props._cylinder(point, Vector3.ZERO, 0.4, 0.35, 0.23, gold, 8)
	props._box(point, Vector3(0, 0.4, 0), Vector3(0.16, 0.76, 0.2), gold, Vector3(0, 0, -0.35))
	_label(point, "WINDING KEY" if key else "FAN BRAKE", Vector3.UP, Color.WHEAT)
	point.used.connect(func(_player: Node3D):
		if point.is_queued_for_deletion():
			return
		point.queue_free()
		GameState.set_story_flag(&"tower_winding_key" if key else &"tower_fan_stopped", true)
		AudioManager.play_sfx("pickup" if key else "switch")
		if not key:
			set_process(false)
		world.message_requested.emit("Key recovered. Climb to the brass brake." if key else "The windmill is still. The summit trophy is yours to claim.")
		start_tower()
	)


func _build_path() -> void:
	var timber := props.material("bridge_timber", Color("#69503b"), PropFactory.WOOD_TEXTURE)
	var frame := props.material("seal_brass", Color("#b38d52"))
	var slate := props.material("clue_slate", Color("#243345"))
	for row in range(3):
		var z := -row * 7.2
		var height := 0.55 + row * 0.82
		world._create_box(path, "ClueTerrace%d" % row, Vector3(0, height - 0.32, z), Vector3(13.5, 0.64, 5.5), timber, true, false)
		seals.append([])
		for side in [-1, 1]:
			props._box(path, Vector3(side * 6.62, height + 0.02, z), Vector3(0.11, 0.08, 5.45), frame)
			props._box(path, Vector3(side * 5.8, height * 0.5, z), Vector3(0.5, height, 4.9), timber)
		var sign := Node3D.new()
		sign.position = Vector3(0, height + 3.0, z - 2.66)
		path.add_child(sign)
		props._box(sign, Vector3.ZERO, Vector3(6.5, 2.35, 0.12), frame)
		props._box(sign, Vector3(0, 0, 0.075), Vector3(6.32, 2.17, 0.10), slate)
		for side in [-1, 1]:
			props._box(sign, Vector3(side * 2.86, -1.85, 0), Vector3(0.13, 2.65, 0.14), frame)
		var clue := _label(sign, "TWO LIES  /  ONE TRUTH\n" + PETE_CLUES[row], Vector3(0, 0, 0.14), Color.WHITE, 32)
		clue.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		clue.font_size = 62
		clue.pixel_size = 0.007
		riddles.append(clue)
		sign.hide()
		for col in range(3):
			var crest: int = PETE_ROWS[row][col]
			var point := _point(path, &"path_badge", Vector3((col - 1) * 4.3, height + 0.2, z), "Choose " + CRESTS[crest].capitalize())
			seals[row].append(point)
			point.remove_from_group("interactable")
			var enamel := props.material("seal_glass", COLORS[crest], "", 1, COLORS[crest] * 0.22)
			props._cylinder(point, Vector3.DOWN * 0.06, 1.25, 1.35, 0.24, frame, 12)
			props._cylinder(point, Vector3.UP * 0.06, 1.13, 1.22, 0.20, enamel, 12)
			_crest(point, crest, Vector3.UP * 0.17, 0.83).rotation.x = -PI / 2
			_label(point, CRESTS[crest], Vector3.UP * 0.65, COLORS[crest], 19)
			point.used.connect(_choose_seal.bind(row, col))


func start_path() -> void:
	var current := GameState.get_quest_progress(&"pete_crossings")
	for row in range(3):
		riddles[row].get_parent_node_3d().visible = row == current
		for col in range(3):
			var point: Node3D = seals[row][col]
			point.visible = row >= current or col == PETE_ANSWERS[row]
			if row == current and not point.is_in_group("interactable"):
				point.add_to_group("interactable")
			elif row != current and point.is_in_group("interactable"):
				point.remove_from_group("interactable")
	# Mark the clue board, never the answer.
	for board in riddles:
		if board.is_in_group("pete_clue"):
			board.remove_from_group("pete_clue")
	if current < 3:
		riddles[current].add_to_group("pete_clue")
	else:
		_trophy(path, &"path_badge", Vector3(0, 0.9, -19.5))


func _choose_seal(_player: Node3D, row: int, col: int) -> void:
	if row != GameState.get_quest_progress(&"pete_crossings"):
		return
	if col != PETE_ANSWERS[row]:
		AudioManager.play_sfx("locked")
		var truths: int = [[1, 3, 0], [2, 0, 1], [0, 1, 3]][row][col]
		world.message_requested.emit("That seal makes %d claims true. Pete told two lies, so exactly one claim must be true." % truths)
		return
	GameState.set_quest_progress(&"pete_crossings", row + 1)
	AudioManager.play_sfx("switch")
	world.message_requested.emit("One truth! Read the next crossing." if row < 2 else "Pete's last seal opens. Drop from the far edge for your trophy.")
	start_path()


func spawn_arena_wave() -> void:
	var progress := GameState.get_quest_progress(&"monster_badge")
	var wave := mini(progress / 2, 2)
	var end: int = [2, 4, 5][wave]
	var center: Vector3 = world.BADGE_CENTERS["monster_badge"]
	for slot in range(progress, end):
		var at := center + Vector3(-3 if slot % 2 == 0 else 3, 0, -8 - slot)
		var scene: PackedScene = world.GLADE_STORMBIRD_SCENE if slot in [2, 4] else world.BRAMBLE_BOAR_SCENE
		var enemy := _trial_enemy(scene, &"monster_badge", at, 88 if slot == 4 else 46)
		if slot == 4:
			enemy.scale *= 1.25
			enemy.get_node("Name").text = "ARENA CHAMPION"
	var announcements := [
		"Round one! Two bramble boars enter the ring.",
		"Round two! Watch the stormbird's reach.",
		"Final round! Face the stormbird champion.",
	]
	world.message_requested.emit(announcements[wave])


func _trial_enemy(scene: PackedScene, badge: StringName, at: Vector3, health: int) -> Node3D:
	var enemy := scene.instantiate() as CharacterBody3D
	enemy.enemy_id = badge
	enemy.defeated_flag = &""
	enemy.defeat_message = ""
	enemy.experience_reward = 0
	enemy.gold_reward = 10
	enemy.max_health = health
	enemy.position = world._glade_grounded_position(at, 0.25)
	enemy.defeated.connect(world._advance_school_badge)
	add_child(enemy)
	return enemy


func _build_cave() -> void:
	var stone := props.material("cave_stone", Color("#414667"), PropFactory.STONE_TEXTURE)
	var crystal := props.material("cave_glass", Color("#84c9fa"), "", 1, Color("#447cad"))
	var cave := _district("CrystalCave", &"cave_badge", -6)
	for chamber in range(3):
		var z := -chamber * 10.0
		props.create_stone_arch(cave, "CavernArch%d" % chamber, Vector3(0, 0, z), 0.78)
		for side in [-1, 1]:
			world._create_box(cave, "CavernWall", Vector3(side * 4.4, 2.5, z - 4.5), Vector3(1.25, 6.2, 9.4), stone, true, false)
			props._cylinder(cave, Vector3(side * 3.65, 1.4, z - 3), 0.01, 0.52, 2.35, crystal, 5, Vector3(0, 0, side * 0.28))
		var lantern := OmniLight3D.new()
		lantern.light_color = Color("#81c6ee")
		lantern.light_energy = 1.4
		lantern.omni_range = 8.5
		lantern.position = Vector3(-2.7, 2.7, z - 3)
		cave.add_child(lantern)
		for shard in range(4):
			var side := -1.0 if shard % 2 == 0 else 1.0
			props._cylinder(cave, Vector3(side * (3.35 + 0.17 * shard), 0.7, z - 2 - shard), 0.025, 0.27, 1.5, crystal, 5, Vector3(0.22 * side, 0, side * 0.42))
		var arch_rib := props.material("vault_rib", Color("#526a79"), PropFactory.STONE_TEXTURE)
		for side in [-1.0, 1.0]:
			props._box(cave, Vector3(side * 3.15, 4.85, z - 1), Vector3(0.8, 3.5, 1.15), arch_rib, Vector3(0, 0, side * 0.6))
		world._create_box(cave, "Vault", Vector3(0, 5.95, z - 4.5), Vector3(9.8, 1, 9.4), stone, true, false)
	for gate in range(2):
		var slab := world._create_box(cave, "CaveGate%d" % gate, Vector3(0, 2.55, -8.8 - gate * 10), Vector3(8, 6.1, 0.65), stone, true, false) as Node3D
		if GameState.get_quest_progress(&"cave_badge") > gate or GameState.get_quest_state(&"cave_badge") == "complete":
			slab.queue_free()


func start_cave_chamber() -> void:
	var depth := GameState.get_quest_progress(&"cave_badge")
	var cave := get_node("CrystalCave") as Node3D
	if depth > 0:
		var gate := cave.get_node_or_null("CaveGate%d" % (depth - 1)) as Node3D
		if gate != null:
			gate.queue_free()
	if depth >= 2:
		_trophy(cave, &"cave_badge", Vector3(0, 1.0, -24))
		return
	var at: Vector3 = world.BADGE_CENTERS["cave_badge"] + Vector3(0, 0, (-10.0 - depth * 10) / world.WORLD_SPAN_SCALE)
	var guard := _trial_enemy(world.ENEMY_SCENE if depth == 0 else world.BRAMBLE_BOAR_SCENE, &"cave_badge", at, 52 if depth == 0 else 78)
	guard.get_node("Name").text = "CAVE SHADE" if depth == 0 else "CRYSTAL TUSK"
