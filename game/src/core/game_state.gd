extends Node

signal story_flag_changed(flag_name: StringName, value: bool)
signal progression_changed
signal quest_changed(quest_id: StringName, state: String)
signal level_increased(new_level: int, health_gain: int, aura_gain: int)

const SAVE_VERSION := 7
const SAVE_PATH := "user://cloud_shifters_save.json"
const TIBERIUS_KEY_ITEM := "Tiberius's Key"
const SCHOOL_BADGE_TARGETS := {
	"rat_badge": 7,
	"acorn_badge": 9,
	"wrath_egg_badge": 5,
	"monster_badge": 5,
	"cave_badge": 3,
	"tower_badge": 1,
	"path_badge": 1,
	"fire_ball_badge": 3,
}
const WEAPON_CATALOG := {
	"fists": {
		"name": "Stormforged Fists",
		"description": "Fast close-range punches that build Aura on every hit.",
		"cost": 0,
		"damage": 8,
		"range": 2.35,
		"cooldown": 0.34,
	},
	"basic_sword": {
		"name": "Basic Sword",
		"description": "The original shop sword: dependable reach and fifteen attack power.",
		"cost": 10,
		"damage": 15,
		"range": 3.05,
		"cooldown": 0.43,
	},
	"crystal_sword": {
		"name": "Crystal Sword",
		"description": "The original high-school shop blade, reforged around a luminous crystal core.",
		"cost": 350,
		"damage": 25,
		"range": 3.55,
		"cooldown": 0.5,
	},
}

const DEFAULT_STORY_FLAGS := {
	"glade_attacked": false,
	"first_shade_defeated": false,
	"gregor_defeated": false,
	"rat_badge_earned": false,
	"has_wings": false,
	"village_defended": false,
	"cypher_defeated": false,
	"tiberius_region_entered": false,
	"tiberius_key_found": false,
	"tiberius_door_open": false,
	"tiberius_defeated": false,
	"campaign_complete": false,
	"cloud_wheel_gale_key": false,
	"cloud_wheel_gale_switch": false,
	"cloud_wheel_storm_key": false,
	"cloud_wheel_storm_switch": false,
	"cloud_wheel_complete": false,
}

const DEFAULT_QUESTS := {
	"help_lep": "not_started",
	"clear_school_road": "locked",
	"rat_badge": "locked",
	"acorn_badge": "locked",
	"wrath_egg_badge": "locked",
	"monster_badge": "locked",
	"cave_badge": "locked",
	"tower_badge": "locked",
	"path_badge": "locked",
	"fire_ball_badge": "locked",
	"wings_final": "locked",
	"attacked_return": "locked",
	"village_defense": "locked",
	"defeat_cypher": "locked",
	"find_tiberius_key": "locked",
	"unlock_tiberius_door": "locked",
	"defeat_tiberius": "locked",
}

const DEFAULT_QUEST_PROGRESS := {
	"rat_badge": 0,
	"acorn_badge": 0,
	"wrath_egg_badge": 0,
	"monster_badge": 0,
	"cave_badge": 0,
	"tower_badge": 0,
	"path_badge": 0,
	"fire_ball_badge": 0,
	"village_defense": 0,
}

const DEFAULT_PLAYER := {
	"level": 1,
	"experience": 0,
	"health": 100,
	"max_health": 100,
	"aura": 10,
	"max_aura": 10,
	"gold": 20,
	"rescues": 0,
	"inventory": ["fists"],
	"equipped_weapon": "fists",
}


var story_flags: Dictionary = DEFAULT_STORY_FLAGS.duplicate(true)
var quests: Dictionary = DEFAULT_QUESTS.duplicate(true)
var quest_progress: Dictionary = DEFAULT_QUEST_PROGRESS.duplicate(true)
var player: Dictionary = DEFAULT_PLAYER.duplicate(true)
var checkpoint_id := "village"
var save_path := SAVE_PATH
var development_save_dir: DirAccess


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if (
			arg in ["--smoke-test", "--gameplay-smoke-test", "--streaming-benchmark"]
			or arg.begins_with("--capture-") or arg.ends_with("-preview")
		):
			development_save_dir = DirAccess.create_temp("cloud-shifters")
			save_path = ""
			if development_save_dir != null:
				save_path = development_save_dir.get_current_dir().path_join("campaign.json")
			return
	if FileAccess.file_exists(save_path):
		var error := load_game()
		if error != OK:
			push_warning("Could not load the campaign save: %s" % error_string(error))


