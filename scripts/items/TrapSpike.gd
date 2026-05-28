extends "TrapBase.gd"
class_name TrapSpike

enum SpikeState { HIDDEN, POPPING_UP, EXTENDED, RETRACTING }

@export var damage_interval: float = 0.5
@export var auto_hide: bool = true
@export var show_duration: float = 3.0
@export var hide_duration: float = 2.0
@export var spike_height: float = 32.0
@export var animation_duration: float = 0.3
@export var starts_hidden: bool = true

var current_state: SpikeState = SpikeState.HIDDEN
var targets_in_area: Array[Node] = []
var damage_timer: float = 0.0
var show_timer: float = 0.0
var hide_timer: float = 0.0
var base_sprite_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	super._ready()
	body_exited.connect(_on_body_exited)
	area_exited.connect(_on_area_exited)
	
	if sprite:
		base_sprite_position = sprite.position
		if starts_hidden:
			sprite.position.y += spike_height
			sprite.modulate.a = 0.0
			monitoring = false
			current_state = SpikeState.HIDDEN
			hide_timer = hide_duration
		else:
			current_state = SpikeState.EXTENDED
			show_timer = show_duration

func _process(delta: float) -> void:
	super._process(delta)
	_update_state(delta)
	_update_continuous_damage(delta)

func _update_state(delta: float) -> void:
	match current_state:
		SpikeState.HIDDEN:
			hide_timer -= delta
			if hide_timer <= 0:
				_pop_up()
		
		SpikeState.EXTENDED:
			if auto_hide:
				show_timer -= delta
				if show_timer <= 0:
					_retract()

func _update_continuous_damage(delta: float) -> void:
	if current_state != SpikeState.EXTENDED:
		return
	
	damage_timer -= delta
	if damage_timer <= 0:
		damage_timer = damage_interval
		for target in targets_in_area:
			if is_instance_valid(target) and target.is_in_group("player"):
				_apply_damage(target)

func _pop_up() -> void:
	if current_state != SpikeState.HIDDEN:
		return
	
	current_state = SpikeState.POPPING_UP
	can_trigger = false
	trap_activated.emit()
	targets_in_area.clear()
	
	if sprite:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "position:y", base_sprite_position.y, animation_duration)
		tween.tween_property(sprite, "modulate:a", 1.0, animation_duration)
		tween.chain().tween_callback(_on_pop_up_complete)
	else:
		_on_pop_up_complete()

func _retract() -> void:
	if current_state != SpikeState.EXTENDED:
		return
	
	current_state = SpikeState.RETRACTING
	can_trigger = false
	trap_deactivated.emit()
	
	if sprite:
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(sprite, "position:y", base_sprite_position.y + spike_height, animation_duration)
		tween.tween_property(sprite, "modulate:a", 0.0, animation_duration)
		tween.chain().tween_callback(_on_retract_complete)
	else:
		_on_retract_complete()

func _on_pop_up_complete() -> void:
	current_state = SpikeState.EXTENDED
	show_timer = show_duration
	damage_timer = 0.0
	monitoring = true
	can_trigger = true

func _on_retract_complete() -> void:
	current_state = SpikeState.HIDDEN
	hide_timer = hide_duration
	monitoring = false
	targets_in_area.clear()

func _on_body_entered(body: Node) -> void:
	if current_state != SpikeState.EXTENDED:
		return
	
	if body.is_in_group("player") and not targets_in_area.has(body):
		targets_in_area.append(body)
		super._on_body_entered(body)

func _on_body_exited(body: Node) -> void:
	if targets_in_area.has(body):
		targets_in_area.erase(body)

func _on_area_entered(area: Area2D) -> void:
	if current_state != SpikeState.EXTENDED:
		return
	
	var parent: Node = area.get_parent()
	if area.is_in_group("player") and not targets_in_area.has(parent):
		targets_in_area.append(parent)
		super._on_area_entered(area)

func _on_area_exited(area: Area2D) -> void:
	var parent: Node = area.get_parent()
	if targets_in_area.has(parent):
		targets_in_area.erase(parent)

func trigger_manually() -> void:
	if current_state == SpikeState.HIDDEN:
		hide_timer = 0.0

func set_spike_height(height: float) -> void:
	spike_height = height
	if current_state == SpikeState.HIDDEN and sprite:
		sprite.position.y = base_sprite_position.y + spike_height
