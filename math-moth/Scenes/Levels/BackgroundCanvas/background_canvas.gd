extends Node2D

@onready var background: Parallax2D = $Background
@onready var backgroundRoll: Sprite2D = $Background/Roll
@onready var windowLayer: Node2D = $WindowLayer
@onready var backgroundFloor: Sprite2D = $Floor
@onready var backgroundCeiling: Sprite2D = $Ceiling

const package01Roll = preload("res://Assets/Sprites/Background/Background01/Roll.png")
const package01Base = preload("res://Assets/Sprites/Background/Background01/Base.png")
const package01Top = preload("res://Assets/Sprites/Background/Background01/Top.png")
const package02Roll = preload("res://Assets/Sprites/Background/Background02/Roll.png")
const package02Base = preload("res://Assets/Sprites/Background/Background02/Base.png")
const package02Top = preload("res://Assets/Sprites/Background/Background02/Top.png")
const package03Roll = preload("res://Assets/Sprites/Background/Background03/Roll.png")
const package03Base = preload("res://Assets/Sprites/Background/Background03/Base.png")
const package03Top = preload("res://Assets/Sprites/Background/Background03/Top.png")
const package04Roll = preload("res://Assets/Sprites/Background/Background04/Roll.png")
const package04Base = preload("res://Assets/Sprites/Background/Background04/Base.png")
const package04Top = preload("res://Assets/Sprites/Background/Background04/Top.png")
const package05Roll = preload("res://Assets/Sprites/Background/Background05/Roll.png")
const package05Base = preload("res://Assets/Sprites/Background/Background05/Base.png")
const package05Top = preload("res://Assets/Sprites/Background/Background05/Top.png")
const LAMP_SCENE: PackedScene = preload("res://Scenes/Levels/Lamp/Lamp.tscn")
const MIN_WINDOW_INTERVAL: float = 25.0
const MAX_WINDOW_INTERVAL: float = 40.0

@export var windowTextures: Array[Texture2D] = [
	preload("res://Assets/Sprites/Background/Window/Window01.png")
]

## Position where the ceiling should stop at the end of the level
@onready var ceilingFinalPosition: Marker2D = $CeilingFinalPosition

## Initial speed of the background
@export var initialBackgroundSpeed: float = 30.0
## How quickly the background slows down when the level ends
@export var levelEndDeceleration: float = 4.0
## Time used for the final ceiling/moth animation
@export var levelEndAnimationDuration: float = 8.0
var backgroundSpeed: float = initialBackgroundSpeed

var levelStarted: bool = false
var finishingLevel: bool = false
var windowSpawningEnabled: bool = true
var _packageNumber: int = 1
var _timeUntilNextWindow: float = 0.0
var _activeWindows: Array[Sprite2D] = []
var _lamp: Node2D

func setup(packageNumber: int) -> void:
	_packageNumber = packageNumber
	if is_node_ready():
		_loadBackgroundSprites()

func _ready() -> void:
	## Reset the background speed in case the level is restarted
	backgroundSpeed = initialBackgroundSpeed
	_timeUntilNextWindow = randf_range(MIN_WINDOW_INTERVAL, MAX_WINDOW_INTERVAL)

	_loadBackgroundSprites()

func _loadBackgroundSprites() -> void:
	match _packageNumber:
		1:
			backgroundRoll.texture = package01Roll
			backgroundFloor.texture = package01Base
			backgroundCeiling.texture = package01Top
		2:
			backgroundRoll.texture = package02Roll
			backgroundFloor.texture = package02Base
			backgroundCeiling.texture = package02Top
		3:
			backgroundRoll.texture = package03Roll
			backgroundFloor.texture = package03Base
			backgroundCeiling.texture = package03Top
		4:
			backgroundRoll.texture = package04Roll
			backgroundFloor.texture = package04Base
			backgroundCeiling.texture = package04Top
		5:
			backgroundRoll.texture = package05Roll
			backgroundFloor.texture = package05Base
			backgroundCeiling.texture = package05Top

func startLevel() -> void:
	levelStarted = true

func stopLevel() -> void:
	levelStarted = false
	finishingLevel = false

func getSaveState() -> Dictionary:
	var windowStates: Array[Dictionary] = []
	for windowSprite: Sprite2D in _activeWindows:
		windowStates.append({
			"texturePath": windowSprite.texture.resource_path,
			"position": windowSprite.position,
			"scale": windowSprite.scale
		})

	return {
		"floorPosition": backgroundFloor.position,
		"scrollOffset": background.scroll_offset,
		"windows": windowStates,
		"windowTimeUntilNext": _timeUntilNextWindow
	}

