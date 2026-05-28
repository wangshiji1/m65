extends Node
class_name GameManager

signal player_stats_changed
signal level_up(new_level: int)
signal chapter_unlocked(chapter_id: int)
signal gold_changed(new_amount: int)
signal difficulty_changed(new_difficulty: int)

enum Difficulty {
	EASY,
	NORMAL,
	HARD
}

const MAX_LEVEL := 100
const BASE_EXP := 100
const EXP_MULTIPLIER := 1.5

const BASE_HP := 100
const BASE_ATTACK := 10
const BASE_DEFENSE := 5
const HP_PER_LEVEL := 20
const ATTACK_PER_LEVEL := 3
const DEFENSE_PER_LEVEL := 2

const DIFFICULTY_SETTINGS: Dictionary = {
	Difficulty.EASY: {
		"hp_multiplier": 1.5,
		"damage_taken_multiplier": 0.6,
		"damage_dealt_multiplier": 1.3,
		"exp_multiplier": 0.8,
		"gold_multiplier": 0.8,
		"enemy_hp_multiplier": 0.7,
		"enemy_damage_multiplier": 0.7,
		"name": "简单",
		"description": "享受轻松冒险，适合新玩家"
	},
	Difficulty.NORMAL: {
		"hp_multiplier": 1.0,
		"damage_taken_multiplier": 1.0,
		"damage_dealt_multiplier": 1.0,
		"exp_multiplier": 1.0,
		"gold_multiplier": 1.0,
		"enemy_hp_multiplier": 1.0,
		"enemy_damage_multiplier": 1.0,
		"name": "普通",
		"description": "标准挑战，体验完整游戏乐趣"
	},
	Difficulty.HARD: {
		"hp_multiplier": 0.7,
		"damage_taken_multiplier": 1.5,
		"damage_dealt_multiplier": 0.8,
		"exp_multiplier": 1.5,
		"gold_multiplier": 1.5,
		"enemy_hp_multiplier": 1.5,
		"enemy_damage_multiplier": 1.4,
		"name": "困难",
		"description": "极限挑战，为资深勇者准备"
	}
}

var current_difficulty: int = Difficulty.NORMAL

var player_stats: Dictionary = {
	"max_health": BASE_HP,
	"current_health": BASE_HP,
	"attack": BASE_ATTACK,
	"defense": BASE_DEFENSE,
	"level": 1,
	"exp": 0,
	"exp_to_next_level": BASE_EXP,
	"gold": 0
}

var current_chapter: int = 1
var current_stage: int = 1
var unlocked_chapters: Array[int] = [1]
var total_stages_per_chapter: int = 10
var custom_data: Dictionary = {}

var exp_table: Dictionary = {}

func _init() -> void:
	_build_exp_table()

func _ready() -> void:
	load_player_data()

func _build_exp_table() -> void:
	for level in range(1, MAX_LEVEL):
		exp_table[level] = int(BASE_EXP * pow(EXP_MULTIPLIER, level - 1))

func get_exp_for_level(level: int) -> int:
	return exp_table.get(level, 999999999)

func add_exp(amount: int) -> void:
	if player_stats["level"] >= MAX_LEVEL:
		return
	
	player_stats["exp"] += amount
	while player_stats["exp"] >= player_stats["exp_to_next_level"] and player_stats["level"] < MAX_LEVEL:
		player_stats["exp"] -= player_stats["exp_to_next_level"]
		_level_up()
	player_stats_changed.emit()

func _level_up() -> void:
	player_stats["level"] += 1
	player_stats["max_health"] += HP_PER_LEVEL
	player_stats["current_health"] = player_stats["max_health"]
	player_stats["attack"] += ATTACK_PER_LEVEL
	player_stats["defense"] += DEFENSE_PER_LEVEL
	player_stats["exp_to_next_level"] = get_exp_for_level(player_stats["level"])
	level_up.emit(player_stats["level"])

func add_gold(amount: int) -> void:
	player_stats["gold"] += amount
	gold_changed.emit(player_stats["gold"])
	player_stats_changed.emit()

func spend_gold(amount: int) -> bool:
	if player_stats["gold"] >= amount:
		player_stats["gold"] -= amount
		gold_changed.emit(player_stats["gold"])
		player_stats_changed.emit()
		return true
	return false

