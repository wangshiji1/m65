extends CharacterBody2D

enum State { IDLE, RUN, JUMP, FALL, ATTACK, DASH, HURT, DEAD }

signal health_changed(current_health: int, max_health: int)
signal died()
signal level_up(new_level: int)
signal collected(item_type: String, value: int)
signal state_changed(old_state: State, new_state: State)
signal attack_hit(enemy: Node)
signal dash_started()
signal dash_ended()

@export var move_speed: float = 320.0
@export var acceleration: float = 2000.0
@export var friction: float = 2500.0
@export var jump_force: float = -650.0
@export var double_jump_force: float = -550.0
@export var gravity: float = 1800.0
@export var base_attack_damage: int = 25
@export var base_defense: int = 5
@export var base_max_health: int = 100
@export var dash_speed: float = 800.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.8
@export var invulnerable_duration: float = 1.0
@export var knockback_force: float = 350.0
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export var attack_duration: float = 0.25
@export var attack_cooldown: float = 0.15
@export var max_jumps: int = 2

@export var attack_hitbox_offset: Vector2 = Vector2(40, 0)
@export var attack_hitbox_size: Vector2 = Vector2(60, 50)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var hurtbox: Area2D = $Hurtbox

var current_state: State = State.IDLE
var facing_right: bool = true

var jumps_used: int = 0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var is_grounded: bool = false
var was_grounded: bool = false

var is_attacking: bool = false
var attack_combo: int = 0
var attack_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var combo_reset_timer: float = 0.0
const COMBO_RESET_TIME: float = 0.5

var is_dashing: bool = false
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var is_invulnerable: bool = false
var invulnerable_timer: float = 0.0

var is_dead: bool = false
var knockback_velocity: Vector2 = Vector2.ZERO

var hit_enemies: Array = []

var attack_damage: int = 0
var defense: int = 0
var max_health: int = 0

func _ready() -> void:
	_sync_with_game_manager()
	_apply_skin_color()
	attack_hitbox.monitoring = false
	attack_hitbox.area_entered.connect(_on_attack_hitbox_area_entered)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	sprite.animation_finished.connect(_on_animation_finished)
	GameManager.player_stats_changed.connect(_on_game_manager_stats_changed)
	if has_node("/root/SkinManager"):
		SkinManager.skin_changed.connect(_on_skin_changed)
	_set_state(State.IDLE)
	_update_sprite_flip()

func _apply_skin_color() -> void:
	if not has_node("/root/SkinManager"):
		return
	var skin_data: Dictionary = SkinManager.get_current_skin_data()
	if skin_data.has("body_color"):
		sprite.modulate = skin_data["body_color"]

func _on_skin_changed(_skin_id: String) -> void:
	_apply_skin_color()

func _sync_with_game_manager() -> void:
	max_health = GameManager.player_stats["max_health"]
	attack_damage = base_attack_damage + GameManager.player_stats["attack"]
	defense = base_defense + GameManager.player_stats["defense"]
	health_changed.emit(GameManager.player_stats["current_health"], max_health)
	
	var level: int = GameManager.player_stats["level"]
	if has_node("/root/AchievementManager"):
		if level >= 10:
			AchievementManager.set_stat("reached_level_10", 1)
		if level >= 25:
			AchievementManager.set_stat("reached_level_25", 1)
		if level >= 50:
			AchievementManager.set_stat("reached_level_50", 1)

func _on_game_manager_stats_changed() -> void:
	_sync_with_game_manager()
	if GameManager.is_player_dead() and not is_dead:
		_die()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	
	_update_timers(delta)
	_update_grounded_state()
	_handle_input(delta)
	_update_movement(delta)
	_update_state()
	_update_animation()
	_update_sprite_flip()

