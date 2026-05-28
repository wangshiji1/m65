extends Area2D
class_name Goal

signal goal_reached()
signal rewards_collected(rewards: Dictionary)

@export var gold_reward: int = 100
@export var exp_reward: int = 50
@export var require_all_enemies: bool = false
@export var animation_duration: float = 2.0

var is_triggered: bool = false
var is_animating: bool = false

@onready var sprite: Node2D = $Sprite
@onready var glow_particles: CPUParticles2D = $GlowParticles
@onready var celebration_particles: CPUParticles2D = $CelebrationParticles
@onready var area_shape: CollisionShape2D = $CollisionShape2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D
	_setup_visuals()

func _process(delta: float) -> void:
	if sprite:
		sprite.rotation += delta * 0.5

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and not is_triggered:
		_try_trigger_goal(body)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hitbox") and not is_triggered:
		var parent = area.get_parent()
		if parent and parent.is_in_group("player"):
			_try_trigger_goal(parent)

func _try_trigger_goal(player: Node) -> void:
	if require_all_enemies:
		var level_manager = get_node_or_null("/root/LevelManager")
		if level_manager:
			var progress = level_manager.get_level_progress()
			if progress["total_enemies"] > 0 and progress["enemies_killed"] < progress["total_enemies"]:
				_show_need_enemies_hint()
				return
	
	is_triggered = true
	_trigger_goal(player)

func _trigger_goal(player: Node) -> void:
	goal_reached.emit()
	
	var level_manager = get_node_or_null("/root/LevelManager")
	if level_manager and level_manager.has_method("on_goal_reached"):
		level_manager.on_goal_reached()
	
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_sfx"):
		audio_manager.play_sfx("level_complete")
		if audio_manager.has_method("play_bgm"):
			audio_manager.play_bgm("victory")
	
	_play_celebration_animation(player)
	
	var rewards = {
		"gold": gold_reward,
		"exp": exp_reward
	}
	rewards_collected.emit(rewards)

func _play_celebration_animation(player: Node) -> void:
	is_animating = true
	
	if glow_particles:
		glow_particles.emitting = true
	
	if celebration_particles:
		celebration_particles.emitting = true
		celebration_particles.restart()
	
	if sprite:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(sprite, "scale", Vector2(2.0, 2.0), animation_duration)
		tween.tween_property(sprite, "modulate:a", 0.0, animation_duration)
	
	if player and player.has_method("get_node"):
		var player_sprite = player.get_node_or_null("Sprite2D")
		if player_sprite:
			var player_tween = create_tween()
			player_tween.set_ease(Tween.EASE_OUT)
			for i in 3:
				player_tween.tween_property(player_sprite, "position:y", -30, 0.3)
				player_tween.tween_property(player_sprite, "position:y", 0, 0.3)
	
	await get_tree().create_timer(animation_duration).timeout
	is_animating = false

func _show_need_enemies_hint() -> void:
	if sprite:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color(1, 0.5, 0.5, 1), 0.1)
		tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.1)
		tween.tween_property(sprite, "modulate", Color(1, 0.5, 0.5, 1), 0.1)
		tween.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.1)

func _setup_visuals() -> void:
	if glow_particles:
		glow_particles.emitting = true

func reset() -> void:
	is_triggered = false
	is_animating = false
	if sprite:
		sprite.scale = Vector2(1, 1)
		sprite.modulate = Color(1, 1, 1, 1)
	if glow_particles:
		glow_particles.emitting = true
	if celebration_particles:
		celebration_particles.emitting = false
