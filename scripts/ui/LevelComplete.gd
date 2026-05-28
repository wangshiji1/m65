extends Control
class_name LevelComplete

signal next_level()
signal return_to_chapter_select()

@onready var next_level_button: Button = %NextLevelButton
@onready var chapter_select_button: Button = %ChapterSelectButton
@onready var gold_label: Label = %GoldLabel
@onready var exp_label: Label = %ExpLabel
@onready var stars_container: HBoxContainer = %StarsContainer
@onready var level_complete_label: Label = %LevelCompleteLabel
@onready var chapter_label: Label = %ChapterLabel

var earned_gold: int = 0
var earned_exp: int = 0
var star_rating: int = 0
var current_chapter: int = 1
var current_stage: int = 1

func _ready() -> void:
	_setup_connections()
	AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
	AudioManager.play_bgm("village", true)

func _setup_connections() -> void:
	next_level_button.pressed.connect(_on_next_level_pressed)
	chapter_select_button.pressed.connect(_on_chapter_select_pressed)

func set_rewards(gold: int, exp: int, stars: int) -> void:
	earned_gold = gold
	earned_exp = exp
	star_rating = clamp(stars, 0, 3)
	_update_display()

func set_chapter_info(chapter: int, stage: int) -> void:
	current_chapter = chapter
	current_stage = stage
	_chapter_label.text = "章节 %d-%d 完成！" % [chapter, stage]

func _update_display() -> void:
	_gold_label.text = "+%d" % earned_gold
	_exp_label.text = "+%d" % earned_exp
	_update_stars()
	
	if earned_gold > 0:
		GameManager.add_gold(earned_gold)
	if earned_exp > 0:
		GameManager.add_exp(earned_exp)

func _update_stars() -> void:
	for child in _stars_container.get_children():
		child.queue_free()
	
	for i in 3:
		var star_label: Label = Label.new()
		star_label.text = "★"
		star_label.add_theme_font_size_override("font_size", 48)
		
		if i < star_rating:
			star_label.modulate = Color(1.0, 0.84, 0.0)
		else:
			star_label.modulate = Color(0.3, 0.3, 0.3)
		
		var star_animation: Tween = create_tween()
		star_animation.set_ease(Tween.EASE_OUT_BOUNCE)
		star_animation.set_parallel(true)
		star_animation.set_trans(Tween.TRANS_ELASTIC)
		star_animation.tween_interval(0.2 * i)
		star_animation.tween_property(star_label, "scale", Vector2(1.2, 1.2), 0.3)
		star_animation.tween_property(star_label, "scale", Vector2(1.0, 1.0), 0.2)
		
		_stars_container.add_child(star_label)

func calculate_stars(time_bonus: float, health_bonus: float, no_damage_bonus: bool) -> int:
	var stars: int = 1
	
	if time_bonus > 0.7:
		stars += 1
	
	if no_damage_bonus:
		stars += 1
	
	return stars

func _on_next_level_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	GameManager.complete_stage()
	SaveManager.auto_save()
	next_level.emit()

func _on_chapter_select_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	SaveManager.auto_save()
	return_to_chapter_select.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		next_level_button.grab_focus()
