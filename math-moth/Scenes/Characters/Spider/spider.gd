extends Enemy

enum AnimationState {IDLE, UPPERLEFT, UPPERRIGHT, UPPERBOTH}

const ANIMATION_STATES: Array[int] = [
	AnimationState.IDLE,
	AnimationState.UPPERLEFT,
	AnimationState.UPPERRIGHT,
	AnimationState.UPPERBOTH
]

const ANIMATION_CHANGE_INTERVAL_MIN: float = 0.7
const ANIMATION_CHANGE_INTERVAL_MAX: float = 1.5
const ATTACK_ALIGNMENT_TOLERANCE: float = 8.0
const ATTACK_TARGET_DISTANCE: float = 12.0

enum AttackPhase {APPROACH, ESCAPE, DEATH}

@onready var animatedSprite: AnimatedSprite2D = $Sprite2D

var spiderAnimationState: int = AnimationState.IDLE
var _animationTimeRemaining: float = 0.0
var _attackPhase: AttackPhase = AttackPhase.APPROACH
var _attackTarget: Node2D
var _deathAnimationSpeed: float = 100.0
var _spiderIsDying: bool = false
var _stopAnimationLoopAfterCurrent: bool = false

func _ready() -> void:
	speed = 25.0

	super._ready()
	animatedSprite.animation_finished.connect(_on_animation_finished)
	_set_animation_state(AnimationState.IDLE)
	_reset_animation_timer()

func _process(delta: float) -> void:
	if state != State.NORMAL or spiderAnimationState != AnimationState.IDLE:
		return

	_animationTimeRemaining -= delta
	if _animationTimeRemaining <= 0.0:
		var nextState: int = ANIMATION_STATES[randi_range(1, ANIMATION_STATES.size() - 1)]
		_set_animation_state(nextState)

func _on_animation_finished() -> void:
	if spiderAnimationState == AnimationState.IDLE:
		return
	_set_animation_state(AnimationState.IDLE)
	if _stopAnimationLoopAfterCurrent:
		set_process(false)
	else:
		_reset_animation_timer()

func stopAnimationLoopAfterCurrent() -> void:
	_stopAnimationLoopAfterCurrent = true

func stopAnimations() -> void:
	set_process(false)
	if spiderAnimationState != AnimationState.IDLE:
		_set_animation_state(AnimationState.IDLE)

func _move(_delta: float) -> void:
	## If death is enabled, the spider falls
	if _attackPhase == AttackPhase.DEATH:
		velocity = Vector2.DOWN * _deathAnimationSpeed
		move_and_slide()
		return
	
	var moth := _get_moth()
	if moth != null and absf(moth.global_position.y - global_position.y) <= ATTACK_ALIGNMENT_TOLERANCE:
		_start_attack(moth)
		return

	velocity = Vector2.DOWN * speed
	move_and_slide()

func _on_hit_area_body_entered(body: Node2D) -> void:
	if body.is_in_group("Moth"):
		_start_attack(body)

func _start_attack(moth: Node2D) -> void:
	if state == State.ATTACK or not moth.is_in_group("Moth"):
		return

	set_process(false)
	state = State.ATTACK
	_attackPhase = AttackPhase.APPROACH
	_attackTarget = moth
	attackDirection = (_attackTarget.global_position - global_position).normalized()
	if attackDirection == Vector2.ZERO:
		attackDirection = Vector2.DOWN
	animatedSprite.rotation = attackDirection.angle() - PI / 2.0

	var spiderWeb := get_node_or_null("SpiderWeb")
	if spiderWeb != null and spiderWeb.has_method("cut_and_fade"):
		spiderWeb.call("cut_and_fade")

func _attack_move() -> void:
	if _attackPhase == AttackPhase.APPROACH:
		var directionToTarget: Vector2 = Vector2.ZERO
		if is_instance_valid(_attackTarget):
			directionToTarget = _attackTarget.global_position - global_position
		if directionToTarget.length() <= ATTACK_TARGET_DISTANCE:
			if is_instance_valid(_attackTarget):
				_attackTarget.takeDamageFunction()
			_attackPhase = AttackPhase.ESCAPE
			animatedSprite.rotation = 0.0
			velocity = Vector2.DOWN * attackSpeed
		else:
			attackDirection = directionToTarget.normalized()
			velocity = attackDirection * attackSpeed
	else:
		velocity = Vector2.DOWN * attackSpeed
	move_and_slide()

func _set_animation_state(nextState: int) -> void:
	spiderAnimationState = nextState
	match spiderAnimationState:
		AnimationState.IDLE:
			animatedSprite.play("idle")
		AnimationState.UPPERLEFT:
			animatedSprite.play("upperLeftAnimation")
		AnimationState.UPPERRIGHT:
			animatedSprite.play("upperRightAnimation")
		AnimationState.UPPERBOTH:
			animatedSprite.play("upperBothAnimation")

func _reset_animation_timer() -> void:
	_animationTimeRemaining = randf_range(
		ANIMATION_CHANGE_INTERVAL_MIN,
		ANIMATION_CHANGE_INTERVAL_MAX
	)

func destroy() -> void:
	if _spiderIsDying:
		return
	_spiderIsDying = true
	set_process(false)

	var spiderWeb := get_node_or_null("SpiderWeb")
	if spiderWeb != null and spiderWeb.has_method("cut_and_fade"):
		spiderWeb.call("cut_and_fade")
	
	var hitArea: Area2D = get_node_or_null("HitArea") as Area2D
	if hitArea:
		hitArea.set_deferred("monitoring", false)
		hitArea.set_deferred("monitorable", false)
	
	state = State.NORMAL
	animatedSprite.play("idle")
	_attackPhase = AttackPhase.DEATH
	
	var deathSpeedTween := create_tween()
	deathSpeedTween.tween_property(
		self,
		"_deathAnimationSpeed",
		700,
		0.4
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	if _spiderIsDying:
		set_physics_process(false)
	queue_free()
