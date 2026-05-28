extends Control
class_name SkinSelectPanel

signal closed()

@onready var skin_grid: GridContainer = %SkinGrid
@onready var skin_preview: ColorRect = %SkinPreview
@onready var skin_name_label: Label = %SkinNameLabel
@onready var skin_rarity_label: Label = %SkinRarityLabel
@onready var skin_desc_label: Label = %SkinDescLabel
@onready var skin_condition_label: Label = %SkinConditionLabel
@onready var skin_action_button: Button = %SkinActionButton
@onready var gold_display: Label = %GoldDisplay
@onready var close_button: Button = %CloseButton

var selected_skin_id: String = ""
var _current_preview_skin: String = ""

func _ready() -> void:
	_setup_connections()
	_refresh_gold_display()
	_populate_grid()
	_select_skin(SkinManager.current_skin)

func _setup_connections() -> void:
	close_button.pressed.connect(_on_close_pressed)
	skin_action_button.pressed.connect(_on_action_pressed)
	GameManager.gold_changed.connect(_refresh_gold_display)
	SkinManager.skin_changed.connect(_on_skin_changed)
	SkinManager.skin_unlocked.connect(_on_skin_unlocked)

func _refresh_gold_display() -> void:
	gold_display.text = "金币: %d" % GameManager.player_stats["gold"]

func _populate_grid() -> void:
	for child in skin_grid.get_children():
		child.queue_free()

	for skin_id in SkinManager.skins:
		skin_grid.add_child(_create_skin_card(skin_id))

func _create_skin_card(skin_id: String) -> PanelContainer:
	var skin_data: Dictionary = SkinManager.skins[skin_id]
	var unlocked: bool = SkinManager.is_skin_unlocked(skin_id)
	var is_equipped: bool = SkinManager.current_skin == skin_id

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 120)
	card.gui_input.connect(_on_card_gui_input.bind(skin_id))

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.12)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.set_content_margin_all(8)

	if is_equipped:
		style.border_color = Color(1, 0.84, 0)
		style.set_border_width_all(3)
	elif unlocked:
		style.border_color = SkinManager.get_rarity_color(int(skin_data["rarity"]))
		style.set_border_width_all(2)
	else:
		style.border_color = Color(0.25, 0.25, 0.25)
		style.set_border_width_all(1)
		style.bg_color = Color(0.08, 0.08, 0.1)

	card.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)

	var preview := ColorRect.new()
	preview.custom_minimum_size = Vector2(0, 50)
	preview.color = skin_data["body_color"] if unlocked else Color(0.2, 0.2, 0.2)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(preview)

	var name_label := Label.new()
	name_label.text = skin_data["name"]
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_color", Color.WHITE if unlocked else Color(0.4, 0.4, 0.4))
	vbox.add_child(name_label)

	var rarity_label := Label.new()
	rarity_label.text = SkinManager.get_rarity_name(int(skin_data["rarity"]))
	rarity_label.add_theme_font_size_override("font_size", 11)
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_label.add_theme_color_override("font_color", SkinManager.get_rarity_color(int(skin_data["rarity"])))
	vbox.add_child(rarity_label)

	if not unlocked:
		var lock_overlay := Label.new()
		lock_overlay.text = "🔒"
		lock_overlay.add_theme_font_size_override("font_size", 20)
		lock_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lock_overlay.modulate.a = 0.6
		vbox.add_child(lock_overlay)

	if is_equipped:
		var equipped_label := Label.new()
		equipped_label.text = "✓ 已装备"
		equipped_label.add_theme_font_size_override("font_size", 11)
		equipped_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		equipped_label.add_theme_color_override("font_color", Color(1, 0.84, 0))
		vbox.add_child(equipped_label)

	return card

