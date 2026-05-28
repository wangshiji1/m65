extends Node
class_name SaveManager

signal save_completed(slot: int)
signal load_completed(slot: int)
signal save_failed(slot: int, error: String)
signal load_failed(slot: int, error: String)

const SAVE_DIR := "user://saves/"
const SAVE_FILE_PREFIX := "save_slot_"
const SAVE_FILE_EXT := ".json"
const MAX_SAVE_SLOTS := 3

var current_slot: int = -1
var auto_save_enabled: bool = true
var saves_cache: Dictionary = {}

func _ready() -> void:
	_ensure_save_dir()
	_load_all_saves_to_cache()

func _ensure_save_dir() -> void:
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		DirAccess.make_dir_absolute(SAVE_DIR)

func _get_save_path(slot: int) -> String:
	return SAVE_DIR + SAVE_FILE_PREFIX + str(slot) + SAVE_FILE_EXT

func save_game(slot: int) -> bool:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		save_failed.emit(slot, "Invalid save slot")
		return false
	
	var save_data := _build_save_data(slot)
	var json_string := JSON.stringify(save_data)
	
	var file := FileAccess.open(_get_save_path(slot), FileAccess.WRITE)
	if file == null:
		var error_msg := "Failed to open save file: " + FileAccess.get_open_error()
		save_failed.emit(slot, error_msg)
		return false
	
	file.store_string(json_string)
	file.close()
	
	saves_cache[slot] = save_data
	current_slot = slot
	save_completed.emit(slot)
	return true

func _build_save_data(slot: int) -> Dictionary:
	var timestamp := Time.get_datetime_string_from_system()
	var game_data := GameManager.get_player_data()
	
	var unlocked_levels := ["1-1"]
	var level_manager = get_node_or_null("/root/LevelManager")
	if level_manager and level_manager.has("unlocked_levels"):
		unlocked_levels = level_manager.unlocked_levels.duplicate(true)
	
	return {
		"slot": slot,
		"timestamp": timestamp,
		"version": ProjectSettings.get_setting("application/config/version", "1.0.0"),
		"player_stats": game_data["player_stats"],
		"current_chapter": game_data["current_chapter"],
		"current_stage": game_data["current_stage"],
		"unlocked_chapters": game_data["unlocked_chapters"],
		"unlocked_levels": unlocked_levels,
		"custom_data": GameManager.custom_data.duplicate(true)
	}

func load_game(slot: int) -> bool:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		load_failed.emit(slot, "Invalid save slot")
		return false
	
	var save_path := _get_save_path(slot)
	if not FileAccess.file_exists(save_path):
		load_failed.emit(slot, "Save file does not exist")
		return false
	
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		var error_msg := "Failed to open save file: " + FileAccess.get_open_error()
		load_failed.emit(slot, error_msg)
		return false
	
	var json_string := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	var parse_result := json.parse(json_string)
	if parse_result != OK:
		var error_msg := "Failed to parse save data: " + json.get_error_message()
		load_failed.emit(slot, error_msg)
		return false
	
	var save_data := json.data
	if not _validate_save_data(save_data):
		load_failed.emit(slot, "Invalid save data format")
		return false
	
	_apply_save_data(save_data)
	saves_cache[slot] = save_data
	current_slot = slot
	load_completed.emit(slot)
	return true

func _validate_save_data(data: Dictionary) -> bool:
	if not data is Dictionary:
		return false
	
	var required_keys := ["player_stats", "current_chapter", "current_stage", "unlocked_chapters"]
	for key in required_keys:
		if not data.has(key):
			return false
	
	return true

func _apply_save_data(data: Dictionary) -> void:
	GameManager.load_player_data({
		"player_stats": data["player_stats"],
		"current_chapter": data["current_chapter"],
		"current_stage": data["current_stage"],
		"unlocked_chapters": data["unlocked_chapters"],
		"custom_data": data.get("custom_data", {})
	})
	
	if data.has("unlocked_levels"):
		var level_manager = get_node_or_null("/root/LevelManager")
		if level_manager and level_manager.has("unlocked_levels"):
			level_manager.unlocked_levels = data["unlocked_levels"].duplicate(true)
			save_unlocked_levels(level_manager.unlocked_levels)

