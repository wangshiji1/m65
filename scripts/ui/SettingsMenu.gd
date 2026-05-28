extends Control
class_name SettingsMenu

signal closed()

@onready var bgm_slider: HSlider = %BGMSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var bgm_value_label: Label = %BGMValueLabel
@onready var sfx_value_label: Label = %SFXValueLabel
@onready var bgm_mute_button: Button = %BGMMuteButton
@onready var sfx_mute_button: Button = %SFXMuteButton
@onready var fullscreen_button: Button = %FullscreenButton
@onready var controls_text: RichTextLabel = %ControlsText
@onready var close_button: Button = %CloseButton

func _ready() -> void:
	_setup_connections()
	_load_settings()

func _setup_connections() -> void:
	bgm_slider.value_changed.connect(_on_bgm_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	bgm_mute_button.pressed.connect(_on_bgm_mute_pressed)
	sfx_mute_button.pressed.connect(_on_sfx_mute_pressed)
	fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	close_button.pressed.connect(_on_close_pressed)

func _load_settings() -> void:
	bgm_slider.value = AudioManager.get_bgm_volume()
	sfx_slider.value = AudioManager.get_sfx_volume()
	_update_bgm_label()
	_update_sfx_label()
	_update_mute_buttons()
	_update_fullscreen_button()
	_setup_controls_text()

func _on_bgm_volume_changed(value: float) -> void:
	AudioManager.set_bgm_volume(value)
	_update_bgm_label()

func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_sfx_volume(value)
	_update_sfx_label()
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)

func _on_bgm_mute_pressed() -> void:
	AudioManager.toggle_mute_bgm()
	_update_mute_buttons()
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)

func _on_sfx_mute_pressed() -> void:
	AudioManager.toggle_mute_sfx()
	_update_mute_buttons()
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)

func _on_fullscreen_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	var current_mode := DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_update_fullscreen_button()

func _on_close_pressed() -> void:
	AudioManager.play_sfx(AudioManager.SFXType.BUTTON_CLICK)
	closed.emit()

func _update_bgm_label() -> void:
	_bgm_value_label.text = "%d%%" % int(bgm_slider.value * 100)

func _update_sfx_label() -> void:
	_sfx_value_label.text = "%d%%" % int(sfx_slider.value * 100)

func _update_mute_buttons() -> void:
	if AudioManager.is_bgm_muted():
		bgm_mute_button.text = "🔇 BGM"
		bgm_slider.editable = false
	else:
		bgm_mute_button.text = "🔊 BGM"
		bgm_slider.editable = true
	
	if AudioManager.is_sfx_muted():
		sfx_mute_button.text = "🔇 SFX"
		sfx_slider.editable = false
	else:
		sfx_mute_button.text = "🔊 SFX"
		sfx_slider.editable = true

func _update_fullscreen_button() -> void:
	var current_mode := DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		fullscreen_button.text = "窗口模式"
	else:
		fullscreen_button.text = "全屏模式"

func _setup_controls_text() -> void:
	_controls_text.bbcode_enabled = true
	_controls_text.text = """
[center][b]操作说明[/b][/center]

[b]移动:[/b] A/D 或 ←/→
[b]跳跃:[/b] Space 或 W 或 ↑
[b]二段跳:[/b] 空中再次按跳跃键
[b]攻击:[/b] J 或 鼠标左键
[b]冲刺:[/b] K 或 Shift
[b]暂停:[/b] Escape 或 P

[b]菜单操作:[/b]
方向键/鼠标 - 选择
Enter/鼠标左键 - 确认
Escape - 返回/取消
"""

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
