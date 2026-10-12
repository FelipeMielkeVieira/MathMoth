extends Enemy

const SPAWN_ANIMATION_DURATION: float = 0.3

var _hasInitialTimerEnded: bool = false
var _spawnAnimationFinished: bool = false
var _hasEnteredScreenAfterSpawn: bool = false

func _ready() -> void:
	speed = 20.0
	visibleOnScreenNotifier.screen_entered.connect(_on_screen_entered)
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
	spawnTween.finished.connect(_on_spawn_animation_finished)

func _on_spawn_animation_finished() -> void:
	_spawnAnimationFinished = true
	_hasEnteredScreenAfterSpawn = visibleOnScreenNotifier.is_on_screen()

func _on_screen_entered() -> void:
	if _spawnAnimationFinished:
		_hasEnteredScreenAfterSpawn = true

func _physics_process(delta: float) -> void:
	if not _hasInitialTimerEnded: return
	super._physics_process(delta)

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	if not _hasEnteredScreenAfterSpawn:
		return
	super._on_visible_on_screen_notifier_2d_screen_exited()

func destroy() -> void:
	super.destroy()
