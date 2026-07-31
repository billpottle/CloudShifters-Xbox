extends Node

signal story_flag_changed(flag_name: StringName, value: bool)
signal progression_changed
signal quest_changed(quest_id: StringName, state: String)
signal level_increased(new_level: int, health_gain: int, aura_gain: int)

const SAVE_VERSION := 6
const SAVE_PATH := "user://cloud_shifters_save.json"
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

var story_flags: Dictionary = {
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

var quests: Dictionary = {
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

var quest_progress: Dictionary = {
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

var player: Dictionary = {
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


func _ready() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		load_game()


func new_game() -> void:
	story_flags = {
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
	quests = {
		"help_lep": "not_started",
		"clear_school_road": "locked",
		"wings_final": "locked",
		"attacked_return": "locked",
		"village_defense": "locked",
		"defeat_cypher": "locked",
		"find_tiberius_key": "locked",
		"unlock_tiberius_door": "locked",
		"defeat_tiberius": "locked",
	}
	quest_progress = {"village_defense": 0}
	_ensure_school_badges()
	player = {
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


func get_school_badge_count() -> int:
	if not get_story_flag(&"gregor_defeated"):
		return 0
	var count := 0
	for badge_id in SCHOOL_BADGE_TARGETS:
		if get_quest_state(StringName(badge_id)) == "complete":
			count += 1
	return count


func _ensure_school_badges() -> void:
	for badge_id in SCHOOL_BADGE_TARGETS:
		quests[badge_id] = str(quests.get(badge_id, "locked"))
		quest_progress[badge_id] = int(quest_progress.get(badge_id, 0))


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
		"story_flags": story_flags.duplicate(true),
		"quests": quests.duplicate(true),
		"quest_progress": quest_progress.duplicate(true),
		"player": player.duplicate(true),
	}


func save_game() -> Error:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(to_save_data(), "  "))
	return OK


func load_game() -> Error:
	if not FileAccess.file_exists(SAVE_PATH):
		return ERR_FILE_NOT_FOUND
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return ERR_PARSE_ERROR
	var version := int(parsed.get("version", 0))
	if version < 1 or version > SAVE_VERSION:
		return ERR_FILE_UNRECOGNIZED
	story_flags = parsed.get("story_flags", {}).duplicate(true)
	story_flags["first_shade_defeated"] = bool(story_flags.get("first_shade_defeated", false))
	story_flags["gregor_defeated"] = bool(story_flags.get("gregor_defeated", false))
	story_flags["rat_badge_earned"] = bool(story_flags.get("rat_badge_earned", false))
	story_flags["has_wings"] = bool(story_flags.get("has_wings", false))
	story_flags["village_defended"] = bool(story_flags.get("village_defended", false))
	story_flags["cypher_defeated"] = bool(story_flags.get("cypher_defeated", false))
	story_flags["tiberius_region_entered"] = bool(
		story_flags.get("tiberius_region_entered", false)
	)
	story_flags["tiberius_key_found"] = bool(story_flags.get("tiberius_key_found", false))
	story_flags["tiberius_door_open"] = bool(story_flags.get("tiberius_door_open", false))
	story_flags["tiberius_defeated"] = bool(story_flags.get("tiberius_defeated", false))
	story_flags["campaign_complete"] = bool(story_flags.get("campaign_complete", false))
	for cloud_wheel_flag in [
		"cloud_wheel_gale_key",
		"cloud_wheel_gale_switch",
		"cloud_wheel_storm_key",
		"cloud_wheel_storm_switch",
		"cloud_wheel_complete",
	]:
		story_flags[cloud_wheel_flag] = bool(story_flags.get(cloud_wheel_flag, false))
	quests = parsed.get(
		"quests", {"help_lep": "not_started", "clear_school_road": "locked"}
	).duplicate(true)
	quests["clear_school_road"] = str(quests.get("clear_school_road", "locked"))
	quests["wings_final"] = str(quests.get("wings_final", "locked"))
	quests["attacked_return"] = str(quests.get("attacked_return", "locked"))
	quests["village_defense"] = str(quests.get("village_defense", "locked"))
	quests["defeat_cypher"] = str(quests.get("defeat_cypher", "locked"))
	quests["find_tiberius_key"] = str(quests.get("find_tiberius_key", "locked"))
	quests["unlock_tiberius_door"] = str(quests.get("unlock_tiberius_door", "locked"))
	quests["defeat_tiberius"] = str(quests.get("defeat_tiberius", "locked"))
	quest_progress = parsed.get("quest_progress", {"rat_badge": 0}).duplicate(true)
	quest_progress["village_defense"] = int(quest_progress.get("village_defense", 0))
	_ensure_school_badges()
	_enforce_progression_invariants()
	player = parsed.get("player", {}).duplicate(true)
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
	player["inventory"] = inventory
	var equipped_weapon := str(player.get("equipped_weapon", "fists"))
	if not equipped_weapon in inventory:
		equipped_weapon = "fists"
	player["equipped_weapon"] = equipped_weapon


func _enforce_progression_invariants() -> void:
	if get_story_flag(&"gregor_defeated"):
		quests["clear_school_road"] = "complete"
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
	for flag in [
		"cloud_wheel_gale_key",
		"cloud_wheel_gale_switch",
		"cloud_wheel_storm_key",
		"cloud_wheel_storm_switch",
		"cloud_wheel_complete",
	]:
		story_flags[flag] = false
