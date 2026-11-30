extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var menu = load("res://Scenes/UI/MainMenu/MainMenu.tscn").instantiate()
	root.add_child(menu)
	menu.set_process(false)
	menu._createMenuMoth()
	menu._mothTarget = menu._menuMoth.position + Vector2(100.0, 0.0)

	for velocity in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(-1.0, -2.0)]:
		menu._mothVelocity = velocity
		menu._process(0.0)
		if not Vector2.UP.rotated(menu._menuMoth.rotation).is_equal_approx(velocity.normalized()):
			push_error("The menu moth must face its flight direction: %s." % velocity)
			quit(1)
			return

	var lastRotation: float = menu._menuMoth.rotation
	menu._mothVelocity = Vector2.ZERO
	menu._process(0.0)
	if not is_equal_approx(menu._menuMoth.rotation, lastRotation):
		push_error("The menu moth must keep its orientation when stationary.")
		quit(1)
		return

	menu._mothVelocity = Vector2(-15.0, 20.0)
	var previousPosition: Vector2 = menu._menuMoth.position
	menu._process(0.1)
	var movement: Vector2 = menu._menuMoth.position - previousPosition
	if not Vector2.UP.rotated(menu._menuMoth.rotation).is_equal_approx(movement.normalized()):
		push_error("The menu moth must face its actual movement after steering.")
		quit(1)
		return

	menu.queue_free()
	quit(0)