func restoreState(
	floorPosition: Vector2,
	scrollOffset: Vector2,
	windowStates: Array[Dictionary] = [],
	windowTimeUntilNext: float = -1.0
) -> void:
	backgroundFloor.position = floorPosition
	background.scroll_offset = scrollOffset
	if windowTimeUntilNext >= 0.0:
		_timeUntilNextWindow = windowTimeUntilNext

	for windowState: Dictionary in windowStates:
		var texturePath: String = windowState.get("texturePath", "")
		if texturePath.is_empty():
			push_warning("Could not restore background window without a texture path.")
			continue
		var texture := ResourceLoader.load(texturePath) as Texture2D
		if texture == null:
			push_warning("Could not restore background window texture: %s" % texturePath)
			continue

		var windowSprite := Sprite2D.new()
		windowSprite.texture = texture
		windowSprite.scale = windowState.get("scale", Vector2(1.5, 1.5))
		windowSprite.position = windowState["position"]
		windowLayer.add_child(windowSprite)
		_activeWindows.append(windowSprite)

func isMothAboveFloor(mothPosition: Vector2) -> bool:
	return mothPosition.y < backgroundFloor.global_position.y

func _physics_process(delta: float) -> void:
	if levelStarted or finishingLevel:
		
		## During the final sequence, gradually reduce the
		## background speed instead of stopping it instantly.
		if finishingLevel:
			backgroundSpeed = move_toward(
				backgroundSpeed,
				0.0,
				levelEndDeceleration * delta
			)
		
		var movement := delta * backgroundSpeed
		
		## Moving the background
		background.scroll_offset.y += movement
		backgroundFloor.position.y += movement
		_moveWindows(movement)

		if levelStarted and windowSpawningEnabled:
			_timeUntilNextWindow -= delta
			if _timeUntilNextWindow <= 0.0:
				_spawnWindow()
				_timeUntilNextWindow = randf_range(
					MIN_WINDOW_INTERVAL,
					MAX_WINDOW_INTERVAL
				)

func _spawnWindow() -> void:
	if windowTextures.is_empty():
		push_warning("BackgroundCanvas has no window textures configured.")
		return

	var texture: Texture2D = windowTextures.pick_random()
	var windowSprite := Sprite2D.new()
	windowSprite.texture = texture
	windowSprite.scale = Vector2(1.5, 1.5)
	var scaledHalfHeight: float = (
		texture.get_height()
		* absf(windowSprite.scale.y)
		/ 2.0
	)
	windowSprite.position = Vector2(
		get_viewport_rect().size.x / 2.0,
		-scaledHalfHeight - 1.0
	)
	windowLayer.add_child(windowSprite)
	_activeWindows.append(windowSprite)

func _moveWindows(movement: float) -> void:
	var viewportHeight: float = get_viewport_rect().size.y
	for index in range(_activeWindows.size() - 1, -1, -1):
		var windowSprite: Sprite2D = _activeWindows[index]
		windowSprite.position.y += movement

		var scaledHalfHeight: float = (
			windowSprite.texture.get_height()
			* absf(windowSprite.scale.y)
			/ 2.0
		)
		if windowSprite.position.y - scaledHalfHeight > viewportHeight:
			windowLayer.remove_child(windowSprite)
			windowSprite.queue_free()
			_activeWindows.remove_at(index)

## Animates the level completion
## Returns the animation Tween to be awaited on the Level scene
func animateLevelCompletion() -> Tween:
	
	finishingLevel = true
	levelStarted = false
	var windowTween := create_tween()
	windowTween.tween_property(windowLayer, "modulate:a", 0.0, 0.3)
	var ceilingTween := create_tween()
	
	ceilingTween.set_trans(Tween.TRANS_CUBIC)
	ceilingTween.set_ease(Tween.EASE_OUT)
	var viewportSize: Vector2 = get_viewport_rect().size
	var targetPosition := Vector2(viewportSize.x / 2.0, viewportSize.y / 4.5)
	
	ceilingTween.tween_property(
		backgroundCeiling,
		"global_position",
		targetPosition,
		levelEndAnimationDuration
	)
	return ceilingTween

func showLamp() -> void:
	if is_instance_valid(_lamp):
		return

	_lamp = LAMP_SCENE.instantiate()
	backgroundCeiling.add_child(_lamp)
	var lampSprite: AnimatedSprite2D = _lamp.get_node("AnimatedSprite2D")
	var lampFrame: Texture2D = lampSprite.sprite_frames.get_frame_texture("light_on", 0)
	_lamp.position.y = (
		lampFrame.get_height()
		* absf(_lamp.scale.y)
		* absf(lampSprite.scale.y)
		/ 2.0
		- get_viewport_rect().size.y / 4.5
	)

func turnLampOff() -> void:
	if not is_instance_valid(_lamp):
		return

	var lampSprite: AnimatedSprite2D = _lamp.get_node("AnimatedSprite2D")
	lampSprite.play("power_off")
	await lampSprite.animation_finished
