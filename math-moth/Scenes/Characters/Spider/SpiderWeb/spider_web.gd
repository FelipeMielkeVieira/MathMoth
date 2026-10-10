extends Node2D

const SPIDER_ATTACHMENT_OFFSET: float = 14.0

@export var webVariants: Array[Texture2D] = []

@onready var web: Sprite2D = $Web

var _spider: CharacterBody2D
var _startPosition: Vector2
var _webSegments: Array[Sprite2D] = []
var _availableWebTextures: Array[Texture2D] = []
var _segmentWidth: float
var _segmentHeight: float
var _anchored: bool = false
var _hasRestoredStartPosition: bool = false

func _ready() -> void:
	_spider = get_parent() as CharacterBody2D
	if _spider == null:
		push_error("SpiderWeb must be a child of a CharacterBody2D.")
		set_process(false)
		return
	if web.texture == null or web.texture.get_height() <= 0:
		push_error("SpiderWeb requires a non-empty Web texture.")
		set_process(false)
		return

	_availableWebTextures.append(web.texture)
	_availableWebTextures.append_array(webVariants)
	for texture: Texture2D in _availableWebTextures:
		if texture == null or texture.get_width() != web.texture.get_width() or texture.get_height() != web.texture.get_height():
			push_error("All SpiderWeb segment textures must be valid and have matching dimensions.")
			set_process(false)
			return

	_segmentWidth = web.texture.get_width()
	_segmentHeight = web.texture.get_height()
	web.centered = false
	web.texture = _get_random_web_texture()
	_webSegments.append(web)
	call_deferred("_anchor_at_spawn")

func _anchor_at_spawn() -> void:
	if not is_instance_valid(_spider):
		return
	if not _hasRestoredStartPosition:
		_startPosition = _spider.global_position - Vector2(0.0, SPIDER_ATTACHMENT_OFFSET)
	global_position = _startPosition
	_anchored = true
	_update_web()

func get_start_position() -> Vector2:
	if _anchored:
		return _startPosition
	if is_instance_valid(_spider):
		return _spider.global_position - Vector2(0.0, SPIDER_ATTACHMENT_OFFSET)
	return _startPosition

func restore_start_position(startPosition: Vector2) -> void:
	_startPosition = startPosition
	_hasRestoredStartPosition = true

func _process(_delta: float) -> void:
	if _anchored:
		_update_web()

func _update_web() -> void:
	global_position = _startPosition
	var attachmentY: float = _spider.global_position.y - SPIDER_ATTACHMENT_OFFSET
	var webLength: float = maxf(attachmentY - _startPosition.y, 0.0)
	var segmentCount: int = ceili(webLength / _segmentHeight)

	while _webSegments.size() < segmentCount:
		var segment := web.duplicate() as Sprite2D
		if segment == null:
			push_error("Could not create a SpiderWeb segment.")
			return
		segment.texture = _get_random_web_texture()
		add_child(segment)
		_webSegments.append(segment)

	for index in _webSegments.size():
		var segment: Sprite2D = _webSegments[index]
		var segmentLength: float = clampf(
			webLength - index * _segmentHeight,
			0.0,
			_segmentHeight
		)
		segment.centered = false
		segment.position = Vector2(-_segmentWidth * 0.5, index * _segmentHeight)
		segment.region_enabled = true
		segment.region_rect = Rect2(0.0, 0.0, _segmentWidth, segmentLength)
		segment.visible = segmentLength > 0.0

func _get_random_web_texture() -> Texture2D:
	return _availableWebTextures[randi_range(0, _availableWebTextures.size() - 1)]
