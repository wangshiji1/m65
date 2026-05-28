extends EnemyBase
class_name EnemyBoss

enum Phase {
	PHASE_1,
	PHASE_2,
	PHASE_3
}

@export var phase_2_threshold: float = 0.66
@export var phase_3_threshold: float = 0.33

@export var ranged_attack_cooldown: float = 2.5
@export var dash_attack_cooldown: float = 4.0
@export var dash_speed: float = 600.0
@export var dash_duration: float = 0.3
@export var projectile_speed: float = 300.0
@export var projectile_damage: int = 15

var current_phase: Phase = Phase.PHASE_1
var ranged_timer: float = 0.0
var dash_timer: float = 0.0
var is_dashing: bool = false
var dash_direction: Vector2 = Vector2.ZERO
var dash_time: float = 0.0
var health_bar: ProgressBar = null
var is_enraged: bool = false

@onready var sprite: Node2D = $Sprite
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var health_bar_holder: CanvasLayer = $HealthBarCanvas
@onready var projectile_scene: PackedScene = preload("res://scenes/Projectile.tscn")

signal phase_changed(new_phase: Phase)

func _ready() -> void:
	super._ready()
	max_health = 500
	attack_power = 30
	move_speed = 90.0
	exp_reward = 200
	gold_reward = 150
	detection_range = 400.0
	attack_range = 80.0
	knockback_force = 60.0
	hurt_duration = 0.2
	
	_setup_health_bar()
	attack_hit.connect(_on_attack_hit)
	
	if animation_player:
		animation_player.play("idle")

func _setup_health_bar() -> void:
	if health_bar_holder:
		health_bar = health_bar_holder.get_node_or_null("HealthBar")
		if health_bar:
			health_bar.max_value = max_health
			health_bar.value = current_health
			health_bar.visible = true

func _get_movement_velocity() -> Vector2:
	var target_velocity: Vector2 = Vector2.ZERO
	var delta: float = get_physics_process_delta_time()
	
	if is_dashing:
		dash_time -= delta
		if dash_time <= 0:
			is_dashing = false
			if animation_player and animation_player.has_animation("idle"):
				animation_player.play("idle")
		else:
			return dash_direction * dash_speed
	
	if current_state == State.PATROL or current_state == State.CHASE:
		if player:
			var direction: float = sign(player.global_position.x - global_position.x)
			target_velocity.x = move_speed * direction * (1.5 if is_enraged else 1.0)
	
	if not is_on_floor():
		target_velocity.y = velocity.y + 900.0 * delta
	else:
		target_velocity.y = 0
	
	return target_velocity

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	
	_update_health_bar()
	_update_phase()
	
	super._physics_process(delta)

func _patrol(delta: float) -> void:
	super._patrol(delta)
	
	_update_attack_timers(delta)
	
	if player and global_position.distance_to(player.global_position) <= detection_range:
		current_state = State.CHASE

func _chase(delta: float) -> void:
	super._chase(delta)
	
	if not player:
		return
	
	_update_attack_timers(delta)
	
	var distance: float = global_position.distance_to(player.global_position)
	
	if dash_timer <= 0 and distance > attack_range and distance < detection_range * 0.7:
		if randf() < 0.4 or current_phase == Phase.PHASE_3:
			_start_dash_attack()
			return
	
	if ranged_timer <= 0 and distance > attack_range:
		_start_ranged_attack()
		return

func _attack(delta: float) -> void:
	super._attack(delta)
	
	if not player:
		return
	
	_update_attack_timers(delta)
	
	var distance: float = global_position.distance_to(player.global_position)
	
	if distance > attack_range * 1.5:
		current_state = State.CHASE

func _hurt(delta: float) -> void:
	super._hurt(delta)
	if is_dashing:
		is_dashing = false

