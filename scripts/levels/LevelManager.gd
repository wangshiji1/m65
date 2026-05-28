extends Node
class_name LevelManager

signal level_started(level_id: String)
signal level_completed(level_id: String, rewards: Dictionary)
signal checkpoint_reached(checkpoint_id: String, position: Vector2)
signal player_died()
signal enemy_killed(enemy_type: String, rewards: Dictionary)

enum LevelObjective {
	REACH_GOAL,
	ELIMINATE_ALL_ENEMIES,
	COLLECT_ITEMS,
	SURVIVE_TIME
}

const LEVELS_CONFIG: Dictionary = {
	"1-1": {
		"chapter": 1,
		"stage": 1,
		"name": "森林入口",
		"description": "冒险的开始，穿过神秘森林",
		"objective": LevelObjective.REACH_GOAL,
		"recommended_level": 1,
		"rewards": {"gold": 50, "exp": 30},
		"unlocks": ["1-2"]
	},
	"1-2": {
		"chapter": 1,
		"stage": 2,
		"name": "幽暗小径",
		"description": "消灭所有拦路的敌人",
		"objective": LevelObjective.ELIMINATE_ALL_ENEMIES,
		"recommended_level": 2,
		"rewards": {"gold": 80, "exp": 50},
		"unlocks": ["1-3"]
	},
	"1-3": {
		"chapter": 1,
		"stage": 3,
		"name": "森林守护者",
		"description": "击败森林Boss，完成第一章",
		"objective": LevelObjective.ELIMINATE_ALL_ENEMIES,
		"recommended_level": 3,
		"rewards": {"gold": 200, "exp": 150},
		"unlocks": ["2-1"],
		"is_boss": true
	},
	"2-1": {
		"chapter": 2,
		"stage": 1,
		"name": "熔岩洞穴",
		"description": "小心脚下的岩浆",
		"objective": LevelObjective.REACH_GOAL,
		"recommended_level": 4,
		"rewards": {"gold": 120, "exp": 80},
		"unlocks": ["2-2"]
	},
	"2-2": {
		"chapter": 2,
		"stage": 2,
		"name": "火焰迷宫",
		"description": "在限定时间内找到出口",
		"objective": LevelObjective.SURVIVE_TIME,
		"recommended_level": 5,
		"rewards": {"gold": 150, "exp": 100},
		"unlocks": ["2-3"],
		"time_limit": 120
	},
	"2-3": {
		"chapter": 2,
		"stage": 3,
		"name": "火焰巨人",
		"description": "击败洞穴深处的Boss",
		"objective": LevelObjective.ELIMINATE_ALL_ENEMIES,
		"recommended_level": 6,
		"rewards": {"gold": 300, "exp": 200},
		"unlocks": ["3-1"],
		"is_boss": true
	},
	"3-1": {
		"chapter": 3,
		"stage": 1,
		"name": "天空之城",
		"description": "在漂浮的岛屿间跳跃",
		"objective": LevelObjective.REACH_GOAL,
		"recommended_level": 7,
		"rewards": {"gold": 200, "exp": 150},
		"unlocks": ["3-2"]
	},
	"3-2": {
		"chapter": 3,
		"stage": 2,
		"name": "风暴回廊",
		"description": "收集所有能量水晶",
		"objective": LevelObjective.COLLECT_ITEMS,
		"recommended_level": 8,
		"rewards": {"gold": 250, "exp": 180},
		"unlocks": ["3-3"],
		"items_required": 5
	},
	"3-3": {
		"chapter": 3,
		"stage": 3,
		"name": "最终审判",
		"description": "挑战最终Boss，拯救世界",
		"objective": LevelObjective.ELIMINATE_ALL_ENEMIES,
		"recommended_level": 10,
		"rewards": {"gold": 500, "exp": 500},
		"unlocks": [],
		"is_boss": true
	}
}

