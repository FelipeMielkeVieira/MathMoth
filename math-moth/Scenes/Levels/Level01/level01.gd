extends Node2D

var _mousePositions: Array = []

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			return
	
		_mousePositions.append(event.position)
		queue_redraw()
	
	if event is InputEventMouseMotion:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			return
		
		var pos = event.position
		if event.relative.length_squared() > 0:
			var num := ceili(event.relative.length())
			var targetPos = pos - event.relative
			
			for i in num:
				pos = pos.move_toward(targetPos, 1.0)
				_mousePositions.append(pos)
			queue_redraw()

func _draw() -> void:
	for pos in _mousePositions:
		draw_circle(pos, 4, Color.RED)
