extends Node2D

const SPIDER_ATTACHMENT_OFFSET: float = 14.0
const SWAY_AMPLITUDE: float = 2.0
const SWAY_FREQUENCY: float = 1.5
const SWAY_RAMP_DISTANCE: float = 100.0
const CUT_SWAY_DURATION: float = 1.3
const CUT_STAY_DURATION: float = 0.5
const CUT_FADE_DURATION: float = 0.8
const WEB_CUT_TEXTURE: Texture2D = preload("res://Assets/Sprites/Personagens/Spider/WebCut.png")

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
var _swayTime: float = 0.0
var _isCut: bool = false
var _cutElapsed: float = 0.0
var _cutWebLength: float = 0.0
var _cutSwayAmplitude: float = 0.0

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
	_update_attached_web()

func get_start_position() -> Vector2:
	if _anchored:
		return _startPosition
	if is_instance_valid(_spider):
		return _spider.global_position - Vector2(0.0, SPIDER_ATTACHMENT_OFFSET)
	return _startPosition

func restore_start_position(startPosition: Vector2) -> void:
	_startPosition = startPosition
	_hasRestoredStartPosition = true

func _process(delta: float) -> void:
	if not _anchored:
		return

	_swayTime += delta
	if _isCut:
		_cutElapsed = minf(_cutElapsed + delta, CUT_SWAY_DURATION)
		var swayDamping: float = 1.0 - _cutElapsed / CUT_SWAY_DURATION
		var sway: float = sin(_swayTime * SWAY_FREQUENCY) * _cutSwayAmplitude * swayDamping
		_update_web(_cutWebLength, sway)
		return

	_update_attached_web()

func _update_attached_web() -> void:
	var webLength: float = maxf(_spider.global_position.y - SPIDER_ATTACHMENT_OFFSET - _startPosition.y, 0.0)
	var swayAmplitude: float = SWAY_AMPLITUDE * clampf(webLength / SWAY_RAMP_DISTANCE, 0.0, 1.0)
	var sway: float = sin(_swayTime * SWAY_FREQUENCY) * swayAmplitude
	_spider.global_position.x = _startPosition.x + sway
	_update_web(webLength, sway)

func _update_web(webLength: float, sway: float) -> void:
	global_position = _startPosition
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
		var progress: float = minf(index * _segmentHeight / maxf(webLength, 1.0), 1.0)
		segment.position = Vector2(
			-_segmentWidth * 0.5 + sway * progress * progress,
			index * _segmentHeight
		)
		segment.region_enabled = true
		segment.region_rect = Rect2(0.0, 0.0, _segmentWidth, segmentLength)
		segment.visible = segmentLength > 0.0

func cut_and_fade() -> void:
	if _isCut:
		return
	_isCut = true
	_cutWebLength = maxf(_spider.global_position.y - SPIDER_ATTACHMENT_OFFSET - _startPosition.y, 0.0)
	_cutSwayAmplitude = SWAY_AMPLITUDE * clampf(_cutWebLength / SWAY_RAMP_DISTANCE, 0.0, 1.0)

	for index in range(_webSegments.size() - 1, -1, -1):
		var segment: Sprite2D = _webSegments[index]
		if segment.visible:
			segment.texture = WEB_CUT_TEXTURE
			break

	var enemyContainer: Node = _spider.get_parent() if is_instance_valid(_spider) else null
	var webParent: Node = enemyContainer.get_parent() if enemyContainer != null else null
	if webParent != null:
		reparent(webParent, true)

	var fadeTween := create_tween()
	fadeTween.tween_interval(CUT_STAY_DURATION)
	fadeTween.tween_property(self, "modulate:a", 0.0, CUT_FADE_DURATION)
	fadeTween.tween_callback(queue_free)

func _get_random_web_texture() -> Texture2D:
	return _availableWebTextures[randi_range(0, _availableWebTextures.size() - 1)]
