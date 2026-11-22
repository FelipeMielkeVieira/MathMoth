extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var levelService = root.get_node("LevelService")
	var mathService = root.get_node("MathService")
	for levelNumber in range(21, 26):
		var level: Level = levelService.returnLevel(levelNumber)
		var expectedContents: Array = [1, 2, 3, 4, 5] if levelNumber == 25 else [5]
		if level == null or level.packageNumber != 5 or level.order != levelNumber or level.contentList != expectedContents:
			push_error("Level %d is missing or has incorrect package metadata." % levelNumber)
			quit(1)
			return
		mathService.setCurrentLevel(levelNumber, 5)
		if level.waves.is_empty():
			push_error("Level %d has no waves." % levelNumber)
			quit(1)
			return
		for waveIndex in range(level.waves.size()):
			var wave: Dictionary = level.waves[waveIndex]
			if (
				wave["order"] != waveIndex + 1
				or wave["interval"] <= 0
				or wave["enemyCount"] <= 0
				or wave["enemies"].is_empty()
				or wave["contentDifficultyList"].size() != level.contentList.size()
			):
				push_error("Level %d has an invalid wave." % levelNumber)
				quit(1)
				return
			for contentIndex in range(level.contentList.size()):
				var content: int = level.contentList[contentIndex]
				for difficulty in wave["contentDifficultyList"][contentIndex]:
					var equation: Equation = mathService.returnRandomQuestion(content, [difficulty], levelNumber)
					if equation == null or equation.contentLevel != content:
						push_error("Level %d could not generate content %d, difficulty %d." % [levelNumber, content, difficulty])
						quit(1)
						return
			for enemyName in wave["enemies"]:
				var enemyPath: String = levelService.returnEnemyPath(enemyName)
				if enemyPath.is_empty() or not ResourceLoader.exists(enemyPath):
					push_error("Level %d references an unavailable enemy %s." % [levelNumber, enemyName])
					quit(1)
					return
	if not levelService.isFirstLevelInPackage(21) or not levelService.isLastLevelInPackage(25):
		push_error("Package 5 has incorrect level boundaries.")
		quit(1)
		return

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

	manager.levelInfo = levelService.returnLevel(25)
	mathService.setCurrentLevel(25, 5)
	var spiderScene: PackedScene = load(levelService.returnEnemyPath("Spider"))
	manager._enemyObjectDict["Spider"] = spiderScene
	manager._startedWaveNumber = -1
	manager._startWave(1)
	manager.spawnTimer.stop()
	manager._enemiesToSpawn.clear()
	manager._waveSpawnLimit = 100
	for index in range(100):
		manager._enemiesToSpawn.append(spiderScene)
	seed(2501)
	var contentsSeen: Array[int] = []
	for index in range(100):
		manager._spawnEnemy()
		var spawnedEnemy = manager.enemies.get_child(0)
		var equation: Equation = spawnedEnemy.returnEquationObject()
		if equation == null or equation.contentLevel != spawnedEnemy._equationContent:
			push_error("A level 25 enemy did not receive an equation for its selected content.")
			quit(1)
			return
		if not contentsSeen.has(equation.contentLevel):
			contentsSeen.append(equation.contentLevel)
		manager.enemies.remove_child(spawnedEnemy)
		spawnedEnemy.queue_free()
	if contentsSeen.size() != 5:
		push_error("Level 25 did not produce all five contents in the spawn test.")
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
