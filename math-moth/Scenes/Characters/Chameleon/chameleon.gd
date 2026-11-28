extends Enemy

const VISIBLE_DURATION_MIN: float = 3.4
const VISIBLE_DURATION_MAX: float = 5.0
const FADE_DURATION: float = 0.6
const HIDDEN_MOVE_DURATION: float = 2.0
const HORIZONTAL_MOVE_RANGE: float = 72.0
const DOWNWARD_MOVE_MIN: float = 34.0
const DOWNWARD_MOVE_MAX: float = 48.0
const TONGUE_ATTACK_RANGE: float = 70.0
const HIDDEN_MOVE_TOWARDS_MOTH_RATIO: float = 0.32

enum CloakPhase {
	VISIBLE,
	FADING_OUT,
	MOVING_HIDDEN,
	FADING_IN
}

var _cloakPhase: CloakPhase = CloakPhase.VISIBLE
var _visibleTimeRemaining: float = VISIBLE_DURATION_MIN
var _cloakTween: Tween
var _hasEnteredScreen: bool = false
var _tongueAttackActive: bool = false
@onready var tongueOriginMarker: Marker2D = $Sprite2D/TongueOrigin
@onready var tongue: AnimatedSprite2D = $Tongue

func _ready() -> void:
	speed = 0.0
	super._ready()
	_visibleTimeRemaining = randf_range(VISIBLE_DURATION_MIN, VISIBLE_DURATION_MAX)
	visibleOnScreenNotifier.screen_entered.connect(_on_screen_entered)
	tongue.animation_finished.connect(_on_tongue_animation_finished)
	tongue.hide()
	var equationComponent: Control = _equationComponent as Control
	if equationComponent != null:
		equationComponent.position = sprite.position + Vector2(-20.0, -30.0)

func _physics_process(delta: float) -> void:
	if _isDying:
		return
	if state == State.ATTACK:
		super._physics_process(delta)
		return
	var moth := _get_moth()
	if (
		_cloakPhase == CloakPhase.VISIBLE
		and moth != null
		and global_position.distance_to(moth.global_position) <= TONGUE_ATTACK_RANGE
	):
		_start_tongue_attack(moth)
		return
	if _cloakPhase != CloakPhase.VISIBLE:
		return

	_visibleTimeRemaining -= delta
	if _visibleTimeRemaining <= 0.0:
		_begin_disappearance()

func _begin_disappearance() -> void:
	if _isDying:
		return

	_cloakPhase = CloakPhase.FADING_OUT
	_set_hit_area_enabled(false)
	_cloakTween = create_tween()
	_cloakTween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	_cloakTween.tween_callback(_move_while_hidden)

