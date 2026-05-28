extends Control
class_name ChapterSelect

signal chapter_selected(chapter: int, stage: int)
signal return_to_main_menu()

@onready var back_button: Button = %BackButton
@onready var chapter_container: HBoxContainer = %ChapterContainer
@onready var stage_grid: GridContainer = %StageGrid
@onready var chapter_title_label: Label = %ChapterTitleLabel
@onready var chapter_progress_label: Label = %ChapterProgressLabel

var selected_chapter: int = 1
var total_chapters: int = 5

func _ready() -> void:
	_setup_connections()
	_refresh_chapter_list()
	AudioManager.play_bgm("overworld")

func _setup_connections() -> void:
	back_button.pressed.connect(_on_back_pressed)

func _refresh_chapter_list() -> void:
	for child in _chapter_container.get_children():
		child.queue_free()
	
	for chapter_id in range(1, total_chapters + 1):
		var chapter_button: Button = Button.new()
		chapter_button.custom_minimum_size = Vector2(80, 80)
		chapter_button.focus_mode = Control.FOCUS_ALL
		
		var is_unlocked: bool = GameManager.is_chapter_unlocked(chapter_id)
		var is_current: bool = GameManager.current_chapter == chapter_id
		
		if is_unlocked:
			chapter_button.text = "第%d章" % chapter_id
			if is_current:
				chapter_button.modulate = Color(0.6, 1.0, 0.6)
		else:
			chapter_button.text = "🔒"
			chapter_button.disabled = true
		
		chapter_button.pressed.connect(func(): _on_chapter_pressed(chapter_id))
		_chapter_container.add_child(chapter_button)
	
	_on_chapter_pressed(GameManager.current_chapter)

func _on_chapter_pressed(chapter_id: int) -> void:
	if not GameManager.is_chapter_unlocked(chapter_id):
		return
	
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	selected_chapter = chapter_id
	_chapter_title_label.text = "第 %d 章" % chapter_id
	_refresh_stage_buttons()
	_update_progress_label()

func _refresh_stage_buttons() -> void:
	for child in _stage_grid.get_children():
		child.queue_free()
	
	var unlocked_up_to_stage: int = 0
	if GameManager.current_chapter == selected_chapter:
		unlocked_up_to_stage = GameManager.current_stage
	elif selected_chapter < GameManager.current_chapter:
		unlocked_up_to_stage = GameManager.total_stages_per_chapter
	
	for stage_id in range(1, GameManager.total_stages_per_chapter + 1):
		var stage_button: Button = Button.new()
		stage_button.custom_minimum_size = Vector2(60, 60)
		stage_button.focus_mode = Control.FOCUS_ALL
		
		var is_unlocked: bool = stage_id <= unlocked_up_to_stage
		var is_current: bool = (GameManager.current_chapter == selected_chapter and 
								GameManager.current_stage == stage_id)
		
		if is_unlocked:
			stage_button.text = str(stage_id)
			if is_current:
				stage_button.modulate = Color(0.6, 1.0, 0.6)
		else:
			stage_button.text = "🔒"
			stage_button.disabled = true
		
		stage_button.pressed.connect(func(): _on_stage_pressed(stage_id))
		_stage_grid.add_child(stage_button)

func _on_stage_pressed(stage_id: int) -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	GameManager.set_current_stage(selected_chapter, stage_id)
	SaveManager.auto_save()
	chapter_selected.emit(selected_chapter, stage_id)

func _update_progress_label() -> void:
	var completed_stages: int = 0
	if selected_chapter < GameManager.current_chapter:
		completed_stages = GameManager.total_stages_per_chapter
	elif selected_chapter == GameManager.current_chapter:
		completed_stages = GameManager.current_stage - 1
	
	_chapter_progress_label.text = "进度: %d / %d" % [completed_stages, GameManager.total_stages_per_chapter]

func _on_back_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	return_to_main_menu.emit()
