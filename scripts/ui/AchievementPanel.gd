extends Control
class_name AchievementPanel

signal closed()

@onready var achievement_list: VBoxContainer = %AchievementList
@onready var notification_panel: PanelContainer = %NotificationPanel
@onready var notification_title: Label = %NotificationTitle
@onready var notification_desc: Label = %NotificationDesc
@onready var total_progress_label: Label = %TotalProgressLabel
@onready var close_button: Button = %CloseButton
@onready var category_bar: HBoxContainer = %CategoryBar

var current_category: int = -1
var category_buttons: Dictionary = {}
var _notification_tween: Tween = null

const _CATEGORY_ALL := -1
const _CATEGORY_NAMES: Dictionary = {
	AchievementManager.AchievementCategory.COMBAT: "战斗",
	AchievementManager.AchievementCategory.EXPLORATION: "探索",
	AchievementManager.AchievementCategory.COLLECTION: "收集",
	AchievementManager.AchievementCategory.CHALLENGE: "挑战",
	AchievementManager.AchievementCategory.STORY: "剧情",
}

const _NOTIFICATION_HIDDEN_TOP := -100.0
const _NOTIFICATION_HIDDEN_BOTTOM := -10.0
const _NOTIFICATION_SHOWN_TOP := 10.0
const _NOTIFICATION_SHOWN_BOTTOM := 100.0

func _ready() -> void:
	_setup_connections()
	_setup_category_buttons()
	_refresh_list()
	_update_total_progress()
	_init_notification_panel()
	_check_pending_notifications()

func _setup_connections() -> void:
	close_button.pressed.connect(_on_close_pressed)
	AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)
	AchievementManager.achievement_progress_updated.connect(_on_progress_updated)

func _setup_category_buttons() -> void:
	var all_btn := Button.new()
	all_btn.text = "全部"
	all_btn.focus_mode = Control.FOCUS_ALL
	all_btn.pressed.connect(func(): _on_category_selected(_CATEGORY_ALL))
	category_bar.add_child(all_btn)
	category_buttons[_CATEGORY_ALL] = all_btn

	for category: int in _CATEGORY_NAMES:
		var btn := Button.new()
		btn.text = _CATEGORY_NAMES[category]
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(func(): _on_category_selected(category))
		category_bar.add_child(btn)
		category_buttons[category] = btn

	_update_category_highlight()

func _on_category_selected(category: int) -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	current_category = category
	_update_category_highlight()
	_refresh_list()

func _update_category_highlight() -> void:
	for cat: int in category_buttons:
		var btn: Button = category_buttons[cat]
		btn.modulate = Color(1, 0.84, 0) if cat == current_category else Color.WHITE

func _refresh_list() -> void:
	for child in achievement_list.get_children():
		child.queue_free()

	var ids: Array
	if current_category == _CATEGORY_ALL:
		ids = AchievementManager.achievements.keys()
	else:
		ids = AchievementManager.get_achievements_by_category(current_category)

	for id in ids:
		achievement_list.add_child(_create_entry(str(id)))

