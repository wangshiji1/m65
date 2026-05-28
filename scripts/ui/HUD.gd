extends CanvasLayer
class_name HUD

signal pause_pressed()

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_label: Label = %HealthLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_label: Label = %ExpLabel
@onready var level_label: Label = %LevelLabel
@onready var gold_label: Label = %GoldLabel
@onready var buff_container: HBoxContainer = %BuffContainer
@onready var pause_button: Button = %PauseButton

var active_buffs: Dictionary = {}

func _ready() -> void:
	_setup_connections()
	_update_all_stats()

func _setup_connections() -> void:
	GameManager.player_stats_changed.connect(_on_player_stats_changed)
	GameManager.gold_changed.connect(_on_gold_changed)
	pause_button.pressed.connect(_on_pause_pressed)

func _update_all_stats() -> void:
	_update_health()
	_update_exp()
	_update_level()
	_update_gold()

func _update_health() -> void:
	var current_health: int = GameManager.player_stats["current_health"]
	var max_health: int = GameManager.player_stats["max_health"]
	health_bar.max_value = max_health
	health_bar.value = current_health
	health_label.text = "%d / %d" % [current_health, max_health]

func _update_exp() -> void:
	var current_exp: int = GameManager.player_stats["exp"]
	var exp_to_next: int = GameManager.player_stats["exp_to_next_level"]
	exp_bar.max_value = exp_to_next
	exp_bar.value = current_exp
	exp_label.text = "%d / %d" % [current_exp, exp_to_next]

func _update_level() -> void:
	level_label.text = "Lv.%d" % GameManager.player_stats["level"]

func _update_gold() -> void:
	gold_label.text = str(GameManager.player_stats["gold"])

func add_buff(buff_id: String, buff_name: String, icon_texture: Texture2D, duration: float) -> void:
	if active_buffs.has(buff_id):
		_remove_buff(buff_id)
	
	var buff_icon: TextureRect = TextureRect.new()
	buff_icon.texture = icon_texture
	buff_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	buff_icon.custom_minimum_size = Vector2(32, 32)
	buff_icon.tooltip_text = buff_name
	
	var buff_timer: Timer = Timer.new()
	buff_timer.wait_time = duration
	buff_timer.autostart = true
	buff_timer.timeout.connect(func(): _remove_buff(buff_id))
	
	buff_icon.add_child(buff_timer)
	buff_container.add_child(buff_icon)
	active_buffs[buff_id] = buff_icon
	AudioManager.play_sfx(AudioManager.SFXType.PICKUP)

func _remove_buff(buff_id: String) -> void:
	if active_buffs.has(buff_id):
		var buff_icon: TextureRect = active_buffs[buff_id]
		buff_icon.queue_free()
		active_buffs.erase(buff_id)

func _on_player_stats_changed() -> void:
	_update_health()
	_update_exp()
	_update_level()

func _on_gold_changed(new_amount: int) -> void:
	_update_gold()

func _on_pause_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	pause_pressed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_on_pause_pressed()
