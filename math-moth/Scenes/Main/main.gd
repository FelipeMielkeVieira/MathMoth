extends Node

@onready var _loadingScreen: Control
@onready var _initialLoadingScene: Control = $InitialLoadingScreen
@onready var _sceneContainer: Node = $SceneContainer
var _musicPlayer: AudioStreamPlayer

const MENU_MUSIC: AudioStream = preload("res://Assets/Sons/Musica tela inicial.wav")
const LEVEL_MUSIC: AudioStream = preload("res://Assets/Sons/musica exploratoria v1.wav")

var _loadingScreenPath: String = "Scenes/UI/LoadingScreen/LoadingScreen.tscn"
var _mainMenuPath: String = "Scenes/UI/MainMenu/MainMenu.tscn"
var _optionsMenuPath: String = "res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn"
var _packageSelectionMenuPath: String = "res://Scenes/UI/PackageSelectionMenu/PackageSelectionMenu.tscn"
var _levelSelectionMenuPath: String = "res://Scenes/UI/LevelSelectionMenu/LevelSelectionMenu.tscn"
var _levelPath: String = "res://Scenes/Levels/Level.tscn"
var _tutorialPath: String = "res://Scenes/Levels/Tutorial/Tutorial.tscn"
var _storyIntroductionPath: String = "res://Scenes/UI/StoryIntroduction/StoryIntroduction.tscn"
var _storyEndingPath: String = "res://Scenes/UI/StoryEnding/StoryEnding.tscn"

var _currentLoadingScene: String = ""
var _currentLoadingSceneParameters = {}
var _currentScene: Node
var _mainMenuFadeTween: Tween
var _initialMusicFadeTween: Tween
var _optionsFromLevel: bool = false

var _gameInitialized: bool = false
var _initialLoadingFinished: bool = false
var _initialLoadingSkipped: bool = false

const INITIAL_MAIN_MENU_FADE_DURATION: float = 4.0
const INITIAL_MUSIC_FADE_DURATION: float = 8.0
const MENU_TO_STORY_FADE_DURATION: float = 1.0
const ENDING_TRANSITION_DURATION: float = 1.0
const ENDING_BACKGROUND_COLOR: Color = Color(0, 0.105882354, 0.14117648, 1)
const SCENE_LOAD_TIMEOUT_SECONDS: float = 60.0

var _sceneLoadElapsed: float = 0.0

func _ready() -> void:
	_setupMusic()
	set_process(false)
	_initialLoadingScene.finished.connect(_onInitialLoadingFinished)

	if OS.has_feature("editor"):
		var debugScript: Script = load("res://Scripts/Debug/debug_tools.gd")
		if debugScript == null:
			push_error("Could not load the editor debug tools.")
		else:
			var debugTools: Node = debugScript.new()
			add_child(debugTools)

	GameManager.initializationFinished.connect(_onGameInitializationFinished)
	GameManager.init()

func _setupMusic() -> void:
	_musicPlayer = AudioStreamPlayer.new()
	_musicPlayer.name = "MusicPlayer"
	_musicPlayer.bus = &"Music"
	_musicPlayer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_musicPlayer)

func _onGameInitializationFinished() -> void:
	_gameInitialized = true
	_startInitialMusic()
	_tryStartMainMenu()

func _startInitialMusic() -> void:
	_musicPlayer.volume_linear = 0.0
	_musicPlayer.stream = MENU_MUSIC
	_musicPlayer.play()
	_initialMusicFadeTween = _musicPlayer.create_tween()
	_initialMusicFadeTween.tween_property(
		_musicPlayer,
		"volume_linear",
		1.0,
		INITIAL_MUSIC_FADE_DURATION
	)

func _onInitialLoadingFinished(skipped: bool) -> void:
	_initialLoadingFinished = true
	_initialLoadingSkipped = skipped
	_tryStartMainMenu()

