extends Node2D

## Image to be painted
@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage
## PauseMenu, defaults to hidden
@onready var pauseMenu: Node2D = $UIPopupCanvas/PauseMenu
@onready var completeLevelMenu: Node2D = $UIPopupCanvas/CompleteLevelMenu

@onready var background: Parallax2D = $Background
@onready var backgroundFloor: Sprite2D = $Floor

# Variables used for the numeral painting
@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2

## Scene used to spawn the enemies of the current level
@onready var enemySpawnManager: Node2D = $EnemySpawnManager
@onready var enemies: Node2D = $Enemies
@onready var moth: CharacterBody2D = $Moth
@onready var health: Node2D = $Health

var backgroundSpeed: float = 15

var img: Image
## LevelNumber passed as a parameter in the setup method, when the Scene is created
var levelNumber: int = 0
## All the information of the current level, get in the _ready function
var levelInfo: Level
var levelStarted: bool = false

## Signal used to return to the MainMenu, used on the PauseMenu
signal goToMainMenu

## Sets parameters before starting the Level
func setup(parameters: Dictionary) -> void:
	if parameters.has("levelNumber"): levelNumber = parameters["levelNumber"]

func _on_start_level_timer_timeout() -> void:
	enemySpawnManager.startup()
	levelStarted = true

## Called on Scene's instantiation
func _ready() -> void:
	## Gets the current Level info through the LevelService
	levelInfo = LevelService.returnLevel(levelNumber)
	## Passes the LevelInfo to the EnemySpawner
	enemySpawnManager.levelInfo = levelInfo
	enemySpawnManager.finishLevelSignal.connect(_levelCompleted)
	
	moth.takeDamage.connect(health.takeDamage)
	
	_configureImageRecongition()
	_configureMenus()
	_createImage()

func _physics_process(delta: float) -> void:
	if levelStarted:
		## Controls the background movement
		var movement := delta * backgroundSpeed
	
		background.scroll_offset.y += movement
		backgroundFloor.position.y += movement

## Connects both signals of the ImageRecognitionService to local functions
func _configureImageRecongition() -> void:
	ImageRecognitionService.recognitionCompleted.connect(onRecognitionCompleted)
	ImageRecognitionService.recognitionFailed.connect(onRecognitionFailed)

## Configures all the Popups, hiding them initially and connecting both its signals to local functions
func _configureMenus() -> void:
	## PauseMenu
	pauseMenu.hide()
	pauseMenu.continueGame.connect(_pauseMenuContinueGame)
	pauseMenu.goToMainMenu.connect(_goToMainMenuMethod)
	
	## CompleteLevelMenu
	completeLevelMenu.hide()
	completeLevelMenu.goToMainMenu.connect(_goToMainMenuMethod)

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

## Creates the painter Image Canva
func _createImage() -> void:
	img = Image.create_empty(imgSize.x, imgSize.y, false, Image.FORMAT_RGBA8)
	
	painterImage.texture = ImageTexture.create_from_image(img)

## Clears the painter Image
func _clearImage() -> void:
	img.fill(Color.TRANSPARENT)
	painterImage.texture.update(img)

## Paints a position in the current painter Image
func _paint(pos: Vector2i) -> void:
	img.fill_rect(Rect2i(pos, Vector2i(1, 1)).grow(brushSize), paintColor)

func _input(event: InputEvent) -> void:
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		_togglePause()
		get_viewport().set_input_as_handled()
	
	## When clicking on MouseLeft, paints the position clicked
	if event is InputEventMouseButton:
		if event.is_pressed() and event.is_echo() == false and event.button_index == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			var imgPosition = localPosition - painterImage.position + painterImage.get_rect().size / 2.0
		
			_paint(imgPosition)
			painterImage.texture.update(img)
	
	## When dragging the MouseLeft, also paints the whole area dragged
	if event is InputEventMouseMotion:
		if event.button_mask == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			var imgPosition = localPosition - painterImage.position + painterImage.get_rect().size / 2.0
		
			if event.relative.length_squared() > 0:
				var num := ceili(event.relative.length())
				var targetPos = imgPosition - (event.relative)
				
				for i in num:
					imgPosition = imgPosition.move_toward(targetPos, 1.0)
					_paint(imgPosition)
					
			painterImage.texture.update(img)
	
	## When pressing enter, submits the Image to recognition
	if event.is_action_pressed("Submit"):
		ImageRecognitionService.recognize(img.duplicate())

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

func _levelCompleted() -> void:
	completeLevelMenu.show()