func _move_while_hidden() -> void:
	if _isDying:
		return

	_cloakPhase = CloakPhase.MOVING_HIDDEN
	var worldViewportRect: Rect2 = _get_world_viewport_rect()
	var frameTexture: Texture2D = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)
	var halfSpriteWidth: float = (
		frameTexture.get_width() * absf(sprite.scale.x * global_scale.x) / 2.0
	)
	var targetX: float = clampf(
		global_position.x + randf_range(-HORIZONTAL_MOVE_RANGE, HORIZONTAL_MOVE_RANGE),
		worldViewportRect.position.x + halfSpriteWidth,
		worldViewportRect.end.x - halfSpriteWidth
	)
	var targetPosition := Vector2(targetX, global_position.y)
	var moth := _get_moth()
	if moth != null:
		targetPosition = (
			global_position.lerp(moth.global_position, HIDDEN_MOVE_TOWARDS_MOTH_RATIO)
			+ Vector2(randf_range(-HORIZONTAL_MOVE_RANGE * 0.25, HORIZONTAL_MOVE_RANGE * 0.25), 0.0)
		)
	else:
		targetPosition = Vector2(
			targetX,
			global_position.y + randf_range(DOWNWARD_MOVE_MIN, DOWNWARD_MOVE_MAX)
		)

	targetPosition.x = clampf(
		targetPosition.x,
		worldViewportRect.position.x + halfSpriteWidth,
		worldViewportRect.end.x - halfSpriteWidth
	)
	var halfSpriteHeight: float = (
		frameTexture.get_height() * absf(sprite.scale.y * global_scale.y) / 2.0
	)
	targetPosition.y = clampf(
		targetPosition.y,
		worldViewportRect.position.y + halfSpriteHeight,
		worldViewportRect.end.y - halfSpriteHeight
	)

	_cloakTween = create_tween()
	_cloakTween.tween_property(
		self,
		"global_position",
		targetPosition,
		HIDDEN_MOVE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cloakTween.tween_callback(_begin_reappearance)

func _begin_reappearance() -> void:
	if _isDying:
		return

	_cloakPhase = CloakPhase.FADING_IN
	_cloakTween = create_tween()
	_cloakTween.tween_property(self, "modulate:a", 1.0, FADE_DURATION)
	_cloakTween.tween_callback(_finish_reappearance)

func _finish_reappearance() -> void:
	if _isDying:
		return

	_cloakPhase = CloakPhase.VISIBLE
	_visibleTimeRemaining = randf_range(VISIBLE_DURATION_MIN, VISIBLE_DURATION_MAX)
	_set_hit_area_enabled(true)

func _get_world_viewport_rect() -> Rect2:
	var viewport: Viewport = get_viewport()
	var viewportRect: Rect2 = viewport.get_visible_rect()
	var inverseCanvasTransform: Transform2D = viewport.get_canvas_transform().affine_inverse()
	var topLeft: Vector2 = inverseCanvasTransform * viewportRect.position
	var bottomRight: Vector2 = inverseCanvasTransform * viewportRect.end
	return Rect2(topLeft, bottomRight - topLeft)

func _set_hit_area_enabled(enabled: bool) -> void:
	var hitArea: Area2D = get_node_or_null("HitArea") as Area2D
	if hitArea == null:
		return
	hitArea.set_deferred("monitoring", enabled)
	hitArea.set_deferred("monitorable", enabled)

func isVisibleOnScreen() -> bool:
	return _cloakPhase != CloakPhase.MOVING_HIDDEN and super.isVisibleOnScreen()

func _start_attack(moth: Node2D) -> void:
	if _isDying or state == State.ATTACK:
		return
	_start_tongue_attack(moth)

func _start_tongue_attack(moth: Node2D) -> void:
	if _isDying or _tongueAttackActive or state == State.ATTACK:
		return

	_tongueAttackActive = true
	_cancel_cloak_tween()
	_cloakPhase = CloakPhase.VISIBLE
	modulate = Color.WHITE
	_set_hit_area_enabled(false)
	state = State.ATTACK
	_disable_hit_area()
	_isDying = true

	sprite.rotation = 0.0
	sprite.scale.x = -1.0 if moth.global_position.x < global_position.x else 1.0

	moth.takeDamageFunction(self)
	_show_tongue(moth)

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
	var fadeTween := create_tween()
	fadeTween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	fadeTween.tween_callback(_finish_tongue_attack)

func _finish_tongue_attack() -> void:
	death_started.emit(self)
	queue_free()

func _on_screen_entered() -> void:
	_hasEnteredScreen = true

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	if _isDying or not _hasEnteredScreen:
		return
	var viewportRect: Rect2 = _get_world_viewport_rect()
	var frameTexture: Texture2D = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)
	if frameTexture == null:
		return
	var halfSpriteHeight: float = (
		frameTexture.get_height() * absf(sprite.scale.y * global_scale.y) / 2.0
	)
	if global_position.y - halfSpriteHeight > viewportRect.end.y:
		queue_free()

func destroy() -> void:
	if _isDying:
		return
	_cancel_cloak_tween()
	modulate = Color.WHITE
	_disable_hit_area()
	super.destroy()

func _cancel_cloak_tween() -> void:
	if is_instance_valid(_cloakTween):
		_cloakTween.kill()
		_cloakTween = null
