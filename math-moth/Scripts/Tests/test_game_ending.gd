extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var testDataDir: String = OS.get_environment("MATHMOTH_TEST_USER_DIR").replace("\\", "/")
	var userDataDir: String = OS.get_user_data_dir().replace("\\", "/")
	if testDataDir.is_empty() or not userDataDir.begins_with(testDataDir + "/"):
		push_error("Ending tests require an isolated Godot user data directory.")
		quit(1)
		return

	var gameManager = root.get_node("GameManager")
	var config = load("res://Scripts/Resources/configResource.gd").new()
	config.enableEquationTyping = true
	gameManager.setConfiguration(config, false)
	gameManager._levelInfo = load("res://Scripts/Resources/LevelSaveInfo.gd").new()

	var intro = load("res://Scenes/UI/StoryIntroduction/StoryIntroduction.tscn").instantiate()
	root.add_child(intro)
	if intro._getStoryParagraphs().size() != 5 or intro.paragraphLabel.text != intro.STORY_PARAGRAPHS[0]:
		push_error("The original story introduction changed.")
		quit(1)
		return
	intro._advanceParagraph(true)
	await create_timer(0.5).timeout
	if intro.paragraphLabel.text != intro.STORY_PARAGRAPHS[1]:
		push_error("The original story introduction cannot advance.")
		quit(1)
		return
	intro.queue_free()
	await process_frame

	var main = Node.new()
	var loadingScreen := Control.new()
	loadingScreen.name = "InitialLoadingScreen"
	main.add_child(loadingScreen)
	var container := Node.new()
	container.name = "SceneContainer"
	main.add_child(container)
	root.add_child(main)
	main.set_script(load("res://Scenes/Main/main.gd"))
	main._sceneContainer = container
	var levelScene: PackedScene = load("res://Scenes/Levels/Level.tscn")
	var ordinaryLevel = levelScene.instantiate()
	ordinaryLevel.setup({"levelNumber": 24})
	main._currentScene = ordinaryLevel
	main._configureSceneSignals(ordinaryLevel, main._levelPath)
	container.add_child(ordinaryLevel)
	ordinaryLevel._completeLevelAnimationFinished()
	if not paused or ordinaryLevel._currentOpenedPopupName != "Complete":
		push_error("An earlier level must still show its completion popup.")
		quit(1)
		return
	ordinaryLevel._togglePopup("Complete")
	ordinaryLevel.queue_free()
	await process_frame

	var level = levelScene.instantiate()
	level.setup({"levelNumber": 25})
	level.levelEndAnimationDuration = 0.7
	main._currentScene = level
	main._configureSceneSignals(level, main._levelPath)
	container.add_child(level)
	level.backgroundCanvas.levelEndAnimationDuration = 0.3
	if not paused or level._currentOpenedPopupName != "FinalChallenge":
		push_error("Level 25 did not show its challenge warning.")
		quit(1)
		return
	level._currentOpenedPopup.get_node("BackgroundPanel/MainPanel/ContinueButton").pressed.emit()
	await create_timer(3.2).timeout
	var attempts: int = 0
	while not level.levelStarted and attempts < 100:
		await create_timer(0.05).timeout
		attempts += 1
	if not level.levelStarted:
		push_error("Level 25 did not start.")
		quit(1)
		return
	var originalLevelInfo: Level = level.levelInfo
	level.levelInfo = root.get_node("LevelService").returnLevel(10)
	level._onWaveStarted(4)
	if level.backgroundCanvas.windowSpawningEnabled:
		push_error("Windows were not disabled on level 10's final wave.")
		quit(1)
		return
	level.levelInfo = originalLevelInfo
	level._onWaveStarted(10)
	if not level.backgroundCanvas.windowSpawningEnabled:
		push_error("Windows were disabled before the final wave.")
		quit(1)
		return
	level._onWaveStarted(11)
	if level.backgroundCanvas.windowSpawningEnabled:
		push_error("Windows were not disabled in the final wave.")
		quit(1)
		return
	level._levelCompleted()
	if gameManager.getLevelInfo().currentLevelNumber != 26:
		push_error("Completing level 25 did not save its completion.")
		quit(1)
		return
	await create_timer(0.1).timeout
	if main._currentScene != level or not is_instance_valid(level.backgroundCanvas._lamp):
		push_error("The ending started before the Moth reached the lamp.")
		quit(1)
		return
	await create_timer(0.35).timeout
	for child in main.get_children():
		if child is CanvasLayer:
			push_error("The ending started before the Moth finished approaching the lamp.")
			quit(1)
			return
	await create_timer(0.4).timeout
	var transitionOverlay: CanvasLayer
	for child in main.get_children():
		if child is CanvasLayer:
			transitionOverlay = child
	if transitionOverlay == null:
		push_error("The level did not fade to the story background.")
		quit(1)
		return
	var transitionRect: ColorRect = transitionOverlay.get_child(0)
	if transitionRect.size != root.get_visible_rect().size or transitionRect.color.a <= 0.0:
		push_error("The ending transition does not cover the viewport.")
		quit(1)
		return
	await create_timer(1.15).timeout
	var ending = main._currentScene
	if ending.scene_file_path != main._storyEndingPath or ending._getStoryParagraphs().size() != 3:
		push_error("Level 25 did not transition to its three-paragraph ending.")
		quit(1)
		return
	if ending.get_node("Background").color != main.ENDING_BACKGROUND_COLOR:
		push_error("The ending did not retain the story background.")
		quit(1)
		return
	for index in range(3):
		if ending.paragraphLabel.text != ending.ENDING_PARAGRAPHS[index]:
			push_error("The ending displayed the wrong paragraph.")
			quit(1)
			return
		if ending.paragraphLabel.get_visible_line_count() < ending.paragraphLabel.get_line_count():
			push_error("An ending paragraph is clipped.")
			quit(1)
			return
		if index == 0:
			await create_timer(1.1).timeout
			ending._paragraphTimeRemaining = 0.0
			await create_timer(2.2).timeout
		else:
			var advance := InputEventAction.new()
			advance.action = "ui_accept"
			advance.pressed = true
			ending._input(advance)
		if index == 1:
			await create_timer(0.5).timeout
	await create_timer(2.3).timeout
	if (
		ending.finalContent.modulate.a < 0.99
		or ending.get_node("FinalContent/Title").text != "MathMoth"
		or ending.get_node("FinalContent/Subtitle").text != "Obrigado por Jogar"
	):
		push_error("The final thank-you screen was not displayed.")
		quit(1)
		return
	var finalTitle: Label = ending.get_node("FinalContent/Title")
	var finalSubtitle: Label = ending.get_node("FinalContent/Subtitle")
	if (
		finalTitle.get_combined_minimum_size().x > finalTitle.size.x
		or finalSubtitle.get_combined_minimum_size().x > finalSubtitle.size.x
	):
		push_error("The final title or subtitle is clipped.")
		quit(1)
		return
	await create_timer(2.0).timeout
	if main._currentScene != ending or ending.finalContent.modulate.a < 0.99:
		push_error("The final thank-you screen did not remain visible.")
		quit(1)
		return
	await create_timer(5.0).timeout
	if main._currentScene != ending or ending.creditsContent.modulate.a < 0.99:
		push_error("The credits were not displayed after the thank-you screen.")
		quit(1)
		return
	var credits: Label = ending.get_node("CreditsContent/Names")
	var creditsFont: Font = credits.get_theme_font("font")
	if creditsFont != load("res://Assets/Fonts/PixelPurl.ttf") or credits.text.count(" - Programação") != 2 or credits.text.contains("Programador"):
		push_error("The credits must use the game font and the correct programming roles.")
		quit(1)
		return
	for character in credits.text:
		if character != "\n" and not creditsFont.has_char(character.unicode_at(0)):
			push_error("The credits font is missing a character.")
			quit(1)
			return
	if credits.get_combined_minimum_size().x > credits.size.x or credits.get_combined_minimum_size().y > credits.size.y:
		push_error("The credits are clipped.")
		quit(1)
		return
	await create_timer(11.0).timeout
	if not main._currentScene.scene_file_path.ends_with(main._mainMenuPath):
		push_error("The ending did not return to the main menu.")
		quit(1)
		return
	await create_timer(1.2).timeout
	if main._currentScene.modulate.a < 0.99 or main._currentScene.process_mode != Node.PROCESS_MODE_INHERIT:
		push_error("The main menu did not finish fading in.")
		quit(1)
		return

	main.queue_free()
	await process_frame
	print("Game ending tests passed.")
	quit(0)
