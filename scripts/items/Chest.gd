extends Area2D
class_name Chest

signal opened()
signal item_dropped(item: Node)

enum ChestState { CLOSED, OPENING, OPENED }

@export var chest_id: String = ""
@export var interact_action: String = "interact"
@export var open_animation_duration: float = 0.5
@export var drop_force: float = 200.0
@export var coin_drop_count: Array[int] = [1, 3]
@export var item_drop_count: Array[int] = [0, 2]
@export var can_drop_health: bool = true
@export var can_drop_powerup: bool = true
@export var health_drop_chance: float = 0.3
@export var powerup_drop_chance: float = 0.2

@onready var sprite: Node2D = $Sprite
@onready var detection_area: Area2D = $DetectionArea

var current_state: ChestState = ChestState.CLOSED
var is_player_in_range: bool = false
var player_ref: Node = null
var opened_chests: Dictionary = {}

const SAVE_KEY := "opened_chests"

func _ready() -> void:
	_load_opened_state()
	
	if chest_id == "":
		chest_id = "chest_%s_%d" % [str(get_tree().current_scene.name), get_instance_id()]
	
	if sprite == null and has_node("AnimatedSprite2D"):
		sprite = $AnimatedSprite2D
	
	if detection_area:
		detection_area.body_entered.connect(_on_detection_body_entered)
		detection_area.body_exited.connect(_on_detection_body_exited)
	else:
		body_entered.connect(_on_detection_body_entered)
		body_exited.connect(_on_detection_body_exited)
	
	if _is_already_opened():
		current_state = ChestState.OPENED
		_set_opened_visual_state()

func _process(delta: float) -> void:
	if current_state != ChestState.CLOSED:
		return
	
	if is_player_in_range and player_ref:
		if Input.is_action_just_pressed(interact_action):
			_open()

func _on_detection_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		is_player_in_range = true
		player_ref = body
		_show_interact_prompt(true)

func _on_detection_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		is_player_in_range = false
		player_ref = null
		_show_interact_prompt(false)

func _open() -> void:
	if current_state != ChestState.CLOSED:
		return
	
	current_state = ChestState.OPENING
	_play_open_animation()
	opened.emit()
	_save_opened_state()

func _play_open_animation() -> void:
	if not sprite:
		_on_open_animation_complete()
		return
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "rotation", deg_to_rad(-10), open_animation_duration * 0.3)
	tween.tween_property(sprite, "scale", sprite.scale * 1.1, open_animation_duration * 0.3)
	tween.chain()
	tween.tween_property(sprite, "rotation", deg_to_rad(15), open_animation_duration * 0.4)
	tween.chain()
	tween.tween_property(sprite, "rotation", 0, open_animation_duration * 0.3)
	tween.tween_property(sprite, "scale", Vector2.ONE, open_animation_duration * 0.3)
	tween.chain().tween_callback(_on_open_animation_complete)

func _on_open_animation_complete() -> void:
	current_state = ChestState.OPENED
	_set_opened_visual_state()
	_spawn_drops()

func _set_opened_visual_state() -> void:
	if sprite:
		sprite.modulate = Color(0.7, 0.7, 0.7)
		if sprite is AnimatedSprite2D:
			sprite.play("opened")
	
	if has_node("/root/AchievementManager"):
		AchievementManager.increment_stat("chests_opened")

func _show_interact_prompt(show: bool) -> void:
	if has_node("InteractPrompt"):
		$InteractPrompt.visible = show

func _spawn_drops() -> void:
	var coin_count: int = randi_range(coin_drop_count[0], coin_drop_count[1])
	var item_count: int = randi_range(item_drop_count[0], item_drop_count[1])
	
	for i in coin_count:
		_spawn_coin()
	
	for i in item_count:
		var rand_val: float = randf()
		if can_drop_health and rand_val < health_drop_chance:
			_spawn_health()
		elif can_drop_powerup and rand_val < health_drop_chance + powerup_drop_chance:
			_spawn_powerup()
		else:
			_spawn_coin()

func _spawn_coin() -> void:
	var scene: PackedScene = preload("res://scenes/items/ItemCoin.tscn")
	if scene == null:
		scene = PackedScene.new()
		var node := ItemCoin.new()
		scene.pack(node)
	
	var coin: Node = scene.instantiate()
	_add_drop_to_world(coin)
	
	if coin is ItemCoin:
		var values: Array[int] = [1, 5, 10]
		var weights: Array[float] = [0.7, 0.25, 0.05]
		var rand_val: float = randf()
		var cumulative: float = 0.0
		for j in range(weights.size()):
			cumulative += weights[j]
			if rand_val < cumulative:
				coin.coin_value = values[j]
				break

func _spawn_health() -> void:
	var scene: PackedScene = preload("res://scenes/items/ItemHealth.tscn")
	if scene == null:
		scene = PackedScene.new()
		var node := ItemHealth.new()
		scene.pack(node)
	
	var health: Node = scene.instantiate()
	_add_drop_to_world(health)
	
	if health is ItemHealth:
		health.potion_size = ItemHealth.PotionSize.SMALL if randf() < 0.7 else ItemHealth.PotionSize.LARGE

func _spawn_powerup() -> void:
	var scene: PackedScene = preload("res://scenes/items/ItemPowerup.tscn")
	if scene == null:
		scene = PackedScene.new()
		var node := ItemPowerup.new()
		scene.pack(node)
	
	var powerup: Node = scene.instantiate()
	_add_drop_to_world(powerup)
	
	if powerup is ItemPowerup:
		var types: Array[int] = [
			ItemPowerup.PowerupType.ATTACK,
			ItemPowerup.PowerupType.SPEED,
			ItemPowerup.PowerupType.INVINCIBLE,
			ItemPowerup.PowerupType.JUMP
		]
		powerup.powerup_type = types[randi() % types.size()]

func _add_drop_to_world(drop: Node) -> void:
	if drop and get_parent():
		get_parent().add_child(drop)
		drop.global_position = global_position + Vector2(randf_range(-10, 10), -10)
		
		if drop is RigidBody2D or drop.has_method("apply_central_impulse"):
			var impulse: Vector2 = Vector2(randf_range(-1, 1), -1).normalized() * drop_force
			drop.apply_central_impulse(impulse)
		elif drop is Area2D:
			drop.position += Vector2(randf_range(-20, 20), 0)
		
		item_dropped.emit(drop)

func _get_save_key() -> String:
	var scene_name: String = ""
	if get_tree() and get_tree().current_scene:
		scene_name = get_tree().current_scene.name
	return "%s_%s" % [scene_name, chest_id]

func _is_already_opened() -> bool:
	if GameManager.has_method("get_custom_data"):
		var data: Dictionary = GameManager.get_custom_data(SAVE_KEY, {})
		return data.get(_get_save_key(), false)
	return false

func _save_opened_state() -> void:
	if GameManager.has_method("set_custom_data"):
		var data: Dictionary = {}
		if GameManager.has_method("get_custom_data"):
			data = GameManager.get_custom_data(SAVE_KEY, {})
		data[_get_save_key()] = true
		GameManager.set_custom_data(SAVE_KEY, data)

func _load_opened_state() -> void:
	pass
