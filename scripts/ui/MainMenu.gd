extends Control
class_name MainMenu

signal start_game()
signal continue_game(slot: int)
signal open_settings()
signal quit_game()
signal open_achievements()
signal open_skins()
signal open_difficulty()

@onready var start_button: Button = %StartButton
@onready var continue_button: Button = %ContinueButton
@onready var achievements_button: Button = %AchievementsButton
@onready var skins_button: Button = %SkinsButton
@onready var difficulty_button: Button = %DifficultyButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var save_slot_container: VBoxContainer = %SaveSlotContainer
@onready var save_slot_panel: PanelContainer = %SaveSlotPanel
@onready var close_slot_button: Button = %CloseSlotButton
@onready var title_label: Label = %TitleLabel
@onready var difficulty_label: Label = %DifficultyLabel
@onready var achievement_panel: AchievementPanel = %AchievementPanel
@onready var skin_select_panel: SkinSelectPanel = %SkinSelectPanel
@onready var difficulty_select: DifficultySelect = %DifficultySelect

var selected_slot: int = -1

func _ready() -> void:
	_setup_connections()
	_update_continue_button()
	_update_difficulty_label()
	_save_slot_panel.visible = false
	achievement_panel.visible = false
	skin_select_panel.visible = false
	difficulty_select.visible = false
	achievement_panel.closed.connect(_on_subpanel_closed)
	skin_select_panel.closed.connect(_on_subpanel_closed)
	difficulty_select.confirmed.connect(_on_difficulty_confirmed)
	difficulty_select.return_requested.connect(_on_subpanel_closed)
	AudioManager.play_bgm("title")

func _setup_connections() -> void:
	start_button.pressed.connect(_on_start_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	achievements_button.pressed.connect(_on_achievements_pressed)
	skins_button.pressed.connect(_on_skins_pressed)
	difficulty_button.pressed.connect(_on_difficulty_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	close_slot_button.pressed.connect(_on_close_slot_pressed)

func _update_continue_button() -> void:
	continue_button.disabled = SaveManager.get_save_count() == 0

func _on_start_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	_show_save_slots(true)

func _on_continue_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	_show_save_slots(false)

func _show_save_slots(for_new_game: bool) -> void:
	_save_slot_panel.visible = true
	_refresh_save_slots(for_new_game)

func _refresh_save_slots(for_new_game: bool) -> void:
	for child in _save_slot_container.get_children():
		child.queue_free()
	
	var saves: Array[Dictionary] = SaveManager.get_all_save_info()
	for save_info in saves:
		var slot: int = save_info.get("slot", 0)
		var slot_button: Button = Button.new()
		slot_button.custom_minimum_size = Vector2(300, 60)
		slot_button.focus_mode = Control.FOCUS_ALL
		
		if save_info.is_empty() or not save_info.has("player_stats"):
			slot_button.text = "存档 %d - 空" % (slot + 1)
		else:
			var player_stats: Dictionary = save_info["player_stats"]
			var timestamp: String = save_info.get("timestamp", "未知时间")
			var chapter: int = save_info.get("current_chapter", 1)
			var stage: int = save_info.get("current_stage", 1)
			slot_button.text = "存档 %d\nLv.%d | 章节 %d-%d | %s" % [
				slot + 1,
				player_stats.get("level", 1),
				chapter,
				stage,
				timestamp
			]
		
		slot_button.pressed.connect(func(): _on_slot_selected(slot, for_new_game))
		_save_slot_container.add_child(slot_button)

func _on_slot_selected(slot: int, for_new_game: bool) -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	selected_slot = slot
	
	if for_new_game:
		if SaveManager.has_save(slot):
			var confirm_dialog: ConfirmationDialog = ConfirmationDialog.new()
			confirm_dialog.title = "确认覆盖"
			confirm_dialog.dialog_text = "存档 %d 已有记录，确定要覆盖吗？" % (slot + 1)
			confirm_dialog.confirmed.connect(func(): _start_new_game(slot))
			confirm_dialog.add_button("取消", false)
			confirm_dialog.add_button("确定", true)
			add_child(confirm_dialog)
			confirm_dialog.popup_centered()
		else:
			_start_new_game(slot)
	else:
		if SaveManager.has_save(slot):
			_continue_game(slot)
		else:
			AudioManager.play_sfx(AudioManager.SFXType.GAME_OVER)

func _start_new_game(slot: int) -> void:
	GameManager.reset_player()
	SaveManager.current_slot = slot
	AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
	start_game.emit()

func _continue_game(slot: int) -> void:
	if SaveManager.load_game(slot):
		AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
		continue_game.emit(slot)
	else:
		AudioManager.play_sfx(AudioManager.SFXType.GAME_OVER)

func _on_settings_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	open_settings.emit()

func _on_quit_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var confirm_dialog: ConfirmationDialog = ConfirmationDialog.new()
	confirm_dialog.title = "退出游戏"
	confirm_dialog.dialog_text = "确定要退出游戏吗？"
	confirm_dialog.confirmed.connect(_confirm_quit)
	confirm_dialog.add_button("取消", false)
	confirm_dialog.add_button("确定", true)
	add_child(confirm_dialog)
	confirm_dialog.popup_centered()

func _confirm_quit() -> void:
	quit_game.emit()
	get_tree().quit()

func _on_close_slot_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	_save_slot_panel.visible = false

func _update_difficulty_label() -> void:
	if difficulty_label:
		difficulty_label.text = "难度: " + GameManager.get_difficulty_name()

func _on_achievements_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	achievement_panel.visible = true

func _on_skins_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	skin_select_panel.visible = true

func _on_difficulty_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	difficulty_select.visible = true

func _on_difficulty_confirmed() -> void:
	difficulty_select.visible = false
	_update_difficulty_label()

func _on_subpanel_closed() -> void:
	achievement_panel.visible = false
	skin_select_panel.visible = false
	difficulty_select.visible = false
