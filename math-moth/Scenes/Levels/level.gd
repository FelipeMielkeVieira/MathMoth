extends Node2D

@onready var popupCanvas: CanvasLayer = $UIPopupCanvas
@onready var bookButtonCanvas: CanvasLayer = $BookButtonCanvas
@onready var pauseButtonCanvas: CanvasLayer = $PauseButtonCanvas
@onready var bookButton: Button = $BookButtonCanvas/BookButton
@onready var pauseButton: Button = $PauseButtonCanvas/PauseButton


const pausePopup: PackedScene = preload("res://Scenes/UI/Popups/PausePopup/PausePopup.tscn")
const finalChallengePopup: PackedScene = preload("res://Scenes/UI/Popups/FinalChallengePopup/FinalChallengePopup.tscn")
const completeLevelPopup: PackedScene = preload("res://Scenes/UI/Popups/CompleteLevelPopup/CompleteLevelPopup.tscn")
const defeatLevelPopup: PackedScene = preload("res://Scenes/UI/Popups/DefeatLevelPopup/DefeatLevelPopup.tscn")
const bookPopup = preload("res://Scenes/UI/Popups/BookPopup/BookPopup.tscn")
const confirmationPopup: PackedScene = preload("res://Scenes/UI/Popups/ConfirmationPopup/ConfirmationPopup.tscn")
var _currentOpenedPopup: Node2D
var _currentOpenedPopupName: String = ""
var _confirmationPopup: Node2D
var _bookPopup: Node2D
var _currentNumberAnimationLabel: Label

const correctAnswerSound: AudioStream = preload("res://Assets/Sons/Sons do Jogo/Som de acerto.wav")
const wrongAnswerSound: AudioStream = preload("res://Assets/Sons/Sons do Jogo/Som de erro.wav")
const victorySound: AudioStream = preload("res://Assets/Sons/Sons do Jogo/Som de vitoria.wav")
const defeatSound: AudioStream = preload("res://Assets/Sons/Sons do Jogo/Som de derrota.wav")
const damageSound: AudioStream = preload("res://Assets/Sons/Sons do Jogo/Som de dano.wav")

var _correctAnswerPlayer: AudioStreamPlayer
var _wrongAnswerPlayer: AudioStreamPlayer
var _victoryPlayer: AudioStreamPlayer
var _defeatPlayer: AudioStreamPlayer
var _damagePlayer: AudioStreamPlayer

@onready var equationResolve: Node2D = $EquationResolve
const painterCanvas = preload("res://Scenes/Levels/PainterCanvas/painterCanvas.tscn")
const typingCanvas = preload("res://Scenes/Levels/TypingCanvas/TypingCanvas.tscn")
const numberAnimation = preload("res://Scenes/Levels/RecognizedNumberAnimation/RecognizedNumberAnimation.tscn")
const warningLabel = preload("res://Scenes/Levels/WarningLabel/WarningLabel.tscn")
const LevelStartAnimationScript = preload("res://Scenes/Levels/LevelStartAnimation/level_start_animation.gd")
const projectileScene: PackedScene = preload("res://Scenes/Characters/Moth/Projectile/Projectile.tscn")
@onready var resolvedNumberPosition: Marker2D = $GlobalPositions/ResolvedNumberPosition
@onready var warningLabelPosition: Marker2D = $GlobalPositions/WarningLabelPosition

## Position where the moth should stop at the end of the level
@onready var mothFinalPosition: Marker2D = $MothFinalPosition

## Scene used to spawn the enemies of the current level
@onready var enemySpawnManager: Node2D = $EnemySpawnManager
@onready var moth: CharacterBody2D = $Moth
@onready var health: Node2D = $IconsUI/Health

@onready var backgroundCanvas: Node2D = $BackgroundCanvas
@onready var levelStartAnimation: LevelStartAnimationScript = $LevelStartAnimation
## Time used for the final ceiling/moth animation
@export var levelEndAnimationDuration: float = 8.0

