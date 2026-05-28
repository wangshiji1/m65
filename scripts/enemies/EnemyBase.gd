extends CharacterBody2D
class_name EnemyBase

enum State {
	PATROL,
	CHASE,
	ATTACK,
	HURT,
	DEAD
}

@export var max_health: int = 100
@export var attack_power: int = 10
@export var move_speed: float = 100.0
@export var exp_reward: int = 10
@export var gold_reward: int = 5
@export var detection_range: float = 200.0
@export var attack_range: float = 50.0
@export var knockback_force: float = 150.0
@export var hurt_duration: float = 0.3

var current_health: int
var current_state: State = State.PATROL
var velocity: Vector2 = Vector2.ZERO
var knockback_velocity: Vector2 = Vector2.ZERO
var player: Node2D = null
var hurt_timer: float = 0.0
var facing_direction: int = 1
var is_dead: bool = false

signal died
signal hurt(damage: int)
signal attack_hit(target: Node2D)

@onready var detection_area: Area2D = $DetectionArea
@onready var attack_area: Area2D = $AttackArea
@onready var sprite: Node2D = $Sprite
@onready var hurt_flash_timer: Timer = $HurtFlashTimer

func _ready() -> void:
	_apply_difficulty_modifiers()
	current_health = max_health
	setup_areas()
	connect_signals()

func _apply_difficulty_modifiers() -> void:
	if has_node("/root/GameManager"):
		max_health = int(max_health * GameManager.get_difficulty_setting("enemy_hp_multiplier"))
		attack_power = int(attack_power * GameManager.get_difficulty_setting("enemy_damage_multiplier"))

func setup_areas() -> void:
	if detection_area:
		detection_area.body_entered.connect(_on_body_entered_detection)
		detection_area.body_exited.connect(_on_body_exited_detection)
		detection_area.shape.radius = detection_range if detection_area.shape else 200.0
	if attack_area:
		attack_area.body_entered.connect(_on_body_entered_attack)
		attack_area.shape.radius = attack_range if attack_area.shape else 50.0

func connect_signals() -> void:
	if hurt_flash_timer:
		hurt_flash_timer.timeout.connect(_on_hurt_flash_timeout)

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	
	if hurt_timer > 0:
		hurt_timer -= delta
		if hurt_timer <= 0:
			if current_state == State.HURT:
				current_state = State.CHASE if player else State.PATROL
	
	match current_state:
		State.PATROL:
			_patrol(delta)
		State.CHASE:
			_chase(delta)
		State.ATTACK:
			_attack(delta)
		State.HURT:
			_hurt(delta)
		State.DEAD:
			_dead(delta)
	
	if knockback_velocity.length() > 1:
		knockback_velocity = knockback_velocity.lerp(Vector2.ZERO, delta * 8)
	
	velocity = _get_movement_velocity() + knockback_velocity
	move_and_slide()
	_update_facing()

func _get_movement_velocity() -> Vector2:
	return Vector2.ZERO

func _patrol(delta: float) -> void:
	if player and player.is_inside_tree():
		var distance: float = global_position.distance_to(player.global_position)
		if distance <= detection_range:
			current_state = State.CHASE

func _chase(delta: float) -> void:
	if not player or not player.is_inside_tree():
		current_state = State.PATROL
		player = null
		return
	
	var distance: float = global_position.distance_to(player.global_position)
	if distance <= attack_range:
		current_state = State.ATTACK
	elif distance > detection_range:
		current_state = State.PATROL
		player = null

func _attack(delta: float) -> void:
	if not player or not player.is_inside_tree():
		current_state = State.PATROL
		player = null
		return
	
	var distance: float = global_position.distance_to(player.global_position)
	if distance > attack_range:
		current_state = State.CHASE

func _hurt(delta: float) -> void:
	pass

func _dead(delta: float) -> void:
	pass

func take_damage(damage: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	
	current_health -= damage
	hurt.emit(damage)
	
	knockback_velocity = knockback_dir.normalized() * knockback_force
	
	current_state = State.HURT
	hurt_timer = hurt_duration
	
	_flash_hurt()
	
	if current_health <= 0:
		_die()

func _flash_hurt() -> void:
	if sprite and sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("flash", 1.0)
		if hurt_flash_timer:
			hurt_flash_timer.start()
	elif sprite and sprite is CanvasItem:
		var original_modulate: Color = sprite.modulate
		sprite.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		sprite.modulate = original_modulate

func _on_hurt_flash_timeout() -> void:
	if sprite and sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("flash", 0.0)

func _die() -> void:
	is_dead = true
	current_state = State.DEAD
	died.emit()
	
	if detection_area:
		detection_area.queue_free()
	if attack_area:
		attack_area.queue_free()
	
	queue_free()

func _update_facing() -> void:
	if velocity.x != 0:
		facing_direction = sign(velocity.x)
		if sprite:
			sprite.scale.x = facing_direction * abs(sprite.scale.x)

func _on_body_entered_detection(body: Node) -> void:
	if body.is_in_group("player") and not player:
		player = body
		if current_state == State.PATROL:
			current_state = State.CHASE

func _on_body_exited_detection(body: Node) -> void:
	if body == player:
		player = null
		if current_state == State.CHASE:
			current_state = State.PATROL

func _on_body_entered_attack(body: Node) -> void:
	if body.is_in_group("player"):
		attack_hit.emit(body)
