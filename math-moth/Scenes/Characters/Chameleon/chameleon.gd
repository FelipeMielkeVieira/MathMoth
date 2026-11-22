extends Enemy

const VISIBLE_DURATION_MIN: float = 2.0
const VISIBLE_DURATION_MAX: float = 3.0
const FADE_DURATION: float = 0.3
const HIDDEN_MOVE_DURATION: float = 0.45
const HORIZONTAL_MOVE_RANGE: float = 42.0
const DOWNWARD_MOVE_MIN: float = 34.0
const DOWNWARD_MOVE_MAX: float = 48.0

enum CloakPhase {
	VISIBLE,
	FADING_OUT,
	MOVING_HIDDEN,
	FADING_IN
}

var _cloakPhase: CloakPhase = CloakPhase.VISIBLE
var _visibleTimeRemaining: float = VISIBLE_DURATION_MIN
var _cloakTween: Tween

func _ready() -> void:
	speed = 0.0
	super._ready()
	_visibleTimeRemaining = randf_range(VISIBLE_DURATION_MIN, VISIBLE_DURATION_MAX)

func _physics_process(delta: float) -> void:
	if _isDying:
		return
	if state == State.ATTACK:
		super._physics_process(delta)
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
	var targetPosition := Vector2(
		targetX,
		global_position.y + randf_range(DOWNWARD_MOVE_MIN, DOWNWARD_MOVE_MAX)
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
	if _cloakPhase == CloakPhase.MOVING_HIDDEN:
		return
	_cancel_cloak_tween()
	_cloakPhase = CloakPhase.VISIBLE
	modulate = Color.WHITE
	_set_hit_area_enabled(true)
	super._start_attack(moth)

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