const START_TIMER_DURATION: float = 3.0
const FINAL_CHALLENGE_LEVEL: int = 25
const PACKAGE_INTRO_DELAY: float = 0.4
const DIVISION_BOOK_PAGE_KEY: String = "division"
const SQUARE_ROOTS_BOOK_PAGE_KEY: String = "square_roots"
const PAINTER_CANVAS_ENEMY_SPEED_MULTIPLIER: float = 1.0
const TYPING_CANVAS_ENEMY_SPEED_MULTIPLIER: float = 1.15
const MOTH_DEFEAT_Z_INDEX: int = 5
const ENEMY_EQUATION_GROUP: StringName = &"EnemyEquationComponents"
const PAINTER_INPUT_BLOCKER_GROUP: StringName = &"PainterInputBlockers"

## True while the normal gameplay is running
var levelStarted: bool = false

## LevelNumber passed as a parameter in the setup method,
## when the Scene is created
var levelNumber: int = 0

## All the information of the current level,
## obtained in the _ready function
var levelInfo: Level
var _startTimerFinished: bool = false
var _enemySpawnerPrepared: bool = false
var _mothFloorSpawnPosition: Vector2
var _endingAnimationStarted: bool = false
var _warningLabelShown: bool = false
var _attemptStarted: bool = false

## Signals used on popups to return to menus/restart level
signal goToMainMenu
signal goToLevelSelection(packageNumber: int)
signal goToOptions
signal restartLevelRequested(levelNumber: int)
signal nextLevelRequested(levelNumber: int)
signal gameCompleted
signal _bookPopupClosed
signal _finalChallengeClosed

## Sets parameters before starting the Level
func setup(parameters: Dictionary) -> void:
	if parameters.has("levelNumber"):
		levelNumber = parameters["levelNumber"]

## Plays the damage sound whenever the Moth is hit by an enemy
func _onMothTakeDamage() -> void:
	_damagePlayer.play()

## Called on Scene's instantiation
func _ready() -> void:
	_correctAnswerPlayer = AudioStreamPlayer.new()
	_correctAnswerPlayer.stream = correctAnswerSound
	_correctAnswerPlayer.bus = &"SoundEffects"
	_correctAnswerPlayer.volume_db = -9.0
	_correctAnswerPlayer.max_polyphony = 4
	add_child(_correctAnswerPlayer)

	_wrongAnswerPlayer = AudioStreamPlayer.new()
	_wrongAnswerPlayer.stream = wrongAnswerSound
	_wrongAnswerPlayer.bus = &"SoundEffects"
	_wrongAnswerPlayer.volume_db = -9.0
	_wrongAnswerPlayer.max_polyphony = 4
	add_child(_wrongAnswerPlayer)
	
	_victoryPlayer = AudioStreamPlayer.new()
	_victoryPlayer.stream = victorySound
	_victoryPlayer.bus = &"SoundEffects"
	_victoryPlayer.volume_db = -8.0
	_victoryPlayer.process_mode = Node.PROCESS_MODE_ALWAYS   # toca mesmo com o jogo pausado
	add_child(_victoryPlayer)

	_defeatPlayer = AudioStreamPlayer.new()
	_defeatPlayer.stream = defeatSound
	_defeatPlayer.bus = &"SoundEffects"
	_defeatPlayer.volume_db = -5.0
	_defeatPlayer.process_mode = Node.PROCESS_MODE_ALWAYS    # toca mesmo com o jogo pausado
	add_child(_defeatPlayer)

	_damagePlayer = AudioStreamPlayer.new()
	_damagePlayer.stream = damageSound
	_damagePlayer.bus = &"SoundEffects"
	_damagePlayer.volume_db = -5.0
	_damagePlayer.max_polyphony = 3
	add_child(_damagePlayer)
	
	_mothFloorSpawnPosition = moth.global_position
	bookButton.add_to_group(PAINTER_INPUT_BLOCKER_GROUP)
	pauseButton.add_to_group(PAINTER_INPUT_BLOCKER_GROUP)
	
	var currentPlayingLevel: PlayingLevelInfo = GameManager.getCurrentPlayingLevel()
	if currentPlayingLevel != null:
		_attemptStarted = currentPlayingLevel.statisticsAttemptStarted
		_warningLabelShown = currentPlayingLevel.warningLabelShown
		GameManager.setCurrentPlayingLevel(null)
	
	if currentPlayingLevel != null:
		levelInfo = currentPlayingLevel.levelInfo
	else:
		## Gets the current Level info through the LevelService
		levelInfo = LevelService.returnLevel(levelNumber)

	_createEquationCanvas()
	MathService.setCurrentLevel(levelInfo.number, levelInfo.packageNumber)

	backgroundCanvas.setup(levelInfo.packageNumber)
	if currentPlayingLevel != null:
		_loadExistingLevel(currentPlayingLevel)
	else:
		## Passes the LevelInfo to the EnemySpawner
		enemySpawnManager.levelInfo = levelInfo
	
	## Connects the signal emitted when the level is completed
	enemySpawnManager.finishLevelSignal.connect(_levelCompleted)
	enemySpawnManager.waveStarted.connect(_onWaveStarted)
	enemySpawnManager.preparationCompleted.connect(_onEnemySpawnerPrepared)
	enemySpawnManager.preparationFailed.connect(_onEnemySpawnerPreparationFailed)
	enemySpawnManager.enemyDefeated.connect(_onEnemyDefeated)
	
	## Connects the Moth's damage signal to the Health component
	moth.damageAttributed.connect(_onMothDamageAttributed)
	moth.takeDamage.connect(health.takeDamage)
	moth.takeDamage.connect(_onMothTakeDamage)
	health.death.connect(_levelDefeat)
	health.setLevel(levelInfo.number)
	if levelInfo.packageNumber == 5:
		health.levelNumberLabel.add_theme_color_override("font_color", Color.BLACK)
	
	_configureImageRecongition()
	enemySpawnManager.startup()
	var bookPageIntroKey: String = _getBookPageIntroKey()
	if _shouldShowPackageIntro():
		await _showPackageIntro()
	elif not bookPageIntroKey.is_empty():
		await _showBookPageIntro(bookPageIntroKey)
	if levelNumber == FINAL_CHALLENGE_LEVEL and currentPlayingLevel == null:
		_togglePopup("FinalChallenge")
		await _finalChallengeClosed
	levelStartAnimation.play(START_TIMER_DURATION)
	## Timer to start the level after the countdown
	get_tree().create_timer(START_TIMER_DURATION, false).timeout.connect(_startLevelTimeout)

