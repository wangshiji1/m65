extends Area2D
class_name Checkpoint

signal checkpoint_activated(checkpoint_id: String, position: Vector2)

@export var checkpoint_id: String = "cp_01"
@export var respawn_offset: Vector2 = Vector2(0, -32)
@export var activate_once: bool = true

var is_activated: bool = false

@onready var sprite: Node2D = $Sprite
@onready var activation_particles: CPUParticles2D = $ActivationParticles
@onready var area_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D
	_update_visual_state()

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_activate(body)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_hitbox"):
		var parent = area.get_parent()
		if parent and parent.is_in_group("player"):
			_activate(parent)

func _activate(player: Node) -> void:
	if activate_once and is_activated:
		return
	
	is_activated = true
	
	var respawn_pos = global_position + respawn_offset
	checkpoint_activated.emit(checkpoint_id, respawn_pos)
	
	var level_manager = get_node_or_null("/root/LevelManager")
	if level_manager and level_manager.has_method("on_checkpoint_reached"):
		level_manager.on_checkpoint_reached(checkpoint_id, respawn_pos)
	
	var am = get_node_or_null("/root/AchievementManager")
	if am:
		am.increment_stat("checkpoints_activated")
	
	var audio_manager = get_node_or_null("/root/AudioManager")
	if audio_manager and audio_manager.has_method("play_sfx"):
		audio_manager.play_sfx("checkpoint")
	
	_play_activation_effect()
	_update_visual_state()

func _play_activation_effect() -> void:
	if activation_particles:
		activation_particles.emitting = true
		activation_particles.restart()
	
	if sprite:
		var tween = create_tween()
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_ELASTIC)
		tween.tween_property(sprite, "scale", Vector2(1.3, 1.3), 0.2)
		tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.3)

func _update_visual_state() -> void:
	if sprite:
		if is_activated:
			sprite.modulate = Color(0.5, 1.0, 0.5, 1.0)
		else:
			sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

func reset() -> void:
	is_activated = false
	_update_visual_state()
	if activation_particles:
		activation_particles.emitting = false

func get_respawn_position() -> Vector2:
	return global_position + respawn_offset
