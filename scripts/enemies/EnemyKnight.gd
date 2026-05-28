extends EnemyBase
class_name EnemyKnight

@export var patrol_distance: float = 200.0
@export var attack_cooldown: float = 1.5
@export var shield_up_angle: float = 45.0
@export var block_damage_reduction: float = 0.5

var patrol_start: Vector2 = Vector2.ZERO
var patrol_direction: int = 1
var attack_timer: float = 0.0
var is_blocking: bool = false
var is_attacking: bool = false
var shield_angle: float = 0.0

@onready var sprite: Node2D = $Sprite
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var shield: Node2D = $Shield

func _ready() -> void:
	super._ready()
	max_health = 150
	attack_power = 20
	move_speed = 70.0
	exp_reward = 35
	gold_reward = 25
	detection_range = 220.0
	attack_range = 55.0
	knockback_force = 80.0
	hurt_duration = 0.35
	
	patrol_start = global_position
	attack_hit.connect(_on_attack_hit)
	
	if animation_player:
		animation_player.play("idle")

func _get_movement_velocity() -> Vector2:
	var target_velocity: Vector2 = Vector2.ZERO
	var delta: float = get_physics_process_delta_time()
	
	if is_attacking or is_blocking:
		target_velocity.x = 0
	else:
		if current_state == State.PATROL or current_state == State.CHASE:
			target_velocity.x = move_speed * patrol_direction
	
	if not is_on_floor():
		target_velocity.y = velocity.y + 900.0 * delta
	else:
		target_velocity.y = 0
	
	return target_velocity

func _patrol(delta: float) -> void:
	super._patrol(delta)
	
	if attack_timer > 0:
		attack_timer -= delta
	
	if is_blocking and current_state == State.PATROL:
		_lower_shield()
	
	var distance_from_start: float = abs(global_position.x - patrol_start.x)
	if distance_from_start > patrol_distance:
		patrol_direction *= -1
	
	if sprite:
		sprite.scale.x = patrol_direction * abs(sprite.scale.x)
	
	_update_shield_position()

func _chase(delta: float) -> void:
	super._chase(delta)
	
	if not player:
		return
	
	patrol_direction = sign(player.global_position.x - global_position.x)
	
	if attack_timer > 0:
		attack_timer -= delta
	
	if player and player.is_inside_tree():
		if player.has_method("is_attacking") and player.is_attacking():
			var player_dir: float = sign(global_position.x - player.global_position.x)
			if player_dir == -facing_direction:
				_raise_shield()
		elif is_blocking:
			_lower_shield()
	
	_update_shield_position()

func _attack(delta: float) -> void:
	super._attack(delta)
	
	if not player:
		return
	
	patrol_direction = sign(player.global_position.x - global_position.x)
	
	if attack_timer > 0:
		attack_timer -= delta
	
	if attack_timer <= 0 and not is_attacking:
		_start_attack()
	
	_update_shield_position()

func _hurt(delta: float) -> void:
	super._hurt(delta)
	velocity.x = 0
	if is_attacking:
		is_attacking = false
		if animation_player and animation_player.has_animation("idle"):
			animation_player.play("idle")

func _raise_shield() -> void:
	if is_blocking or is_attacking:
		return
	
	is_blocking = true
	if animation_player and animation_player.has_animation("block"):
		animation_player.play("block")

func _lower_shield() -> void:
	is_blocking = false
	if animation_player and animation_player.has_animation("idle"):
		animation_player.play("idle")

func _start_attack() -> void:
	if is_attacking or not player:
		return
	
	is_attacking = true
	is_blocking = false
	attack_timer = attack_cooldown
	
	if animation_player and animation_player.has_animation("attack"):
		animation_player.play("attack")
	
	await get_tree().create_timer(0.3).timeout
	if current_state == State.ATTACK and player and player.is_inside_tree():
		var distance: float = global_position.distance_to(player.global_position)
		if distance <= attack_range * 1.2:
			if player.has_method("take_damage"):
				var knockback_dir: Vector2 = player.global_position - global_position
				player.take_damage(attack_power, knockback_dir)
	
	await get_tree().create_timer(0.2).timeout
	is_attacking = false

func _update_shield_position() -> void:
	if not shield:
		return
	
	var target_angle: float = 0.0
	if is_blocking:
		target_angle = deg_to_rad(shield_up_angle * -facing_direction)
	shield.rotation = lerp(shield.rotation, target_angle, 0.2)

func take_damage(damage: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	
	if is_blocking:
		var damage_reduced: float = damage * block_damage_reduction
		damage = int(damage_reduced)
		knockback_dir *= 0.5
	
	super.take_damage(damage, knockback_dir)
	
	if is_blocking:
		_play_block_feedback()

func _play_block_feedback() -> void:
	if sprite and sprite is CanvasItem:
		var original_modulate: Color = sprite.modulate
		sprite.modulate = Color(0.5, 0.5, 1.0)
		await get_tree().create_timer(0.1).timeout
		sprite.modulate = original_modulate

func _on_attack_hit(target: Node2D) -> void:
	if is_attacking and target.has_method("take_damage"):
		var knockback_dir: Vector2 = global_position.direction_to(target.global_position)
		target.take_damage(attack_power, knockback_dir)
