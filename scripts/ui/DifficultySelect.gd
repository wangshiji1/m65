extends Control
class_name DifficultySelect

signal confirmed()
signal return_requested()

@onready var easy_card: PanelContainer = %EasyCard
@onready var normal_card: PanelContainer = %NormalCard
@onready var hard_card: PanelContainer = %HardCard
@onready var confirm_button: Button = %ConfirmButton
@onready var back_button: Button = %BackButton

var selected_difficulty: int = GameManager.current_difficulty
var _card_map: Dictionary = {}

const PARAM_INFO: Array[Dictionary] = [
	{"key": "hp_multiplier", "label": "生命"},
	{"key": "damage_taken_multiplier", "label": "受伤"},
	{"key": "damage_dealt_multiplier", "label": "攻击"},
	{"key": "exp_multiplier", "label": "经验"},
	{"key": "gold_multiplier", "label": "金币"},
]

const CARD_COLORS: Dictionary = {
	0: Color(0.2, 0.8, 0.3),
	1: Color(0.9, 0.8, 0.2),
	2: Color(0.9, 0.25, 0.2),
}

func _ready() -> void:
	_card_map = {
		GameManager.Difficulty.EASY: easy_card,
		GameManager.Difficulty.NORMAL: normal_card,
		GameManager.Difficulty.HARD: hard_card,
	}
	_populate_cards()
	_update_highlight()
	_setup_connections()

func _setup_connections() -> void:
	confirm_button.pressed.connect(_on_confirm_pressed)
	back_button.pressed.connect(_on_back_pressed)
	for difficulty in _card_map:
		_card_map[difficulty].gui_input.connect(_on_card_gui_input.bind(difficulty))

func _populate_cards() -> void:
	for difficulty in _card_map:
		var card: PanelContainer = _card_map[difficulty]
		var vbox: VBoxContainer = card.get_child(0)
		var settings: Dictionary = GameManager.DIFFICULTY_SETTINGS[difficulty]

		var name_label: Label = vbox.get_child(0)
		name_label.text = settings["name"]
		name_label.add_theme_font_size_override("font_size", 24)
		name_label.add_theme_color_override("font_color", CARD_COLORS[difficulty])

		var desc_label: Label = vbox.get_child(1)
		desc_label.text = settings["description"]
		desc_label.add_theme_font_size_override("font_size", 14)
		desc_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))

		var params_vbox: VBoxContainer = vbox.get_child(2)
		for param in PARAM_INFO:
			var value: float = settings[param["key"]]
			var param_label := Label.new()
			param_label.text = "%s  x%.1f" % [param["label"], value]
			param_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			param_label.add_theme_font_size_override("font_size", 15)
			if value > 1.0:
				param_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35))
			elif value < 1.0:
				param_label.add_theme_color_override("font_color", Color(0.35, 0.75, 1.0))
			else:
				param_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
			params_vbox.add_child(param_label)

func _update_highlight() -> void:
	for difficulty in _card_map:
		var card: PanelContainer = _card_map[difficulty]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.12, 0.18, 0.95)
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		style.content_margin_top = 12
		style.content_margin_bottom = 12
		style.content_margin_left = 14
		style.content_margin_right = 14

		if difficulty == selected_difficulty:
			style.border_color = CARD_COLORS[difficulty]
			style.border_width_top = 3
			style.border_width_bottom = 3
			style.border_width_left = 3
			style.border_width_right = 3
		else:
			style.border_color = Color(0.3, 0.3, 0.3)
			style.border_width_top = 1
			style.border_width_bottom = 1
			style.border_width_left = 1
			style.border_width_right = 1

		card.add_theme_stylebox_override("panel", style)

func _on_card_gui_input(event: InputEvent, difficulty: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if selected_difficulty != difficulty:
			AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
			selected_difficulty = difficulty
			_update_highlight()

func _on_confirm_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	if selected_difficulty == GameManager.current_difficulty:
		confirmed.emit()
		return

	var dialog := ConfirmationDialog.new()
	dialog.title = "确认切换难度"
	dialog.dialog_text = "确定将难度切换为「%s」吗？\n切换后将立即生效。" % GameManager.DIFFICULTY_SETTINGS[selected_difficulty]["name"]
	dialog.confirmed.connect(_apply_difficulty)
	add_child(dialog)
	dialog.popup_centered()

func _apply_difficulty() -> void:
	GameManager.set_difficulty(selected_difficulty)
	AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
	confirmed.emit()

func _on_back_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	return_requested.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
