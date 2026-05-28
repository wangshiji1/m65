extends Area2D
class_name ItemBase

signal collected(item_type: String, value: int)

enum ItemType { COIN, HEALTH, POWERUP, EXPERIENCE }

@export var item_type: ItemType = ItemType.COIN
@export var value: int = 1
@export var can_pickup: bool = true
@export var pickup_animation_duration: float = 0.3
@export var float_amplitude: float = 4.0
@export var float_speed: float = 2.0

@onready var sprite: Node2D = $Sprite
@onready var pickup_tween: Tween = create_tween()

var is_picked_up: bool = false
var time_alive: float = 0.0
var base_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	base_position = position
	body_entered.connect(_on_body_entered)
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D

func _process(delta: float) -> void:
	if is_picked_up:
		return
	
	time_alive += delta
	if sprite:
		sprite.position.y = base_position.y + sin(time_alive * float_speed) * float_amplitude

func _on_body_entered(body: Node) -> void:
	if not can_pickup or is_picked_up:
		return
	
	if body.is_in_group("player"):
		_pickup(body)

func _pickup(player: Node) -> void:
	is_picked_up = true
	monitoring = false
	
	_play_pickup_animation()
	
	if player.has_method("collect_item"):
		player.collect_item(_get_type_string(), value)
	
	collected.emit(_get_type_string(), value)

func _play_pickup_animation() -> void:
	if not sprite:
		_queue_free()
		return
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", sprite.scale * 1.5, pickup_animation_duration * 0.5)
	tween.tween_property(sprite, "modulate:a", 0.0, pickup_animation_duration)
	tween.tween_property(self, "position", position + Vector2.UP * 20, pickup_animation_duration)
	tween.chain().tween_callback(_queue_free)

func _get_type_string() -> String:
	match item_type:
		ItemType.COIN:
			return "coin"
		ItemType.HEALTH:
			return "health"
		ItemType.POWERUP:
			return "powerup"
		ItemType.EXPERIENCE:
			return "experience"
		_:
			return "unknown"

func _queue_free() -> void:
	queue_free()
