extends Node2D

@onready var popupCanvas: CanvasLayer = $UIPopupCanvas

const pausePopup: PackedScene = preload("res://Scenes/UI/Popups/PausePopup/PausePopup.tscn")
const completeLevelPopup: PackedScene = preload("res://Scenes/UI/Popups/CompleteLevelPopup/CompleteLevelPopup.tscn")
const defeatLevelPopup: PackedScene = preload("res://Scenes/UI/Popups/DefeatLevelPopup/DefeatLevelPopup.tscn")
var _currentOpenedPopup: Node2D
var _currentOpenedPopupName: String = ""

@onready var equationResolve: Node2D = $EquationResolve
const painterCanvas = preload("res://Scenes/Levels/PainterCanvas/painterCanvas.tscn")
const typingCanvas = preload("res://Scenes/Levels/TypingCanvas/TypingCanvas.tscn")
const numberAnimation = preload("res://Scenes/Levels/RecognizedNumberAnimation/RecognizedNumberAnimation.tscn")
@onready var resolvedNumberPosition: Marker2D = $ResolvedNumberPosition

## Position where the moth should stop at the end of the level
@onready var mothFinalPosition: Marker2D = $MothFinalPosition

## Scene used to spawn the enemies of the current level
@onready var enemySpawnManager: Node2D = $EnemySpawnManager
@onready var moth: CharacterBody2D = $Moth
@onready var health: Node2D = $Health

@onready var backgroundCanvas: Node2D = $BackgroundCanvas
## Time used for the final ceiling/moth animation
@export var levelEndAnimationDuration: float = 8.0

## True while the normal gameplay is running
var levelStarted: bool = false

## LevelNumber passed as a parameter in the setup method,
## when the Scene is created
var levelNumber: int = 0

## All the information of the current level,
## obtained in the _ready function
var levelInfo: Level

## Signals used on popups to return to menus/restart level
signal goToMainMenu
signal goToLevelSelection
signal goToOptions
signal restartLevelRequested(levelNumber: int)

## Sets parameters before starting the Level
func setup(parameters: Dictionary) -> void:
	if parameters.has("levelNumber"):
		levelNumber = parameters["levelNumber"]

## Called on Scene's instantiation
func _ready() -> void:
	
	var currentPlayingLevel: PlayingLevelInfo = GameManager.getCurrentPlayingLevel()
	if currentPlayingLevel != null:
		GameManager.setCurrentPlayingLevel(null)
	
	_createEquationCanvas()
	
	if currentPlayingLevel != null:
		_loadExistingLevel(currentPlayingLevel)
	else:
		## Gets the current Level info through the LevelService
		levelInfo = LevelService.returnLevel(levelNumber)
		## Passes the LevelInfo to the EnemySpawner
		enemySpawnManager.levelInfo = levelInfo
	
	## Connects the signal emitted when the level is completed
	enemySpawnManager.finishLevelSignal.connect(_levelCompleted)
	
	## Connects the Moth's damage signal to the Health component
	moth.takeDamage.connect(health.takeDamage)
	health.death.connect(_levelDefeat)
	
	_configureImageRecongition()
	## Timer to start the level after 3 seconds
	get_tree().create_timer(3).timeout.connect(_startLevelTimeout)

func _loadExistingLevel(level: PlayingLevelInfo) -> void:
	levelInfo = level.levelInfo
	enemySpawnManager.levelInfo = levelInfo
	enemySpawnManager.setExistingLevelVariables(level.currentWave, level.currentSpawnedEnemies, level.enemiesToSpawn)

func _startLevelTimeout() -> void:
	levelStarted = true
	backgroundCanvas.startLevel()
	enemySpawnManager.startup()

## Based on the configuration, enables painting or typing
func _createEquationCanvas() -> void:
	var configuration: Configuration = GameManager.getConfiguration()
	var canvas: Node2D = null
	
	if configuration.enableEquationTyping: 
		canvas = typingCanvas.instantiate()
		canvas.answerSubmitted.connect(onTypingSubmit)
	else: canvas = painterCanvas.instantiate()
	
	if canvas: equationResolve.add_child(canvas)

## Connects both signals of the ImageRecognitionService
## to local functions
func _configureImageRecongition() -> void:
	ImageRecognitionService.recognitionCompleted.connect(
		onRecognitionCompleted
	)
	
	ImageRecognitionService.recognitionFailed.connect(
		onRecognitionFailed
	)

func _input(event: InputEvent) -> void:
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		_togglePopup("Pause")
		get_viewport().set_input_as_handled()

## Typing scene has returned/submitted a number
func onTypingSubmit(number: int) -> void:
	_numberAnimation(str(number))
	_resolveEquation(int(number))

