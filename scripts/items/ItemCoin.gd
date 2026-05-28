extends "ItemBase.gd"
class_name ItemCoin

enum CoinValue { ONE = 1, FIVE = 5, TEN = 10 }

@export var coin_value: CoinValue = CoinValue.ONE
@export var rotation_speed: float = 180.0

func _ready() -> void:
	item_type = ItemType.COIN
	value = coin_value
	super._ready()

func _process(delta: float) -> void:
	if is_picked_up:
		return
	
	super._process(delta)
	
	if sprite:
		sprite.rotation += deg_to_rad(rotation_speed * delta)

func _pickup(player: Node) -> void:
	super._pickup(player)
	GameManager.add_gold_with_difficulty(value)
	if has_node("/root/AchievementManager"):
		AchievementManager.increment_stat("coins_collected", int(value))
