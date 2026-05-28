extends Node
class_name Globals

const GROUP_PLAYER := "player"
const GROUP_ENEMY := "enemy"
const GROUP_ITEM := "item"
const GROUP_TRAP := "trap"
const GROUP_PROJECTILE := "projectile"
const GROUP_ENEMY_ATTACK := "enemy_attack"
const GROUP_PLAYER_HITBOX := "player_hitbox"

const SCENE_PLAYER := "res://scenes/entities/Player.tscn"
const SCENE_MAIN_MENU := "res://scenes/MainMenu.tscn"
const SCENE_HUD := "res://scenes/HUD.tscn"
const SCENE_PAUSE_MENU := "res://scenes/PauseMenu.tscn"
const SCENE_GAME_OVER := "res://scenes/GameOver.tscn"
const SCENE_LEVEL_COMPLETE := "res://scenes/LevelComplete.tscn"
const SCENE_CHAPTER_SELECT := "res://scenes/ChapterSelect.tscn"
const SCENE_SETTINGS_MENU := "res://scenes/SettingsMenu.tscn"

const SCENE_LEVEL_1_1 := "res://scenes/levels/Level1-1.tscn"
const SCENE_LEVEL_1_2 := "res://scenes/levels/Level1-2.tscn"
const SCENE_LEVEL_1_3 := "res://scenes/levels/Level1-3.tscn"
const SCENE_LEVEL_2_1 := "res://scenes/levels/Level2-1.tscn"
const SCENE_LEVEL_3_1 := "res://scenes/levels/Level3-1.tscn"

enum ItemType {
	COIN,
	HEALTH,
	POWERUP_ATTACK,
	POWERUP_SPEED,
	POWERUP_INVINCIBLE,
	POWERUP_JUMP,
	EXPERIENCE,
	KEY
}

enum PowerupType {
	ATTACK,
	SPEED,
	INVINCIBLE,
	JUMP
}

const DEFAULT_MAX_HEALTH := 100
const DEFAULT_ATTACK := 10
const DEFAULT_DEFENSE := 5
const DEFAULT_MOVE_SPEED := 320.0
const DEFAULT_JUMP_FORCE := -650.0

const ATTACK_COMBO_COUNT := 3
const MAX_JUMPS := 2

const SAVE_SLOT_COUNT := 3
const AUTO_SAVE_ENABLED := true

const COLOR_PLAYER := Color(0.3, 0.8, 1.0)
const COLOR_ENEMY := Color(1.0, 0.3, 0.3)
const COLOR_ITEM := Color(1.0, 0.84, 0.0)
const COLOR_HEALTH := Color(0.3, 1.0, 0.5)
const COLOR_DAMAGE := Color(1.0, 0.2, 0.2)
