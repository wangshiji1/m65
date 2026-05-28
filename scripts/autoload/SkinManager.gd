extends Node
class_name SkinManager

signal skin_changed(skin_id: String)
signal skin_unlocked(skin_id: String)

enum SkinRarity {
	COMMON,
	RARE,
	EPIC,
	LEGENDARY
}

var skins: Dictionary = {}
var unlocked_skins: Array[String] = []
var current_skin: String = "default"

const SAVE_KEY := "skins"

func _ready() -> void:
	_define_skins()
	_load_skins()
	if not unlocked_skins.has("default"):
		unlocked_skins.append("default")

func _define_skins() -> void:
	skins = {
		"default": {
			"name": "冒险者",
			"description": "初始装备，朴素而可靠",
			"rarity": SkinRarity.COMMON,
			"body_color": Color(0.3, 0.6, 1.0),
			"outline_color": Color(0.15, 0.3, 0.5),
			"eye_color": Color(1.0, 1.0, 1.0),
			"hat_color": Color(0.2, 0.4, 0.7),
			"unlock_condition": "",
			"cost": 0
		},
		"crimson_warrior": {
			"name": "赤焰战士",
			"description": "身披烈焰的英勇战士",
			"rarity": SkinRarity.RARE,
			"body_color": Color(0.9, 0.2, 0.15),
			"outline_color": Color(0.5, 0.1, 0.05),
			"eye_color": Color(1.0, 0.8, 0.2),
			"hat_color": Color(0.7, 0.1, 0.1),
			"unlock_condition": "achievement:first_blood",
			"cost": 0
		},
		"shadow_assassin": {
			"name": "暗影刺客",
			"description": "潜行于黑暗中的神秘杀手",
			"rarity": SkinRarity.EPIC,
			"body_color": Color(0.15, 0.15, 0.2),
			"outline_color": Color(0.05, 0.05, 0.1),
			"eye_color": Color(0.8, 0.0, 1.0),
			"hat_color": Color(0.1, 0.1, 0.15),
			"unlock_condition": "achievement:dash_master",
			"cost": 0
		},
		"forest_ranger": {
			"name": "森林游侠",
			"description": "与自然共鸣的精灵射手",
			"rarity": SkinRarity.RARE,
			"body_color": Color(0.2, 0.7, 0.3),
			"outline_color": Color(0.1, 0.35, 0.15),
			"eye_color": Color(0.5, 1.0, 0.5),
			"hat_color": Color(0.15, 0.5, 0.2),
			"unlock_condition": "achievement:first_chapter",
			"cost": 0
		},
		"golden_hero": {
			"name": "黄金英雄",
			"description": "闪耀金色光芒的传奇勇者",
			"rarity": SkinRarity.LEGENDARY,
			"body_color": Color(1.0, 0.85, 0.2),
			"outline_color": Color(0.6, 0.5, 0.1),
			"eye_color": Color(1.0, 1.0, 0.6),
			"hat_color": Color(0.9, 0.7, 0.1),
			"unlock_condition": "achievement:third_chapter",
			"cost": 0
		},
		"ice_mage": {
			"name": "寒冰法师",
			"description": "掌控冰雪之力的魔法师",
			"rarity": SkinRarity.EPIC,
			"body_color": Color(0.5, 0.8, 1.0),
			"outline_color": Color(0.2, 0.4, 0.6),
			"eye_color": Color(0.6, 0.9, 1.0),
			"hat_color": Color(0.35, 0.6, 0.85),
			"unlock_condition": "stat:powerups_collected:30",
			"cost": 0
		},
		"merchant": {
			"name": "旅行商人",
			"description": "精明的金币收藏家",
			"rarity": SkinRarity.RARE,
			"body_color": Color(0.8, 0.6, 0.3),
			"outline_color": Color(0.4, 0.3, 0.15),
			"eye_color": Color(1.0, 0.9, 0.5),
			"hat_color": Color(0.6, 0.45, 0.2),
			"unlock_condition": "achievement:coin_hunter",
			"cost": 0
		},
		"dark_lord": {
			"name": "暗黑领主",
			"description": "征服一切黑暗的至高王者",
			"rarity": SkinRarity.LEGENDARY,
			"body_color": Color(0.3, 0.0, 0.4),
			"outline_color": Color(0.15, 0.0, 0.2),
			"eye_color": Color(1.0, 0.0, 0.3),
			"hat_color": Color(0.2, 0.0, 0.3),
			"unlock_condition": "achievement:hard_mode_clear",
			"cost": 0
		},
		"shop_knight": {
			"name": "铁甲骑士",
			"description": "以金币换取的坚固铠甲",
			"rarity": SkinRarity.RARE,
			"body_color": Color(0.6, 0.6, 0.65),
			"outline_color": Color(0.3, 0.3, 0.35),
			"eye_color": Color(0.8, 0.8, 1.0),
			"hat_color": Color(0.5, 0.5, 0.55),
			"unlock_condition": "",
			"cost": 200
		},
		"shop_phantom": {
			"name": "幻影忍者",
			"description": "速度与隐匿的完美结合",
			"rarity": SkinRarity.EPIC,
			"body_color": Color(0.4, 0.1, 0.5),
			"outline_color": Color(0.2, 0.05, 0.25),
			"eye_color": Color(0.8, 0.5, 1.0),
			"hat_color": Color(0.3, 0.08, 0.4),
			"unlock_condition": "",
			"cost": 500
		}
	}

