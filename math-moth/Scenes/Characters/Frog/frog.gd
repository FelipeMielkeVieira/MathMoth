extends Enemy

const ATTACK_RADIUS: float = 100.0
const ATTACK_JUMPS_REQUIRED: int = 2
const FIRST_ATTACK_JUMPS_REQUIRED: int = 3
const ADJUSTMENT_JUMP_SPEED: float = 120.0
const ADJUSTMENT_ANGLE_OFFSET: float = 0.45
const SCREEN_EDGE_MARGIN: float = 12.0
const NORMAL_JUMP_DURATION: float = 1.8
const NORMAL_JUMP_SPEED: float = 45.0
const NORMAL_JUMP_HORIZONTAL_SPEED: float = 30.0
const NORMAL_JUMP_HORIZONTAL_ACCELERATION: float = 37.5
const INITIAL_JUMP_DELAY: float = 1.0
const JUMP_COOLDOWN: float = 3.7

@onready var jumpTimer: Timer = $JumpTimer
@onready var jumpDurationTimer: Timer = $JumpDurationTimer
@onready var tongueOriginMarker: Marker2D = $Sprite2D/TongueOrigin
@onready var tongue: AnimatedSprite2D = $Tongue

var _isJumping: bool = false
var _isAdjustmentJump: bool = false
var _adjustmentJumpsRemaining: int = 0
var _completedJumps: int = 0
var _adjustmentStartAngle: float = 0.0
var _adjustmentTargetAngle: float = 0.0
var _adjustmentReturnAngle: float = 0.0
var _adjustmentPathRadius: float = ATTACK_RADIUS
var _currentJumpDuration: float = NORMAL_JUMP_DURATION
var _adjustmentSide: float = 1.0
var _hasAttacked: bool = false
var _adjustmentSequenceActive: bool = false
var _tongueCooldownRemaining: float = 0.0

func _ready() -> void:
	# Drawing input slows enemies globally, but should not change the Frog's jump distance.
	var speedMultiplier: float = movementSpeedMultiplier
	if speedMultiplier > 0.0:
		speed = NORMAL_JUMP_SPEED / speedMultiplier
		horizontalSpeed = NORMAL_JUMP_HORIZONTAL_SPEED / speedMultiplier
		horizontalAcceleration = NORMAL_JUMP_HORIZONTAL_ACCELERATION / speedMultiplier
	else:
		speed = NORMAL_JUMP_SPEED
		horizontalSpeed = NORMAL_JUMP_HORIZONTAL_SPEED
		horizontalAcceleration = NORMAL_JUMP_HORIZONTAL_ACCELERATION
	curveAmplitude = 12.0
	super._ready()
	var equationComponent: Control = _equationComponent as Control
	equationComponent.position = sprite.position
	equationComponent.position.y = equationComponent.position.y + 5
	equationComponent.set_process(false)
	var equationLabel: Label = equationComponent.get_node("EquationLabel") as Label
	equationLabel.position = -equationLabel.size / 2.0
	_hasAttacked = false
	_adjustmentSequenceActive = false
	_adjustmentJumpsRemaining = 0
	_completedJumps = 0
	_tongueCooldownRemaining = 0.0
	tongue.hide()
	jumpDurationTimer.timeout.connect(_stopJump)
	jumpTimer.wait_time = INITIAL_JUMP_DELAY
	jumpTimer.start()

func _physics_process(delta: float) -> void:
	if _isDying:
		return
	if state != State.NORMAL:
		return
	_tongueCooldownRemaining = maxf(_tongueCooldownRemaining - delta, 0.0)

	if _isJumping:
		if _isAdjustmentJump:
			_move_to_adjustment_target(delta)
		else:
			_move(delta)
		_update_jump_animation()
	else:
		_constrain_outside_attack_radius(global_position)
	_try_tongue_attack()