var current_level_id: String = ""
var current_level_data: Dictionary = {}
var current_checkpoint: Vector2 = Vector2.ZERO
var last_checkpoint_id: String = ""
var enemies_killed: int = 0
var total_enemies: int = 0
var items_collected: int = 0
var items_required: int = 0
var time_elapsed: float = 0.0
var is_level_active: bool = false
var is_paused: bool = false

var unlocked_levels: Array[String] = ["1-1"]

@onready var game_manager: GameManager = get_node_or_null("/root/GameManager")

func _ready() -> void:
	_load_unlocked_levels()

func _process(delta: float) -> void:
	if is_level_active and not is_paused:
		time_elapsed += delta

func start_level(level_id: String) -> void:
	if not is_level_unlocked(level_id):
		push_warning("Level %s is not unlocked!" % level_id)
		return
	
	if not LEVELS_CONFIG.has(level_id):
		push_warning("Level %s does not exist!" % level_id)
		return
	
	current_level_id = level_id
	current_level_data = LEVELS_CONFIG[level_id].duplicate(true)
	
	_reset_level_state()
	
	if game_manager:
		game_manager.set_current_stage(
			current_level_data["chapter"],
			current_level_data["stage"]
		)
		game_manager.heal(game_manager.player_stats["max_health"])
	
	is_level_active = true
	level_started.emit(level_id)

func _reset_level_state() -> void:
	current_checkpoint = Vector2.ZERO
	last_checkpoint_id = ""
	enemies_killed = 0
	total_enemies = 0
	items_collected = 0
	time_elapsed = 0.0
	is_paused = false
	
	if current_level_data.has("items_required"):
		items_required = current_level_data["items_required"]
	else:
		items_required = 0

func pause_level() -> void:
	is_paused = true

func resume_level() -> void:
	is_paused = false

func restart_level() -> void:
	if current_level_id:
		start_level(current_level_id)

func is_level_unlocked(level_id: String) -> bool:
	return level_id in unlocked_levels

func get_level_config(level_id: String) -> Dictionary:
	return LEVELS_CONFIG.get(level_id, {})

func get_all_levels_for_chapter(chapter: int) -> Dictionary:
	var result: Dictionary = {}
	for level_id in LEVELS_CONFIG.keys():
		var config = LEVELS_CONFIG[level_id]
		if config["chapter"] == chapter:
			result[level_id] = config
	return result

func register_enemy() -> void:
	total_enemies += 1

func on_enemy_killed(enemy_type: String = "", rewards: Dictionary = {}) -> void:
	enemies_killed += 1
	enemy_killed.emit(enemy_type, rewards)
	
	if has_node("/root/AchievementManager"):
		AchievementManager.increment_stat("enemies_killed")
		if current_level_data.has("is_boss") and current_level_data["is_boss"]:
			AchievementManager.increment_stat("bosses_killed")
	
	if game_manager:
		if rewards.has("gold"):
			game_manager.add_gold_with_difficulty(rewards["gold"])
		if rewards.has("exp"):
			game_manager.add_exp_with_difficulty(rewards["exp"])
	
	_check_level_completion()

func on_item_collected() -> void:
	items_collected += 1
	_check_level_completion()

func on_checkpoint_reached(checkpoint_id: String, position: Vector2) -> void:
	current_checkpoint = position
	last_checkpoint_id = checkpoint_id
	checkpoint_reached.emit(checkpoint_id, position)

func on_player_death() -> void:
	player_died.emit()

func respawn_player_at_checkpoint(player_node: Node) -> void:
	if player_node and current_checkpoint != Vector2.ZERO:
		player_node.global_position = current_checkpoint
		if player_node.has_method("reset_state"):
			player_node.reset_state()
		if game_manager:
			game_manager.heal(game_manager.player_stats["max_health"] / 2)

func on_goal_reached() -> void:
	_check_level_completion(true)

