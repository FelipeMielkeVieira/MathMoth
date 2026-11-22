extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var managerScene: PackedScene = load("res://Scenes/Levels/EnemySpawnManager/EnemySpawnManager.tscn")
	var manager = managerScene.instantiate()
	root.add_child(manager)
	manager.levelInfo = root.get_node("LevelService").returnLevel(20)
	manager._enemyObjectDict["Chameleon"] = load("res://Scenes/Characters/Chameleon/Chameleon.tscn")
	manager._startWave(1)
	if (
		manager._enemiesToSpawn.size() != manager.levelInfo.waves[0]["enemyCount"]
		or manager.spawnTimer.wait_time != manager.levelInfo.waves[0]["interval"]
	):
		push_error("Level 20's first wave must use its configured count and interval.")
		quit(1)
		return
	manager._startWave(6)
	if (
		manager._enemiesToSpawn.size() != manager.levelInfo.waves[5]["enemyCount"]
		or manager.spawnTimer.wait_time != manager.levelInfo.waves[5]["interval"]
	):
		push_error("Level 20's final wave must be available as wave 6.")
		quit(1)
		return
	manager.queue_free()

	var enemyScene: PackedScene = load("res://Scenes/Characters/Enemy/Enemy.tscn")
	var enemy = enemyScene.instantiate()
	enemy.setup(1, [1], {"text": "1", "answer": 1, "contentLevel": 1, "difficultyLevel": 1})
	root.add_child(enemy)
	enemy.set_physics_process(false)
	var viewportRect: Rect2 = root.get_visible_rect()
	var halfSize: Vector2 = enemy.sprite.sprite_frames.get_frame_texture(
		enemy.sprite.animation, enemy.sprite.frame
	).get_size() * enemy.sprite.scale.abs() * enemy.global_scale.abs() / 2.0
	var center: Vector2 = viewportRect.get_center()
	var positions: Array[Vector2] = [
		Vector2(viewportRect.position.x - halfSize.x + 0.1, center.y),
		Vector2(viewportRect.end.x + halfSize.x - 0.1, center.y),
		Vector2(center.x, viewportRect.position.y - halfSize.y + 0.1),
		Vector2(center.x, viewportRect.end.y + halfSize.y - 0.1)
	]
	for position in positions:
		enemy.global_position = position
		if not enemy.isVisibleOnScreen():
			push_error("An enemy partially inside the viewport must be targetable: %s" % position)
			quit(1)
			return
	var outsidePositions: Array[Vector2] = [
		Vector2(viewportRect.position.x - halfSize.x - 0.1, center.y),
		Vector2(viewportRect.end.x + halfSize.x + 0.1, center.y),
		Vector2(center.x, viewportRect.position.y - halfSize.y - 0.1),
		Vector2(center.x, viewportRect.end.y + halfSize.y + 0.1)
	]
	for position in outsidePositions:
		enemy.global_position = position
		if enemy.isVisibleOnScreen():
			push_error("An enemy completely outside the viewport must not be targetable: %s" % position)
			quit(1)
			return
	enemy.queue_free()

	var chameleonScene: PackedScene = load("res://Scenes/Characters/Chameleon/Chameleon.tscn")
	var chameleon = chameleonScene.instantiate()
	chameleon.setup(1, [1], {"text": "1", "answer": 1, "contentLevel": 1, "difficultyLevel": 1})
	root.add_child(chameleon)
	chameleon.set_physics_process(false)
	var chameleonHalfWidth: float = (
		chameleon.sprite.sprite_frames.get_frame_texture(
			chameleon.sprite.animation, chameleon.sprite.frame
		).get_width() * absf(chameleon.sprite.scale.x * chameleon.global_scale.x) / 2.0
	)
	chameleon.global_position = Vector2(viewportRect.position.x - chameleonHalfWidth + 0.1, center.y)
	if not chameleon.isVisibleOnScreen():
		push_error("A visible chameleon partially on screen must be targetable.")
		quit(1)
		return
	chameleon._begin_disappearance()
	if not chameleon.isVisibleOnScreen():
		push_error("A fading-out chameleon must be targetable.")
		quit(1)
		return
	chameleon.destroy()
	if not chameleon._isDying:
		push_error("A fading-out chameleon could not be destroyed.")
		quit(1)
		return
	chameleon.queue_free()

	chameleon = chameleonScene.instantiate()
	chameleon.setup(1, [1], {"text": "1", "answer": 1, "contentLevel": 1, "difficultyLevel": 1})
	root.add_child(chameleon)
	chameleon.set_physics_process(false)
	chameleon.global_position = center
	chameleon._move_while_hidden()
	if chameleon.isVisibleOnScreen():
		push_error("A hidden chameleon must not be targetable.")
		quit(1)
		return
	chameleon._cancel_cloak_tween()
	chameleon._begin_reappearance()
	if not chameleon.isVisibleOnScreen():
		push_error("A fading-in chameleon must be targetable.")
		quit(1)
		return
	chameleon.destroy()
	if not chameleon._isDying:
		push_error("A fading-in chameleon could not be destroyed.")
		quit(1)
		return
	chameleon.queue_free()
	await process_frame
	print("Enemy wave and visibility tests passed.")
	quit(0)