func _startJump() -> void:
	if _isJumping or _isDying:
		return

	_isJumping = true
	_isAdjustmentJump = false
	if _adjustmentSequenceActive and _adjustmentJumpsRemaining > 0:
		_isAdjustmentJump = true
	var moth := _get_moth()
	var jumpDuration: float = NORMAL_JUMP_DURATION
	if _isAdjustmentJump:
		if moth != null:
			var radialOffset: Vector2 = global_position - moth.global_position
			_adjustmentPathRadius = maxf(radialOffset.length(), ATTACK_RADIUS)
			_adjustmentStartAngle = radialOffset.angle()
			if _adjustmentJumpsRemaining == ATTACK_JUMPS_REQUIRED:
				var candidateAngle: float = (
					_adjustmentStartAngle + _adjustmentSide * ADJUSTMENT_ANGLE_OFFSET
				)
				var alternateAngle: float = (
					_adjustmentStartAngle - _adjustmentSide * ADJUSTMENT_ANGLE_OFFSET
				)
				var candidateY: float = (
					moth.global_position.y + sin(candidateAngle) * _adjustmentPathRadius
				)
				var alternateY: float = (
					moth.global_position.y + sin(alternateAngle) * _adjustmentPathRadius
				)
				_adjustmentTargetAngle = candidateAngle if candidateY <= alternateY else alternateAngle
			else:
				_adjustmentTargetAngle = _adjustmentReturnAngle
			var angularDistance: float = absf(
				wrapf(_adjustmentTargetAngle - _adjustmentStartAngle, -PI, PI)
			)
			jumpDuration = maxf(
				NORMAL_JUMP_DURATION,
				angularDistance * _adjustmentPathRadius / ADJUSTMENT_JUMP_SPEED + 0.1
			)
			var turnDirection: float = signf(
				wrapf(_adjustmentTargetAngle - _adjustmentStartAngle, -PI, PI)
			)
			var tangent: Vector2 = Vector2(
				-sin(_adjustmentStartAngle),
				cos(_adjustmentStartAngle)
			) * turnDirection
			_face_direction(tangent)

	if not _isAdjustmentJump and moth != null:
		attackDirection = (moth.global_position - global_position).normalized()
		_face_direction(attackDirection)
	_currentJumpDuration = jumpDuration
	sprite.play("jump_start")
	jumpDurationTimer.start(jumpDuration)

func _stopJump() -> void:
	if _isDying or not _isJumping:
		return

	_isJumping = false
	sprite.play("idle")
	if _isAdjustmentJump:
		_adjustmentJumpsRemaining -= 1
		if _adjustmentJumpsRemaining == 0:
			_adjustmentSequenceActive = false
	elif not _hasAttacked:
		_completedJumps += 1
	_isAdjustmentJump = false
	jumpTimer.wait_time = JUMP_COOLDOWN
	jumpTimer.start()
	_try_tongue_attack()

func _move(delta: float) -> void:
	var previousPosition: Vector2 = global_position
	super._move(delta)
	_constrain_outside_attack_radius(previousPosition)

func _move_to_adjustment_target(delta: float) -> void:
	var moth := _get_moth()
	if moth == null:
		return

	var jumpProgress: float = 1.0 - jumpDurationTimer.time_left / _currentJumpDuration
	var angle: float = lerp_angle(
		_adjustmentStartAngle,
		_adjustmentTargetAngle,
		clampf(jumpProgress, 0.0, 1.0)
	)
	var nextPosition: Vector2 = (
		moth.global_position + Vector2.RIGHT.rotated(angle) * _adjustmentPathRadius
	)
	velocity = (nextPosition - global_position) / maxf(delta, 0.001)
	global_position = nextPosition
	_keep_above_screen_bottom()

func _constrain_outside_attack_radius(previousPosition: Vector2) -> void:
	_keep_above_screen_bottom()

	var moth := _get_moth()
	if moth == null:
		return

	var directionFromMoth: Vector2 = global_position - moth.global_position
	if directionFromMoth.length() >= ATTACK_RADIUS:
		return

	var startOffset: Vector2 = previousPosition - moth.global_position
	var movement: Vector2 = global_position - previousPosition
	var intersectionOffset: Vector2 = Vector2.ZERO
	if startOffset.length() >= ATTACK_RADIUS and movement.length_squared() > 0.0:
		var a: float = movement.length_squared()
		var quadraticB: float = 2.0 * startOffset.dot(movement)
		var quadraticC: float = startOffset.length_squared() - ATTACK_RADIUS * ATTACK_RADIUS
		var discriminant: float = quadraticB * quadraticB - 4.0 * a * quadraticC
		if discriminant >= 0.0:
			var t: float = (-quadraticB - sqrt(discriminant)) / (2.0 * a)
			if t >= 0.0 and t <= 1.0:
				intersectionOffset = startOffset + movement * t

	if intersectionOffset == Vector2.ZERO:
		if directionFromMoth == Vector2.ZERO:
			directionFromMoth = Vector2.UP
		else:
			directionFromMoth = directionFromMoth.normalized()
		intersectionOffset = directionFromMoth * ATTACK_RADIUS
	else:
		intersectionOffset = intersectionOffset.normalized() * ATTACK_RADIUS

	var maximumY: float = (
		_get_world_viewport_rect().end.y
		- SCREEN_EDGE_MARGIN
		- _get_sprite_size().y / 2.0
	)
	if moth.global_position.y + intersectionOffset.y > maximumY:
		var maxDirectionY: float = clampf(
			(maximumY - moth.global_position.y) / ATTACK_RADIUS,
			-1.0,
			1.0
		)
		var directionY: float = minf(intersectionOffset.y / ATTACK_RADIUS, maxDirectionY)
		var directionX: float = sqrt(maxf(1.0 - directionY * directionY, 0.0))
		intersectionOffset = Vector2(
			directionX if directionFromMoth.x >= 0.0 else -directionX,
			directionY
		) * ATTACK_RADIUS

	global_position = moth.global_position + intersectionOffset
	var directionFromMothNormalized: Vector2 = intersectionOffset.normalized()
	var inwardVelocity: float = velocity.dot(directionFromMothNormalized)
	if inwardVelocity < 0.0:
		velocity -= directionFromMothNormalized * inwardVelocity
	_keep_above_screen_bottom()