## Image recognition has completed successfully
func onRecognitionCompleted(number: String) -> void:
	print(number)
	_numberAnimation(number)
	_resolveEquation(int(number))

## Image recognition returned an error
func onRecognitionFailed(number: String) -> void:
	print(number)

## Creates the number animation in the middle screen when a number is submitted
func _numberAnimation(number: String) -> void:
	var animation = numberAnimation.instantiate()
	animation.setup(number)
	animation.global_position = resolvedNumberPosition.global_position
	add_child(animation)

## Searches an existing enemy with the answer for the current sumited number, and destroy them
func _resolveEquation(number: int) -> void:
	var enemies = enemySpawnManager.returnEnemies()
	for enemy in enemies:
		var equation: Equation = enemy.returnEquationObject()
		
		if equation.answer == number:
			enemy.destroy()
			return

## Called by EnemySpawnManager when the level is completed
func _levelCompleted() -> void:
	## Stop normal gameplay
	levelStarted = false
	
	## Start the ceiling and moth animation
	_animateLevelCompletion()

## Animates everything involved in the level completion
func _animateLevelCompletion() -> void:
	
	var ceilingTween: Tween = backgroundCanvas.animateLevelCompletion()
	var mothTween := create_tween()
	
	mothTween.set_trans(Tween.TRANS_QUAD)
	mothTween.set_ease(Tween.EASE_IN_OUT)
	
	mothTween.tween_property(
		moth,
		"global_position",
		mothFinalPosition.global_position,
		levelEndAnimationDuration
	)
	
	ceilingTween.finished.connect(
		_completeLevelAnimationFinished
	)

## Called when the final animation has finished
func _completeLevelAnimationFinished() -> void:
	_togglePopup("Complete")

func _levelDefeat() -> void:
	var mothTween := create_tween()
	
	mothTween.set_trans(Tween.TRANS_QUAD)
	mothTween.set_ease(Tween.EASE_IN_OUT)
	
	mothTween.tween_property(
		moth,
		"global_position",
		mothFinalPosition.global_position,
		levelEndAnimationDuration
	)
	
	mothTween.finished.connect(
		_levelDefeatAnimationFinished
	)

func _levelDefeatAnimationFinished() -> void:
	_togglePopup("Defeat")

func _saveCurrentLevel() -> void:
	var currentPlayingLevel: PlayingLevelInfo = GameManager.getCurrentPlayingLevel()
	if currentPlayingLevel == null: currentPlayingLevel = PlayingLevelInfo.new()
	
	currentPlayingLevel.levelInfo = levelInfo
	currentPlayingLevel.currentWave = enemySpawnManager.currentWave
	currentPlayingLevel.enemiesToSpawn = enemySpawnManager.returnEnemiesToSpawn()
	currentPlayingLevel.currentSpawnedEnemies = enemySpawnManager.returnEnemyStates()
	GameManager.setCurrentPlayingLevel(currentPlayingLevel)

#region PopupHandling

## Opens a Popup inside the UIPopupCanvas layer, and pauses the game
## PopupNames: {Pause, Complete, Defeat}
func _togglePopup(popupName: String):
	
	if _currentOpenedPopup:
		if _currentOpenedPopupName != popupName: return
		
		get_tree().paused = false
		_currentOpenedPopup.queue_free()
		_currentOpenedPopup = null
		return
	
	var popup: Node2D
	if popupName == "Pause": 
		popup = pausePopup.instantiate()
		popup.continueGame.connect(_pauseMenuContinueGame)
		popup.goToOptions.connect(_goToOptions)
		popup.goToMainMenu.connect(_goToMainMenuMethod)
		
	if popupName == "Complete": 
		popup = completeLevelPopup.instantiate()
		popup.goToMainMenu.connect(_goToMainMenuMethod)
	
	if popupName == "Defeat":
		popup = defeatLevelPopup.instantiate()
		popup.restartLevel.connect(_restartLevel)
		popup.levelSelection.connect(_goToLevelSelection)
		popup.goToMainMenu.connect(_goToMainMenuMethod)
	
	popupCanvas.add_child(popup)
	_currentOpenedPopup = popup
	_currentOpenedPopupName = popupName
	
	get_tree().paused = true

## PauseMenu signal to continue the current level
func _pauseMenuContinueGame() -> void:
	get_tree().paused = false
	_togglePopup("Pause")

func _restartLevel() -> void:
	get_tree().paused = false
	restartLevelRequested.emit(levelNumber)

func _goToLevelSelection() -> void:
	get_tree().paused = false
	goToLevelSelection.emit()

## Popups' signal to return to the main menu
func _goToMainMenuMethod() -> void:
	get_tree().paused = false
	goToMainMenu.emit()

func _goToOptions() -> void:
	_saveCurrentLevel()
	get_tree().paused = false
	goToOptions.emit()

#endregion
