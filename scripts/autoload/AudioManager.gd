extends Node
class_name AudioManager

signal bgm_volume_changed(volume: float)
signal sfx_volume_changed(volume: float)
signal bgm_track_changed(track_name: String)

const DEFAULT_BGM_VOLUME := 0.7
const DEFAULT_SFX_VOLUME := 0.8
const MAX_SFX_PLAYERS := 16
const Fade_DURATION := 1.0

enum SFXType {
	ATTACK,
	JUMP,
	HURT,
	DASH,
	PICKUP,
	CHEST_OPEN,
	LEVEL_COMPLETE,
	GAME_OVER,
	BUTTON_CLICK,
	SUCCESS,
}

@onready var bgm_player: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var bgm_player_next: AudioStreamPlayer = AudioStreamPlayer.new()

var sfx_players: Array[AudioStreamPlayer] = []
var sfx_pool_index: int = 0

var bgm_volume: float = DEFAULT_BGM_VOLUME
var sfx_volume: float = DEFAULT_SFX_VOLUME

var current_bgm: String = ""
var is_fading: bool = false

var sfx_library: Dictionary = {}
var bgm_library: Dictionary = {}

var muted_bgm: bool = false
var muted_sfx: bool = false

func _ready() -> void:
	_setup_bgm_players()
	_setup_sfx_pool()
	_load_audio_settings()
	_register_default_libraries()

func _setup_bgm_players() -> void:
	bgm_player.stream_paused = false
	bgm_player.loop = true
	bgm_player.volume_db = _linear_to_db(bgm_volume)
	add_child(bgm_player)
	
	bgm_player_next.stream_paused = false
	bgm_player_next.loop = true
	bgm_player_next.volume_db = _linear_to_db(0.0)
	add_child(bgm_player_next)

func _setup_sfx_pool() -> void:
	for i in MAX_SFX_PLAYERS:
		var player := AudioStreamPlayer.new()
		player.volume_db = _linear_to_db(sfx_volume)
		player.bus = "Sfx"
		sfx_players.append(player)
		add_child(player)

func _register_default_libraries() -> void:
	sfx_library = {
		SFXType.ATTACK: _safe_load_audio("res://assets/audio/sfx/attack.wav"),
		SFXType.JUMP: _safe_load_audio("res://assets/audio/sfx/jump.wav"),
		SFXType.HURT: _safe_load_audio("res://assets/audio/sfx/hurt.wav"),
		SFXType.DASH: _safe_load_audio("res://assets/audio/sfx/dash.wav"),
		SFXType.PICKUP: _safe_load_audio("res://assets/audio/sfx/pickup.wav"),
		SFXType.CHEST_OPEN: _safe_load_audio("res://assets/audio/sfx/chest_open.wav"),
		SFXType.LEVEL_COMPLETE: _safe_load_audio("res://assets/audio/sfx/level_complete.wav"),
		SFXType.GAME_OVER: _safe_load_audio("res://assets/audio/sfx/game_over.wav"),
		SFXType.BUTTON_CLICK: _safe_load_audio("res://assets/audio/sfx/button_click.wav"),
		SFXType.SUCCESS: _safe_load_audio("res://assets/audio/sfx/success.wav"),
	}
	
	bgm_library = {
		"title": _safe_load_audio("res://assets/audio/bgm/title.ogg"),
		"overworld": _safe_load_audio("res://assets/audio/bgm/overworld.ogg"),
		"battle": _safe_load_audio("res://assets/audio/bgm/battle.ogg"),
		"boss": _safe_load_audio("res://assets/audio/bgm/boss.ogg"),
		"village": _safe_load_audio("res://assets/audio/bgm/village.ogg"),
		"dungeon": _safe_load_audio("res://assets/audio/bgm/dungeon.ogg"),
	}