func new_game() -> void:
	story_flags = DEFAULT_STORY_FLAGS.duplicate(true)
	quests = DEFAULT_QUESTS.duplicate(true)
	quest_progress = DEFAULT_QUEST_PROGRESS.duplicate(true)
	player = DEFAULT_PLAYER.duplicate(true)
	checkpoint_id = "village"
	for key in story_flags:
		story_flag_changed.emit(StringName(key), bool(story_flags[key]))
	progression_changed.emit()


func get_story_flag(flag_name: StringName) -> bool:
	return bool(story_flags.get(String(flag_name), false))


func set_story_flag(flag_name: StringName, value: bool) -> void:
	if get_story_flag(flag_name) == value:
		return
	story_flags[String(flag_name)] = value
	story_flag_changed.emit(flag_name, value)
	progression_changed.emit()


func toggle_story_flag(flag_name: StringName) -> bool:
	var value := not get_story_flag(flag_name)
	set_story_flag(flag_name, value)
	return value


func get_quest_state(quest_id: StringName) -> String:
	return str(quests.get(String(quest_id), "not_started"))


func set_quest_state(quest_id: StringName, state: String) -> void:
	if (
		String(quest_id) in SCHOOL_BADGE_TARGETS
		and state != "locked"
		and not get_story_flag(&"gregor_defeated")
	):
		return
	if get_quest_state(quest_id) == state:
		return
	quests[String(quest_id)] = state
	quest_changed.emit(quest_id, state)
	progression_changed.emit()


func get_quest_progress(quest_id: StringName) -> int:
	return int(quest_progress.get(String(quest_id), 0))


func set_quest_progress(quest_id: StringName, value: int) -> void:
	if (
		String(quest_id) in SCHOOL_BADGE_TARGETS
		and not get_story_flag(&"gregor_defeated")
	):
		return
	quest_progress[String(quest_id)] = maxi(value, 0)
	quest_changed.emit(quest_id, get_quest_state(quest_id))
	progression_changed.emit()


func active_school_badge() -> String:
	for badge_id in SCHOOL_BADGE_TARGETS:
		if get_quest_state(StringName(badge_id)) == "active":
			return badge_id
	return ""


func get_school_badge_count() -> int:
	if not get_story_flag(&"gregor_defeated"):
		return 0
	var count := 0
	for badge_id in SCHOOL_BADGE_TARGETS:
		if get_quest_state(StringName(badge_id)) == "complete":
			count += 1
	return count


func add_experience(amount: int) -> void:
	var old_level := int(player.get("level", 1))
	var old_max_health := int(player.get("max_health", 100))
	var old_max_aura := int(player.get("max_aura", 10))
	player["experience"] = int(player.get("experience", 0)) + maxi(amount, 0)
	var new_level := level_for_experience(int(player["experience"]))
	player["level"] = new_level
	var health_gain := 0
	var aura_gain := 0
	if new_level > old_level:
		var new_max_health := maxi(old_max_health, max_health_for_level(new_level))
		var new_max_aura := maxi(old_max_aura, max_aura_for_level(new_level))
		health_gain = new_max_health - old_max_health
		aura_gain = new_max_aura - old_max_aura
		player["health"] = mini(
			new_max_health,
			int(player.get("health", old_max_health)) + new_max_health - old_max_health
		)
		player["max_health"] = new_max_health
		player["aura"] = mini(
			new_max_aura,
			int(player.get("aura", old_max_aura)) + new_max_aura - old_max_aura
		)
		player["max_aura"] = new_max_aura
	progression_changed.emit()
	if new_level > old_level:
		level_increased.emit(new_level, health_gain, aura_gain)


func add_gold(amount: int) -> int:
	if amount <= 0:
		return int(player.get("gold", 0))
	player["gold"] = int(player.get("gold", 0)) + amount
	progression_changed.emit()
	return int(player["gold"])


func add_aura(amount: int) -> int:
	if amount <= 0:
		return int(player.get("aura", 0))
	player["aura"] = mini(
		int(player.get("max_aura", 10)), int(player.get("aura", 0)) + amount
	)
	progression_changed.emit()
	return int(player["aura"])


func spend_aura(amount: int) -> bool:
	var cost := maxi(0, amount)
	var available := int(player.get("aura", 0))
	if available < cost:
		return false
	player["aura"] = available - cost
	progression_changed.emit()
	return true


func get_weapon_data(weapon_id: StringName) -> Dictionary:
	return WEAPON_CATALOG.get(String(weapon_id), WEAPON_CATALOG["fists"])


