extends Node2D

@onready var background: Parallax2D = $Background
@onready var backgroundFloor: Sprite2D = $Floor
@onready var backgroundCeiling: Sprite2D = $Ceiling

## Position where the ceiling should stop at the end of the level
@onready var ceilingFinalPosition: Marker2D = $CeilingFinalPosition

## Initial speed of the background
@export var initialBackgroundSpeed: float = 15.0
## How quickly the background slows down when the level ends
@export var levelEndDeceleration: float = 4.0
## Time used for the final ceiling/moth animation
@export var levelEndAnimationDuration: float = 8.0
var backgroundSpeed: float = initialBackgroundSpeed

var levelStarted: bool = false
var finishingLevel: bool = false

func _ready() -> void:
	## Reset the background speed in case the level is restarted
	backgroundSpeed = initialBackgroundSpeed

func startLevel() -> void:
	levelStarted = true

func stopLevel() -> void:
	levelStarted = false
	finishingLevel = false

func getSaveState() -> Dictionary:
	return {
		"floorPosition": backgroundFloor.position,
		"scrollOffset": background.scroll_offset
	}

func restoreState(floorPosition: Vector2, scrollOffset: Vector2) -> void:
	backgroundFloor.position = floorPosition
	background.scroll_offset = scrollOffset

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

## Animates the level completion
## Returns the animation Tween to be awaited on the Level scene
func animateLevelCompletion() -> Tween:
	
	finishingLevel = true
	levelStarted = false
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
