extends Node

@onready var _loadingScreen: Control = $LoadingScreen

## Paths used to instantiate each scene
var _loadingScreenPath: String = "Scenes/UI/LoadingScreen/LoadingScreen.tscn"
var _mainMenuPath: String = "Scenes/UI/MainMenu/MainMenu.tscn"
var _optionsMenuPath: String = "res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn"

@onready var _sceneContainer: Node = $SceneContainer
## Path of the current scene to be loaded
var _currentLoadingScene: String = ""
## Current loaded scene node
var _currentScene: Node

func _ready() -> void:
	# Initializes the GameManager loading
	GameManager.init()
	
	# Loads the MainMenu scene
	changeMainScene(_mainMenuPath)

func _process(_delta: float) -> void:
	
	## Used to load a Scene asynchronously
	## After calling the [method changeMainScene], the _currentLoadingScene is saved and the ResourceLoader loads the scene
	## When the loader finishes loading the scene, creates it and adds to the SceneContainer
	if _currentLoadingScene != "":
		var currentSceneProgress: Array = [0]
		ResourceLoader.load_threaded_get_status(_currentLoadingScene, currentSceneProgress)
		
		## Progress is determined between 0 and 1
		if currentSceneProgress[0] >= 1:
			_currentScene = ResourceLoader.load_threaded_get(_currentLoadingScene).instantiate()
			_configureSceneSignals(_currentLoadingScene)
			_sceneContainer.add_child(_currentScene)
			
			if _loadingScreen: _loadingScreen.queue_free()
			_currentLoadingScene = ""

## Function used to change the main scene of the game, inside the SceneContainer
## Loads the scene asynchronously through the ResourceLoader, using the _process method after loading
func changeMainScene(newScenePath: String) -> void:
	## Creates a loading screen during the switch between scenes
	if !_loadingScreen:
		_loadingScreen = ResourceLoader.load(_loadingScreenPath).instantiate()
		add_child(_loadingScreen)
	
	## Removes the previous scene
	if _currentScene:
		_currentScene.queue_free()
	
	ResourceLoader.load_threaded_request(newScenePath)
	_currentLoadingScene = newScenePath

## Configures the signals used to change between scenes when a new scene is created
func _configureSceneSignals(newScenePath: String):
	if newScenePath == _mainMenuPath:
		_currentScene.changeToConfiguration.connect(_optionsMenuScene)
	if newScenePath == _optionsMenuPath:
		_currentScene.changeToMainMenu.connect(_mainMenuScene)

func _optionsMenuScene() -> void:
	changeMainScene(_optionsMenuPath)

func _mainMenuScene() -> void:
	changeMainScene(_mainMenuPath)