func _check_level_completion(goal_reached: bool = false) -> void:
	if not is_level_active or not current_level_data:
		return
	
	var completed: bool = false
	var objective = current_level_data["objective"]
	
	match objective:
		LevelObjective.REACH_GOAL:
			completed = goal_reached
		LevelObjective.ELIMINATE_ALL_ENEMIES:
			completed = total_enemies > 0 and enemies_killed >= total_enemies
		LevelObjective.COLLECT_ITEMS:
			completed = items_required > 0 and items_collected >= items_required
		LevelObjective.SURVIVE_TIME:
			var time_limit = current_level_data.get("time_limit", 99999)
			completed = goal_reached or time_elapsed >= time_limit
	
	if completed:
		_complete_level()

func _complete_level() -> void:
	is_level_active = false
	
	var rewards = current_level_data.get("rewards", {}).duplicate(true)
	rewards["time"] = time_elapsed
	rewards["enemies_killed"] = enemies_killed
	
	if has_node("/root/AchievementManager"):
		var no_damage: bool = game_manager and game_manager.player_stats["current_health"] == game_manager.player_stats["max_health"]
		if no_damage:
			AchievementManager.increment_stat("no_damage_clears")
		if time_elapsed <= 60.0:
			AchievementManager.increment_stat("speed_clears")
		
		var chapter: int = current_level_data.get("chapter", 0)
		if chapter == 1 and current_level_data.get("stage", 0) >= 3:
			AchievementManager.set_stat("chapters_completed_1", 1)
		elif chapter == 2 and current_level_data.get("stage", 0) >= 3:
			AchievementManager.set_stat("chapters_completed_2", 1)
		elif chapter == 3 and current_level_data.get("stage", 0) >= 3:
			AchievementManager.set_stat("chapters_completed_3", 1)
		
		if game_manager and game_manager.current_difficulty == 2:
			AchievementManager.increment_stat("hard_mode_clears")
	
	if game_manager:
		var base_gold: int = rewards.get("gold", 0)
		var base_exp: int = rewards.get("exp", 0)
		game_manager.add_gold_with_difficulty(base_gold)
		game_manager.add_exp_with_difficulty(base_exp)
		game_manager.complete_stage()
	
	if has_node("/root/SkinManager"):
		SkinManager.check_all_unlock_conditions()
	
	_unlock_next_levels()
	
	level_completed.emit(current_level_id, rewards)

func _call_deferred_auto_save() -> void:
	var save_manager = get_node_or_null("/root/SaveManager")
	if save_manager and save_manager.has_method("auto_save"):
		call_deferred("_trigger_auto_save", save_manager)

func _trigger_auto_save(save_manager: Node) -> void:
	if save_manager and is_instance_valid(save_manager):
		save_manager.auto_save()

func _unlock_next_levels() -> void:
	var unlocks = current_level_data.get("unlocks", [])
	for level_id in unlocks:
		if level_id not in unlocked_levels:
			unlocked_levels.append(level_id)
	
	_save_unlocked_levels()

func _load_unlocked_levels() -> void:
	var save_manager = get_node_or_null("/root/SaveManager")
	if save_manager and save_manager.has_method("get_unlocked_levels"):
		var saved = save_manager.get_unlocked_levels()
		if saved.size() > 0:
			unlocked_levels = saved

func _save_unlocked_levels() -> void:
	var save_manager = get_node_or_null("/root/SaveManager")
	if save_manager and save_manager.has_method("save_unlocked_levels"):
		save_manager.save_unlocked_levels(unlocked_levels)

func get_level_progress() -> Dictionary:
	return {
		"level_id": current_level_id,
		"enemies_killed": enemies_killed,
		"total_enemies": total_enemies,
		"items_collected": items_collected,
		"items_required": items_required,
		"time_elapsed": time_elapsed,
		"objective": current_level_data.get("objective", -1),
		"is_active": is_level_active
	}

func reset_all_progress() -> void:
	unlocked_levels = ["1-1"]
	current_level_id = ""
	current_level_data = {}
	_save_unlocked_levels()
