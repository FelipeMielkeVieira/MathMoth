class_name Enemy
extends CharacterBody2D

signal death_started(enemy: Enemy)
signal defeated(enemy: Enemy)

const enemyEquationComponent = preload("res://Scenes/Characters/Enemy/EnemyEquationComponent/EnemyEquationComponent.tscn")
const DEATH_RISE_DISTANCE: float = 55.0
const DEATH_RISE_DURATION: float = 0.25
const DEATH_FALL_DURATION: float = 0.9
const DEATH_ZOOM_DURATION: float = 0.15
const DEATH_ZOOM_SCALE: float = 1.2
const DEATH_SPIN_ROTATIONS: float = 1.5
const ENTRY_SPEED_MULTIPLIER: float = 2.5

enum State {
	NORMAL,
	ATTACK
}

var state: State = State.NORMAL
var attackDirection: Vector2
@export var speed: float = 30.0
@export var attackSpeed: float = 250.0
var movementSpeedMultiplier: float = 1.0

## Used for the curving mechanic
@export var horizontalSpeed: float = 40.0
@export var horizontalAcceleration: float = 30.0
@export var curveAmplitude: float = 45.0

@onready var sprite: AnimatedSprite2D = $Sprite2D

@export var _equationContent: int = 1
@export var _equationContentDifficulties: Array = []
var _equationComponent = null
@onready var visibleOnScreenNotifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D
## An already saved/instantiated Equation component
var _equationState: Dictionary = {}
var _equationOperator: String = ""
## An already saved/instantiated Movement curve
var _savedMovementCurve: Dictionary = {}
var _curveStartPosition: Vector2
var _curveDirection: float = 1.0
var _curveInitialized: bool = false
var _isDying: bool = false
var _hasAttackedMoth: bool = false
var _moth: Node2D
var _entrySpeedBoostActive: bool = false
var _normalSpeed: float = 0.0
var _excludedEquationTexts: Array[String] = []

## Assigning the global variables before the enemy is created
func setup(equationContent: int, equationContentDifficulties: Array, equationState: Dictionary = {}, movementCurve: Dictionary = {}, equationOperator: String = "") -> void:
	_equationContent = equationContent
	_equationContentDifficulties = equationContentDifficulties
	## Equation and Movement curve states are only used when returning to a saved Level instance
	_equationState = equationState
	_savedMovementCurve = movementCurve
	_equationOperator = equationOperator

func _ready() -> void:
	add_to_group("Enemies")
	speed *= movementSpeedMultiplier
	attackSpeed *= movementSpeedMultiplier
	horizontalSpeed *= movementSpeedMultiplier
	horizontalAcceleration *= movementSpeedMultiplier
	_normalSpeed = speed
	visibleOnScreenNotifier.screen_entered.connect(_on_entry_screen_entered)
	_createEquation()

func _get_moth() -> Node2D:
	if not is_instance_valid(_moth):
		_moth = get_tree().get_first_node_in_group("Moth") as Node2D
	return _moth

func _physics_process(delta: float) -> void:
	if _isDying:
		return

	match state:
		## When on default state, moves through the Curve
		State.NORMAL:
			_move(delta)
		
		## When on Attack State, moves directly to the Moth
		State.ATTACK:
			_attack_move()

#region Equation Methods

## Creates the Equation component of the Enemy
func _createEquation() -> void:
	_equationComponent = enemyEquationComponent.instantiate()
	_equationComponent.z_index = sprite.z_index + 1
	var equationDifficulties: Array = _equationContentDifficulties
	if not equationDifficulties.is_empty():
		equationDifficulties = [equationDifficulties.pick_random()]
	_equationComponent.setup(
		_equationContent,
		equationDifficulties,
		_equationState,
		_excludedEquationTexts,
		_equationOperator
	)
	add_child(_equationComponent)

func returnEquationObject() -> Equation:
	if _equationComponent:
		return _equationComponent.equation
	return null

func canReceiveEquationHit() -> bool:
	return not _isDying and not _hasAttackedMoth

func receiveEquationHit() -> void:
	if canReceiveEquationHit():
		destroy()

func replaceEquation(excludedEquationText: String = "") -> void:
	if is_instance_valid(_equationComponent):
		remove_child(_equationComponent)
		_equationComponent.queue_free()
	_equationComponent = null
	_equationState.clear()
	_excludedEquationTexts.clear()
	if not excludedEquationText.is_empty():
		_excludedEquationTexts.append(excludedEquationText)
	_createEquation()

func isVisibleOnScreen() -> bool:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return false

	var viewportRect: Rect2 = viewport.get_visible_rect()
	var inverseCanvasTransform: Transform2D = viewport.get_canvas_transform().affine_inverse()
	var topLeft: Vector2 = inverseCanvasTransform * viewportRect.position
	var bottomRight: Vector2 = inverseCanvasTransform * viewportRect.end
	var worldViewportRect: Rect2 = Rect2(topLeft, bottomRight - topLeft)

	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)
	if texture == null:
		return false

	var spriteSize: Vector2 = texture.get_size() * sprite.scale.abs()
	spriteSize *= global_scale.abs()
	var spriteRect: Rect2 = Rect2(
		sprite.global_position - spriteSize / 2.0,
		spriteSize
	)
	return worldViewportRect.intersects(spriteRect)