func _update_timers(delta: float) -> void:
	if coyote_timer > 0:
		coyote_timer -= delta
	if jump_buffer_timer > 0:
		jump_buffer_timer -= delta
	if attack_timer > 0:
		attack_timer -= delta
		if attack_timer <= 0:
			_finish_attack()
	if attack_cooldown_timer > 0:
		attack_cooldown_timer -= delta
	if combo_reset_timer > 0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0:
			attack_combo = 0
	if dash_timer > 0:
		dash_timer -= delta
		if dash_timer <= 0:
			_finish_dash()
	if dash_cooldown_timer > 0:
		dash_cooldown_timer -= delta
	if invulnerable_timer > 0:
		invulnerable_timer -= delta
		_flash_invulnerable(delta)
		if invulnerable_timer <= 0:
			is_invulnerable = false
			sprite.modulate.a = 1.0

func _flash_invulnerable(delta: float) -> void:
	if is_invulnerable:
		var base_color: Color = Color.WHITE
		if has_node("/root/SkinManager"):
			var skin_data: Dictionary = SkinManager.get_current_skin_data()
			if skin_data.has("body_color"):
				base_color = skin_data["body_color"]
		var alpha: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
		sprite.modulate = Color(base_color.r, base_color.g, base_color.b, alpha)
	elif has_node("/root/SkinManager"):
		_apply_skin_color()
	else:
		sprite.modulate.a = 1.0

func _update_grounded_state() -> void:
	was_grounded = is_grounded
	is_grounded = is_on_floor()
	
	if is_grounded and not was_grounded:
		jumps_used = 0
		coyote_timer = coyote_time
		knockback_velocity.x = 0
		if jump_buffer_timer > 0:
			call_deferred("_try_jump")
	
	if not is_grounded and was_grounded:
		coyote_timer = coyote_time

func _handle_input(delta: float) -> void:
	if current_state == State.HURT or current_state == State.ATTACK or current_state == State.DASH:
		return
	
	var input_dir: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	
	if input_dir != 0:
		facing_right = input_dir > 0
	
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time
	
	_try_jump()
	
	if Input.is_action_just_pressed("attack") and attack_cooldown_timer <= 0:
		_start_attack()
	
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0 and not is_dashing:
		_start_dash()

func _try_jump() -> void:
	if jump_buffer_timer <= 0:
		return
	
	var can_coyote_jump: bool = coyote_timer > 0 && jumps_used == 0
	var can_double_jump: bool = jumps_used < max_jumps && !is_grounded && coyote_timer <= 0
	
	if is_grounded or can_coyote_jump:
		velocity.y = jump_force
		jumps_used = 1
		coyote_timer = 0
		jump_buffer_timer = 0
		_set_state(State.JUMP)
	elif can_double_jump:
		velocity.y = double_jump_force
		jumps_used += 1
		jump_buffer_timer = 0
		_set_state(State.JUMP)

func _update_movement(delta: float) -> void:
	if current_state == State.HURT:
		velocity = knockback_velocity
		knockback_velocity.y += gravity * delta
		knockback_velocity.x = lerp(knockback_velocity.x, 0, 5.0 * delta)
		move_and_slide()
		return
	
	if is_dashing:
		velocity.x = dash_speed * (1 if facing_right else -1)
		velocity.y = 0
		move_and_slide()
		return
	
	var target_speed: float = 0.0
	var input_dir: float = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	
	if current_state != State.ATTACK:
		target_speed = input_dir * move_speed
	
	if abs(target_speed) > 0.1:
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, friction * delta)
	
	velocity.y += gravity * delta
	
	move_and_slide()

func _update_state() -> void:
	if is_dead:
		_set_state(State.DEAD)
		return
	
	if current_state == State.HURT or current_state == State.ATTACK or current_state == State.DASH:
		return
	
	if not is_grounded:
		if velocity.y < 0:
			_set_state(State.JUMP)
		else:
			_set_state(State.FALL)
	else:
		if abs(velocity.x) > 10.0:
			_set_state(State.RUN)
		else:
			_set_state(State.IDLE)