func _safe_load_audio(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var resource = load(path)
		if resource is AudioStream:
			return resource
	return null

func play_bgm(track_name: String, fade: bool = true) -> void:
	if track_name == current_bgm and bgm_player.playing:
		return
	
	if not bgm_library.has(track_name):
		push_warning("BGM track not found: " + track_name)
		return
	
	var new_stream := bgm_library[track_name]
	if new_stream == null:
		push_warning("BGM stream is null: " + track_name)
		return
	
	current_bgm = track_name
	bgm_track_changed.emit(track_name)
	
	if fade and bgm_player.playing:
		_fade_to_new_bgm(new_stream)
	else:
		bgm_player.stream = new_stream
		bgm_player.volume_db = _linear_to_db(bgm_volume) if not muted_bgm else -80.0
		bgm_player.play()

func _fade_to_new_bgm(new_stream: AudioStream) -> void:
	if is_fading:
		return
	
	is_fading = true
	bgm_player_next.stream = new_stream
	bgm_player_next.volume_db = _linear_to_db(0.0)
	bgm_player_next.play()
	
	var fade_tween := create_tween()
	fade_tween.set_parallel(true)
	fade_tween.tween_property(bgm_player, "volume_db", -80.0, Fade_DURATION)
	fade_tween.tween_property(bgm_player_next, "volume_db", _linear_to_db(bgm_volume) if not muted_bgm else -80.0, Fade_DURATION)
	fade_tween.tween_callback(_on_fade_complete)

func _on_fade_complete() -> void:
	var temp := bgm_player
	bgm_player = bgm_player_next
	bgm_player_next = temp
	bgm_player_next.stop()
	bgm_player_next.volume_db = _linear_to_db(0.0)
	is_fading = false

func stop_bgm(fade: bool = true) -> void:
	if not bgm_player.playing:
		return
	
	if fade:
		var fade_tween := create_tween()
		fade_tween.tween_property(bgm_player, "volume_db", -80.0, Fade_DURATION)
		fade_tween.tween_callback(bgm_player.stop)
		fade_tween.tween_callback(func(): bgm_player.volume_db = _linear_to_db(bgm_volume) if not muted_bgm else -80.0)
	else:
		bgm_player.stop()
	
	current_bgm = ""

func pause_bgm() -> void:
	bgm_player.stream_paused = true

func resume_bgm() -> void:
	bgm_player.stream_paused = false

func play_sfx(sfx_type: int, pitch_variation: float = 0.0) -> void:
	if not sfx_library.has(sfx_type):
		push_warning("SFX type not found: " + str(sfx_type))
		return
	
	var stream := sfx_library[sfx_type]
	if stream == null:
		push_warning("SFX stream is null for type: " + str(sfx_type))
		return
	
	var player := _get_available_sfx_player()
	if player == null:
		return
	
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.volume_db = _linear_to_db(sfx_volume) if not muted_sfx else -80.0
	player.play()

func play_sfx_custom(stream: AudioStream, volume_scale: float = 1.0, pitch_scale: float = 1.0) -> void:
	if stream == null:
		return
	
	var player := _get_available_sfx_player()
	if player == null:
		return
	
	var adjusted_volume := sfx_volume * volume_scale
	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = _linear_to_db(adjusted_volume) if not muted_sfx else -80.0
	player.play()

func _get_available_sfx_player() -> AudioStreamPlayer:
	for i in MAX_SFX_PLAYERS:
		var idx := (sfx_pool_index + i) % MAX_SFX_PLAYERS
		if not sfx_players[idx].playing:
			sfx_pool_index = (idx + 1) % MAX_SFX_PLAYERS
			return sfx_players[idx]
	
	sfx_pool_index = (sfx_pool_index + 1) % MAX_SFX_PLAYERS
	return sfx_players[sfx_pool_index]

func stop_all_sfx() -> void:
	for player in sfx_players:
		player.stop()

func set_bgm_volume(volume: float) -> void:
	bgm_volume = clamp(volume, 0.0, 1.0)
	var db := _linear_to_db(bgm_volume) if not muted_bgm else -80.0
	bgm_player.volume_db = db
	bgm_volume_changed.emit(bgm_volume)
	_save_audio_settings()

func set_sfx_volume(volume: float) -> void:
	sfx_volume = clamp(volume, 0.0, 1.0)
	var db := _linear_to_db(sfx_volume) if not muted_sfx else -80.0
	for player in sfx_players:
		player.volume_db = db
	sfx_volume_changed.emit(sfx_volume)
	_save_audio_settings()

func get_bgm_volume() -> float:
	return bgm_volume

func get_sfx_volume() -> float:
	return sfx_volume

func toggle_mute_bgm() -> void:
	muted_bgm = not muted_bgm
	var db := _linear_to_db(bgm_volume) if not muted_bgm else -80.0
	bgm_player.volume_db = db
	bgm_volume_changed.emit(0.0 if muted_bgm else bgm_volume)
	_save_audio_settings()

func toggle_mute_sfx() -> void:
	muted_sfx = not muted_sfx
	var db := _linear_to_db(sfx_volume) if not muted_sfx else -80.0
	for player in sfx_players:
		player.volume_db = db
	sfx_volume_changed.emit(0.0 if muted_sfx else sfx_volume)
	_save_audio_settings()

func is_bgm_muted() -> bool:
	return muted_bgm

func is_sfx_muted() -> bool:
	return muted_sfx

func register_sfx(sfx_type: int, stream: AudioStream) -> void:
	sfx_library[sfx_type] = stream

func register_bgm(track_name: String, stream: AudioStream) -> void:
	bgm_library[track_name] = stream

func _load_audio_settings() -> void:
	if FileAccess.file_exists("user://audio_settings.json"):
		var file := FileAccess.open("user://audio_settings.json", FileAccess.READ)
		if file != null:
			var json_string := file.get_as_text()
			file.close()
			
			var json := JSON.new()
			if json.parse(json_string) == OK:
				var data := json.data
				bgm_volume = data.get("bgm_volume", DEFAULT_BGM_VOLUME)
				sfx_volume = data.get("sfx_volume", DEFAULT_SFX_VOLUME)
				muted_bgm = data.get("muted_bgm", false)
				muted_sfx = data.get("muted_sfx", false)

func _save_audio_settings() -> void:
	var data := {
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"muted_bgm": muted_bgm,
		"muted_sfx": muted_sfx
	}
	
	var file := FileAccess.open("user://audio_settings.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()

func _linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log10(linear)

func _db_to_linear(db: float) -> float:
	return pow(10.0, db / 20.0)