func _exit_tree() -> void:
	SaveGameService.saveStatistics()

func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_WM_WINDOW_FOCUS_OUT
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT
	):
		_pauseForWindowFocusLoss()

func _pauseForWindowFocusLoss() -> void:
	if (
		not is_node_ready()
		or levelInfo == null
		or _endingAnimationStarted
		or is_instance_valid(_currentOpenedPopup)
		or is_instance_valid(_bookPopup)
	):
		return

	_togglePopup("Pause")

func _input(event: InputEvent) -> void:
	if levelNumber == FINAL_CHALLENGE_LEVEL and _endingAnimationStarted:
		return
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_confirmationPopup):
			_onConfirmationPopupCancelled()
		elif is_instance_valid(_bookPopup):
			_closeBookPopup()
		else:
			_togglePopup("Pause")
		get_viewport().set_input_as_handled()

#region Initial Configuration

func _loadExistingLevel(level: PlayingLevelInfo) -> void:
	enemySpawnManager.levelInfo = levelInfo
	enemySpawnManager.setExistingLevelVariables(level.currentWave, level.currentSpawnedEnemies, level.enemiesToSpawn)
	health.restoreState(level.currentHealth, level.healthCreationCompleted)
	backgroundCanvas.restoreState(
		level.backgroundFloorPosition,
		level.backgroundScrollOffset,
		level.backgroundWindowStates,
		level.backgroundWindowTimeUntilNext
	)
	moth.global_position = level.mothPosition
	if level.mothAboveFloor:
		moth.global_position = _mothFloorSpawnPosition

func _startLevelTimeout() -> void:
	_startTimerFinished = true
	_tryStartLevel()

func _onEnemySpawnerPrepared() -> void:
	_enemySpawnerPrepared = true
	_tryStartLevel()

func _onEnemySpawnerPreparationFailed(errorMessage: String) -> void:
	levelStarted = false
	enemySpawnManager.stopLevelActivity()
	if _currentOpenedPopupName == "FinalChallenge":
		get_tree().paused = false
	push_error("Could not prepare level %d: %s" % [levelNumber, errorMessage])
	goToLevelSelection.emit(levelInfo.packageNumber)

