extends EnemyBase
class_name EnemyBat

@export var fly_height: float = 150.0
@export var dive_speed: float = 400.0
@export var dive_cooldown: float = 3.0
@export var float_amplitude: float = 20.0
@export var float_speed: float = 2.0

var start_position: Vector2 = Vector2.ZERO
var dive_target: Vector2 = Vector2.ZERO
var dive_timer: float = 0.0
var is_diving: bool = false
var float_timer: float = 0.0
var is_returning: bool = false

@onready var sprite: Node2D = $Sprite
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	super._ready()
	max_health = 40
	attack_power = 12
	move_speed = 120.0
	exp_reward = 20
	gold_reward = 12
	detection_range = 250.0
	attack_range = 60.0
	knockback_force = 100.0
	hurt_duration = 0.25
	
	start_position = global_position
	gravity_scale = 0.0
	
	if animation_player:
		animation_player.play("fly")

func _get_movement_velocity() -> Vector2:
	var delta: float = get_physics_process_delta_time()
	float_timer += delta
	
	if is_diving:
		return _get_dive_velocity(delta)
	
	if is_returning:
		return _get_return_velocity(delta)
	
	return _get_float_velocity(delta)

func _get_float_velocity(delta: float) -> Vector2:
	var target_pos: Vector2 = start_position
	if player and current_state == State.CHASE:
		target_pos = player.global_position - Vector2(0, fly_height)
	
	var direction: Vector2 = (target_pos - global_position).normalized()
	var target_velocity: Vector2 = direction * move_speed
	
	var float_offset: float = sin(float_timer * float_speed) * float_amplitude
	target_velocity.y += float_offset * 0.5
	
	return target_velocity

func _get_dive_velocity(delta: float) -> Vector2:
	var direction: Vector2 = (dive_target - global_position).normalized()
	return direction * dive_speed

func _get_return_velocity(delta: float) -> Vector2:
	var direction: Vector2 = (start_position - global_position).normalized()
	var velocity: Vector2 = direction * move_speed * 1.5
	
	if global_position.distance_to(start_position) < 10.0:
		is_returning = false
		current_state = State.PATROL
	
	return velocity

func _patrol(delta: float) -> void:
	super._patrol(delta)
	
	if dive_timer > 0:
		dive_timer -= delta

func _chase(delta: float) -> void:
	super._chase(delta)
	
	if not player:
		return
	
	if dive_timer > 0:
		dive_timer -= delta
	
	var distance: float = global_position.distance_to(player.global_position)
	if distance < attack_range * 2.0 and dive_timer <= 0:
		_start_dive()

func _attack(delta: float) -> void:
	if not player or not player.is_inside_tree():
		_end_dive()
		current_state = State.PATROL
		player = null
		return
	
	var distance: float = global_position.distance_to(player.global_position)
	if distance < 20.0 and is_diving:
		if player.has_method("take_damage"):
			var knockback_dir: Vector2 = player.global_position - global_position
			player.take_damage(attack_power, knockback_dir)
		_end_dive()

func _hurt(delta: float) -> void:
	super._hurt(delta)
	if is_diving:
		_end_dive()

func _start_dive() -> void:
	if not player:
		return
	
	is_diving = true
	current_state = State.ATTACK
	dive_target = player.global_position
	
	if animation_player and animation_player.has_animation("dive"):
		animation_player.play("dive")

func _end_dive() -> void:
	is_diving = false
	is_returning = true
	dive_timer = dive_cooldown
	knockback_velocity = Vector2.ZERO
	
	if animation_player and animation_player.has_animation("fly"):
		animation_player.play("fly")

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and is_diving and body.has_method("take_damage"):
		var knockback_dir: Vector2 = body.global_position - global_position
		body.take_damage(attack_power, knockback_dir)
		_end_dive()

func take_damage(damage: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	super.take_damage(damage, knockback_dir)
	if is_diving:
		_end_dive()