func _update_attack_timers(delta: float) -> void:
	var speed_mod: float = 1.0
	if current_phase == Phase.PHASE_2:
		speed_mod = 0.8
	elif current_phase == Phase.PHASE_3:
		speed_mod = 0.6
	
	if ranged_timer > 0:
		ranged_timer -= delta * speed_mod
	
	if dash_timer > 0:
		dash_timer -= delta * speed_mod

func _update_phase() -> void:
	var health_percent: float = float(current_health) / float(max_health)
	var new_phase: Phase = current_phase
	
	if health_percent <= phase_3_threshold:
		new_phase = Phase.PHASE_3
		is_enraged = true
	elif health_percent <= phase_2_threshold:
		new_phase = Phase.PHASE_2
	
	if new_phase != current_phase:
		current_phase = new_phase
		phase_changed.emit(current_phase)
		_on_phase_changed()

func _on_phase_changed() -> void:
	if sprite and sprite is CanvasItem:
		match current_phase:
			Phase.PHASE_1:
				sprite.modulate = Color.WHITE
			Phase.PHASE_2:
				sprite.modulate = Color(1.0, 0.7, 0.7)
			Phase.PHASE_3:
				sprite.modulate = Color(1.0, 0.4, 0.4)

func _start_ranged_attack() -> void:
	if not player or not is_inside_tree():
		return
	
	ranged_timer = ranged_attack_cooldown
	
	var projectile_count: int = 1
	if current_phase == Phase.PHASE_2:
		projectile_count = 2
	elif current_phase == Phase.PHASE_3:
		projectile_count = 3
	
	for i in range(projectile_count):
		var spread: float = 0.0
		if projectile_count > 1:
			spread = (i - (projectile_count - 1) * 0.5) * 0.2
		
		await get_tree().create_timer(0.1).timeout
		if player and is_inside_tree():
			_fire_projectile(spread)
	
	if animation_player and animation_player.has_animation("cast"):
		animation_player.play("cast")

func _fire_projectile(spread: float = 0.0) -> void:
	if not projectile_scene or not player:
		return
	
	var projectile: Node = projectile_scene.instantiate()
	if not projectile:
		return
	
	get_parent().add_child(projectile)
	projectile.global_position = global_position + Vector2(facing_direction * 30, -20)
	
	var direction: Vector2 = (player.global_position - global_position).normalized()
	direction = direction.rotated(spread)
	
	if projectile.has_method("setup"):
		projectile.setup(direction * projectile_speed, projectile_damage, "enemy")

func _start_dash_attack() -> void:
	if not player or is_dashing:
		return
	
	is_dashing = true
	dash_timer = dash_attack_cooldown
	dash_time = dash_duration
	dash_direction = (player.global_position - global_position).normalized()
	dash_direction.y = 0
	dash_direction = dash_direction.normalized()
	
	if animation_player and animation_player.has_animation("dash"):
		animation_player.play("dash")

func _update_health_bar() -> void:
	if health_bar:
		health_bar.value = current_health

func take_damage(damage: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if is_dead:
		return
	
	if is_dashing:
		damage = int(damage * 0.5)
	
	super.take_damage(damage, knockback_dir)

func _die() -> void:
	is_dead = true
	current_state = State.DEAD
	died.emit()
	
	if detection_area:
		detection_area.queue_free()
	if attack_area:
		attack_area.queue_free()
	if health_bar_holder:
		health_bar_holder.queue_free()
	
	if animation_player and animation_player.has_animation("death"):
		animation_player.play("death")
		await animation_player.animation_finished
	
	queue_free()

func _on_attack_hit(target: Node2D) -> void:
	if target.has_method("take_damage"):
		var damage: int = attack_power
		if is_dashing:
			damage = int(attack_power * 1.5)
		var knockback_dir: Vector2 = global_position.direction_to(target.global_position)
		target.take_damage(damage, knockback_dir)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and is_dashing and body.has_method("take_damage"):
		var knockback_dir: Vector2 = body.global_position - global_position
		body.take_damage(int(attack_power * 1.5), knockback_dir)
