extends Control
class_name PauseMenu

signal resume_game()
signal return_to_main_menu()
signal open_settings()
signal open_achievements()
signal open_skins()
signal open_difficulty()

@onready var resume_button: Button = %ResumeButton
@onready var save_button: Button = %SaveButton
@onready var load_button: Button = %LoadButton
@onready var achievements_button: Button = %AchievementsButton
@onready var skins_button: Button = %SkinsButton
@onready var difficulty_button: Button = %DifficultyButton
@onready var settings_button: Button = %SettingsButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var load_panel: PanelContainer = %LoadPanel
@onready var load_slot_container: VBoxContainer = %LoadSlotContainer
@onready var close_load_button: Button = %CloseLoadButton
@onready var save_status_label: Label = %SaveStatusLabel
@onready var achievement_panel: AchievementPanel = %AchievementPanel
@onready var skin_select_panel: SkinSelectPanel = %SkinSelectPanel
@onready var difficulty_select: DifficultySelect = %DifficultySelect

func _ready() -> void:
	_setup_connections()
	_load_panel.visible = false
	_save_status_label.visible = false
	achievement_panel.visible = false
	skin_select_panel.visible = false
	difficulty_select.visible = false
	achievement_panel.closed.connect(_on_subpanel_closed)
	skin_select_panel.closed.connect(_on_subpanel_closed)
	difficulty_select.confirmed.connect(_on_subpanel_closed)
	difficulty_select.return_requested.connect(_on_subpanel_closed)

func _setup_connections() -> void:
	resume_button.pressed.connect(_on_resume_pressed)
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	achievements_button.pressed.connect(_on_achievements_pressed)
	skins_button.pressed.connect(_on_skins_pressed)
	difficulty_button.pressed.connect(_on_difficulty_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	close_load_button.pressed.connect(_on_close_load_pressed)

func _on_resume_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	resume_game.emit()

func _on_save_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var slot: int = SaveManager.current_slot
	if slot == -1:
		slot = 0
	
	if SaveManager.save_game(slot):
		_show_save_status("存档成功！", true)
		AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
	else:
		_show_save_status("存档失败！", false)
		AudioManager.play_sfx(AudioManager.SFXType.GAME_OVER)

func _show_save_status(message: String, success: bool) -> void:
	_save_status_label.text = message
	_save_status_label.modulate = Color.GREEN if success else Color.RED
	_save_status_label.visible = true
	
	var status_timer: Timer = Timer.new()
	status_timer.wait_time = 2.0
	status_timer.autostart = true
	status_timer.timeout.connect(func(): _save_status_label.visible = false)
	add_child(status_timer)

func _on_load_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	_load_panel.visible = true
	_refresh_load_slots()

func _refresh_load_slots() -> void:
	for child in _load_slot_container.get_children():
		child.queue_free()
	
	var saves: Array[Dictionary] = SaveManager.get_all_save_info()
	for save_info in saves:
		var slot: int = save_info.get("slot", 0)
		var slot_button: Button = Button.new()
		slot_button.custom_minimum_size = Vector2(250, 50)
		slot_button.focus_mode = Control.FOCUS_ALL
		
		if save_info.is_empty() or not save_info.has("player_stats"):
			slot_button.text = "存档 %d - 空" % (slot + 1)
			slot_button.disabled = true
		else:
			var player_stats: Dictionary = save_info["player_stats"]
			var timestamp: String = save_info.get("timestamp", "未知时间")
			var chapter: int = save_info.get("current_chapter", 1)
			var stage: int = save_info.get("current_stage", 1)
			slot_button.text = "存档 %d | Lv.%d | %d-%d\n%s" % [
				slot + 1,
				player_stats.get("level", 1),
				chapter,
				stage,
				timestamp
			]
			slot_button.pressed.connect(func(): _on_load_slot_selected(slot))
		
		_load_slot_container.add_child(slot_button)

func _on_load_slot_selected(slot: int) -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var confirm_dialog: ConfirmationDialog = ConfirmationDialog.new()
	confirm_dialog.title = "确认读档"
	confirm_dialog.dialog_text = "确定要读取存档 %d 吗？\n当前进度将会丢失。" % (slot + 1)
	confirm_dialog.confirmed.connect(func(): _confirm_load(slot))
	confirm_dialog.add_button("取消", false)
	confirm_dialog.add_button("确定", true)
	add_child(confirm_dialog)
	confirm_dialog.popup_centered()

func _confirm_load(slot: int) -> void:
	if SaveManager.load_game(slot):
		AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
		_load_panel.visible = false
		resume_game.emit()
	else:
		AudioManager.play_sfx(AudioManager.SFXType.GAME_OVER)

func _on_settings_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	open_settings.emit()

func _on_main_menu_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var confirm_dialog: ConfirmationDialog = ConfirmationDialog.new()
	confirm_dialog.title = "返回主菜单"
	confirm_dialog.dialog_text = "确定要返回主菜单吗？\n未保存的进度将会丢失。"
	confirm_dialog.confirmed.connect(_confirm_return_to_menu)
	confirm_dialog.add_button("取消", false)
	confirm_dialog.add_button("确定", true)
	add_child(confirm_dialog)
	confirm_dialog.popup_centered()

func _confirm_return_to_menu() -> void:
	SaveManager.auto_save()
	return_to_main_menu.emit()

func _on_close_load_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	_load_panel.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _load_panel.visible:
		_on_close_load_pressed()

func _on_achievements_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	achievement_panel.visible = true

func _on_skins_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	skin_select_panel.visible = true

func _on_difficulty_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	difficulty_select.visible = true

func _on_subpanel_closed() -> void:
	achievement_panel.visible = false
	skin_select_panel.visible = false
	difficulty_select.visible = false
