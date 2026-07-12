extends Node

signal story_flag_changed(flag_name: StringName, value: bool)
signal progression_changed

const SAVE_VERSION := 1
const SAVE_PATH := "user://cloud_shifters_save.json"

var story_flags: Dictionary = {
	"glade_attacked": false,
}

var player: Dictionary = {
	"level": 1,
	"experience": 0,
	"health": 100,
	"max_health": 100,
	"aura": 10,
	"max_aura": 10,
	"gold": 0,
	"inventory": [],
}


func new_game() -> void:
	story_flags = {"glade_attacked": false}
	player = {
		"level": 1,
		"experience": 0,
		"health": 100,
		"max_health": 100,
		"aura": 10,
		"max_aura": 10,
		"gold": 0,
		"inventory": [],
	}
	progression_changed.emit()


func get_story_flag(flag_name: StringName) -> bool:
	return bool(story_flags.get(String(flag_name), false))


func set_story_flag(flag_name: StringName, value: bool) -> void:
	if get_story_flag(flag_name) == value:
		return
	story_flags[String(flag_name)] = value
	story_flag_changed.emit(flag_name, value)


func toggle_story_flag(flag_name: StringName) -> bool:
	var value := not get_story_flag(flag_name)
	set_story_flag(flag_name, value)
	return value


func to_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"story_flags": story_flags.duplicate(true),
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
	if version != SAVE_VERSION:
		return ERR_FILE_UNRECOGNIZED
	story_flags = parsed.get("story_flags", {}).duplicate(true)
	player = parsed.get("player", {}).duplicate(true)
	progression_changed.emit()
	for key in story_flags:
		story_flag_changed.emit(StringName(key), bool(story_flags[key]))
	return OK
