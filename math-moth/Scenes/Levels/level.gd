extends Node2D

## Image to be painted
@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage

## PauseMenu, defaults to hidden
@onready var pauseMenu: Node2D = $UIPopupCanvas/PauseMenu

## Complete level menu, defaults to hidden
@onready var completeLevelMenu: Node2D = $UIPopupCanvas/CompleteLevelMenu

@onready var background: Parallax2D = $Background
@onready var backgroundFloor: Sprite2D = $Floor
@onready var backgroundCeiling: Sprite2D = $Ceiling

## Position where the ceiling should stop at the end of the level
@onready var ceilingFinalPosition: Marker2D = $CeilingFinalPosition

## Position where the moth should stop at the end of the level
@onready var mothFinalPosition: Marker2D = $MothFinalPosition


# Variables used for the numeral painting
@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2


## Scene used to spawn the enemies of the current level
@onready var enemySpawnManager: Node2D = $EnemySpawnManager
@onready var enemies: Node2D = $Enemies
@onready var moth: CharacterBody2D = $Moth
@onready var health: Node2D = $Health

## Initial speed of the background
@export var initialBackgroundSpeed: float = 15.0

## How quickly the background slows down when the level ends
@export var levelEndDeceleration: float = 4.0

## Time used for the final ceiling/moth animation
@export var levelEndAnimationDuration: float = 8.0

var backgroundSpeed: float = initialBackgroundSpeed

## True while the normal gameplay is running
var levelStarted: bool = false

## True while the final level animation is running
var finishingLevel: bool = false


var img: Image

## LevelNumber passed as a parameter in the setup method,
## when the Scene is created
var levelNumber: int = 0

## All the information of the current level,
## obtained in the _ready function
var levelInfo: Level


## Signal used to return to the MainMenu,
## used on the PauseMenu
signal goToMainMenu

## Sets parameters before starting the Level
func setup(parameters: Dictionary) -> void:
	if parameters.has("levelNumber"):
		levelNumber = parameters["levelNumber"]

func _on_start_level_timer_timeout() -> void:
	## Reset the background speed in case the level is restarted
	backgroundSpeed = initialBackgroundSpeed
	
	finishingLevel = false
	levelStarted = true
	
	enemySpawnManager.startup()

## Called on Scene's instantiation
func _ready() -> void:
	## Gets the current Level info through the LevelService
	levelInfo = LevelService.returnLevel(levelNumber)
	
	## Passes the LevelInfo to the EnemySpawner
	enemySpawnManager.levelInfo = levelInfo
	
	## Connects the signal emitted when the level is completed
	enemySpawnManager.finishLevelSignal.connect(_levelCompleted)
	
	## Connects the Moth's damage signal to the Health component
	moth.takeDamage.connect(health.takeDamage)
	
	_configureImageRecongition()
	_configureMenus()
	_createImage()

func _physics_process(delta: float) -> void:
	if levelStarted or finishingLevel:
		
		## During the final sequence, gradually reduce the
		## background speed instead of stopping it instantly.
		if finishingLevel:
			backgroundSpeed = move_toward(
				backgroundSpeed,
				0.0,
				levelEndDeceleration * delta
			)
		
		var movement := delta * backgroundSpeed
		
		background.scroll_offset.y += movement
		backgroundFloor.position.y += movement

## Connects both signals of the ImageRecognitionService
## to local functions
func _configureImageRecongition() -> void:
	ImageRecognitionService.recognitionCompleted.connect(
		onRecognitionCompleted
	)
	
	ImageRecognitionService.recognitionFailed.connect(
		onRecognitionFailed
	)

## Configures all the Popups, hiding them initially
## and connecting their signals to local functions
func _configureMenus() -> void:
	## PauseMenu
	pauseMenu.hide()
	
	pauseMenu.continueGame.connect(
		_pauseMenuContinueGame
	)
	
	pauseMenu.goToMainMenu.connect(
		_goToMainMenuMethod
	)
	
	
	## CompleteLevelMenu
	completeLevelMenu.hide()
	
	completeLevelMenu.goToMainMenu.connect(
		_goToMainMenuMethod
	)

