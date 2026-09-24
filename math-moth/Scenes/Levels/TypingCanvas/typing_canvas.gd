extends Node2D

@onready var background: Parallax2D = $Background

## Initial speed of the background
@export var initialBackgroundSpeed: float = 15.0
## How quickly the background slows down when the level ends
@export var levelEndDeceleration: float = 4.0
## Time used for the final ceiling/moth animation
@export var levelEndAnimationDuration: float = 8.0
var backgroundSpeed: float = initialBackgroundSpeed

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func _physics_process(delta: float) -> void:
	if get_parent().get_parent().levelStarted or get_parent().get_parent().finishingLevel:
		
		## During the final sequence, gradually reduce the
		## background speed instead of stopping it instantly.
		if get_parent().get_parent().finishingLevel:
			backgroundSpeed = move_toward(
				backgroundSpeed,
				0.0,
				levelEndDeceleration * delta
			)
		
		var movement := delta * backgroundSpeed
		
		background.scroll_offset.y += movement
		#backgroundFloor.position.y += movement
