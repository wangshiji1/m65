extends EnemyBase
class_name EnemySlime

@export var patrol_distance: float = 150.0
@export var jump_force: float = -300.0
@export var jump_cooldown: float = 2.0
@export var attack_jump_force: float = -400.0

var patrol_start: Vector2 = Vector2.ZERO
var patrol_direction: int = 1
var jump_timer: float = 0.0
var is_jumping: bool = false
var is_attack_jumping: bool = false

@onready var sprite: Node2D = $Sprite
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	super._ready()
	max_health = 50
	attack_power = 8
	move_speed = 60.0
	exp_reward = 15
	gold_reward = 8
	detection_range = 180.0
	attack_range = 40.0
	knockback_force = 120.0
	hurt_duration = 0.4
	
	patrol_start = global_position
	attack_hit.connect(_on_attack_hit)
	
	if animation_player:
		animation_player.play("idle")

func _get_movement_velocity() -> Vector2:
	var target_velocity: Vector2 = Vector2.ZERO
	
	if current_state == State.PATROL or current_state == State.CHASE:
		target_velocity.x = move_speed * patrol_direction
	
	if not is_on_floor():
		target_velocity.y = velocity.y + 900.0 * get_physics_process_delta_time()
	else:
		target_velocity.y = 0
		is_jumping = false
		is_attack_jumping = false
	
	return target_velocity

func _patrol(delta: float) -> void:
	super._patrol(delta)
	
	if jump_timer > 0:
		jump_timer -= delta
	
	if is_on_floor() and jump_timer <= 0 and randf() < 0.02:
		_jump()
	
	var distance_from_start: float = abs(global_position.x - patrol_start.x)
	if distance_from_start > patrol_distance:
		patrol_direction *= -1
	
	if sprite:
		sprite.scale.x = patrol_direction * abs(sprite.scale.x)

func _chase(delta: float) -> void:
	super._chase(delta)
	
	if not player:
		return
	
	patrol_direction = sign(player.global_position.x - global_position.x)
	
	if jump_timer > 0:
		jump_timer -= delta
	
	var distance: float = global_position.distance_to(player.global_position)
	if is_on_floor() and distance < attack_range * 1.5 and jump_timer <= 0:
		_attack_jump()

func _attack(delta: float) -> void:
	super._attack(delta)
	
	if is_attack_jumping and is_on_floor():
		is_attack_jumping = false

func _hurt(delta: float) -> void:
	super._hurt(delta)
	velocity.x = 0

func _jump() -> void:
	is_jumping = true
	velocity.y = jump_force
	jump_timer = jump_cooldown * 0.5
	
	if animation_player and animation_player.has_animation("jump"):
		animation_player.play("jump")

func _attack_jump() -> void:
	if not player:
		return
	
	is_attack_jumping = true
	var jump_direction: float = sign(player.global_position.x - global_position.x)
	velocity.y = attack_jump_force
	velocity.x = jump_direction * move_speed * 2.0
	jump_timer = jump_cooldown
	
	if animation_player and animation_player.has_animation("attack"):
		animation_player.play("attack")

func _on_attack_hit(target: Node2D) -> void:
	if is_attack_jumping and target.has_method("take_damage"):
		target.take_damage(attack_power, global_position.direction_to(target.global_position))

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		var knockback_dir: Vector2 = body.global_position - global_position
		body.take_damage(attack_power, knockback_dir)
