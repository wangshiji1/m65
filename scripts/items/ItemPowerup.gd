extends "ItemBase.gd"
class_name ItemPowerup

enum PowerupType { ATTACK, SPEED, INVINCIBLE, JUMP }

@export var powerup_type: PowerupType = PowerupType.ATTACK
@export var duration: float = 10.0
@export var attack_multiplier: float = 1.5
@export var speed_multiplier: float = 1.3
@export var jump_multiplier: float = 1.5

var original_values: Dictionary = {}
var active_player: Node = null
var powerup_timer: float = 0.0
var is_active: bool = false

func _ready() -> void:
	item_type = ItemType.POWERUP
	value = powerup_type
	if powerup_type == PowerupType.INVINCIBLE:
		duration = 5.0
	super._ready()

func _process(delta: float) -> void:
	if is_active and active_player:
		powerup_timer -= delta
		if powerup_timer <= 0:
			_remove_powerup()
		return
	
	super._process(delta)

func _pickup(player: Node) -> void:
	if is_active:
		return
	
	is_picked_up = true
	monitoring = false
	active_player = player
	is_active = true
	powerup_timer = duration
	
	_apply_powerup(player)
	collected.emit(_get_powerup_name(), powerup_type)
	
	if has_node("/root/AchievementManager"):
		AchievementManager.increment_stat("powerups_collected")
	
	if sprite:
		sprite.visible = false

func _apply_powerup(player: Node) -> void:
	match powerup_type:
		PowerupType.ATTACK:
			original_values["attack_damage"] = player.attack_damage
			player.attack_damage = int(player.attack_damage * attack_multiplier)
			value = int(player.attack_damage * (attack_multiplier - 1))
		
		PowerupType.SPEED:
			original_values["move_speed"] = player.move_speed
			player.move_speed = player.move_speed * speed_multiplier
			value = int(player.move_speed * (speed_multiplier - 1))
		
		PowerupType.INVINCIBLE:
			original_values["is_invulnerable"] = player.is_invulnerable
			original_values["invulnerable_timer"] = player.invulnerable_timer
			player.is_invulnerable = true
			player.invulnerable_timer = duration
			value = int(duration)
		
		PowerupType.JUMP:
			original_values["jump_force"] = player.jump_force
			original_values["double_jump_force"] = player.double_jump_force
			player.jump_force = player.jump_force * jump_multiplier
			player.double_jump_force = player.double_jump_force * jump_multiplier
			value = int(abs(player.jump_force * (jump_multiplier - 1)))

func _remove_powerup() -> void:
	if not active_player:
		_queue_free()
		return
	
	match powerup_type:
		PowerupType.ATTACK:
			if original_values.has("attack_damage"):
				active_player.attack_damage = original_values["attack_damage"]
		
		PowerupType.SPEED:
			if original_values.has("move_speed"):
				active_player.move_speed = original_values["move_speed"]
		
		PowerupType.INVINCIBLE:
			if original_values.has("is_invulnerable"):
				active_player.is_invulnerable = original_values["is_invulnerable"]
				active_player.invulnerable_timer = original_values["invulnerable_timer"]
		
		PowerupType.JUMP:
			if original_values.has("jump_force"):
				active_player.jump_force = original_values["jump_force"]
			if original_values.has("double_jump_force"):
				active_player.double_jump_force = original_values["double_jump_force"]
	
	is_active = false
	active_player = null
	_queue_free()

func _get_powerup_name() -> String:
	match powerup_type:
		PowerupType.ATTACK:
			return "powerup_attack"
		PowerupType.SPEED:
			return "powerup_speed"
		PowerupType.INVINCIBLE:
			return "powerup_invincible"
		PowerupType.JUMP:
			return "powerup_jump"
		_:
			return "powerup_unknown"