func take_damage(damage: int) -> int:
	var actual_damage := max(1, damage - player_stats["defense"])
	player_stats["current_health"] = max(0, player_stats["current_health"] - actual_damage)
	player_stats_changed.emit()
	return actual_damage

func heal(amount: int) -> void:
	player_stats["current_health"] = min(player_stats["max_health"], player_stats["current_health"] + amount)
	player_stats_changed.emit()

func is_player_dead() -> bool:
	return player_stats["current_health"] <= 0

func reset_player() -> void:
	player_stats = {
		"max_health": BASE_HP,
		"current_health": BASE_HP,
		"attack": BASE_ATTACK,
		"defense": BASE_DEFENSE,
		"level": 1,
		"exp": 0,
		"exp_to_next_level": BASE_EXP,
		"gold": 0
	}
	current_chapter = 1
	current_stage = 1
	unlocked_chapters = [1]
	custom_data.clear()
	player_stats_changed.emit()
	gold_changed.emit(player_stats["gold"])

func complete_stage() -> void:
	current_stage += 1
	if current_stage > total_stages_per_chapter:
		current_stage = 1
		current_chapter += 1
		unlock_chapter(current_chapter)
	player_stats_changed.emit()

func unlock_chapter(chapter_id: int) -> void:
	if chapter_id not in unlocked_chapters:
		unlocked_chapters.append(chapter_id)
		unlocked_chapters.sort()
		chapter_unlocked.emit(chapter_id)

func is_chapter_unlocked(chapter_id: int) -> bool:
	return chapter_id in unlocked_chapters

func set_current_stage(chapter: int, stage: int) -> void:
	if is_chapter_unlocked(chapter) and stage >= 1 and stage <= total_stages_per_chapter:
		current_chapter = chapter
		current_stage = stage
		player_stats_changed.emit()

func get_player_data() -> Dictionary:
	return {
		"player_stats": player_stats.duplicate(true),
		"current_chapter": current_chapter,
		"current_stage": current_stage,
		"unlocked_chapters": unlocked_chapters.duplicate(),
		"custom_data": custom_data.duplicate(true),
		"current_difficulty": current_difficulty
	}

func load_player_data(data: Dictionary = {}) -> void:
	if data.has("player_stats"):
		player_stats = data["player_stats"].duplicate(true)
	if data.has("current_chapter"):
		current_chapter = data["current_chapter"]
	if data.has("current_stage"):
		current_stage = data["current_stage"]
	if data.has("unlocked_chapters"):
		unlocked_chapters = data["unlocked_chapters"].duplicate()
	if data.has("custom_data"):
		custom_data = data["custom_data"].duplicate(true)
	if data.has("current_difficulty"):
		current_difficulty = int(data["current_difficulty"])
	player_stats_changed.emit()
	gold_changed.emit(player_stats["gold"])

func get_custom_data(key: String, default_value = {}) -> Variant:
	if custom_data.has(key):
		return custom_data[key]
	return default_value

func set_custom_data(key: String, value: Variant) -> void:
	custom_data[key] = value
	player_stats_changed.emit()

func clear_custom_data() -> void:
	custom_data.clear()
	player_stats_changed.emit()

func set_difficulty(difficulty: int) -> void:
	if difficulty < 0 or difficulty > 2:
		return
	current_difficulty = difficulty
	difficulty_changed.emit(current_difficulty)
	player_stats_changed.emit()

func get_difficulty_setting(key: String) -> float:
	var settings: Dictionary = DIFFICULTY_SETTINGS.get(current_difficulty, {})
	return settings.get(key, 1.0)

func get_difficulty_name() -> String:
	return DIFFICULTY_SETTINGS.get(current_difficulty, {}).get("name", "普通")

func get_difficulty_description() -> String:
	return DIFFICULTY_SETTINGS.get(current_difficulty, {}).get("description", "")

func take_damage_with_difficulty(base_damage: int) -> int:
	var adjusted_damage := int(base_damage * get_difficulty_setting("damage_taken_multiplier"))
	return take_damage(adjusted_damage)

func add_exp_with_difficulty(base_amount: int) -> void:
	var adjusted := int(base_amount * get_difficulty_setting("exp_multiplier"))
	add_exp(adjusted)

func add_gold_with_difficulty(base_amount: int) -> void:
	var adjusted := int(base_amount * get_difficulty_setting("gold_multiplier"))
	add_gold(adjusted)
