extends Area2D
class_name Projectile

signal hit(target: Node, position: Vector2)
signal destroyed()

@export var speed: float = 400.0
@export var damage: int = 15
@export var lifetime: float = 3.0
@export var direction: Vector2 = Vector2.RIGHT
@export var gravity: float = 0.0
@export var pierce_count: int = 0
@export var destroy_on_wall: bool = true
@export var hit_effect_scene: PackedScene = null
@export var friendly_fire: bool = false
@export var target_groups: Array[String] = ["enemy"]
@export var rotation_speed: float = 0.0

@onready var sprite: Node2D = $Sprite

var velocity: Vector2 = Vector2.ZERO
var time_alive: float = 0.0
var hit_targets: Array[Node] = []
var is_destroyed: bool = false
var current_pierce: int = 0

func _ready() -> void:
	velocity = direction.normalized() * speed
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	body_shape_entered.connect(_on_body_shape_entered)
	
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D
	
	if direction.x < 0 and sprite:
		sprite.flip_h = true

func _physics_process(delta: float) -> void:
	if is_destroyed:
		return
	
	time_alive += delta
	if time_alive >= lifetime:
		_destroy()
		return
	
	if gravity != 0:
		velocity.y += gravity * delta
	
	position += velocity * delta
	
	if sprite and rotation_speed != 0:
		sprite.rotation += deg_to_rad(rotation_speed * delta)

func _on_body_entered(body: Node) -> void:
	if is_destroyed:
		return
	
	if _is_valid_target(body):
		_handle_hit(body)
	elif destroy_on_wall and not body.is_in_group("player"):
		_destroy()

func _on_area_entered(area: Area2D) -> void:
	if is_destroyed:
		return
	
	if _is_valid_area_target(area):
		_handle_hit(area.get_parent())

func _on_body_shape_entered(body_rid: RID, body: Node, body_shape_index: int, local_shape_index: int) -> void:
	if is_destroyed:
		return
	
	if _is_valid_target(body):
		_handle_hit(body)
	elif destroy_on_wall and not body.is_in_group("player"):
		_destroy()

func _is_valid_target(body: Node) -> bool:
	if hit_targets.has(body):
		return false
	
	for group in target_groups:
		if body.is_in_group(group):
			if group == "player" and not friendly_fire:
				return false
			return true
	
	return false

func _is_valid_area_target(area: Area2D) -> bool:
	var parent: Node = area.get_parent()
	if hit_targets.has(parent):
		return false
	
	for group in target_groups:
		if area.is_in_group(group):
			if group == "player" and not friendly_fire:
				return false
			return true
	
	return false

func _handle_hit(target: Node) -> void:
	hit_targets.append(target)
	
	_apply_damage(target)
	_spawn_hit_effect(global_position)
	hit.emit(target, global_position)
	
	if current_pierce < pierce_count:
		current_pierce += 1
	else:
		_destroy()

func _apply_damage(target: Node) -> void:
	if target.has_method("take_damage"):
		target.take_damage(damage, global_position)
	elif target.has_method("hit"):
		target.hit(damage, global_position)
	else:
		var parent: Node = target.get_parent()
		if parent and parent.has_method("take_damage"):
			parent.take_damage(damage, global_position)

func _spawn_hit_effect(effect_position: Vector2) -> void:
	if hit_effect_scene == null:
		return
	
	var effect: Node = hit_effect_scene.instantiate()
	if effect and get_tree() and get_tree().current_scene:
		get_tree().current_scene.add_child(effect)
		effect.global_position = effect_position

func _destroy() -> void:
	if is_destroyed:
		return
	
	is_destroyed = true
	monitoring = false
	monitorable = false
	
	if sprite:
		sprite.visible = false
	
	destroyed.emit()
	
	var tween := create_tween()
	tween.tween_callback(_queue_free)

func set_direction(new_direction: Vector2) -> void:
	direction = new_direction.normalized()
	velocity = direction * speed
	
	if sprite and direction.x != 0:
		sprite.flip_h = direction.x < 0

func set_damage(new_damage: int) -> void:
	damage = new_damage

func set_speed(new_speed: float) -> void:
	speed = new_speed
	velocity = direction.normalized() * speed
