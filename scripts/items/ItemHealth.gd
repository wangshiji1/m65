extends "ItemBase.gd"
class_name ItemHealth

enum PotionSize { SMALL, LARGE }

@export var potion_size: PotionSize = PotionSize.SMALL
@export var heal_percent_small: float = 0.25
@export var heal_percent_large: float = 0.5

var heal_amount: int = 0

func _ready() -> void:
	item_type = ItemType.HEALTH
	_calculate_heal_amount()
	value = heal_amount
	super._ready()

func _calculate_heal_amount() -> void:
	var max_health: int = GameManager.player_stats["max_health"]
	match potion_size:
		PotionSize.SMALL:
			heal_amount = int(max_health * heal_percent_small)
		PotionSize.LARGE:
			heal_amount = int(max_health * heal_percent_large)

func _pickup(player: Node) -> void:
	_calculate_heal_amount()
	value = heal_amount
	super._pickup(player)
	
	GameManager.heal(heal_amount)