func _tryStartLevel() -> void:
	if not _startTimerFinished or not _enemySpawnerPrepared:
		return

	if not _attemptStarted:
		_attemptStarted = true
		SaveGameService.recordLevelStarted()
	levelStarted = true
	_onWaveStarted(enemySpawnManager.currentWave)
	backgroundCanvas.startLevel()
	enemySpawnManager.startSpawning()

func _onEnemyDefeated(enemy: Enemy) -> void:
	if levelStarted:
		SaveGameService.recordEnemyDefeated(_getEnemyStatisticsType(enemy))

func _onMothDamageAttributed(source: Enemy) -> void:
	if not levelStarted or health.life <= 0:
		return
	var enemyType: String = "Unknown"
	var contentNumber: int = 0
	if is_instance_valid(source):
		enemyType = _getEnemyStatisticsType(source)
		contentNumber = source._equationContent
	SaveGameService.recordLifeLost(enemyType, contentNumber)

func _getEnemyStatisticsType(enemy: Enemy) -> String:
	var enemyType: String = enemy.scene_file_path.get_base_dir().get_file()
	if enemyType.is_empty():
		push_warning("Cannot identify the enemy type for statistics.")
		return "Unknown"
	return enemyType

func _onWaveStarted(number: int) -> void:
	var lastWave: int = 0
	for wave in levelInfo.waves:
		lastWave = maxi(lastWave, int(wave["order"]))
	backgroundCanvas.windowSpawningEnabled = number < lastWave

## Based on the configuration, enables painting or typing
func _createEquationCanvas() -> void:
	var configuration: Configuration = GameManager.getConfiguration()
	var canvas: Node = null
	
	if configuration.enableEquationTyping:
		canvas = typingCanvas.instantiate()
		canvas.connect("answerSubmitted", onTypingSubmit)
		enemySpawnManager.movementSpeedMultiplier = TYPING_CANVAS_ENEMY_SPEED_MULTIPLIER
	else: 
		var backendPID: int = GameManager.getBackendPID()
		## If the API is not running properly, forces the Typing canvas
		if backendPID == -1:
			canvas = typingCanvas.instantiate()
			canvas.connect("answerSubmitted", onTypingSubmit)
			enemySpawnManager.movementSpeedMultiplier = TYPING_CANVAS_ENEMY_SPEED_MULTIPLIER
			_apiErrorWarning()
		else:
			canvas = painterCanvas.instantiate()
			enemySpawnManager.movementSpeedMultiplier = PAINTER_CANVAS_ENEMY_SPEED_MULTIPLIER
	
	if canvas: equationResolve.add_child(canvas)

func _apiErrorWarning() -> void:
	if _warningLabelShown:
		return
	_warningLabelShown = true

	var warning = warningLabel.instantiate()
	var textColor: Color = Color.BLACK if levelInfo.packageNumber == 5 else Color.WHITE
	warning.setup("Erro no reconhecimento de imagens desenhadas. Modo de digitação ativado", 5, textColor)
	warning.global_position = warningLabelPosition.global_position
	add_child(warning)

## Connects both signals of the ImageRecognitionService
## to local functions
func _configureImageRecongition() -> void:
	ImageRecognitionService.recognitionCompleted.connect(
		onRecognitionCompleted
	)
	
	ImageRecognitionService.recognitionFailed.connect(
		onRecognitionFailed
	)

#endregion

#region Equation Resolving

## Typing scene has returned/submitted a number
func onTypingSubmit(number: int) -> void:
	_resolveEquation(int(number))

## Image recognition has completed successfully
func onRecognitionCompleted(number: String) -> void:
	if number.is_valid_int():
		var recognizedNumber: int = int(number)
		if recognizedNumber > 0:
			_resolveEquation(recognizedNumber)
		else:
			push_warning("Image recognition returned a non-positive answer: %s" % number)

## Image recognition returned an error
func onRecognitionFailed(error: String) -> void:
	print(error)

## Creates the number animation in the middle screen when a number is submitted
func _numberAnimation(number: String, animationIndex: int) -> void:
	if is_instance_valid(_currentNumberAnimationLabel):
		_currentNumberAnimationLabel.hide()

	var animation: Node2D = numberAnimation.instantiate()
	animation.setup(number, animationIndex)
	if levelInfo.packageNumber == 5 and animationIndex == 1:
		animation.get_node("NumberLabel").add_theme_color_override("font_color", Color.BLACK)
	animation.global_position = resolvedNumberPosition.global_position
	add_child(animation)
	_currentNumberAnimationLabel = animation.get_node("NumberLabel") as Label

