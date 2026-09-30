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
	var ceilingTween := create_tween()
	
	ceilingTween.set_trans(Tween.TRANS_QUAD)
	ceilingTween.set_ease(Tween.EASE_IN_OUT)
	
	ceilingTween.tween_property(
		backgroundCeiling,
		"global_position",
		ceilingFinalPosition.global_position,
		levelEndAnimationDuration
	)
	return ceilingTween
