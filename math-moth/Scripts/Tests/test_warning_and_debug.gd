extends SceneTree

class TestMain:
	extends Node
	var _currentScene: Node

func _init() -> void:
	call_deferred("_run_tests")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run_tests() -> void:
	var warningScene: PackedScene = load("res://Scenes/Levels/WarningLabel/WarningLabel.tscn")
	var warning = warningScene.instantiate()
	warning.setup("Test", 0.3)
	root.add_child(warning)
	await create_timer(0.1).timeout
	paused = true
	await create_timer(0.45, true).timeout
	if not is_instance_valid(warning) or warning.modulate.a != 1.0:
		_fail("Warning duration must not advance during a pause.")
		return
	paused = false
	await create_timer(0.1).timeout
	if not is_instance_valid(warning) or warning.modulate.a != 1.0:
		_fail("Warning must retain its remaining display time after resuming.")
		return
	await create_timer(0.25).timeout
	if not is_instance_valid(warning) or warning.modulate.a >= 1.0:
		_fail("Warning must start fading after its unpaused delay.")
		return
	paused = true
	var alpha: float = warning.modulate.a
	await create_timer(0.2, true).timeout
	if not is_instance_valid(warning) or not is_equal_approx(warning.modulate.a, alpha):
		_fail("Warning fade must pause with the game.")
		return
	paused = false
	await create_timer(1.1).timeout
	if is_instance_valid(warning):
		_fail("Warning must disappear after its fade.")
		return

	var gameManager = root.get_node("GameManager")
	var config = load("res://Scripts/Resources/configResource.gd").new()
	config.enableEquationTyping = false
	gameManager.setConfiguration(config, false)
	var levelSave = load("res://Scripts/Resources/LevelSaveInfo.gd").new()
	levelSave.introducedPackageNumbers.append_array([1, 5])
	gameManager._levelInfo = levelSave
	var levelScene: PackedScene = load("res://Scenes/Levels/Level.tscn")
	for levelNumber in [2, 21]:
		var level = levelScene.instantiate()
		level.setup({"levelNumber": levelNumber})
		root.add_child(level)
		var expectedColor: Color = Color.BLACK if levelNumber == 21 else Color.WHITE
		var label: Label = level.health.levelNumberLabel
		var apiWarning: Label = level.get_node("WarningLabel/Label")
		if label.get_theme_color("font_color") != expectedColor or apiWarning.get_theme_color("font_color") != expectedColor:
			_fail("Level %d has incorrect background label colors." % levelNumber)
			return
		level._numberAnimation("42", 1)
		if level._currentNumberAnimationLabel.get_theme_color("font_color") != expectedColor:
			_fail("Level %d has incorrect answer label color." % levelNumber)
			return
		var attempts := 0
		while not level.enemySpawnManager._isPrepared and attempts < 100:
			await create_timer(0.05).timeout
			attempts += 1
		if not level.enemySpawnManager._isPrepared:
			_fail("Enemy spawner did not prepare for level %d." % levelNumber)
			return
		level._startTimerFinished = true
		level._tryStartLevel()
		level.enemySpawnManager._spawnEnemy()
		var enemy = level.enemySpawnManager.enemies.get_child(0)
		if enemy._equationComponent.equationLabel.get_theme_color("font_color") != Color.WHITE:
			_fail("Level %d has incorrect enemy equation color." % levelNumber)
			return
		enemy.replaceEquation()
		if enemy._equationComponent.equationLabel.get_theme_color("font_color") != Color.WHITE:
			_fail("Level %d lost its equation color after replacement." % levelNumber)
			return
		level.enemySpawnManager._existingEnemyStates = level.enemySpawnManager.returnEnemyStates()
		level.enemySpawnManager.enemies.remove_child(enemy)
		enemy.queue_free()
		level.enemySpawnManager._restoreExistingEnemies()
		enemy = level.enemySpawnManager.enemies.get_child(0)
		if enemy._equationComponent.equationLabel.get_theme_color("font_color") != Color.WHITE:
			_fail("Level %d lost its equation color after restoration." % levelNumber)
			return
		if levelNumber == 21:
			level._openBookPopup()
			await create_timer(5.2, true).timeout
			if not is_instance_valid(apiWarning) or apiWarning.modulate.a != 1.0:
				_fail("API warning must remain visible while the book is open.")
				return
			level._closeBookPopup()
			await create_timer(0.2).timeout
			if not is_instance_valid(apiWarning) or apiWarning.modulate.a != 1.0:
				_fail("API warning must retain its time after the book closes.")
				return
		level.queue_free()
		await process_frame

	var main := TestMain.new()
	var debug = load("res://Scripts/Debug/debug_tools.gd").new()
	root.add_child(main)
	main.add_child(debug)
	var selection = load("res://Scenes/UI/LevelSelectionMenu/LevelSelectionMenu.tscn").instantiate()
	selection.setup({"packageNumber": 5})
	root.add_child(selection)
	main._currentScene = selection
	debug._setUnlock(true)
	if selection.buttonsContainer.get_child(0).disabled or levelSave.currentLevelNumber != 1:
		_fail("Debug unlocking must enable levels without changing progress.")
		return
	debug._setUnlock(false)
	if not selection.buttonsContainer.get_child(0).disabled:
		_fail("Turning off debug unlocking must restore level locks.")
		return
	selection.queue_free()
	var packages = load("res://Scenes/UI/PackageSelectionMenu/PackageSelectionMenu.tscn").instantiate()
	root.add_child(packages)
	main._currentScene = packages
	debug._setUnlock(true)
	await process_frame
	if not packages.packageContainer.get_child(4)._isUnlocked or levelSave.currentLevelNumber != 1:
		_fail("Debug unlocking must enable packages without changing progress.")
		return
	debug._setUnlock(false)
	await process_frame
	if packages.packageContainer.get_child(4)._isUnlocked:
		_fail("Turning off debug unlocking must restore package locks.")
		return
	debug._cycleSpeed()
	if Engine.time_scale != 2.0:
		_fail("Debug speed did not change.")
		return
	debug._cycleSpeed()
	debug._cycleSpeed()
	packages.queue_free()

	var level = levelScene.instantiate()
	level.setup({"levelNumber": 2})
	root.add_child(level)
	main._currentScene = level
	var attempts := 0
	while not level.enemySpawnManager._isPrepared and attempts < 100:
		await create_timer(0.05).timeout
		attempts += 1
	if not level.enemySpawnManager._isPrepared:
		_fail("Enemy spawner did not prepare.")
		return
	level._startTimerFinished = true
	level._tryStartLevel()
	var spawner = level.enemySpawnManager
	spawner._spawnEnemy()
	debug._skipCurrentWave()
	if spawner.currentWave != 2 or not spawner._activeEnemies.is_empty() or spawner.enemies.get_child_count() != 0:
		_fail("Skipping a wave must clear enemies and start the next wave.")
		return
	paused = true
	debug._skipCurrentWave()
	paused = false
	if spawner.currentWave != 2:
		_fail("Debug skip must not operate during a pause.")
		return
	spawner.finishLevelSignal.disconnect(level._levelCompleted)
	debug._finishCurrentLevel()
	if not spawner._levelFinished or spawner._spawningStarted:
		_fail("Debug completion must finish and stop the spawner.")
		return
	level.queue_free()
	await process_frame
	level = levelScene.instantiate()
	level.setup({"levelNumber": 1})
	root.add_child(level)
	main._currentScene = level
	attempts = 0
	while not level.enemySpawnManager._isPrepared and attempts < 100:
		await create_timer(0.05).timeout
		attempts += 1
	if not level.enemySpawnManager._isPrepared:
		_fail("Final-wave test spawner did not prepare.")
		return
	level._startTimerFinished = true
	level._tryStartLevel()
	spawner = level.enemySpawnManager
	spawner.finishLevelSignal.disconnect(level._levelCompleted)
	debug._skipCurrentWave()
	if not spawner._levelFinished:
		_fail("Skipping the final wave must finish the level.")
		return
	level.queue_free()
	main.queue_free()
	await process_frame
	if Engine.time_scale != 1.0 or gameManager.debugUnlockLevels:
		_fail("Debug state must reset when the panel exits.")
		return
	print("Warning and debug tests passed.")
	quit(0)
