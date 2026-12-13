extends HSlider

var _dragging: bool = false

func _ready() -> void:
	drag_started.connect(func() -> void: _dragging = true)
	drag_ended.connect(func(_changed: bool) -> void:
		_dragging = false
		_updateCursor(get_local_mouse_position())
	)
	mouse_exited.connect(func() -> void: _updateCursor(Vector2(-1, -1)))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_updateCursor(event.position)

## Shows the pointing hand only while the mouse is over the ball (or dragging it)
func _updateCursor(mousePosition: Vector2) -> void:
	var isOverBall: bool = _dragging or _getBallRect().has_point(mousePosition)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if isOverBall else Control.CURSOR_ARROW

func _getBallRect() -> Rect2:
	var ball: Texture2D = get_theme_icon("grabber")
	var ballSize: Vector2 = ball.get_size()
	var ballX: float = get_as_ratio() * (size.x - ballSize.x)
	return Rect2(Vector2(ballX, (size.y - ballSize.y) / 2.0), ballSize)
