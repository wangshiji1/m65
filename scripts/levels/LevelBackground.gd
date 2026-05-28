extends ParallaxBackground
class_name LevelBackground

@export var scroll_scale_base: float = 0.1
@export var auto_scroll_speed: Vector2 = Vector2.ZERO
@export var follow_camera: bool = true

@onready var camera: Camera2D = null
var layers: Array[ParallaxLayer] = []
var last_camera_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	_update_layers()
	_setup_camera()
	if camera:
		last_camera_position = camera.global_position

func _process(delta: float) -> void:
	if auto_scroll_speed != Vector2.ZERO:
		scroll_offset += auto_scroll_speed * delta
	
	if follow_camera and camera:
		var camera_delta = camera.global_position - last_camera_position
		if camera_delta != Vector2.ZERO:
			_update_scroll(camera_delta)
		last_camera_position = camera.global_position

func _update_layers() -> void:
	layers.clear()
	for child in get_children():
		if child is ParallaxLayer:
			layers.append(child)

func _setup_camera() -> void:
	var viewport = get_viewport()
	if viewport:
		camera = viewport.get_camera_2d()
	if not camera:
		var possible_cameras = get_tree().get_nodes_in_group("camera")
		if possible_cameras.size() > 0:
			camera = possible_cameras[0]

func _update_scroll(camera_delta: Vector2) -> void:
	for i in range(layers.size()):
		var layer = layers[i]
		var parallax_amount = scroll_scale_base * (i + 1)
		layer.motion_offset += camera_delta * parallax_amount

func add_layer(texture: Texture2D, scroll_factor: Vector2, z_index: int = -100, repeat: bool = true) -> ParallaxLayer:
	var layer = ParallaxLayer.new()
	layer.motion_scale = scroll_factor
	layer.z_index = z_index
	
	if repeat:
		var sprite = Sprite2D.new()
		sprite.texture = texture
		sprite.region_enabled = true
		var viewport_size = get_viewport_rect().size
		var tex_size = texture.get_size()
		var repeat_count_x = ceil(viewport_size.x / tex_size.x) + 2
		var repeat_count_y = ceil(viewport_size.y / tex_size.y) + 2
		sprite.region_rect = Rect2(0, 0, tex_size.x * repeat_count_x, tex_size.y * repeat_count_y)
		sprite.centered = false
		layer.add_child(sprite)
		
		if texture is AtlasTexture:
			var base_texture = texture.atlas
			if base_texture:
				sprite.texture = base_texture
				sprite.hframes = int(repeat_count_x)
				sprite.vframes = int(repeat_count_y)
		
		for x in range(int(repeat_count_x)):
			for y in range(int(repeat_count_y)):
				var tile_sprite = Sprite2D.new()
				tile_sprite.texture = texture
				tile_sprite.position = Vector2(x * tex_size.x, y * tex_size.y)
				tile_sprite.centered = false
				sprite.queue_free()
				layer.add_child(tile_sprite)
	else:
		var sprite = Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		layer.add_child(sprite)
	
	add_child(layer)
	layers.append(layer)
	return layer

func set_layer_scroll_factor(layer_index: int, scroll_factor: Vector2) -> void:
	if layer_index >= 0 and layer_index < layers.size():
		layers[layer_index].motion_scale = scroll_factor

func set_all_scroll_scales(base_scale: float) -> void:
	scroll_scale_base = base_scale
	for i in range(layers.size()):
		var scale = scroll_scale_base * (i + 1)
		layers[i].motion_scale = Vector2(scale, scale)

func set_auto_scroll(speed: Vector2) -> void:
	auto_scroll_speed = speed

func reset_scroll() -> void:
	scroll_offset = Vector2.ZERO
	for layer in layers:
		layer.motion_offset = Vector2.ZERO
	if camera:
		last_camera_position = camera.global_position

func fade_layers(target_alpha: float, duration: float = 1.0) -> void:
	for layer in layers:
		for child in layer.get_children():
			if child is Sprite2D:
				var tween = create_tween()
				tween.tween_property(child, "modulate:a", target_alpha, duration)

func get_layer_count() -> int:
	return layers.size()