func activateEntrySpeedBoost() -> void:
	if _entrySpeedBoostActive or _isDying:
		return
	_entrySpeedBoostActive = true
	speed = _normalSpeed * ENTRY_SPEED_MULTIPLIER

func _on_entry_screen_entered() -> void:
	if not _entrySpeedBoostActive:
		return
	speed = _normalSpeed
	_entrySpeedBoostActive = false

#endregion

#region Movement

## Initializes the curve movement for the current Enemy.
## Called on move() function on the very first process iteration
func initializeMovementCurve() -> void:
	## Saved Movement Curve from a previously instantiated Level
	if _savedMovementCurve.has("startPosition") and _savedMovementCurve.has("direction"):
		_curveStartPosition = _savedMovementCurve["startPosition"]
		_curveDirection = _savedMovementCurve["direction"]
	## Initializing new curve
	else:
		_curveStartPosition = global_position
		_curveDirection = -1.0 if randf() < 0.5 else 1.0
	_curveInitialized = true

## Returns the current Movement curve to be saved
func getMovementCurveState() -> Dictionary:
	return {
		"startPosition": _curveStartPosition,
		"direction": _curveDirection
	}

func _move(delta: float) -> void:
	if not _curveInitialized:
		initializeMovementCurve()

	var moth := _get_moth()
	
	if moth == null:
		velocity = Vector2.DOWN * speed
		move_and_slide()
		return
	
	## Variables for Movement Curve
	var verticalDistance: float = maxf(moth.global_position.y - _curveStartPosition.y, 1.0)
	var progress: float = clampf((global_position.y - _curveStartPosition.y) / verticalDistance, 0.0, 1.0)
	var curveOffset: float = sin(progress * PI) * curveAmplitude * _curveDirection
	var targetX: float = lerpf(_curveStartPosition.x, moth.global_position.x, progress) + curveOffset
	var targetHorizontalSpeed: float = clampf((targetX - global_position.x) * 2.0, -horizontalSpeed, horizontalSpeed)
	
	velocity.x = move_toward(
		velocity.x,
		targetHorizontalSpeed,
		horizontalAcceleration * delta
	)
	
	velocity.y = speed
	
	move_and_slide()

#endregion

#region Attack Methods

## Moves directly to the target (Moth) during the Attack State
func _attack_move() -> void:
	velocity = attackDirection * attackSpeed
	move_and_slide()

## Called whenever the Moth enters its HitArea collision, triggering an Attack
func _on_hit_area_body_entered(body: Node2D) -> void:
	if _isDying or state == State.ATTACK:
		return
	
	if body.is_in_group("Moth"):
		_start_attack(body)

## Starts the Attack state in the Moth's direction
func _start_attack(moth: Node2D) -> void:
	if _isDying or state == State.ATTACK:
		return

	state = State.ATTACK
	
	attackDirection = (
		moth.global_position - global_position
	).normalized()
	sprite.rotation = attackDirection.angle() - PI / 2 + _getAttackSpriteRotationOffset()
	
	moth.takeDamageFunction(self)

func _disable_hit_area() -> void:
	var hitArea := get_node_or_null("HitArea") as Area2D
	if hitArea != null:
		hitArea.set_deferred("monitoring", false)
		hitArea.set_deferred("monitorable", false)

func _getAttackSpriteRotationOffset() -> float:
	return 0.0

#endregion

## Called when the enemy is destroyed by the Moth
func destroy() -> void:
	if _isDying:
		return
	_isDying = true
	defeated.emit(self)
	death_started.emit(self)
	velocity = Vector2.ZERO
	_disable_hit_area()

	if is_instance_valid(_equationComponent):
		remove_child(_equationComponent)
		_equationComponent.queue_free()
		_equationComponent = null

	var startPosition: Vector2 = global_position
	var horizontalDirection: float = -1.0 if randf() < 0.5 else 1.0
	var risePosition: Vector2 = startPosition + Vector2(horizontalDirection * 25.0, -DEATH_RISE_DISTANCE)
	var fallPosition: Vector2 = startPosition + Vector2(
		horizontalDirection * 90.0,
		get_viewport_rect().size.y + 100.0
	)

	var deathTween := create_tween()
	deathTween.tween_property(
		self,
		"global_position",
		risePosition,
		DEATH_RISE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	deathTween.tween_property(
		self,
		"global_position",
		fallPosition,
		DEATH_FALL_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	deathTween.tween_callback(queue_free)

	var spinTween := create_tween()
	spinTween.tween_property(
		sprite,
		"rotation",
		sprite.rotation + TAU * DEATH_SPIN_ROTATIONS,
		DEATH_RISE_DURATION + DEATH_FALL_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	var zoomTween := create_tween()
	zoomTween.tween_property(
		sprite,
		"scale",
		sprite.scale * DEATH_ZOOM_SCALE,
		DEATH_ZOOM_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Called to destroy the Enemy if the current Scene leaves the camera (after an Attack)
func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
