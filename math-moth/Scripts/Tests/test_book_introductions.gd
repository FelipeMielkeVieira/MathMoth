extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var testDataDir: String = OS.get_environment("MATHMOTH_TEST_USER_DIR").replace("\\", "/")
	var userDataDir: String = OS.get_user_data_dir().replace("\\", "/")
	if testDataDir.is_empty() or not userDataDir.begins_with(testDataDir + "/"):
		push_error("Book introduction tests require an isolated Godot user data directory.")
		quit(1)
		return

	var gameManager = root.get_node("GameManager")
	var configuration = load("res://Scripts/Resources/configResource.gd").new()
	configuration.enableEquationTyping = true
	gameManager.setConfiguration(configuration, false)
	gameManager._levelInfo = load("res://Scripts/Resources/LevelSaveInfo.gd").new()

	var levelScene: PackedScene = load("res://Scenes/Levels/Level.tscn")
	var probe = levelScene.instantiate()
	probe.levelNumber = 17
	probe.levelInfo = root.get_node("LevelService").returnLevel(17)
	if not probe._getBookPageIntroKey().is_empty():
		push_error("The square-root introduction should not appear before level 18.")
		quit(1)
		return
	probe.free()

	for testCase in [[18, "square_roots", "Package04SquareRoot"], [8, "division", "Package02Division"]]:
		var levelNumber: int = testCase[0]
		var pageKey: String = testCase[1]
		var pageName: String = testCase[2]
		var level = levelScene.instantiate()
		level.setup({"levelNumber": levelNumber})
		root.add_child(level)
		await create_timer(0.7).timeout
		if not is_instance_valid(level._bookPopup) or not paused:
			push_error("Level %d did not open its introduction and pause the game." % levelNumber)
			quit(1)
			return
		if level._bookPopup._currentPage.name != pageName or level._startTimerFinished:
			push_error("Level %d showed the wrong page or started before closing the book." % levelNumber)
			quit(1)
			return
		var savedLevel = load("res://Scripts/Services/Saves/saveLevelService.gd").loadSave()
		if savedLevel == null or not savedLevel.levelSave.introducedBookPageKeys.has(pageKey):
			push_error("Level %d's book introduction was not saved." % levelNumber)
			quit(1)
			return
		level._closeBookPopup()
		await create_timer(3.2).timeout
		if not level._startTimerFinished:
			push_error("Level %d did not start its countdown after closing the book." % levelNumber)
			quit(1)
			return
		level.queue_free()
		await process_frame

		gameManager._levelInfo = savedLevel.levelSave
		level = levelScene.instantiate()
		level.setup({"levelNumber": levelNumber})
		root.add_child(level)
		await create_timer(0.7).timeout
		if is_instance_valid(level._bookPopup) or paused:
			push_error("Level %d showed its introduction again after loading the save." % levelNumber)
			quit(1)
			return
		level.queue_free()
		await process_frame

	print("Book introduction tests passed.")
	quit(0)
