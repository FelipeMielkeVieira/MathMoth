extends Node

@onready var _loadingScreen: Control = $LoadingScreen

## Paths used to instantiate each scene
var _loadingScreenPath: String = "Scenes/UI/LoadingScreen/LoadingScreen.tscn"
var _mainMenuPath: String = "Scenes/UI/MainMenu/MainMenu.tscn"
var _optionsMenuPath: String = "res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn"
var _levelSelectionMenuPath: String = "res://Scenes/UI/LevelSelectionMenu/LevelSelectionMenu.tscn"
var _levelPath: String = "res://Scenes/Levels/Level.tscn"

@onready var _sceneContainer: Node = $SceneContainer
## Path of the current scene to be loaded
var _currentLoadingScene: String = ""
var _currentLoadingSceneParameters = {}
## Current loaded scene node
var _currentScene: Node
var _apiProcessId: int = -1

func _ready() -> void:
	# Initializes the GameManager loading
	GameManager.init()
	#_start_api()
	
	# Loads the MainMenu scene
	changeMainScene(_mainMenuPath)

func _start_api() -> void:
	var backendPath: String = ProjectSettings.globalize_path("res://backend")
	var pythonPath: String

	if OS.get_name() == "Windows":
		pythonPath = backendPath.path_join(".venv/Scripts/python.exe")
	else:
		pythonPath = backendPath.path_join(".venv/bin/python")

	if not FileAccess.file_exists(pythonPath):
		push_error("Python não encontrado: " + pythonPath)
		return

	_apiProcessId = OS.create_process(
		pythonPath,
		PackedStringArray([
			"-m", "uvicorn", "app:app",
			"--host", "127.0.0.1",
			"--port", "8000",
			"--app-dir", backendPath
		]),
		false
	)

func _exit_tree() -> void:
	if _apiProcessId > 0:
		OS.kill(_apiProcessId)

func _process(_delta: float) -> void:
	
	## Used to load a Scene asynchronously
	## After calling the [method changeMainScene], the _currentLoadingScene is saved and the ResourceLoader loads the scene
	## When the loader finishes loading the scene, creates it and adds to the SceneContainer
	if _currentLoadingScene != "":
		var currentSceneProgress: Array = [0]
		ResourceLoader.load_threaded_get_status(_currentLoadingScene, currentSceneProgress)
		if _loadingScreen: _loadingScreen.updateProgress(currentSceneProgress[0])
		
		## Progress is determined between 0 and 1
		if currentSceneProgress[0] >= 1:
			_currentScene = ResourceLoader.load_threaded_get(_currentLoadingScene).instantiate()
			_configureSceneSignals(_currentScene, _currentLoadingScene)
			
			if len(_currentLoadingSceneParameters) > 0: _currentScene.setup(_currentLoadingSceneParameters)
			_sceneContainer.add_child(_currentScene)
			
			if _loadingScreen: _loadingScreen.queue_free()
			_currentLoadingScene = ""
			_currentLoadingSceneParameters.clear()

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
		
		ResourceLoader.load_threaded_request(newScenePath)
		_currentLoadingScene = newScenePath
		_currentLoadingSceneParameters = parameters
	else:
		var newScene: Node = ResourceLoader.load(newScenePath).instantiate()
		_configureSceneSignals(newScene, newScenePath)
		
		if len(parameters) > 0: newScene.setup(parameters)
		_sceneContainer.add_child(newScene)
		
		## Removes the previous scene
		if _currentScene:
			_currentScene.queue_free()
		_currentScene = newScene

## Configures the signals used to change between scenes when a new scene is created
func _configureSceneSignals(newScene: Node, newScenePath: String) -> void:
	if newScenePath == _mainMenuPath:
		newScene.changeToConfiguration.connect(_optionsMenuScene)
		newScene.changeToLevelSelectionMenu.connect(_levelSelectionMenuScene)
	if newScenePath == _optionsMenuPath:
		newScene.changeToMainMenu.connect(_mainMenuScene)
	if newScenePath == _levelSelectionMenuPath:
		newScene.changeToMainMenu.connect(_mainMenuScene)
		newScene.selectLevel.connect(_selectLevel)
	if newScenePath == _levelPath:
		newScene.goToMainMenu.connect(_mainMenuScene)

func _optionsMenuScene() -> void:
	changeMainScene(_optionsMenuPath)

func _levelSelectionMenuScene() -> void:
	changeMainScene(_levelSelectionMenuPath)

func _mainMenuScene() -> void:
	changeMainScene(_mainMenuPath)

func _selectLevel(parameters: Dictionary) -> void:
	changeMainScene(_levelPath, true, parameters)