## Searches an existing enemy with the answer for the current sumited number, and destroy them
func _resolveEquation(number: int) -> void:
	var enemies = enemySpawnManager.returnEnemies()
	var anyEnemyFound: bool = false

	for enemy in enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy.canReceiveEquationHit():
			continue
		if not enemy.isVisibleOnScreen():
			continue

		var equation: Equation = enemy.returnEquationObject()
		
		if equation != null && equation.answer == number:
			var projectile := projectileScene.instantiate() as Node2D
			if projectile == null:
				push_error("Could not instantiate the Moth Projectile scene.")
				enemy.receiveEquationHit()
				anyEnemyFound = true
				continue

			add_child(projectile)
			var connectionError: Error = projectile.connect(
				"target_reached",
				Callable(enemy, "receiveEquationHit"),
				CONNECT_ONE_SHOT
			)
			if connectionError != OK:
				push_error("Could not connect the Moth Projectile impact to the enemy.")
				projectile.queue_free()
				enemy.receiveEquationHit()
				anyEnemyFound = true
				continue

			projectile.call("launch", moth.global_position, enemy.global_position)
			anyEnemyFound = true
	
	if anyEnemyFound: _numberAnimation(str(number), 1)
	else: _numberAnimation(str(number), 2)
	
	if anyEnemyFound:
		_numberAnimation(str(number), 1)
		_correctAnswerPlayer.play()
	else:
		_numberAnimation(str(number), 2)
		_wrongAnswerPlayer.play()

#endregion

#region Level Completion

func _saveCurrentLevel() -> void:
	var currentPlayingLevel: PlayingLevelInfo = GameManager.getCurrentPlayingLevel()
	if currentPlayingLevel == null: currentPlayingLevel = PlayingLevelInfo.new()
	
	currentPlayingLevel.levelInfo = levelInfo
	currentPlayingLevel.currentWave = enemySpawnManager.currentWave
	currentPlayingLevel.enemiesToSpawn = enemySpawnManager.returnEnemiesToSpawn()
	currentPlayingLevel.currentSpawnedEnemies = enemySpawnManager.returnEnemyStates()
	currentPlayingLevel.currentHealth = health.life
	currentPlayingLevel.healthCreationCompleted = health.creationAnimationCompleted
	var backgroundState: Dictionary = backgroundCanvas.getSaveState()
	currentPlayingLevel.backgroundFloorPosition = backgroundState["floorPosition"]
	currentPlayingLevel.backgroundScrollOffset = backgroundState["scrollOffset"]
	currentPlayingLevel.backgroundWindowStates = backgroundState["windows"]
	currentPlayingLevel.backgroundWindowTimeUntilNext = backgroundState["windowTimeUntilNext"]
	currentPlayingLevel.mothPosition = moth.global_position
	currentPlayingLevel.mothAboveFloor = backgroundCanvas.isMothAboveFloor(moth.global_position)
	currentPlayingLevel.warningLabelShown = _warningLabelShown
	currentPlayingLevel.statisticsAttemptStarted = _attemptStarted
	GameManager.setCurrentPlayingLevel(currentPlayingLevel)

## Called by EnemySpawnManager when the level is completed
func _levelCompleted() -> void:
	if _endingAnimationStarted:
		return
	_endingAnimationStarted = true
	SaveGameService.recordLevelCompleted(levelNumber)
	SaveGameService.saveStatistics()
	## Stop normal gameplay
	levelStarted = false
	enemySpawnManager.stopLevelActivity()
	
	## Start the ceiling and moth animation
	if LevelService.isLastLevelInPackage(levelNumber):
		backgroundCanvas.showLamp()
	_animateLevelCompletion()
	
	## Save the level completion in the GameManager
	var levelSave: LevelSave = GameManager.getLevelInfo()
	levelSave.currentLevelNumber = maxi(levelSave.currentLevelNumber, levelNumber + 1)
	GameManager.setLevelInfo(levelSave)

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
	
	if levelNumber == FINAL_CHALLENGE_LEVEL:
		await mothTween.finished
		if ceilingTween.is_running():
			await ceilingTween.finished
		_completeLevelAnimationFinished()
	else:
		ceilingTween.finished.connect(_completeLevelAnimationFinished)

