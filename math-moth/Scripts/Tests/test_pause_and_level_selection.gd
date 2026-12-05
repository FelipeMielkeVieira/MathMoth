extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var pauseScene: PackedScene = load("res://Scenes/UI/Popups/PausePopup/PausePopup.tscn")
	var pausePopup = pauseScene.instantiate()
	pausePopup.setPackageNumber(3)
	root.add_child(pausePopup)
	for packageNumber in range(3, 6):
		pausePopup.setPackageNumber(packageNumber)
		var style: StyleBoxFlat = pausePopup.backgroundPanel.get_theme_stylebox("panel")
		var image := Image.load_from_file(
			ProjectSettings.globalize_path(
				"res://Assets/Sprites/Background/Background%02d/Roll.png" % packageNumber
			)
		)
		var backgroundColor: Color = image.get_pixel(10, 10)
		if (
			absf(style.bg_color.r - backgroundColor.r) > 0.02
			or absf(style.bg_color.g - backgroundColor.g) > 0.02
			or absf(style.bg_color.b - backgroundColor.b) > 0.02
			or not is_equal_approx(style.bg_color.a, 0.82)
		):
			push_error("Pause overlay does not match package %d's background." % packageNumber)
			quit(1)
			return
	pausePopup.queue_free()

	var gameManager = root.get_node("GameManager")
	var config = load("res://Scripts/Resources/configResource.gd").new()
	config.enableEquationTyping = true
	gameManager.setConfiguration(config, false)
	var main = load("res://Scenes/Main/main.gd").new()
	main._setupMusic()
	main.remove_child(main._musicPlayer)
	root.add_child(main._musicPlayer)
	main._sceneContainer = root
	var levelScene: PackedScene = load("res://Scenes/Levels/Level.tscn")
	var visibilityLevel = levelScene.instantiate()
	visibilityLevel.setup({"levelNumber": 2})
	root.add_child(visibilityLevel)
	var enemyScene: PackedScene = load("res://Scenes/Characters/Enemy/Enemy.tscn")
	for index in range(2):
		var enemy = enemyScene.instantiate()
		enemy.setup(1, [1], {"text": "I", "answer": 1, "contentLevel": 1, "difficultyLevel": 1})
		visibilityLevel.enemySpawnManager.enemies.add_child(enemy)
		enemy.set_physics_process(false)
	for popupName in ["Book", "Pause"]:
		if popupName == "Book":
			visibilityLevel._openBookPopup()
		else:
			visibilityLevel._togglePopup("Pause")
		for enemy in visibilityLevel.enemySpawnManager.returnEnemies():
			if enemy._equationComponent.visible:
				push_error("%s popup must hide every enemy equation." % popupName)
				quit(1)
				return
		if popupName == "Book":
			visibilityLevel._closeBookPopup()
		else:
			visibilityLevel._togglePopup("Pause")
		for enemy in visibilityLevel.enemySpawnManager.returnEnemies():
			if not enemy._equationComponent.visible:
				push_error("%s popup must restore enemy equations on close." % popupName)
				quit(1)
				return
	visibilityLevel.queue_free()
	await process_frame

	var originalLevel = levelScene.instantiate()
	originalLevel.setup({"levelNumber": 2})
	main._currentScene = originalLevel
	main._configureSceneSignals(originalLevel, main._levelPath)
	root.add_child(originalLevel)
	originalLevel.health.life = 1
	originalLevel._togglePopup("Pause")
	var pausePanel: Panel = originalLevel._currentOpenedPopup.get_node("BackgroundPanel/MainPanel")
	var buttons: Array[Button] = []
	for buttonName in ["ContinueButton", "RestartButton", "OptionsButton", "MainMenuButton"]:
		buttons.append(pausePanel.get_node(buttonName))
	for index in range(buttons.size()):
		var button: Button = buttons[index]
		if (
			not button.visible
			or button.theme != buttons[0].theme
			or not is_equal_approx(button.position.x, buttons[0].position.x)
			or not is_equal_approx(button.size.x, buttons[0].size.x)
			or button.position.y < 0.0
			or button.position.y + button.size.y > pausePanel.size.y
			or (index > 0 and button.position.y < buttons[index - 1].position.y + buttons[index - 1].size.y)
		):
			push_error("Pause buttons must be aligned, styled consistently, and non-overlapping.")
			quit(1)
			return
	if buttons[1].text != "Reiniciar" or not paused:
		push_error("The restart button must be visible while the level is paused.")
		quit(1)
		return
	buttons[1].pressed.emit()
	var loadingScreen: Node = main._loadingScreen
	main.remove_child(loadingScreen)
	root.add_child(loadingScreen)
	for attempt in range(100):
		if main._currentLoadingScene.is_empty():
			break
		await create_timer(0.05, true).timeout
		main._process(0.05)
	if (
		paused
		or not main._currentLoadingScene.is_empty()
		or not is_instance_valid(main._currentScene)
		or main._currentScene == originalLevel
		or main._currentScene.levelNumber != 2
		or main._currentScene.health.life != 3
	):
		push_error("Restarting from pause must load a fresh copy of the current level.")
		quit(1)
		return
	main._currentScene.queue_free()
	await process_frame

	for testCase in [[2, "Complete"], [7, "Complete"], [12, "Complete"], [17, "Complete"], [17, "Defeat"]]:
		var levelNumber: int = testCase[0]
		var level = levelScene.instantiate()
		level.setup({"levelNumber": levelNumber})
		main._currentScene = level
		main._configureSceneSignals(level, main._levelPath)
		root.add_child(level)
		var attempts: int = 0
		while not level.enemySpawnManager._isPrepared and attempts < 100:
			if level.enemySpawnManager._enemyLoadFailureReported:
				push_error("Enemy loading failed for level %d." % levelNumber)
				quit(1)
				return
			await create_timer(0.05).timeout
			attempts += 1
		if not level.enemySpawnManager._isPrepared:
			push_error("Enemy loading timed out for level %d." % levelNumber)
			quit(1)
			return
		level._togglePopup(testCase[1])
		var button: Button = level._currentOpenedPopup.get_node(
			"BackgroundPanel/MainPanel/LevelSelectionButton"
		)
		button.pressed.emit()
		var selection = main._currentScene
		var expectedPackage: int = level.levelInfo.packageNumber
		if selection._packageNumber != expectedPackage:
			push_error("Level %d returned to the wrong package." % levelNumber)
			quit(1)
			return
		selection.queue_free()
		await process_frame

	var finalLevel = levelScene.instantiate()
	finalLevel.setup({"levelNumber": 25})
	root.add_child(finalLevel)
	await create_timer(3.2, true).timeout
	if (
		not paused
		or finalLevel._currentOpenedPopupName != "FinalChallenge"
		or finalLevel._startTimerFinished
		or finalLevel.levelStarted
	):
		push_error("The final challenge warning must appear before the countdown.")
		quit(1)
		return
	var warning = finalLevel._currentOpenedPopup
	var panel: Panel = warning.get_node("BackgroundPanel/MainPanel")
	var message: Label = panel.get_node("Message")
	var backgroundStyle: StyleBoxFlat = warning.backgroundPanel.get_theme_stylebox("panel")
	if (
		not message.text.contains("último desafio")
		or not message.text.contains("todos os conteúdos")
		or message.get_visible_line_count() < message.get_line_count()
		or backgroundStyle.bg_color != warning.PACKAGE_BACKGROUND_COLORS[5]
		or panel.get_node("RestartButton").visible
		or panel.get_node("OptionsButton").visible
		or panel.get_node("MainMenuButton").visible
	):
		push_error("The final challenge warning has incorrect or clipped content.")
		quit(1)
		return
	panel.get_node("ContinueButton").pressed.emit()
	await create_timer(3.2).timeout
	if paused or not finalLevel._startTimerFinished or not finalLevel.levelStarted:
		push_error("The final level did not start after continuing.")
		quit(1)
		return
	finalLevel.queue_free()
	await process_frame

	var savedLevel = load("res://Scripts/Resources/PlayingLevelResource.gd").new()
	savedLevel.levelInfo = root.get_node("LevelService").returnLevel(25)
	gameManager.setCurrentPlayingLevel(savedLevel)
	finalLevel = levelScene.instantiate()
	finalLevel.setup({"levelNumber": 25})
	root.add_child(finalLevel)
	await create_timer(0.2, true).timeout
	if paused or is_instance_valid(finalLevel._currentOpenedPopup):
		push_error("Returning to a saved final level must not repeat the warning.")
		quit(1)
		return
	finalLevel.queue_free()
	await process_frame
	main._musicPlayer.stop()
	main._musicPlayer.queue_free()
	main.free()
	print("Pause background and level selection tests passed.")
	quit(0)
