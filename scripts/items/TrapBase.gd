extends Area2D
class_name TrapBase

signal triggered(target: Node)
signal trap_activated()
signal trap_deactivated()

@export var damage: int = 10
@export var cooldown: float = 2.0
@export var trigger_animation_duration: float = 0.3
@export var can_trigger: bool = true

@onready var sprite: Node2D = $Sprite

var is_active: bool = true
var cooldown_timer: float = 0.0
var is_triggering: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D

func _process(delta: float) -> void:
	if cooldown_timer > 0:
		cooldown_timer -= delta
		if cooldown_timer <= 0:
			_on_cooldown_end()

func _on_body_entered(body: Node) -> void:
	if not can_trigger or not is_active or cooldown_timer > 0 or is_triggering:
		return
	
	if body.is_in_group("player"):
		_trigger(body)

func _on_area_entered(area: Area2D) -> void:
	if not can_trigger or not is_active or cooldown_timer > 0 or is_triggering:
		return
	
	if area.is_in_group("player"):
		_trigger(area.get_parent())

func _trigger(target: Node) -> void:
	is_triggering = true
	cooldown_timer = cooldown
	
	_play_trigger_animation()
	_apply_damage(target)
	
	triggered.emit(target)
	trap_activated.emit()

func _play_trigger_animation() -> void:
	if not sprite:
		_on_trigger_animation_complete()
		return
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", sprite.scale * 1.2, trigger_animation_duration * 0.5)
	tween.tween_property(sprite, "modulate", Color(1, 0.5, 0.5), trigger_animation_duration * 0.5)
	tween.chain()
	tween.tween_property(sprite, "scale", Vector2.ONE, trigger_animation_duration * 0.5)
	tween.tween_property(sprite, "modulate", Color.WHITE, trigger_animation_duration * 0.5)
	tween.chain().tween_callback(_on_trigger_animation_complete)

func _apply_damage(target: Node) -> void:
	if target.has_method("take_damage"):
		target.take_damage(damage, global_position)

func _on_trigger_animation_complete() -> void:
	is_triggering = false
	trap_deactivated.emit()

func _on_cooldown_end() -> void:
	cooldown_timer = 0.0

func set_active(active: bool) -> void:
	is_active = active
	if active:
		trap_activated.emit()
	else:
		trap_deactivated.emit()