func _create_entry(achievement_id: String) -> PanelContainer:
	var data: Dictionary = AchievementManager.achievements[achievement_id]
	var unlocked: bool = AchievementManager.is_achievement_unlocked(achievement_id)
	var progress: Dictionary = AchievementManager.get_achievement_progress(achievement_id)

	var entry := PanelContainer.new()
	entry.custom_minimum_size = Vector2(0, 80)

	var style := StyleBoxFlat.new()
	if unlocked:
		style.bg_color = Color(0.15, 0.12, 0.05)
		style.border_color = Color(1, 0.84, 0)
		style.set_border_width_all(2)
	else:
		style.bg_color = Color(0.1, 0.1, 0.1)
		style.border_color = Color(0.3, 0.3, 0.3)
		style.set_border_width_all(1)
	style.set_content_margin_all(8)
	entry.add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	entry.add_child(hbox)

	var icon := ColorRect.new()
	icon.custom_minimum_size = Vector2(50, 50)
	icon.color = data["icon_color"] if unlocked else Color(0.3, 0.3, 0.3)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var name_label := Label.new()
	name_label.text = data["name"]
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", Color(1, 0.84, 0) if unlocked else Color(0.5, 0.5, 0.5))
	info.add_child(name_label)

	var desc_label := Label.new()
	desc_label.text = data["description"]
	desc_label.add_theme_font_size_override("font_size", 14)
	desc_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8) if unlocked else Color(0.4, 0.4, 0.4))
	info.add_child(desc_label)

	var progress_hbox := HBoxContainer.new()
	progress_hbox.add_theme_constant_override("separation", 6)
	info.add_child(progress_hbox)

	var progress_bar := ProgressBar.new()
	progress_bar.max_value = data["target"]
	progress_bar.value = data["target"] if unlocked else progress.get("current", 0)
	progress_bar.custom_minimum_size = Vector2(0, 10)
	progress_bar.show_percentage = false
	progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_hbox.add_child(progress_bar)

	var pct_label := Label.new()
	if unlocked:
		pct_label.text = "已解锁"
		pct_label.add_theme_color_override("font_color", Color(1, 0.84, 0))
	else:
		var current: int = progress.get("current", 0)
		var target: int = data["target"]
		var pct := float(current) / float(target) * 100.0
		pct_label.text = "%d%%" % int(pct)
		pct_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	pct_label.add_theme_font_size_override("font_size", 12)
	pct_label.custom_minimum_size.x = 50
	progress_hbox.add_child(pct_label)

	if not unlocked:
		entry.modulate.a = 0.7

	return entry

func _update_total_progress() -> void:
	var unlocked_count: int = AchievementManager.get_unlocked_count()
	var total_count: int = AchievementManager.get_total_count()
	total_progress_label.text = "%d / %d 已解锁" % [unlocked_count, total_count]

func _on_close_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	closed.emit()
	visible = false

func _on_achievement_unlocked(_id: String, data: Dictionary) -> void:
	_refresh_list()
	_update_total_progress()
	_show_notification(data)

func _on_progress_updated(_id: String, _current: int, _target: int) -> void:
	_refresh_list()

func _init_notification_panel() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.1, 0.05)
	style.border_color = Color(1, 0.84, 0)
	style.set_border_width_all(2)
	style.set_content_margin_all(10)
	notification_panel.add_theme_stylebox_override("panel", style)

	notification_panel.offset_top = _NOTIFICATION_HIDDEN_TOP
	notification_panel.offset_bottom = _NOTIFICATION_HIDDEN_BOTTOM
	notification_panel.visible = false

func _check_pending_notifications() -> void:
	while AchievementManager.has_pending_notifications():
		var notification: Dictionary = AchievementManager.get_pending_notification()
		if not notification.is_empty():
			_show_notification(notification["data"])

func _show_notification(achievement_data: Dictionary) -> void:
	if _notification_tween and _notification_tween.is_valid():
		_notification_tween.kill()

	notification_title.text = "成就解锁！" + achievement_data.get("name", "")
	notification_desc.text = achievement_data.get("description", "")
	notification_panel.visible = true
	notification_panel.offset_top = _NOTIFICATION_HIDDEN_TOP
	notification_panel.offset_bottom = _NOTIFICATION_HIDDEN_BOTTOM

	_notification_tween = create_tween()
	_notification_tween.tween_property(notification_panel, "offset_top", _NOTIFICATION_SHOWN_TOP, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_notification_tween.parallel().tween_property(notification_panel, "offset_bottom", _NOTIFICATION_SHOWN_BOTTOM, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_notification_tween.tween_interval(3.0)
	_notification_tween.tween_property(notification_panel, "offset_top", _NOTIFICATION_HIDDEN_TOP, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_notification_tween.parallel().tween_property(notification_panel, "offset_bottom", _NOTIFICATION_HIDDEN_BOTTOM, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_notification_tween.tween_callback(func(): notification_panel.visible = false)
