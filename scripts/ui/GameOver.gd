extends Control
class_name GameOver

signal restart_game()
signal return_to_checkpoint()
signal return_to_main_menu()

@onready var restart_button: Button = %RestartButton
@onready var checkpoint_button: Button = %CheckpointButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var stats_container: VBoxContainer = %StatsContainer
@onready var game_over_label: Label = %GameOverLabel

var game_stats: Dictionary = {}

func _ready() -> void:
	_setup_connections()
	AudioManager.play_sfx(AudioManager.SFXType.GAME_OVER)

func _setup_connections() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	checkpoint_button.pressed.connect(_on_checkpoint_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

func set_stats(stats: Dictionary) -> void:
	game_stats = stats
	_update_stats_display()

func _update_stats_display() -> void:
	for child in _stats_container.get_children():
		child.queue_free()
	
	if game_stats.is_empty():
		return
	
	var stat_labels: Dictionary = {
		"time_played": "游戏时长",
		"enemies_killed": "击杀敌人",
		"damage_dealt": "造成伤害",
		"damage_taken": "受到伤害",
		"gold_collected": "获得金币",
		"exp_gained": "获得经验",
		"highest_combo": "最高连击",
		"deaths": "死亡次数"
	}
	
	for stat_key in game_stats:
		if stat_labels.has(stat_key):
			var stat_hbox: HBoxContainer = HBoxContainer.new()
			stat_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
			
			var name_label: Label = Label.new()
			name_label.text = stat_labels[stat_key] + ":"
			name_label.custom_minimum_size = Vector2(120, 0)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			
			var value_label: Label = Label.new()
			value_label.text = str(game_stats[stat_key])
			value_label.add_theme_font_size_override("font_size", 16)
			
			stat_hbox.add_child(name_label)
			stat_hbox.add_child(value_label)
			_stats_container.add_child(stat_hbox)

func _on_restart_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	restart_game.emit()

func _on_checkpoint_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	return_to_checkpoint.emit()

func _on_main_menu_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var confirm_dialog: ConfirmationDialog = ConfirmationDialog.new()
	confirm_dialog.title = "返回主菜单"
	confirm_dialog.dialog_text = "确定要返回主菜单吗？"
	confirm_dialog.confirmed.connect(_confirm_return_to_menu)
	confirm_dialog.add_button("取消", false)
	confirm_dialog.add_button("确定", true)
	add_child(confirm_dialog)
	confirm_dialog.popup_centered()

func _confirm_return_to_menu() -> void:
	return_to_main_menu.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		pass