func auto_save() -> void:
	if not auto_save_enabled:
		return
	
	if current_slot == -1:
		current_slot = 0
	
	save_game(current_slot)

func get_save_info(slot: int) -> Dictionary:
	if saves_cache.has(slot):
		return saves_cache[slot]
	
	var save_path := _get_save_path(slot)
	if not FileAccess.file_exists(save_path):
		return {}
	
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return {}
	
	var json_string := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	if json.parse(json_string) != OK:
		return {}
	
	var save_data := json.data
	saves_cache[slot] = save_data
	return save_data

func get_all_save_info() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in MAX_SAVE_SLOTS:
		var info := get_save_info(slot)
		info["slot"] = slot
		result.append(info)
	return result

func _load_all_saves_to_cache() -> void:
	saves_cache.clear()
	for slot in MAX_SAVE_SLOTS:
		get_save_info(slot)

func delete_save(slot: int) -> bool:
	if slot < 0 or slot >= MAX_SAVE_SLOTS:
		return false
	
	var save_path := _get_save_path(slot)
	if not FileAccess.file_exists(save_path):
		return false
	
	var error := DirAccess.remove_absolute(save_path)
	if error == OK:
		if saves_cache.has(slot):
			saves_cache.erase(slot)
		if current_slot == slot:
			current_slot = -1
		return true
	return false

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_get_save_path(slot))

func get_save_count() -> int:
	var count := 0
	for slot in MAX_SAVE_SLOTS:
		if has_save(slot):
			count += 1
	return count

func export_save(slot: int, export_path: String) -> bool:
	var save_path := _get_save_path(slot)
	if not FileAccess.file_exists(save_path):
		return false
	
	var source := FileAccess.open(save_path, FileAccess.READ)
	if source == null:
		return false
	
	var content := source.get_as_text()
	source.close()
	
	var dest := FileAccess.open(export_path, FileAccess.WRITE)
	if dest == null:
		return false
	
	dest.store_string(content)
	dest.close()
	return true

func import_save(slot: int, import_path: String) -> bool:
	if not FileAccess.file_exists(import_path):
		return false
	
	var source := FileAccess.open(import_path, FileAccess.READ)
	if source == null:
		return false
	
	var json_string := source.get_as_text()
	source.close()
	
	var json := JSON.new()
	if json.parse(json_string) != OK:
		return false
	
	var save_data := json.data
	if not _validate_save_data(save_data):
		return false
	
	save_data["slot"] = slot
	save_data["timestamp"] = Time.get_datetime_string_from_system()
	
	var dest := FileAccess.open(_get_save_path(slot), FileAccess.WRITE)
	if dest == null:
		return false
	
	dest.store_string(JSON.stringify(save_data))
	dest.close()
	
	saves_cache[slot] = save_data
	return true

func save_unlocked_levels(unlocked_levels: Array[String]) -> void:
	var level_progress_path := SAVE_DIR + "level_progress.json"
	var save_data := {
		"unlocked_levels": unlocked_levels,
		"timestamp": Time.get_datetime_string_from_system()
	}
	
	var file := FileAccess.open(level_progress_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(save_data))
		file.close()

func get_unlocked_levels() -> Array[String]:
	var level_progress_path := SAVE_DIR + "level_progress.json"
	if not FileAccess.file_exists(level_progress_path):
		return ["1-1"]
	
	var file := FileAccess.open(level_progress_path, FileAccess.READ)
	if file == null:
		return ["1-1"]
	
	var json_string := file.get_as_text()
	file.close()
	
	var json := JSON.new()
	if json.parse(json_string) != OK:
		return ["1-1"]
	
	var save_data := json.data
	if save_data.has("unlocked_levels"):
		return save_data["unlocked_levels"]
	
	return ["1-1"]