func _set_state(new_state: State) -> void:
	if current_state == new_state:
		return
	
	var old_state: State = current_state
	current_state = new_state
	state_changed.emit(old_state, new_state)

func _update_animation() -> void:
	match current_state:
		State.IDLE:
			if sprite.animation != "idle":
				sprite.play("idle")
		State.RUN:
			if sprite.animation != "run":
				sprite.play("run")
		State.JUMP:
			if sprite.animation != "jump":
				sprite.play("jump")
		State.FALL:
			if sprite.animation != "fall":
				sprite.play("fall")
		State.ATTACK:
			var attack_anim: String = "attack_%d" % (attack_combo + 1)
			if sprite.animation != attack_anim:
				sprite.play(attack_anim)
		State.DASH:
			if sprite.animation != "dash":
				sprite.play("dash")
		State.HURT:
			if sprite.animation != "hurt":
				sprite.play("hurt")
		State.DEAD:
			if sprite.animation != "dead":
				sprite.play("dead")

func _update_sprite_flip() -> void:
	sprite.flip_h = not facing_right
	attack_hitbox.position.x = attack_hitbox_offset.x * (1 if facing_right else -1)

func _start_attack() -> void:
	is_attacking = true
	attack_combo = (attack_combo + 1) % 3
	if attack_combo == 0:
		attack_combo = 3
	if attack_combo == 3 and has_node("/root/AchievementManager"):
		AchievementManager.increment_stat("full_combos")
	attack_timer = attack_duration
	attack_cooldown_timer = attack_cooldown
	combo_reset_timer = COMBO_RESET_TIME
	hit_enemies.clear()
	attack_hitbox.monitoring = true
	attack_hitbox.position = attack_hitbox_offset * (1 if facing_right else -1)
	_set_state(State.ATTACK)

func _finish_attack() -> void:
	is_attacking = false
	attack_hitbox.monitoring = false
	_update_state()

func _start_dash() -> void:
	is_dashing = true
	is_invulnerable = true
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	invulnerable_timer = dash_duration
	_set_state(State.DASH)
	dash_started.emit()
	if has_node("/root/AchievementManager"):
		AchievementManager.increment_stat("dashes_performed")

func _finish_dash() -> void:
	is_dashing = false
	velocity.x *= 0.3
	dash_ended.emit()
	_update_state()

func take_damage(damage: int, attacker_position: Vector2) -> void:
	if is_invulnerable or is_dead:
		return
	
	GameManager.take_damage_with_difficulty(damage)
	
	if GameManager.is_player_dead():
		_die()
		return
	
	is_invulnerable = true
	invulnerable_timer = invulnerable_duration
	
	var knockback_dir: Vector2 = (global_position - attacker_position).normalized()
	knockback_velocity = Vector2(knockback_dir.x * knockback_force, -knockback_force * 0.5)
	
	_set_state(State.HURT)

func _die() -> void:
	is_dead = true
	velocity.x = 0
	_set_state(State.DEAD)
	died.emit()

func heal(amount: int) -> void:
	if is_dead:
		return
	
	GameManager.heal(amount)

func add_experience(amount: int) -> void:
	GameManager.add_exp(amount)
	collected.emit("experience", amount)

func collect_item(item_type: String, value: int) -> void:
	match item_type:
		"health":
			heal(value)
		"experience":
			add_experience(value)
		"coin":
			GameManager.add_gold(value)
			collected.emit("coin", value)
	
	collected.emit(item_type, value)

func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	if hit_enemies.has(area.get_parent()):
		return
	
	hit_enemies.append(area.get_parent())
	
	if area.is_in_group("enemy"):
		if area.get_parent().has_method("take_damage"):
			area.get_parent().take_damage(attack_damage, global_position)
			attack_hit.emit(area.get_parent())

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_attack"):
		var damage: int = area.get("damage") if area.has("damage") else 10
		take_damage(damage, area.global_position)

func _on_animation_finished() -> void:
	match current_state:
		State.HURT:
			_update_state()
		State.DEAD:
			pass
