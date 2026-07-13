extends Node

const MUSIC_PATHS := {
	"glade": "res://assets/audio/music/glade_exploration.ogg",
	"school": "res://assets/audio/music/school_challenges.ogg",
	"attacked": "res://assets/audio/music/glade_attacked.ogg",
	"tiberius": "res://assets/audio/music/tiberius_territory.ogg",
	"boss": "res://assets/audio/music/boss_showdown.ogg",
}
const SFX_PATHS := {
	"aura_strike": "res://assets/audio/sfx/aura_strike.ogg",
	"enemy_hit": "res://assets/audio/sfx/enemy_hit.ogg",
	"player_hurt": "res://assets/audio/sfx/player_hurt.ogg",
	"jump": "res://assets/audio/sfx/jump.ogg",
	"pickup": "res://assets/audio/sfx/pickup.ogg",
	"quest_complete": "res://assets/audio/sfx/quest_complete.ogg",
	"portal": "res://assets/audio/sfx/portal.ogg",
	"sentry_alert": "res://assets/audio/sfx/sentry_alert.ogg",
	"gate_open": "res://assets/audio/sfx/gate_open.ogg",
	"level_up": "res://assets/audio/sfx/level_up.ogg",
	"interact": "res://assets/audio/sfx/interact.ogg",
	"locked": "res://assets/audio/sfx/locked.ogg",
}

@export var music_volume_db := -7.0
@export var sfx_volume_db := -2.5
@export var crossfade_seconds := 1.35

var music_streams: Dictionary = {}
var sfx_streams: Dictionary = {}
var music_players: Array[AudioStreamPlayer] = []
var sfx_players: Array[AudioStreamPlayer] = []
var current_music_cue := ""
var current_region := "Glade"
var glade_attacked := false
var active_music_index := 0
var fade_tween: Tween
var last_level := 1
var sfx_play_count := 0
var cue_history: Array[String] = []
var playback_enabled := true


func _ready() -> void:
	playback_enabled = DisplayServer.get_name() != "headless"
	_load_streams()
	_build_players()
	last_level = int(GameState.player.get("level", 1))
	GameState.quest_changed.connect(_on_quest_changed)
	GameState.story_flag_changed.connect(_on_story_flag_changed)
	GameState.progression_changed.connect(_on_progression_changed)
	glade_attacked = GameState.get_story_flag(&"glade_attacked")
	_refresh_music(true)


func _exit_tree() -> void:
	if is_instance_valid(fade_tween):
		fade_tween.kill()
	for player in music_players:
		player.stop()
		player.stream = null
	for player in sfx_players:
		player.stop()
		player.stream = null
	music_streams.clear()
	sfx_streams.clear()


func set_world_context(region_name: String, attacked: bool) -> void:
	current_region = region_name
	glade_attacked = attacked
	_refresh_music()


func play_music(cue: String, immediate := false) -> void:
	if cue == current_music_cue or not music_streams.has(cue):
		return
	current_music_cue = cue
	cue_history.append(cue)
	if cue_history.size() > 12:
		cue_history.pop_front()
	if not playback_enabled:
		return
	if is_instance_valid(fade_tween):
		fade_tween.kill()
	var old_player := music_players[active_music_index]
	active_music_index = (active_music_index + 1) % music_players.size()
	var new_player := music_players[active_music_index]
	new_player.stop()
	new_player.stream = music_streams[cue]
	new_player.volume_db = music_volume_db if immediate else -45.0
	new_player.play()
	if immediate or not old_player.playing:
		old_player.stop()
		new_player.volume_db = music_volume_db
		return
	fade_tween = create_tween().set_parallel(true)
	fade_tween.tween_property(old_player, "volume_db", -45.0, crossfade_seconds)
	fade_tween.tween_property(new_player, "volume_db", music_volume_db, crossfade_seconds)
	fade_tween.chain().tween_callback(old_player.stop)


func play_sfx(cue: String, pitch_scale := 1.0, volume_offset_db := 0.0) -> void:
	if not sfx_streams.has(cue):
		return
	sfx_play_count += 1
	if not playback_enabled:
		return
	var player := _available_sfx_player()
	player.stream = sfx_streams[cue]
	player.pitch_scale = clampf(pitch_scale, 0.65, 1.55)
	player.volume_db = sfx_volume_db + volume_offset_db
	player.play()


func audio_summary() -> Dictionary:
	var active_music_playing := false
	for player in music_players:
		if player.playing:
			active_music_playing = true
			break
	var active_sfx_playing := false
	for player in sfx_players:
		if player.playing:
			active_sfx_playing = true
			break
	return {
		"music_cue_count": music_streams.size(),
		"sfx_cue_count": sfx_streams.size(),
		"music_player_count": music_players.size(),
		"sfx_player_count": sfx_players.size(),
		"current_music_cue": current_music_cue,
		"sfx_play_count": sfx_play_count,
		"music_transition_count": cue_history.size(),
		"playback_enabled": playback_enabled,
		"active_music_playing": active_music_playing,
		"active_sfx_playing": active_sfx_playing,
		"all_assets_loaded": (
			music_streams.size() == MUSIC_PATHS.size()
			and sfx_streams.size() == SFX_PATHS.size()
		),
	}


func _load_streams() -> void:
	for cue in MUSIC_PATHS:
		var stream = load(MUSIC_PATHS[cue])
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		music_streams[cue] = stream
	for cue in SFX_PATHS:
		var stream = load(SFX_PATHS[cue])
		if stream != null:
			sfx_streams[cue] = stream


func _build_players() -> void:
	for index in range(2):
		var player := AudioStreamPlayer.new()
		player.name = "MusicPlayer%d" % index
		player.volume_db = -45.0
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		music_players.append(player)
	for index in range(10):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % index
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		sfx_players.append(player)


func _available_sfx_player() -> AudioStreamPlayer:
	for player in sfx_players:
		if not player.playing:
			return player
	return sfx_players[sfx_play_count % sfx_players.size()]


func _refresh_music(immediate := false) -> void:
	var cue := "glade"
	if _boss_quest_active():
		cue = "boss"
	elif current_region.contains("Tiberius"):
		cue = "tiberius"
	elif current_region.contains("School"):
		cue = "school"
	elif glade_attacked or current_region.contains("Attacked"):
		cue = "attacked"
	play_music(cue, immediate)


func _boss_quest_active() -> bool:
	return (
		GameState.get_quest_state(&"wings_final") == "active"
		or GameState.get_quest_state(&"defeat_cypher") == "active"
		or GameState.get_quest_state(&"defeat_tiberius") == "active"
	)


func _on_quest_changed(_quest_id: StringName, state: String) -> void:
	if state == "complete":
		play_sfx("quest_complete")
	_refresh_music()


func _on_story_flag_changed(flag_name: StringName, value: bool) -> void:
	if flag_name == &"glade_attacked":
		glade_attacked = value
	if flag_name == &"campaign_complete" and value:
		play_sfx("quest_complete", 1.0, 2.0)
	_refresh_music()


func _on_progression_changed() -> void:
	var new_level := int(GameState.player.get("level", 1))
	if new_level > last_level:
		play_sfx("level_up", 1.0 + float(new_level % 3) * 0.025, 1.5)
	last_level = new_level