func _keep_above_screen_bottom() -> void:
	var maximumY: float = (
		_get_world_viewport_rect().end.y
		- SCREEN_EDGE_MARGIN
		- _get_sprite_size().y / 2.0
	)
	if global_position.y > maximumY:
		global_position.y = maximumY
		if velocity.y > 0.0:
			velocity.y = 0.0

func _get_world_viewport_rect() -> Rect2:
	var viewportRect: Rect2 = get_viewport().get_visible_rect()
	var inverseCanvasTransform: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var topLeft: Vector2 = inverseCanvasTransform * viewportRect.position
	var bottomRight: Vector2 = inverseCanvasTransform * viewportRect.end
	return Rect2(topLeft, bottomRight - topLeft)

func _get_sprite_size() -> Vector2:
	var spriteTexture: Texture2D = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)
	return spriteTexture.get_size() * sprite.scale.abs()

func _try_tongue_attack() -> void:
	if (
		_isDying
		or _adjustmentSequenceActive
		or _adjustmentJumpsRemaining > 0
		or _completedJumps < FIRST_ATTACK_JUMPS_REQUIRED
		or _tongueCooldownRemaining > 0.0
	):
		return

	var moth := _get_moth()
	if moth == null or global_position.distance_to(moth.global_position) > ATTACK_RADIUS + 2.0:
		return

	if _isJumping:
		_isJumping = false
		_isAdjustmentJump = false
		jumpDurationTimer.stop()
		jumpTimer.wait_time = JUMP_COOLDOWN
		jumpTimer.start()
		sprite.play("idle")

	var tongueDirection: Vector2 = (moth.global_position - global_position).normalized()
	if tongueDirection == Vector2.ZERO:
		tongueDirection = Vector2.UP
	_face_direction(tongueDirection)
	_adjustmentReturnAngle = (global_position - moth.global_position).angle()
	_adjustmentPathRadius = maxf(
		global_position.distance_to(moth.global_position),
		ATTACK_RADIUS
	)
	_adjustmentSide = -1.0 if randf() < 0.5 else 1.0
	moth.call("takeDamageFunction")
	_hasAttacked = true
	_adjustmentSequenceActive = true
	_adjustmentJumpsRemaining = ATTACK_JUMPS_REQUIRED
	_tongueCooldownRemaining = JUMP_COOLDOWN
	_show_tongue(moth)

func _update_jump_animation() -> void:
	if sprite.animation == "jump_end":
		return

	if (
		jumpDurationTimer.time_left
		<= _get_animation_duration("jump_end") + get_physics_process_delta_time()
	):
		sprite.play("jump_end")

func _get_animation_duration(animationName: StringName) -> float:
	var spriteFrames: SpriteFrames = sprite.sprite_frames
	var animationSpeed: float = spriteFrames.get_animation_speed(animationName)
	if animationSpeed <= 0.0:
		return 0.0

	var duration: float = 0.0
	for frameIndex in spriteFrames.get_frame_count(animationName):
		duration += spriteFrames.get_frame_duration(animationName, frameIndex) / animationSpeed
	return duration

func _on_sprite_animation_finished() -> void:
	if _isJumping and sprite.animation == "jump_start":
		sprite.play("jumping")

func _show_tongue(moth: Node2D) -> void:
	var target: Vector2 = to_local(moth.global_position)
	var tongueOrigin: Vector2 = to_local(tongueOriginMarker.global_position)
	var tongueDirection: Vector2 = (target - tongueOrigin).normalized()
	if tongueDirection == Vector2.ZERO:
		tongueDirection = Vector2.UP
	var tongueLength: float = maxf(tongueOrigin.distance_to(target), 1.0)
	var tongueTexture: Texture2D = tongue.sprite_frames.get_frame_texture("tongue", 0)
	tongue.position = tongueOrigin + tongueDirection * (tongueLength / 2.0)
	tongue.rotation = tongueDirection.angle() + PI / 2.0
	tongue.scale = Vector2(1.0, tongueLength / tongueTexture.get_height())
	tongue.play("tongue")
	tongue.show()

func _on_tongue_animation_finished() -> void:
	tongue.hide()

func _face_direction(direction: Vector2) -> void:
	sprite.rotation = direction.angle() + PI / 2.0

func _start_attack(_targetMoth: Node2D) -> void:
	pass

func destroy() -> void:
	if _isDying:
		return
	if is_instance_valid(jumpTimer):
		jumpTimer.stop()
	if is_instance_valid(jumpDurationTimer):
		jumpDurationTimer.stop()
	if is_instance_valid(tongue):
		tongue.hide()
	_isJumping = false
	_adjustmentSequenceActive = false
	super.destroy()

func _on_jump_timer_timeout() -> void:
	_startJump()
