extends Node2D

@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage
@onready var pauseMenu: Node2D = $PauseMenuCanvas/PauseMenu
@onready var background: Parallax2D = $Background

@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2

@onready var enemySpawnManager: Node2D = $EnemySpawnManager

var backgroundSpeed = 10

var img: Image
var levelNumber: int = 0
var levelInfo: Level

signal goToMainMenu

func setup(parameters: Dictionary) -> void:
	if parameters.has("levelNumber"): levelNumber = parameters["levelNumber"]

func _ready() -> void:
	levelInfo = LevelService.returnLevel(levelNumber)
	enemySpawnManager.levelInfo = levelInfo
	enemySpawnManager.startup()
	
	_configureImageRecongition()
	_configurePauseMenu()
	_createImage()

func _configureImageRecongition() -> void:
	ImageRecognitionService.recognitionCompleted.connect(onRecognitionCompleted)
	ImageRecognitionService.recognitionFailed.connect(onRecognitionFailed)

func _physics_process(delta: float) -> void:
	background.scroll_offset.y += delta * backgroundSpeed

func _configurePauseMenu() -> void:
	pauseMenu.hide()
	pauseMenu.continueGame.connect(_pauseMenuContinueGame)
	pauseMenu.goToMainMenu.connect(_goToMainMenuMethod)

func _pauseMenuContinueGame() -> void:
	get_tree().paused = false
	pauseMenu.hide()

func _togglePause() -> void:
	if get_tree().paused:
		get_tree().paused = false
		pauseMenu.hide()
	else:
		pauseMenu.show()
		get_tree().paused = true

func _goToMainMenuMethod() -> void:
	get_tree().paused = false
	goToMainMenu.emit()

func _createImage() -> void:
	img = Image.create_empty(imgSize.x, imgSize.y, false, Image.FORMAT_RGBA8)
	
	painterImage.texture = ImageTexture.create_from_image(img)

func _clearImage() -> void:
	img.fill(Color.TRANSPARENT)
	painterImage.texture.update(img)

func _paint(pos: Vector2i) -> void:
	img.fill_rect(Rect2i(pos, Vector2i(1, 1)).grow(brushSize), paintColor)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_togglePause()
		get_viewport().set_input_as_handled()
	
	if event is InputEventMouseButton:
		if event.is_pressed() and event.is_echo() == false and event.button_index == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			var imgPosition = localPosition - painterImage.position + painterImage.get_rect().size / 2.0
		
			_paint(imgPosition)
			painterImage.texture.update(img)
	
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
	
	if event.is_action_pressed("Submit"):
		ImageRecognitionService.recognize(img.duplicate())

func onRecognitionCompleted(number: String) -> void:
	print(number)
	_clearImage()

func onRecognitionFailed(number: String) -> void:
	print(number)
	_clearImage()
