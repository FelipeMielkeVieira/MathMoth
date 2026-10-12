extends Enemy

const SPAWN_ANIMATION_DURATION: float = 0.3

var _hasInitialTimerEnded: bool = false

func _ready() -> void:
	speed = 20.0
	super._ready()
	
	get_tree().create_timer(1).timeout.connect(_startMoving)

func _startMoving() -> void:
	_hasInitialTimerEnded = true

func animateSpawn(targetPosition: Vector2) -> void:
	var spawnTween: Tween = create_tween()
	spawnTween.tween_property(
		self,
		"global_position",
		targetPosition,
		SPAWN_ANIMATION_DURATION
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	if not _hasInitialTimerEnded: return
	super._physics_process(delta)

func destroy() -> void:
	queue_free()
