extends Node
class_name AchievementManager

signal achievement_unlocked(achievement_id: String, achievement_data: Dictionary)
signal achievement_progress_updated(achievement_id: String, current: int, target: int)

enum AchievementCategory {
	COMBAT,
	EXPLORATION,
	COLLECTION,
	CHALLENGE,
	STORY
}

var achievements: Dictionary = {}
var unlocked_achievements: Dictionary = {}
var achievement_progress: Dictionary = {}
var _pending_notifications: Array[Dictionary] = []

const SAVE_KEY := "achievements"

func _ready() -> void:
	_define_achievements()
	_load_achievements()

func _define_achievements() -> void:
	achievements = {
		"first_blood": {
			"name": "初次击杀",
			"description": "击败第一个敌人",
			"category": AchievementCategory.COMBAT,
			"icon_color": Color(1.0, 0.3, 0.3),
			"target": 1,
			"stat_key": "enemies_killed"
		},
		"slayer_50": {
			"name": "百战勇士",
			"description": "累计击败50个敌人",
			"category": AchievementCategory.COMBAT,
			"icon_color": Color(1.0, 0.4, 0.2),
			"target": 50,
			"stat_key": "enemies_killed"
		},
		"slayer_200": {
			"name": "战争机器",
			"description": "累计击败200个敌人",
			"category": AchievementCategory.COMBAT,
			"icon_color": Color(0.8, 0.1, 0.1),
			"target": 200,
			"stat_key": "enemies_killed"
		},
		"boss_slayer": {
			"name": "巨人杀手",
			"description": "击败第一个Boss",
			"category": AchievementCategory.COMBAT,
			"icon_color": Color(0.6, 0.0, 0.0),
			"target": 1,
			"stat_key": "bosses_killed"
		},
		"combo_master": {
			"name": "连击大师",
			"description": "完成一次完整的3段连击",
			"category": AchievementCategory.COMBAT,
			"icon_color": Color(1.0, 0.8, 0.2),
			"target": 1,
			"stat_key": "full_combos"
		},
		"dash_master": {
			"name": "幻影步法",
			"description": "累计闪避100次",
			"category": AchievementCategory.COMBAT,
			"icon_color": Color(0.3, 0.7, 1.0),
			"target": 100,
			"stat_key": "dashes_performed"
		},
		"no_damage_clear": {
			"name": "无伤通关",
			"description": "不受伤完成一个关卡",
			"category": AchievementCategory.CHALLENGE,
			"icon_color": Color(1.0, 1.0, 0.3),
			"target": 1,
			"stat_key": "no_damage_clears"
		},
		"speed_clear": {
			"name": "疾风迅雷",
			"description": "60秒内完成一个关卡",
			"category": AchievementCategory.CHALLENGE,
			"icon_color": Color(0.3, 1.0, 0.8),
			"target": 1,
			"stat_key": "speed_clears"
		},
		"first_chapter": {
			"name": "森林征服者",
			"description": "完成第一章全部关卡",
			"category": AchievementCategory.STORY,
			"icon_color": Color(0.2, 0.8, 0.3),
			"target": 1,
			"stat_key": "chapters_completed_1"
		},
		"second_chapter": {
			"name": "烈焰行者",
			"description": "完成第二章全部关卡",
			"category": AchievementCategory.STORY,
			"icon_color": Color(1.0, 0.5, 0.1),
			"target": 1,
			"stat_key": "chapters_completed_2"
		},
		"third_chapter": {
			"name": "天空之主",
			"description": "完成第三章全部关卡",
			"category": AchievementCategory.STORY,
			"icon_color": Color(0.4, 0.5, 1.0),
			"target": 1,
			"stat_key": "chapters_completed_3"
		},
		"coin_hunter": {
			"name": "金币猎人",
			"description": "累计收集500枚金币",
			"category": AchievementCategory.COLLECTION,
			"icon_color": Color(1.0, 0.85, 0.0),
			"target": 500,
			"stat_key": "coins_collected"
		},
		"treasure_hunter": {
			"name": "宝箱猎手",
			"description": "开启20个宝箱",
			"category": AchievementCategory.COLLECTION,
			"icon_color": Color(0.9, 0.7, 0.2),
			"target": 20,
			"stat_key": "chests_opened"
		},
		"powerup_collector": {
			"name": "增益收藏家",
			"description": "拾取30个增益道具",
			"category": AchievementCategory.COLLECTION,
			"icon_color": Color(0.5, 0.3, 1.0),
			"target": 30,
			"stat_key": "powerups_collected"
		},
		"level_10": {
			"name": "初露锋芒",
			"description": "角色达到10级",
			"category": AchievementCategory.EXPLORATION,
			"icon_color": Color(0.3, 1.0, 0.5),
			"target": 1,
			"stat_key": "reached_level_10"
		},
		"level_25": {
			"name": "身经百战",
			"description": "角色达到25级",
			"category": AchievementCategory.EXPLORATION,
			"icon_color": Color(0.2, 0.7, 1.0),
			"target": 1,
			"stat_key": "reached_level_25"
		},
		"level_50": {
			"name": "传奇英雄",
			"description": "角色达到50级",
			"category": AchievementCategory.EXPLORATION,
			"icon_color": Color(1.0, 0.2, 0.8),
			"target": 1,
			"stat_key": "reached_level_50"
		},
		"checkpoint_finder": {
			"name": "步步为营",
			"description": "激活10个检查点",
			"category": AchievementCategory.EXPLORATION,
			"icon_color": Color(0.5, 0.8, 0.5),
			"target": 10,
			"stat_key": "checkpoints_activated"
		},
		"hard_mode_clear": {
			"name": "无畏勇者",
			"description": "在困难模式下通关",
			"category": AchievementCategory.CHALLENGE,
			"icon_color": Color(1.0, 0.1, 0.1),
			"target": 1,
			"stat_key": "hard_mode_clears"
		}
	}

