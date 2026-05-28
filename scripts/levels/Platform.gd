extends StaticBody2D
class_name Platform

signal platform_moved(delta_pos: Vector2)

enum MoveMode {
	PINGPONG,
	LOOP,
	ONCE
}

@export var move_speed: float = 50.0
@export var rotation_speed: float = 0.0
@export var wait_time: float = 0.5
@export var move_mode: MoveMode = MoveMode.PINGPONG
@export var path_points: Array[Vector2] = []
@export var start_at_index: int = 0
@export var move_player_with_platform: bool = true
@export var is_active: bool = true

var current_path_index: int = 0
var previous_position: Vector2 = Vector2.ZERO
var is_waiting: bool = false
var direction: int = 1
var riders: Array[Node2D] = []

@onready var sprite: Node2D = $Sprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D
	if path_points.size() == 0:
		path_points = [position, position + Vector2(100, 0)]
	
	current_path_index = start_at_index % path_points.size()
	position = path_points[current_path_index]
	previous_position = position

func _physics_process(delta: float) -> void:
	if not is_active or path_points.size() < 2:
		return
	
	if rotation_speed != 0:
		rotation += rotation_speed * delta
	
	if is_waiting:
		return
	
	previous_position = position
	_move_along_path(delta)
	
	var delta_pos = position - previous_position
	if delta_pos != Vector2.ZERO:
		platform_moved.emit(delta_pos)
		if move_player_with_platform:
			_move_riders(delta_pos)

func _move_along_path(delta: float) -> void:
	var target_index = _get_next_index()
	var target = path_points[target_index]
	var direction_vec = target - position
	var distance = direction_vec.length()
	
	if distance < 1.0:
		position = target
		_on_reach_point()
		return
	
	var move_distance = move_speed * delta
	var move_vec = direction_vec.normalized() * min(move_distance, distance)
	position += move_vec

func _get_next_index() -> int:
	match move_mode:
		MoveMode.PINGPONG:
			return wrapi(current_path_index + direction, 0, path_points.size())
		MoveMode.LOOP:
			return (current_path_index + 1) % path_points.size()
		MoveMode.ONCE:
			return min(current_path_index + 1, path_points.size() - 1)
	return current_path_index

func _on_reach_point() -> void:
	match move_mode:
		MoveMode.PINGPONG:
			current_path_index += direction
			if current_path_index <= 0 or current_path_index >= path_points.size() - 1:
				direction *= -1
				_start_wait()
		MoveMode.LOOP:
			current_path_index = (current_path_index + 1) % path_points.size()
			_start_wait()
		MoveMode.ONCE:
			current_path_index = min(current_path_index + 1, path_points.size() - 1)
			if current_path_index >= path_points.size() - 1:
				is_active = false

func _start_wait() -> void:
	if wait_time > 0:
		is_waiting = true
		get_tree().create_timer(wait_time).timeout.connect(_on_wait_complete)

func _on_wait_complete() -> void:
	is_waiting = false

func _move_riders(delta_pos: Vector2) -> void:
	for rider in riders:
		if is_instance_valid(rider):
			rider.global_position += delta_pos

func add_rider(rider: Node2D) -> void:
	if rider not in riders:
		riders.append(rider)

func remove_rider(rider: Node2D) -> void:
	if rider in riders:
		riders.erase(rider)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") and move_player_with_platform:
		add_rider(body)

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		remove_rider(body)

func set_active(active: bool) -> void:
	is_active = active

func reset_platform() -> void:
	current_path_index = start_at_index % path_points.size()
	position = path_points[current_path_index]
	previous_position = position
	is_waiting = false
	is_active = true
	riders.clear()
	match move_mode:
		MoveMode.PINGPONG:
			direction = 1

func reverse_direction() -> void:
	direction *= -1
