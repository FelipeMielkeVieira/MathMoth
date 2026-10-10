class_name Enemy
extends CharacterBody2D

const enemyEquationComponent = preload("res://Scenes/Characters/Enemy/EnemyEquationComponent/EnemyEquationComponent.tscn")

enum State {
	NORMAL,
	ATTACK
}

var state: State = State.NORMAL
var attackDirection: Vector2
@export var speed: float = 30.0
@export var attackSpeed: float = 250.0

@export var horizontalSpeed: float = 40.0
@export var horizontalAcceleration: float = 30.0
@export var curveAmplitude: float = 45.0

@onready var sprite: AnimatedSprite2D = $Sprite2D

@export var _equationContent: int = 1
@export var _equationContentDifficulties: Array = []
var _equationComponent = null
var _equationState: Dictionary = {}
var _savedMovementCurve: Dictionary = {}
var _curveStartPosition: Vector2
var _curveDirection: float = 1.0
var _curveInitialized: bool = false

func setup(equationContent: int, equationContentDifficulties: Array, equationState: Dictionary = {}, movementCurve: Dictionary = {}) -> void:
	_equationContent = equationContent
	_equationContentDifficulties = equationContentDifficulties
	_equationState = equationState
	_savedMovementCurve = movementCurve

func initializeMovementCurve() -> void:
	if _savedMovementCurve.has("startPosition") and _savedMovementCurve.has("direction"):
		_curveStartPosition = _savedMovementCurve["startPosition"]
		_curveDirection = _savedMovementCurve["direction"]
	else:
		_curveStartPosition = global_position
		_curveDirection = -1.0 if randf() < 0.5 else 1.0
	_curveInitialized = true

func getMovementCurveState() -> Dictionary:
	return {
		"startPosition": _curveStartPosition,
		"direction": _curveDirection
	}

func _ready() -> void:
	_createEquation()

func _createEquation() -> void:
	_equationComponent = enemyEquationComponent.instantiate()
	_equationComponent.z_index = sprite.z_index + 1
	_equationComponent.setup(_equationContent, _equationContentDifficulties, _equationState)
	add_child(_equationComponent)

func returnEquationObject() -> Equation:
	if _equationComponent:
		return _equationComponent.equation
	return null

func _physics_process(delta: float) -> void:
	match state:
		State.NORMAL:
			_move(delta)
		
		State.ATTACK:
			_attack_move()

func _move(delta: float) -> void:
	if not _curveInitialized:
		initializeMovementCurve()

	var moth := get_tree().get_first_node_in_group("Moth")
	
	if moth == null:
		velocity = Vector2.DOWN * speed
		move_and_slide()
		return
	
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

func _attack_move() -> void:
	velocity = attackDirection * attackSpeed
	move_and_slide()

func destroy() -> void:
	queue_free()

func _on_hit_area_body_entered(body: Node2D) -> void:
	if state == State.ATTACK:
		return
	
	if body.is_in_group("Moth"):
		_start_attack(body)

func _start_attack(moth: Node2D) -> void:
	state = State.ATTACK
	
	attackDirection = (
		moth.global_position - global_position
	).normalized()
	sprite.rotation = attackDirection.angle() - PI / 2
	
	moth.takeDamageFunction()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
