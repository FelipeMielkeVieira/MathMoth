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
	main._sceneContainer = root
	var levelScene: PackedScene = load("res://Scenes/Levels/Level.tscn")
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
	main.free()
	print("Pause background and level selection tests passed.")
	quit(0)