func _tryStartMainMenu() -> void:
	if not _gameInitialized:
		return
	
	if not _initialLoadingFinished:
		return
	
	changeMainScene(_mainMenuPath)
	if _initialLoadingSkipped:
		return

	var mainMenu := _currentScene as CanvasItem
	mainMenu.modulate.a = 0.0
	_mainMenuFadeTween = create_tween()
	_mainMenuFadeTween.tween_property(
		mainMenu,
		"modulate:a",
		1.0,
		INITIAL_MAIN_MENU_FADE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _process(_delta: float) -> void:
	
	## Used to load a Scene asynchronously
	## After calling the [method changeMainScene], the _currentLoadingScene is saved and the ResourceLoader loads the scene
	## When the loader finishes loading the scene, creates it and adds to the SceneContainer
	if _currentLoadingScene != "":
		_sceneLoadElapsed += _delta
		var currentSceneProgress: Array = [0]
		var loadStatus: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(
			_currentLoadingScene,
			currentSceneProgress
		)
		if _loadingScreen: _loadingScreen.updateProgress(currentSceneProgress[0])

		if _sceneLoadElapsed >= SCENE_LOAD_TIMEOUT_SECONDS:
			_handleSceneLoadFailure(
				"Loading timed out after %.0f seconds." % SCENE_LOAD_TIMEOUT_SECONDS
			)
			return
		
		if loadStatus == ResourceLoader.THREAD_LOAD_FAILED:
			_handleSceneLoadFailure("The asynchronous resource load failed.")
			return
		if loadStatus == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_handleSceneLoadFailure("The scene resource is invalid.")
			return
		if loadStatus != ResourceLoader.THREAD_LOAD_LOADED:
			return

		_currentScene = ResourceLoader.load_threaded_get(_currentLoadingScene).instantiate()
		_configureSceneSignals(_currentScene, _currentLoadingScene)

		if len(_currentLoadingSceneParameters) > 0: _currentScene.setup(_currentLoadingSceneParameters)
		_sceneContainer.add_child(_currentScene)
		
		_updateMusic(_currentLoadingScene)

		if _loadingScreen:
			_loadingScreen.queue_free()
			_loadingScreen = null
		_currentLoadingScene = ""
		_currentLoadingSceneParameters.clear()
		_sceneLoadElapsed = 0.0
		set_process(false)

## Function used to change the main scene of the game, inside the SceneContainer
## Loads the scene asynchronously through the ResourceLoader, using the _process method after loading
func changeMainScene(newScenePath: String, loadingScreenEnabled: bool = false, parameters: Dictionary = {}) -> void:
	
	if loadingScreenEnabled:
		## Creates a loading screen during the switch between scenes
		if !_loadingScreen:
			_loadingScreen = ResourceLoader.load(_loadingScreenPath).instantiate()
			add_child(_loadingScreen)
		
		## Removes the previous scene
		if _currentScene:
			_currentScene.queue_free()
		
		var requestError: Error = ResourceLoader.load_threaded_request(newScenePath)
		if requestError != OK:
			_handleSceneLoadFailure(
				"Could not start loading the scene (error %d)." % requestError
			)
			return
		_currentLoadingScene = newScenePath
		_currentLoadingSceneParameters = parameters
		_sceneLoadElapsed = 0.0
		set_process(true)
	else:
		var newScene: Node = ResourceLoader.load(newScenePath).instantiate()
		_configureSceneSignals(newScene, newScenePath)
		
		if len(parameters) > 0: newScene.setup(parameters)
		_sceneContainer.add_child(newScene)
		_updateMusic(newScenePath)
		
		## Removes the previous scene
		if _currentScene:
			_currentScene.queue_free()
		_currentScene = newScene

func _handleSceneLoadFailure(reason: String) -> void:
	push_error("Failed to load scene '%s': %s" % [_currentLoadingScene, reason])
	if is_instance_valid(_loadingScreen):
		_loadingScreen.queue_free()
		_loadingScreen = null
	_currentLoadingScene = ""
	_currentLoadingSceneParameters.clear()
	_sceneLoadElapsed = 0.0
	set_process(false)
	changeMainScene(_mainMenuPath)

## Configures the signals used to change between scenes when a new scene is created
func _configureSceneSignals(newScene: Node, newScenePath: String) -> void:
	if newScenePath == _mainMenuPath:
		newScene.changeToConfiguration.connect(_optionsMenuScene)
		newScene.changeToLevelSelectionMenu.connect(_onPlayPressed)
	if newScenePath == _optionsMenuPath:
		newScene.changeToMainMenu.connect(_mainMenuScene)
	if newScenePath == _packageSelectionMenuPath:
		newScene.changeToMainMenu.connect(_mainMenuScene)
		newScene.selectPackage.connect(_onPackageSelected)
	if newScenePath == _levelSelectionMenuPath:
		if newScene.has_signal("changeToPackageSelection"):
			newScene.changeToPackageSelection.connect(_packageSelectionMenuScene)
		newScene.changeToMainMenu.connect(_packageSelectionMenuScene)
		newScene.selectLevel.connect(_selectLevel)
		newScene.openTutorial.connect(_openTutorial)
	if newScenePath == _levelPath:
		newScene.goToMainMenu.connect(_mainMenuScene)
		newScene.goToLevelSelection.connect(_onLevelExitedToSelection)
		newScene.restartLevelRequested.connect(_restartLevel)
		newScene.nextLevelRequested.connect(_nextLevelScene)
		newScene.goToOptions.connect(_optionsMenuScene)
		newScene.gameCompleted.connect(_onGameCompleted)
	if newScenePath == _tutorialPath:
		if newScene.has_signal("goToMainMenu"):
			newScene.goToMainMenu.connect(_mainMenuScene)
		newScene.goToLevelSelection.connect(_onTutorialExitedToSelection)
		newScene.tutorialCompletedSignal.connect(_onTutorialCompleted)
	if newScenePath == _storyIntroductionPath:
		newScene.storyCompleted.connect(_onStoryCompleted)
	if newScenePath == _storyEndingPath:
		newScene.storyCompleted.connect(_onStoryEndingCompleted)

func _verifyBackingScene() -> bool:
	var currentPlayingLevel: PlayingLevelInfo = GameManager.getCurrentPlayingLevel()
	
	if currentPlayingLevel != null:
		changeMainScene(_levelPath, true, {"levelNumber": currentPlayingLevel.levelInfo.number})
		return true
	
	return false

func _optionsMenuScene() -> void:
	_optionsFromLevel = is_instance_valid(_currentScene) and _currentScene.scene_file_path == _levelPath
	changeMainScene(_optionsMenuPath)

func _packageSelectionMenuScene() -> void:
	changeMainScene(_packageSelectionMenuPath)

func _levelSelectionMenuScene(parameters: Dictionary = {}) -> void:
	changeMainScene(_levelSelectionMenuPath, false, parameters)

func _onPackageSelected(packageNumber: int) -> void:
	_levelSelectionMenuScene({"packageNumber": packageNumber})

func _onLevelExitedToSelection(packageNumber: int) -> void:
	_levelSelectionMenuScene({"packageNumber": packageNumber})

func _onTutorialExitedToSelection() -> void:
	_levelSelectionMenuScene({"packageNumber": 1})

func _onPlayPressed() -> void:
	var levelSave: LevelSave = GameManager.getLevelInfo()
	var debugUnlocked: bool = OS.has_feature("editor") and GameManager.debugUnlockLevels
	if levelSave != null and not levelSave.storyIntroductionSeen and not debugUnlocked:
		levelSave.storyIntroductionSeen = true
		GameManager.setLevelInfo(levelSave)
		if _mainMenuFadeTween != null:
			_mainMenuFadeTween.kill()
		_initialLoadingScene.hide()
		var mainMenu := _currentScene as CanvasItem

		var fadeOutTween := create_tween()
		fadeOutTween.tween_property(
			mainMenu,
			"modulate:a",
			0.0,
			MENU_TO_STORY_FADE_DURATION
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		await fadeOutTween.finished
		if _currentScene != mainMenu:
			return

		changeMainScene(_storyIntroductionPath)
		return

	if levelSave != null and not levelSave.tutorialCompleted and not debugUnlocked:
		changeMainScene(
			_tutorialPath,
			true,
			{"launchLevelAfterCompletion": true}
		)
		return

	_packageSelectionMenuScene()

func _onStoryCompleted() -> void:
	changeMainScene(
		_tutorialPath,
		false,
		{"launchLevelAfterCompletion": true}
	)

func _onGameCompleted() -> void:
	var completedLevel: Node = _currentScene
	if is_instance_valid(_initialLoadingScene):
		_initialLoadingScene.hide()
	var overlay := CanvasLayer.new()
	overlay.layer = 100
	var fade := ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = ENDING_BACKGROUND_COLOR
	fade.color.a = 0.0
	overlay.add_child(fade)
	add_child(overlay)
	var transition := create_tween()
	transition.tween_property(fade, "color:a", 1.0, ENDING_TRANSITION_DURATION)
	await transition.finished
	if _currentScene == completedLevel:
		changeMainScene(_storyEndingPath)
	overlay.queue_free()

func _onStoryEndingCompleted() -> void:
	GameManager.setCurrentPlayingLevel(null)
	changeMainScene(_mainMenuPath)
	var mainMenu := _currentScene as Control
	mainMenu.modulate.a = 0.0
	mainMenu.process_mode = Node.PROCESS_MODE_DISABLED
	_mainMenuFadeTween = create_tween()
	_mainMenuFadeTween.tween_property(
		mainMenu,
		"modulate:a",
		1.0,
		ENDING_TRANSITION_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _mainMenuFadeTween.finished
	if is_instance_valid(mainMenu):
		mainMenu.process_mode = Node.PROCESS_MODE_INHERIT

func _mainMenuScene() -> void:
	if _verifyBackingScene(): return
	changeMainScene(_mainMenuPath)

func _selectLevel(parameters: Dictionary) -> void:
	var levelNumber: int = parameters.get("levelNumber", 1)
	var levelSave: LevelSave = GameManager.getLevelInfo()
	if (
		levelNumber == 1
		and levelSave != null
		and not levelSave.tutorialCompleted
		and levelSave.currentLevelNumber <= 1
		and not (OS.has_feature("editor") and GameManager.debugUnlockLevels)
	):
		changeMainScene(
			_tutorialPath,
			true,
			{"launchLevelAfterCompletion": true}
		)
	else:
		changeMainScene(_levelPath, true, parameters)

func _openTutorial() -> void:
	changeMainScene(
		_tutorialPath,
		true,
		{"launchLevelAfterCompletion": false}
	)

func _onTutorialCompleted(launchLevelAfterCompletion: bool) -> void:
	var levelSave: LevelSave = GameManager.getLevelInfo()
	if levelSave != null:
		levelSave.tutorialCompleted = true
		GameManager.setLevelInfo(levelSave)
	if launchLevelAfterCompletion:
		changeMainScene(_levelPath, true, {"levelNumber": 1})
	else:
		_levelSelectionMenuScene()

func _restartLevel(levelNumber: int) -> void:
	changeMainScene(_levelPath, true, {"levelNumber": levelNumber})

func _nextLevelScene(levelNumber: int) -> void:
	if LevelService.returnLevel(levelNumber) == null:
		_packageSelectionMenuScene()
		return
	changeMainScene(_levelPath, true, {"levelNumber": levelNumber})

## Returns the music that should be playing for each scene (null = silence)
func _getMusicForScene(scenePath: String) -> AudioStream:
	if scenePath == _levelPath or (scenePath == _optionsMenuPath and _optionsFromLevel):
		return LEVEL_MUSIC
	if scenePath in [
		_mainMenuPath,
		_optionsMenuPath,
		_packageSelectionMenuPath,
		_levelSelectionMenuPath
	]:
		return MENU_MUSIC
	return null

## Switches the music only when the track changes,
## so moving between menus doesn't restart it
func _updateMusic(scenePath: String) -> void:
	var targetMusic: AudioStream = _getMusicForScene(scenePath)
	if targetMusic == _musicPlayer.stream and _musicPlayer.playing:
		return
	if _initialMusicFadeTween != null and _initialMusicFadeTween.is_valid():
		_initialMusicFadeTween.kill()
	_musicPlayer.volume_linear = 1.0
	if targetMusic == null:
		_musicPlayer.stop()
		return
	_musicPlayer.stream = targetMusic
	_musicPlayer.play()