func _on_card_gui_input(event: InputEvent, skin_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
		_select_skin(skin_id)

func _select_skin(skin_id: String) -> void:
	selected_skin_id = skin_id
	_current_preview_skin = skin_id
	_update_preview()
	_update_action_button()

func _update_preview() -> void:
	var skin_data: Dictionary = SkinManager.get_skin_data(selected_skin_id)
	skin_preview.color = skin_data.get("body_color", Color(0.5, 0.5, 0.5))

	skin_name_label.text = skin_data.get("name", "未知皮肤")
	skin_rarity_label.text = "[%s]" % SkinManager.get_rarity_name(int(skin_data.get("rarity", 0)))
	skin_rarity_label.add_theme_color_override("font_color", SkinManager.get_rarity_color(int(skin_data.get("rarity", 0))))
	skin_desc_label.text = skin_data.get("description", "")

	var unlocked: bool = SkinManager.is_skin_unlocked(selected_skin_id)
	var condition: String = skin_data.get("unlock_condition", "")
	var cost: int = skin_data.get("cost", 0)

	if unlocked:
		skin_condition_label.text = "已解锁"
		skin_condition_label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5))
	elif condition != "":
		var condition_text := _get_condition_text(condition)
		skin_condition_label.text = "解锁条件: " + condition_text
		skin_condition_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3))
	elif cost > 0:
		var can_afford: bool = GameManager.player_stats["gold"] >= cost
		skin_condition_label.text = "价格: %d 金币" % cost
		skin_condition_label.add_theme_color_override("font_color", Color(1, 0.84, 0) if can_afford else Color(1.0, 0.3, 0.3))
	else:
		skin_condition_label.text = "未解锁"
		skin_condition_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))

func _get_condition_text(condition: String) -> String:
	if condition.begins_with("achievement:"):
		var achievement_id: String = condition.substr("achievement:".length())
		if AchievementManager.achievements.has(achievement_id):
			var ach_data: Dictionary = AchievementManager.achievements[achievement_id]
			return "成就 - " + ach_data.get("name", achievement_id)
		return "成就 - " + achievement_id
	elif condition.begins_with("stat:"):
		var parts: PackedStringArray = condition.substr("stat:".length()).split(":")
		if parts.size() >= 2:
			var stat_key: String = parts[0]
			var target: int = int(parts[1])
			var current: int = AchievementManager.get_stat(stat_key)
			return "统计 - %s: %d/%d" % [stat_key, current, target]
	return condition

func _update_action_button() -> void:
	var unlocked: bool = SkinManager.is_skin_unlocked(selected_skin_id)
	var is_equipped: bool = SkinManager.current_skin == selected_skin_id
	var skin_data: Dictionary = SkinManager.get_skin_data(selected_skin_id)
	var cost: int = skin_data.get("cost", 0)

	if is_equipped:
		skin_action_button.text = "已装备"
		skin_action_button.disabled = true
	elif unlocked:
		skin_action_button.text = "装备"
		skin_action_button.disabled = false
	elif cost > 0:
		skin_action_button.text = "购买 (%d)" % cost
		skin_action_button.disabled = GameManager.player_stats["gold"] < cost
	else:
		skin_action_button.text = "未解锁"
		skin_action_button.disabled = true

func _on_action_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var unlocked: bool = SkinManager.is_skin_unlocked(selected_skin_id)

	if not unlocked:
		var skin_data: Dictionary = SkinManager.get_skin_data(selected_skin_id)
		var cost: int = skin_data.get("cost", 0)
		if cost > 0 and GameManager.player_stats["gold"] >= cost:
			var dialog := ConfirmationDialog.new()
			dialog.title = "确认购买"
			dialog.dialog_text = "确定花费 %d 金币购买「%s」吗？" % [cost, skin_data.get("name", "")]
			dialog.confirmed.connect(func(): _do_purchase(selected_skin_id, cost))
			dialog.add_button("取消", false)
			dialog.add_button("确定", true)
			add_child(dialog)
			dialog.popup_centered()
	else:
		if SkinManager.set_current_skin(selected_skin_id):
			AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
			_populate_grid()
			_update_preview()
			_update_action_button()

func _do_purchase(skin_id: String, cost: int) -> void:
	if SkinManager.try_unlock_skin(skin_id):
		AudioManager.play_sfx(AudioManager.SFXType.SUCCESS)
		_populate_grid()
		_refresh_gold_display()
		_update_preview()
		_update_action_button()

func _on_close_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	closed.emit()
	visible = false

func _on_skin_changed(_skin_id: String) -> void:
	_populate_grid()
	_select_skin(SkinManager.current_skin)

func _on_skin_unlocked(_skin_id: String) -> void:
	_populate_grid()
	_update_preview()
	_update_action_button()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