func increment_stat(stat_key: String, amount: int = 1) -> void:
	if not achievement_progress.has(stat_key):
		achievement_progress[stat_key] = 0
	achievement_progress[stat_key] += amount
	_check_achievements_for_stat(stat_key)
	_save_achievements()

func set_stat(stat_key: String, value: int) -> void:
	achievement_progress[stat_key] = value
	_check_achievements_for_stat(stat_key)
	_save_achievements()

func get_stat(stat_key: String) -> int:
	return achievement_progress.get(stat_key, 0)

func _check_achievements_for_stat(stat_key: String) -> void:
	for achievement_id in achievements:
		if unlocked_achievements.has(achievement_id):
			continue
		var data: Dictionary = achievements[achievement_id]
		if data["stat_key"] == stat_key:
			var current: int = achievement_progress.get(stat_key, 0)
			if current >= data["target"]:
				unlock_achievement(achievement_id)
			else:
				achievement_progress_updated.emit(achievement_id, current, data["target"])

func unlock_achievement(achievement_id: String) -> void:
	if unlocked_achievements.has(achievement_id):
		return
	if not achievements.has(achievement_id):
		return
	
	unlocked_achievements[achievement_id] = {
		"unlocked_at": Time.get_datetime_string_from_system()
	}
	
	var data: Dictionary = achievements[achievement_id]
	achievement_unlocked.emit(achievement_id, data)
	_pending_notifications.append({"id": achievement_id, "data": data})
	AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
	_save_achievements()

func is_achievement_unlocked(achievement_id: String) -> bool:
	return unlocked_achievements.has(achievement_id)

func get_achievement_progress(achievement_id: String) -> Dictionary:
	if not achievements.has(achievement_id):
		return {}
	var data: Dictionary = achievements[achievement_id]
	var current: int = achievement_progress.get(data["stat_key"], 0)
	return {
		"current": current,
		"target": data["target"],
		"completed": current >= data["target"]
	}

func get_achievements_by_category(category: AchievementCategory) -> Array[String]:
	var result: Array[String] = []
	for id in achievements:
		if achievements[id]["category"] == category:
			result.append(id)
	return result

func get_unlocked_count() -> int:
	return unlocked_achievements.size()

func get_total_count() -> int:
	return achievements.size()

func get_pending_notification() -> Dictionary:
	if _pending_notifications.is_empty():
		return {}
	return _pending_notifications.pop_front()

func has_pending_notifications() -> bool:
	return not _pending_notifications.is_empty()

func _save_achievements() -> void:
	var save_data := {
		"unlocked": unlocked_achievements.duplicate(true),
		"progress": achievement_progress.duplicate(true)
	}
	GameManager.set_custom_data(SAVE_KEY, save_data)

func _load_achievements() -> void:
	var save_data = GameManager.get_custom_data(SAVE_KEY, {})
	if save_data.has("unlocked"):
		unlocked_achievements = save_data["unlocked"].duplicate(true)
	if save_data.has("progress"):
		achievement_progress = save_data["progress"].duplicate(true)

func reset_achievements() -> void:
	unlocked_achievements.clear()
	achievement_progress.clear()
	_save_achievements()