func get_equipped_weapon_id() -> StringName:
	var weapon_id := str(player.get("equipped_weapon", "fists"))
	if not WEAPON_CATALOG.has(weapon_id) or not owns_weapon(StringName(weapon_id)):
		return &"fists"
	return StringName(weapon_id)


func get_equipped_weapon_data() -> Dictionary:
	return get_weapon_data(get_equipped_weapon_id())


func owns_weapon(weapon_id: StringName) -> bool:
	return String(weapon_id) in player.get("inventory", [])


func purchase_or_equip_weapon(weapon_id: StringName) -> Dictionary:
	var key := String(weapon_id)
	if not WEAPON_CATALOG.has(key):
		return {"success": false, "message": "That weapon is not available."}
	var definition: Dictionary = WEAPON_CATALOG[key]
	if owns_weapon(weapon_id):
		player["equipped_weapon"] = key
		progression_changed.emit()
		return {
			"success": true,
			"purchased": false,
			"message": "%s equipped." % str(definition.get("name", key)),
		}
	var cost := int(definition.get("cost", 0))
	var gold := int(player.get("gold", 0))
	if gold < cost:
		return {
			"success": false,
			"message": "You need %d more aros." % (cost - gold),
		}
	player["gold"] = gold - cost
	var inventory: Array = player.get("inventory", []).duplicate()
	inventory.append(key)
	player["inventory"] = inventory
	player["equipped_weapon"] = key
	progression_changed.emit()
	return {
		"success": true,
		"purchased": true,
		"message": "%s purchased and equipped!" % str(definition.get("name", key)),
	}


func experience_target_for_level(level: int) -> int:
	var safe_level := maxi(1, level)
	return 100 + 75 * (int(safe_level * (safe_level + 1) / 2.0) - 1)


func level_for_experience(experience: int) -> int:
	var result := 1
	while result < 99 and experience >= experience_target_for_level(result):
		result += 1
	return result


func max_health_for_level(level: int) -> int:
	var growth := maxi(0, level - 1)
	return 100 + 18 * growth + 6 * growth * growth


func max_aura_for_level(level: int) -> int:
	var growth := maxi(0, level - 1)
	return 10 + 4 * growth + growth * growth


func get_rescue_count() -> int:
	return maxi(0, int(player.get("rescues", 0)))


func record_rescue() -> int:
	player["rescues"] = get_rescue_count() + 1
	progression_changed.emit()
	return int(player["rescues"])


func set_player_health(value: int) -> void:
	player["health"] = clampi(value, 0, int(player.get("max_health", 100)))
	progression_changed.emit()


func to_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"checkpoint": checkpoint_id,
		"story_flags": story_flags.duplicate(true),
		"quests": quests.duplicate(true),
		"quest_progress": quest_progress.duplicate(true),
		"player": player.duplicate(true),
	}


