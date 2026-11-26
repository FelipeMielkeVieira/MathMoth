extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var painter = load("res://Scenes/Levels/PainterCanvas/painterCanvas.tscn").instantiate()
	painter.imgSize = Vector2i(23, 17)
	root.add_child(painter)
	if painter._createRecognitionImage() != null:
		push_error("An empty canvas must not produce a recognition image.")
		quit(1)
		return

	painter.img.set_pixel(0, 0, Color(1, 0, 0, 1.0 / 255.0))
	painter.img.set_pixel(22, 16, Color.BLUE)
	painter.img.set_pixel(5, 6, Color(0.7, 0.3, 0.9, 0.0))
	painter.paintColor = Color(0.3, 0.7, 0.1, 0.5)
	painter._paint_segment(Vector2i(7, 8), Vector2i(15, 11))
	var expected := Image.create_empty(23, 17, false, Image.FORMAT_RGB8)
	expected.fill(Color.WHITE)
	for y in range(17):
		for x in range(23):
			if painter.img.get_pixel(x, y).a > 0.0:
				expected.set_pixel(x, y, Color.BLACK)
	var actual: Image = painter._createRecognitionImage()
	if actual == null or actual.get_format() != Image.FORMAT_RGB8 or actual.get_data() != expected.get_data():
		push_error("Recognition image must preserve every black/white pixel.")
		quit(1)
		return
	painter._clearImage()
	if painter._createRecognitionImage() != null:
		push_error("A cleared canvas must not produce a recognition image.")
		quit(1)
		return
	painter.queue_free()

	var math = root.get_node("MathService")
	for i in range(500):
		var number: int = math._pickRandomNumber(3, 7, [])
		if number < 3 or number > 7:
			push_error("Random number must remain within its configured range.")
			quit(1)
			return
		if math._pickRandomNumber(3, 5, [3, 5]) != 4:
			push_error("Random number selection must respect exclusions.")
			quit(1)
			return

	var enemyScene: PackedScene = load("res://Scenes/Characters/Enemy/Enemy.tscn")
	var enemies: Array[Node] = []
	for i in range(12):
		var enemy = enemyScene.instantiate()
		enemy.setup(1, [1], {"text": "XX + XX", "answer": 40, "contentLevel": 1, "difficultyLevel": 1})
		root.add_child(enemy)
		enemy.position = Vector2(220 + (i % 4) * 9, 100 + (i / 4) * 9)
		enemy.set_physics_process(false)
		enemy._equationComponent.set_process(false)
		enemies.append(enemy)
	for passIndex in range(3):
		if passIndex == 1:
			enemies[0].position = Vector2(500, 300)
		elif passIndex == 2:
			enemies[0].scale = Vector2(1.3, 0.8)
		for enemy in enemies:
			var component = enemy._equationComponent
			var expectedPosition: Vector2 = _originalLayout(component)
			component._position_label_without_overlap()
			if not component.equationLabel.position.is_equal_approx(expectedPosition):
				push_error("Optimized equation layout changed candidate selection.")
				quit(1)
				return
	for enemy in enemies:
		enemy.queue_free()
	await process_frame
	print("Game performance path tests passed.")
	quit(0)

func _originalLayout(component: Control) -> Vector2:
	var label: Label = component.get_node("EquationLabel")
	var labelSize: Vector2 = label.size
	var parent := component.get_parent() as Node2D
	var sprite := parent.get_node("Sprite2D") as AnimatedSprite2D
	var spriteSize: Vector2 = sprite.sprite_frames.get_frame_texture(
		sprite.animation, sprite.frame
	).get_size() * sprite.scale.abs()
	var halfSize: Vector2 = spriteSize / 2.0
	var otherLabels: Array[Control] = []
	for other in get_nodes_in_group(&"EnemyEquationComponents"):
		if other != component:
			otherLabels.append(other.get_node("EquationLabel") as Control)
	var candidates: Array[Vector2] = [-labelSize / 2.0]
	for multiplier in component.LAYOUT_DISTANCES:
		for direction in component.LAYOUT_DIRECTIONS:
			var spriteSupport: float = absf(direction.x) * halfSize.x + absf(direction.y) * halfSize.y
			var labelSupport: float = absf(direction.x) * labelSize.x / 2.0 + absf(direction.y) * labelSize.y / 2.0
			candidates.append(direction * (spriteSupport + labelSupport + component.LABEL_GAP) * multiplier - labelSize / 2.0)
	for candidate in candidates:
		var candidateRect := Rect2(parent.to_global(candidate), labelSize * parent.global_scale.abs())
		var overlaps := false
		for otherLabel in otherLabels:
			if candidateRect.intersects(otherLabel.get_global_rect().grow(component.LABEL_GAP / 2.0)):
				overlaps = true
				break
		if not overlaps:
			return candidate
	return candidates[0]
