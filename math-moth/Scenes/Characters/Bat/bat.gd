extends Enemy

const ROAM_SPEED: float = 115.0
const CHARGE_SPEED: float = 240.0
const MIN_ATTACK_DELAY: int = 10
const MAX_ATTACK_DELAY: int = 16
const ATTACK_ROLL_INTERVAL: float = 1.0
const ATTACK_CHANCE: float = 0.5
const SCREEN_MARGIN: float = 8.0
const MIN_TARGET_DISTANCE: float = 100.0
const MOTH_ROAM_CLEARANCE: float = 100.0

@onready var attackTimer: Timer = $AttackTimer

var _enteredScreen: bool = false
var _roamTarget: Vector2
var _hasRoamTarget: bool = false
var _hasHitMoth: bool = false
var _attackRollsStarted: bool = false

func _ready() -> void:
	speed = ROAM_SPEED
	attackSpeed = CHARGE_SPEED
	super._ready()

func activateEntrySpeedBoost() -> void:
	pass

func _physics_process(delta: float) -> void:
	if _isDying:
		return
	if state == State.ATTACK:
		_attack_move()
		return

	var bounds: Rect2 = _get_roam_bounds()
	if not _enteredScreen:
		var entryTarget := Vector2(
			clampf(global_position.x, bounds.position.x, bounds.end.x),
			bounds.position.y
		)
		if global_position.distance_to(entryTarget) <= speed * delta:
			global_position = entryTarget
			_enteredScreen = true
			attackTimer.start(float(randi_range(MIN_ATTACK_DELAY, MAX_ATTACK_DELAY)))
		else:
			velocity = global_position.direction_to(entryTarget) * speed
			move_and_slide()
			return

	if not _hasRoamTarget or not bounds.has_point(_roamTarget) or global_position.distance_to(_roamTarget) <= speed * delta:
		_choose_roam_target(bounds)
	velocity = global_position.direction_to(_roamTarget) * speed
	move_and_slide()

func _get_roam_bounds() -> Rect2:
	var viewport: Viewport = get_viewport()
	var viewportRect: Rect2 = viewport.get_visible_rect()
	var inverseTransform: Transform2D = viewport.get_canvas_transform().affine_inverse()
	var topLeft: Vector2 = inverseTransform * viewportRect.position
	var bottomRight: Vector2 = inverseTransform * viewportRect.end
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var halfSize: Vector2 = texture.get_size() * sprite.scale.abs() * global_scale.abs() / 2.0
	var margin: Vector2 = halfSize + Vector2.ONE * SCREEN_MARGIN
	var center: Vector2 = (topLeft + bottomRight) / 2.0
	var halfBounds: Vector2 = ((bottomRight - topLeft) / 2.0 - margin).max(Vector2.ZERO)
	var bounds := Rect2(center - halfBounds, halfBounds * 2.0)
	var moth := _get_moth()
	if moth != null:
		var safeBottom: float = maxf(bounds.position.y, moth.global_position.y - MOTH_ROAM_CLEARANCE)
		bounds.size.y = minf(bounds.end.y, safeBottom) - bounds.position.y
	return bounds

func _choose_roam_target(bounds: Rect2) -> void:
	var bestTarget: Vector2 = bounds.get_center()
	var bestDistance: float = -1.0
	for attempt in range(8):
		var candidate := Vector2(
			randf_range(bounds.position.x, bounds.end.x),
			randf_range(bounds.position.y, bounds.end.y)
		)
		var distance: float = global_position.distance_to(candidate)
		if distance > bestDistance:
			bestDistance = distance
			bestTarget = candidate
		if distance >= MIN_TARGET_DISTANCE:
			break
	_roamTarget = bestTarget
	_hasRoamTarget = true

func _on_attack_timer_timeout() -> void:
	if _isDying or state == State.ATTACK:
		return
	if not _attackRollsStarted:
		_attackRollsStarted = true
		attackTimer.start(ATTACK_ROLL_INTERVAL)
		return
	if randf() >= ATTACK_CHANCE:
		attackTimer.start(ATTACK_ROLL_INTERVAL)
		return
	state = State.ATTACK
	var moth := _get_moth()
	if moth == null:
		push_error("Bat: Cannot attack because the Moth is missing.")
		return
	attackDirection = global_position.direction_to(moth.global_position)
	if attackDirection == Vector2.ZERO:
		attackDirection = Vector2.DOWN
	for body in $HitArea.get_overlapping_bodies():
		_on_hit_area_body_entered(body)

func _attack_move() -> void:
	if not _hasHitMoth:
		var moth := _get_moth()
		if moth == null:
			velocity = Vector2.ZERO
			return
		var direction: Vector2 = global_position.direction_to(moth.global_position)
		if direction != Vector2.ZERO:
			attackDirection = direction
	velocity = attackDirection * attackSpeed
	move_and_slide()

func _on_hit_area_body_entered(body: Node2D) -> void:
	if _isDying or state != State.ATTACK or _hasHitMoth or not body.is_in_group("Moth"):
		return
	_hasHitMoth = true
	_disable_hit_area()
	body.takeDamageFunction(self)

func getBatState() -> Dictionary:
	return {
		"enteredScreen": _enteredScreen,
		"roamTarget": _roamTarget,
		"hasRoamTarget": _hasRoamTarget,
		"attackTimeLeft": attackTimer.time_left,
		"attackRollsStarted": _attackRollsStarted,
		"hasHitMoth": _hasHitMoth
	}

func restoreBatState(savedState: Dictionary) -> void:
	_enteredScreen = savedState["enteredScreen"]
	_roamTarget = savedState["roamTarget"]
	_hasRoamTarget = savedState["hasRoamTarget"]
	_hasHitMoth = savedState["hasHitMoth"]
	_attackRollsStarted = savedState.get("attackRollsStarted", false)
	attackTimer.stop()
	if state == State.NORMAL and _enteredScreen:
		attackTimer.start(maxf(float(savedState["attackTimeLeft"]), 0.001))
	if _hasHitMoth:
		_disable_hit_area()

func destroy() -> void:
	if _isDying:
		return
	attackTimer.stop()
	super.destroy()

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	if state == State.ATTACK and _hasHitMoth:
		queue_free()