func save_game() -> Error:
	if save_path.is_empty():
		return ERR_CANT_CREATE
	var pending := "%s.%d.tmp" % [save_path, OS.get_process_id()]
	var file := FileAccess.open(pending, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_string(JSON.stringify(to_save_data(), "  "))
	file.flush()
	var error := file.get_error() if stored else ERR_FILE_CANT_WRITE
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(pending, save_path)
	if error != OK:
		DirAccess.remove_absolute(pending)
	return error


func load_game() -> Error:
	if save_path.is_empty() or not FileAccess.file_exists(save_path):
		return ERR_FILE_NOT_FOUND
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return ERR_PARSE_ERROR
	if typeof(parsed.get("version")) not in [TYPE_INT, TYPE_FLOAT]:
		return ERR_FILE_UNRECOGNIZED
	var version := int(parsed.version)
	if version != parsed.version or version < 1 or version > SAVE_VERSION:
		return ERR_FILE_UNRECOGNIZED
	for field in ["story_flags", "quests", "quest_progress", "player"]:
		if not parsed.get(field, {}) is Dictionary:
			return ERR_INVALID_DATA
	for flag in parsed.get("story_flags", {}).values():
		if not flag is bool:
			return ERR_INVALID_DATA
	for state in parsed.get("quests", {}).values():
		if not state is String:
			return ERR_INVALID_DATA
	var saved_player: Dictionary = parsed.get("player", {})
	if not (saved_player.get("inventory", []) is Array and saved_player.get("equipped_weapon", "") is String):
		return ERR_INVALID_DATA
	for field in DEFAULT_PLAYER:
		if typeof(DEFAULT_PLAYER[field]) == TYPE_INT and typeof(saved_player.get(field, 0)) not in [TYPE_INT, TYPE_FLOAT]:
			return ERR_INVALID_DATA
	var progress: Dictionary = parsed.get("quest_progress", {})
	for count in progress.values():
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or count < 0:
			return ERR_INVALID_DATA
	story_flags = DEFAULT_STORY_FLAGS.merged(parsed.get("story_flags", {}), true)
	quests = DEFAULT_QUESTS.merged(parsed.get("quests", {}), true)
	quest_progress = DEFAULT_QUEST_PROGRESS.merged(progress, true)
	_enforce_progression_invariants()
	player = saved_player.duplicate(true)
	checkpoint_id = str(parsed.get("checkpoint", "village"))
	_normalize_player_progression()
	progression_changed.emit()
	for key in story_flags:
		story_flag_changed.emit(StringName(key), bool(story_flags[key]))
	return OK


func _normalize_player_progression() -> void:
	var experience := maxi(0, int(player.get("experience", 0)))
	var level := level_for_experience(experience)
	var old_max_health := maxi(1, int(player.get("max_health", 100)))
	var old_max_aura := maxi(1, int(player.get("max_aura", 10)))
	var new_max_health := maxi(old_max_health, max_health_for_level(level))
	var new_max_aura := maxi(old_max_aura, max_aura_for_level(level))
	player["experience"] = experience
	player["level"] = level
	player["max_health"] = new_max_health
	player["health"] = clampi(
		int(player.get("health", new_max_health)) + new_max_health - old_max_health,
		0,
		new_max_health
	)
	if int(player.get("health", 0)) == 0:
		# Saving during the defeat animation resumes after checkpoint recovery.
		player["health"] = new_max_health
	player["max_aura"] = new_max_aura
	player["aura"] = clampi(
		int(player.get("aura", new_max_aura)) + new_max_aura - old_max_aura,
		0,
		new_max_aura
	)
	player["gold"] = maxi(0, int(player.get("gold", 0)))
	player["rescues"] = maxi(0, int(player.get("rescues", 0)))
	var inventory: Array = player.get("inventory", []).duplicate()
	if not "fists" in inventory:
		inventory.push_front("fists")
	for index in range(inventory.size() - 1, -1, -1):
		if not WEAPON_CATALOG.has(str(inventory[index])):
			inventory.remove_at(index)
	# Version 6 removed quest items when it validated the weapon list.
	if get_story_flag(&"tiberius_key_found"):
		inventory.append(TIBERIUS_KEY_ITEM)
	player["inventory"] = inventory
	var equipped_weapon := str(player.get("equipped_weapon", "fists"))
	if not WEAPON_CATALOG.has(equipped_weapon) or not equipped_weapon in inventory:
		equipped_weapon = "fists"
	player["equipped_weapon"] = equipped_weapon


func _enforce_progression_invariants() -> void:
	if get_story_flag(&"gregor_defeated"):
		quests["clear_school_road"] = "complete"
		if get_quest_state(&"tower_badge") == "complete":
			story_flags["tower_winding_key"] = true
			story_flags["tower_fan_stopped"] = true
		if get_quest_state(&"path_badge") == "complete":
			quest_progress["pete_crossings"] = 3
		if get_quest_state(&"wrath_egg_badge") == "complete":
			for flag in [
				"cloud_wheel_gale_key",
				"cloud_wheel_gale_switch",
				"cloud_wheel_storm_key",
				"cloud_wheel_storm_switch",
				"cloud_wheel_complete",
			]:
				story_flags[flag] = true
			quest_progress["wrath_egg_badge"] = SCHOOL_BADGE_TARGETS["wrath_egg_badge"]
		elif not get_story_flag(&"cloud_wheel_gale_key"):
			# Saves from the earlier pickup-only prototype cannot map partial egg
			# counts onto the ordered key/switch puzzle, so restart this one trial.
			quest_progress["wrath_egg_badge"] = 0
		return
	for badge_id in SCHOOL_BADGE_TARGETS:
		quests[badge_id] = "locked"
		quest_progress[badge_id] = 0
		story_flags["%s_earned" % badge_id] = false
		for slot in range(SCHOOL_BADGE_TARGETS[badge_id]):
			story_flags.erase("%s_pickup_%d" % [badge_id, slot])
	quest_progress["pete_crossings"] = 0
	for flag in [
		"tower_winding_key",
		"tower_fan_stopped",
		"cloud_wheel_gale_key",
		"cloud_wheel_gale_switch",
		"cloud_wheel_storm_key",
		"cloud_wheel_storm_switch",
		"cloud_wheel_complete",
	]:
		story_flags[flag] = false