func get_skin_data(skin_id: String) -> Dictionary:
	return skins.get(skin_id, skins.get("default", {}))

func get_current_skin_data() -> Dictionary:
	return get_skin_data(current_skin)

func set_current_skin(skin_id: String) -> bool:
	if not skins.has(skin_id):
		return false
	if not is_skin_unlocked(skin_id):
		return false
	current_skin = skin_id
	skin_changed.emit(skin_id)
	_save_skins()
	return true

func is_skin_unlocked(skin_id: String) -> bool:
	return skin_id in unlocked_skins

func try_unlock_skin(skin_id: String) -> bool:
	if is_skin_unlocked(skin_id):
		return true
	if not skins.has(skin_id):
		return false
	
	var skin_data: Dictionary = skins[skin_id]
	var condition: String = skin_data.get("unlock_condition", "")
	var cost: int = skin_data.get("cost", 0)
	
	if condition != "":
		if _check_unlock_condition(condition):
			_do_unlock(skin_id)
			return true
		return false
	
	if cost > 0:
		if GameManager.spend_gold(cost):
			_do_unlock(skin_id)
			return true
		return false
	
	return false

func check_all_unlock_conditions() -> void:
	for skin_id in skins:
		if is_skin_unlocked(skin_id):
			continue
		var skin_data: Dictionary = skins[skin_id]
		var condition: String = skin_data.get("unlock_condition", "")
		if condition != "" and _check_unlock_condition(condition):
			_do_unlock(skin_id)

func _check_unlock_condition(condition: String) -> bool:
	if condition.begins_with("achievement:"):
		var achievement_id: String = condition.substr("achievement:".length())
		var am = get_node_or_null("/root/AchievementManager")
		if am:
			return am.is_achievement_unlocked(achievement_id)
		return false
	if condition.begins_with("stat:"):
		var parts: PackedStringArray = condition.substr("stat:".length()).split(":")
		if parts.size() >= 2:
			var stat_key: String = parts[0]
			var target: int = int(parts[1])
			var am = get_node_or_null("/root/AchievementManager")
			if am:
				return am.get_stat(stat_key) >= target
		return false
	return false

func _do_unlock(skin_id: String) -> void:
	if skin_id not in unlocked_skins:
		unlocked_skins.append(skin_id)
		skin_unlocked.emit(skin_id)
		_save_skins()

func get_rarity_color(rarity: SkinRarity) -> Color:
	match rarity:
		SkinRarity.COMMON:
			return Color(0.7, 0.7, 0.7)
		SkinRarity.RARE:
			return Color(0.2, 0.6, 1.0)
		SkinRarity.EPIC:
			return Color(0.8, 0.3, 1.0)
		SkinRarity.LEGENDARY:
			return Color(1.0, 0.7, 0.0)
	return Color.WHITE

func get_rarity_name(rarity: SkinRarity) -> String:
	match rarity:
		SkinRarity.COMMON:
			return "普通"
		SkinRarity.RARE:
			return "稀有"
		SkinRarity.EPIC:
			return "史诗"
		SkinRarity.LEGENDARY:
			return "传说"
	return "未知"

func _save_skins() -> void:
	var save_data := {
		"unlocked": unlocked_skins.duplicate(true),
		"current": current_skin
	}
	GameManager.set_custom_data(SAVE_KEY, save_data)

func _load_skins() -> void:
	var save_data = GameManager.get_custom_data(SAVE_KEY, {})
	if save_data.has("unlocked"):
		unlocked_skins = save_data["unlocked"]
	if save_data.has("current"):
		if skins.has(save_data["current"]):
			current_skin = save_data["current"]