## PauseMenu signal to continue the current level
func _pauseMenuContinueGame() -> void:
	get_tree().paused = false
	pauseMenu.hide()

## PauseMenu signal to return to the main menu
func _goToMainMenuMethod() -> void:
	get_tree().paused = false
	goToMainMenu.emit()

## Toggles the pause menu when the pause Key (Esc) has been touched
func _togglePause() -> void:
	if get_tree().paused:
		get_tree().paused = false
		pauseMenu.hide()
	else:
		pauseMenu.show()
		get_tree().paused = true

## Creates the painter Image Canvas
func _createImage() -> void:
	img = Image.create_empty(
		imgSize.x,
		imgSize.y,
		false,
		Image.FORMAT_RGBA8
	)
	
	painterImage.texture = ImageTexture.create_from_image(img)

## Clears the painter Image
func _clearImage() -> void:
	img.fill(Color.TRANSPARENT)
	painterImage.texture.update(img)

## Paints a position in the current painter Image
func _paint(pos: Vector2i) -> void:
	img.fill_rect(
		Rect2i(pos, Vector2i(1, 1)).grow(brushSize),
		paintColor
	)

func _input(event: InputEvent) -> void:
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		_togglePause()
		get_viewport().set_input_as_handled()
	
	## When clicking on MouseLeft, paints the position clicked
	if event is InputEventMouseButton:
		if (
			event.is_pressed()
			and not event.is_echo()
			and event.button_index == MOUSE_BUTTON_LEFT
		):
			var localPosition = to_local(event.position)
			
			var imgPosition = (
				localPosition
				- painterImage.position
				+ painterImage.get_rect().size / 2.0
			)
			
			_paint(imgPosition)
			painterImage.texture.update(img)
	
	
	## When dragging the MouseLeft, also paints
	## the whole area dragged
	if event is InputEventMouseMotion:
		if event.button_mask == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			
			var imgPosition = (
				localPosition
				- painterImage.position
				+ painterImage.get_rect().size / 2.0
			)
			
			if event.relative.length_squared() > 0:
				var num := ceili(event.relative.length())
				var targetPos = imgPosition - event.relative
				
				for i in num:
					imgPosition = imgPosition.move_toward(
						targetPos,
						1.0
					)
					
					_paint(imgPosition)
			
			painterImage.texture.update(img)
	
	
	## When pressing enter, submits the Image to recognition
	if event.is_action_pressed("Submit"):
		ImageRecognitionService.recognize(
			img.duplicate()
		)

## Image recognition has completed successfully
func onRecognitionCompleted(number: String) -> void:
	print(number)
	
	_clearImage()
	_resolveEquation(int(number))

func _resolveEquation(number: int) -> void:
	for enemy in enemies.get_children():
		var equation: Equation = enemy.returnEquationObject()
		
		if equation.answer == number:
			enemy.destroy()
			return

## Image recognition returned an error
func onRecognitionFailed(number: String) -> void:
	print(number)
	_clearImage()

## Called by EnemySpawnManager when the level is completed
func _levelCompleted() -> void:
	## Prevent this function from starting the animation twice
	if finishingLevel:
		return
	
	## Stop normal gameplay
	levelStarted = false
	
	## Start the final sequence
	finishingLevel = true
	
	## Start the ceiling and moth animation
	_animateLevelCompletion()


## Animates everything involved in the level completion
func _animateLevelCompletion() -> void:
	
	var ceilingTween := create_tween()
	
	ceilingTween.set_trans(Tween.TRANS_QUAD)
	ceilingTween.set_ease(Tween.EASE_IN_OUT)
	
	ceilingTween.tween_property(
		backgroundCeiling,
		"global_position",
		ceilingFinalPosition.global_position,
		levelEndAnimationDuration
	)
	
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
	finishingLevel = false
	completeLevelMenu.show()