## Called when the final animation has finished
func _completeLevelAnimationFinished() -> void:
	_victoryPlayer.play()
	if levelNumber == FINAL_CHALLENGE_LEVEL:
		gameCompleted.emit()
		return
	_togglePopup("Complete")

func _levelDefeat() -> void:
	if _endingAnimationStarted:
		return
	_endingAnimationStarted = true
	SaveGameService.recordLevelLost(levelNumber)
	SaveGameService.saveStatistics()
	moth.z_index = MOTH_DEFEAT_Z_INDEX
	levelStarted = false
	enemySpawnManager.stopLevelActivity()
	backgroundCanvas.stopLevel()

	var viewportSize: Vector2 = get_viewport_rect().size
	var screenCenter := viewportSize / 2.0
	var fallPosition := Vector2(screenCenter.x, viewportSize.y + mothFinalPosition.global_position.y)
	var mothTween := create_tween()
	
	mothTween.set_trans(Tween.TRANS_QUAD)
	mothTween.set_ease(Tween.EASE_IN_OUT)
	mothTween.tween_property(
		moth,
		"global_position",
		screenCenter,
		1.6
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	mothTween.tween_property(
		moth,
		"global_position",
		fallPosition,
		0.4
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	mothTween.finished.connect(
		_levelDefeatAnimationFinished
	)

func _levelDefeatAnimationFinished() -> void:
	await get_tree().create_timer(0.5).timeout
	_defeatPlayer.play()
	_togglePopup("Defeat")

#endregion

#region PopupHandling

## Opens a Popup inside the UIPopupCanvas layer, and pauses the game
## PopupNames: {Pause, Complete, Defeat}
func _togglePopup(popupName: String):
	
	if _currentOpenedPopup:
		if _currentOpenedPopupName != popupName: return
		
		var wasPausePopup: bool = _currentOpenedPopupName == "Pause"
		get_tree().paused = false
		_currentOpenedPopup.queue_free()
		_currentOpenedPopup = null
		if popupName == "Pause":
			pauseButtonCanvas.layer = 0
		if wasPausePopup:
			_setEnemyEquationsVisible(true)
			_restoreEquationCanvasFocus()
		return
	
	var popup: Node2D
	if popupName == "Pause": 
		popup = pausePopup.instantiate()
		popup.call("setPackageNumber", levelInfo.packageNumber)
		popup.continueGame.connect(_pauseMenuContinueGame)
		popup.restartLevel.connect(_restartLevel)
		popup.goToOptions.connect(_goToOptions)
		popup.goToMainMenu.connect(_onPauseMenuGoToMainMenu)

	if popupName == "FinalChallenge":
		popup = finalChallengePopup.instantiate()
		popup.call("setPackageNumber", levelInfo.packageNumber)
		popup.continueGame.connect(_closeFinalChallenge)
		
	if popupName == "Complete": 
		popup = completeLevelPopup.instantiate()
		popup.call("setNextLevelAvailable", LevelService.returnLevel(levelNumber + 1) != null)
		popup.nextLevel.connect(_nextLevel)
		popup.levelSelection.connect(_goToLevelSelection)
		popup.goToMainMenu.connect(_goToMainMenuMethod)
	
	if popupName == "Defeat":
		popup = defeatLevelPopup.instantiate()
		popup.restartLevel.connect(_restartLevel)
		popup.levelSelection.connect(_goToLevelSelection)
		popup.goToMainMenu.connect(_goToMainMenuMethod)
	
	popupCanvas.add_child(popup)
	_currentOpenedPopup = popup
	_currentOpenedPopupName = popupName
	if popupName == "Pause":
		_setEnemyEquationsVisible(false)
		pauseButtonCanvas.layer = popupCanvas.layer + 1
	
	get_tree().paused = true

func _setEnemyEquationsVisible(shouldBeVisible: bool) -> void:
	for equationComponent in get_tree().get_nodes_in_group(ENEMY_EQUATION_GROUP):
		equationComponent.visible = shouldBeVisible

## PauseMenu signal to continue the current level
func _pauseMenuContinueGame() -> void:
	get_tree().paused = false
	_togglePopup("Pause")

func _closeFinalChallenge() -> void:
	_togglePopup("FinalChallenge")
	_finalChallengeClosed.emit()
	_restoreEquationCanvasFocus()

func _restartLevel() -> void:
	get_tree().paused = false
	restartLevelRequested.emit(levelNumber)

func _nextLevel() -> void:
	var packageConcluded: bool = LevelService.isLastLevelInPackage(levelNumber)
	_togglePopup("Complete")
	await get_tree().process_frame

	if packageConcluded:
		await backgroundCanvas.turnLampOff()
		var mothFlightTween: Tween = _animateMothLeavingToFindNextLamp()
		await mothFlightTween.finished
	nextLevelRequested.emit(levelNumber + 1)

func _animateMothLeavingToFindNextLamp() -> Tween:
	var viewportSize: Vector2 = get_viewport_rect().size
	var startPosition: Vector2 = moth.global_position
	var controlPointOne := startPosition + Vector2(85.0, -100.0)
	var endPosition := Vector2(viewportSize.x + 70.0, viewportSize.y * 0.35)
	var controlPointTwo := endPosition + Vector2(-100.0, -45.0)
	var sprite: AnimatedSprite2D = moth.get_node("Sprite2D") as AnimatedSprite2D
	var flightDuration: float = 1.8

	var flightTween := create_tween()
	flightTween.set_trans(Tween.TRANS_CUBIC)
	flightTween.set_ease(Tween.EASE_IN_OUT)
	flightTween.tween_method(
		_setMothFlightPosition.bind(startPosition, controlPointOne, controlPointTwo, endPosition),
		0.0,
		1.0,
		flightDuration
	)
	flightTween.parallel().tween_property(sprite, "rotation", PI / 2.0, 0.45)
	flightTween.parallel().tween_property(sprite, "scale", sprite.scale * 0.65, flightDuration)
	return flightTween

func _setMothFlightPosition(
	progress: float,
	startPosition: Vector2,
	controlPointOne: Vector2,
	controlPointTwo: Vector2,
	endPosition: Vector2
) -> void:
	var inverseProgress: float = 1.0 - progress
	moth.global_position = (
		inverseProgress * inverseProgress * inverseProgress * startPosition
		+ 3.0 * inverseProgress * inverseProgress * progress * controlPointOne
		+ 3.0 * inverseProgress * progress * progress * controlPointTwo
		+ progress * progress * progress * endPosition
	)

func _goToLevelSelection() -> void:
	get_tree().paused = false
	goToLevelSelection.emit(levelInfo.packageNumber)

func _onPauseMenuGoToMainMenu() -> void:
	if not _endingAnimationStarted:
		_openConfirmationPopup(
			"Deseja voltar ao menu principal?",
			"Seu progresso será perdido."
		)
	else:
		_goToMainMenuMethod()

func _openConfirmationPopup(title: String, message: String) -> void:
	if is_instance_valid(_confirmationPopup):
		return
	
	_confirmationPopup = confirmationPopup.instantiate()
	_confirmationPopup.setup(title, message)
	_confirmationPopup.confirmed.connect(_onConfirmationPopupConfirmed)
	_confirmationPopup.cancelled.connect(_onConfirmationPopupCancelled)
	
	if is_instance_valid(_currentOpenedPopup):
		_currentOpenedPopup.visible = false
	
	popupCanvas.add_child(_confirmationPopup)

func _onConfirmationPopupCancelled() -> void:
	if is_instance_valid(_confirmationPopup):
		_confirmationPopup.queue_free()
		_confirmationPopup = null
	
	if is_instance_valid(_currentOpenedPopup):
		_currentOpenedPopup.visible = true

func _onConfirmationPopupConfirmed() -> void:
	if is_instance_valid(_confirmationPopup):
		_confirmationPopup.queue_free()
		_confirmationPopup = null
	
	if is_instance_valid(_currentOpenedPopup):
		_currentOpenedPopup.queue_free()
		_currentOpenedPopup = null
		_currentOpenedPopupName = ""
		pauseButtonCanvas.layer = 0
	
	_goToMainMenuMethod()

## Popups' signal to return to the main menu
func _goToMainMenuMethod() -> void:
	GameManager.setCurrentPlayingLevel(null)
	get_tree().paused = false
	goToMainMenu.emit()

func _goToOptions() -> void:
	_saveCurrentLevel()
	get_tree().paused = false
	goToOptions.emit()

func _on_pause_button_pressed() -> void:
	if levelNumber == FINAL_CHALLENGE_LEVEL and _endingAnimationStarted:
		return
	if is_instance_valid(_confirmationPopup):
		_onConfirmationPopupCancelled()
		return
	_togglePopup("Pause")

#endregion

#region Book Handling

func _shouldShowPackageIntro() -> bool:
	if not LevelService.isFirstLevelInPackage(levelNumber):
		return false

	var levelSave: LevelSave = GameManager.getLevelInfo()
	return (
		levelSave != null
		and not levelSave.introducedPackageNumbers.has(levelInfo.packageNumber)
	)

func _getBookPageIntroKey() -> String:
	var pageKey: String = ""
	if levelNumber == 8 and levelInfo.packageNumber == 2:
		pageKey = DIVISION_BOOK_PAGE_KEY
	elif levelNumber == 18 and levelInfo.packageNumber == 4:
		pageKey = SQUARE_ROOTS_BOOK_PAGE_KEY
	var levelSave: LevelSave = GameManager.getLevelInfo()
	if (
		levelSave != null
		and not pageKey.is_empty()
		and not levelSave.introducedBookPageKeys.has(pageKey)
	):
		return pageKey
	return ""

func _showPackageIntro() -> void:
	var levelSave: LevelSave = GameManager.getLevelInfo()
	if levelSave == null:
		return

	levelSave.introducedPackageNumbers.append(levelInfo.packageNumber)
	GameManager.setLevelInfo(levelSave)

	await get_tree().create_timer(PACKAGE_INTRO_DELAY).timeout
	_openBookPopup()
	await _bookPopupClosed

func _showBookPageIntro(pageKey: String) -> void:
	var levelSave: LevelSave = GameManager.getLevelInfo()
	if levelSave == null:
		return

	levelSave.introducedBookPageKeys.append(pageKey)
	GameManager.setLevelInfo(levelSave)

	await get_tree().create_timer(PACKAGE_INTRO_DELAY).timeout
	_openBookPopup(pageKey)
	await _bookPopupClosed

func _on_book_button_pressed() -> void:
	if levelNumber == FINAL_CHALLENGE_LEVEL and _endingAnimationStarted:
		return
	if is_instance_valid(_bookPopup):
		_closeBookPopup()
	else:
		_openBookPopup()

func _openBookPopup(initialPageKey: String = "") -> void:
	_bookPopup = bookPopup.instantiate()
	_bookPopup.position = Vector2(0.0, -8.0)
	_bookPopup.modulate.a = 0.0

	_bookPopup.call("setPackageNumber", levelInfo.packageNumber)
	if not initialPageKey.is_empty():
		_bookPopup.call("setPageKey", initialPageKey)
	_bookPopup.exit.connect(_closeBookPopup)
	popupCanvas.add_child(_bookPopup)
	bookButtonCanvas.layer = popupCanvas.layer + 1
	_setEnemyEquationsVisible(false)

	get_tree().paused = true
	var openTween: Tween = _bookPopup.create_tween()
	openTween.tween_property(
		_bookPopup,
		"position",
		Vector2.ZERO,
		0.24
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	openTween.parallel().tween_property(_bookPopup, "modulate:a", 1.0, 0.2)

func _closeBookPopup() -> void:
	get_tree().paused = false
	if is_instance_valid(_bookPopup):
		_bookPopup.queue_free()
	_bookPopup = null
	bookButtonCanvas.layer = 0
	_setEnemyEquationsVisible(true)
	_bookPopupClosed.emit()

	_restoreEquationCanvasFocus()

func _restoreEquationCanvasFocus() -> void:
	var typingCanvasNode: Node = equationResolve.get_node_or_null("TypingCanvas")
	var painterCanvasNode: Node = equationResolve.get_node_or_null("PainterCanvas")
	if typingCanvasNode == null and painterCanvasNode == null:
		return

	await get_tree().process_frame
	if get_tree().paused:
		return

	if is_instance_valid(typingCanvasNode):
		typingCanvasNode.call("focus")
	elif is_instance_valid(painterCanvasNode):
		get_viewport().gui_release_focus()

#endregion
