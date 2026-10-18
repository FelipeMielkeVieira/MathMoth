extends Node2D

signal goToMainMenu
signal goToLevelSelection
signal tutorialCompletedSignal

const painterCanvasScene: PackedScene = preload("res://Scenes/Levels/PainterCanvas/painterCanvas.tscn")
const typingCanvasScene: PackedScene = preload("res://Scenes/Levels/TypingCanvas/TypingCanvas.tscn")
const numberAnimationScene: PackedScene = preload("res://Scenes/Levels/RecognizedNumberAnimation/RecognizedNumberAnimation.tscn")
const warningLabelScene: PackedScene = preload("res://Scenes/Levels/WarningLabel/WarningLabel.tscn")
const projectileScene: PackedScene = preload("res://Scenes/Characters/Moth/Projectile/Projectile.tscn")
const spiderScene: PackedScene = preload("res://Scenes/Characters/Spider/Spider.tscn")

const SPIDER_SPAWN_POS := Vector2(320, 74)
const SPIDER_STOP_Y: float = 112.0

const STEPS_DATA: Array[Dictionary] = [
	{"roman": "I", "value": 1},
	{"roman": "V", "value": 5},
	{"roman": "X", "value": 10}
]

@onready var backgroundCanvas: Node2D = $BackgroundCanvas
@onready var moth: CharacterBody2D = $Moth
@onready var spiderContainer: Node2D = $SpiderContainer
@onready var equationResolve: Node2D = $EquationResolve
@onready var resolvedNumberPosition: Marker2D = $GlobalPositions/ResolvedNumberPosition
@onready var warningLabelPosition: Marker2D = $GlobalPositions/WarningLabelPosition
@onready var tutorialDrawingDemo: CanvasLayer = $TutorialDrawingDemo

@onready var instructionLabel: Label = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/InstructionLabel
@onready var badgeI: PanelContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox/BadgeI
@onready var badgeV: PanelContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox/BadgeV
@onready var badgeX: PanelContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox/BadgeX
@onready var feedbackLabel: Label = $TutorialUI/FeedbackLabel
@onready var replayDemoButton: Button = $TutorialUI/TopButtonsContainer/ReplayDemoButton
@onready var skipButton: Button = $TutorialUI/TopButtonsContainer/SkipButton
@onready var victoryOverlay: Control = $TutorialUI/VictoryOverlay

var _spider: Enemy
var _spiderPaused: bool = false
var _currentStepIndex: int = 0
var _stepTransitioning: bool = false
var _tutorialFinished: bool = false
var _isTypingMode: bool = false
var _warningLabelShown: bool = false
var _currentNumberAnimationLabel: Label
var _equationCanvas: Node2D

func setup(_parameters: Dictionary) -> void:
	pass

func _ready() -> void:
	victoryOverlay.visible = false
	backgroundCanvas.setup(1)

	_createEquationCanvas()
	_configureImageRecognition()
	_startCurrentStep()

func _exit_tree() -> void:
	if ImageRecognitionService.recognitionCompleted.is_connected(onRecognitionCompleted):
		ImageRecognitionService.recognitionCompleted.disconnect(onRecognitionCompleted)
	if ImageRecognitionService.recognitionFailed.is_connected(onRecognitionFailed):
		ImageRecognitionService.recognitionFailed.disconnect(onRecognitionFailed)

func _physics_process(_delta: float) -> void:
	if not _spiderPaused and is_instance_valid(_spider):
		if _spider.global_position.y >= SPIDER_STOP_Y:
			_spider.speed = 0.0
			_spider.velocity = Vector2.ZERO
			_spiderPaused = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		goToLevelSelection.emit()
		return

	## In drawing mode, when the player clicks on the drawing area, stop the drawing loop and highlight Enter/Space
	if not _isTypingMode and not _tutorialFinished and not _stepTransitioning:
		if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
			var mousePos: Vector2 = get_viewport().get_mouse_position()
			if mousePos.y > 76.0:
				tutorialDrawingDemo.onUserInteracted()
				feedbackLabel.modulate = Color(1, 0.95, 0.6, 1)
				feedbackLabel.text = "Quando terminar o desenho, aperte [ESPAÇO] ou [ENTER] para enviar!"

func _startCurrentStep() -> void:
	_stepTransitioning = false
	var stepData: Dictionary = STEPS_DATA[_currentStepIndex]
	var romanStr: String = stepData["roman"]
	var targetValue: int = stepData["value"]

	_updateBadgesUI()
	_updateInstructionText(romanStr, targetValue)
	_spawnTutorialSpider(romanStr, targetValue)

	if _equationCanvas and _equationCanvas.has_method("_clearImage"):
		_equationCanvas.call_deferred("_clearImage")
	if _equationCanvas and _equationCanvas.has_method("clear"):
		_equationCanvas.call_deferred("clear")
	if _equationCanvas and _equationCanvas.has_method("focus"):
		_equationCanvas.call_deferred("focus")

	tutorialDrawingDemo.playDemo(_isTypingMode, targetValue)

func _updateBadgesUI() -> void:
	var badges: Array[PanelContainer] = [badgeI, badgeV, badgeX]
	for i in range(badges.size()):
		var b: PanelContainer = badges[i]
		if i < _currentStepIndex:
			# Already completed
			b.modulate = Color(0.5, 1.0, 0.55, 0.9)
			b.scale = Vector2.ONE
		elif i == _currentStepIndex:
			# Active step
			b.modulate = Color(1.0, 0.92, 0.35, 1.0)
			b.scale = Vector2(1.06, 1.06)
		else:
			# Upcoming step
			b.modulate = Color(0.78, 0.78, 0.78, 0.75)
			b.scale = Vector2.ONE

func _updateInstructionText(romanStr: String, targetValue: int) -> void:
	var stepNum: int = _currentStepIndex + 1
	if _isTypingMode:
		instructionLabel.text = "Passo %d/3: A Aranha traz o algarismo romano '%s' (que vale %d).\nDigite %d na caixa abaixo e aperte [ENTER] para eliminá-la!" % [stepNum, romanStr, targetValue, targetValue]
		feedbackLabel.modulate = Color(1, 0.95, 0.65, 1)
		feedbackLabel.text = "Digite %d na caixa à direita e aperte [ENTER]." % targetValue
	else:
		instructionLabel.text = "Passo %d/3: A Aranha traz o algarismo romano '%s' (que vale %d).\nDesenhe o número %d na tela e aperte [ESPAÇO] ou [ENTER]!" % [stepNum, romanStr, targetValue, targetValue]
		feedbackLabel.modulate = Color(1, 0.95, 0.65, 1)
		feedbackLabel.text = "Desenhe o número %d no centro da tela e aperte [ESPAÇO] ou [ENTER]." % targetValue

func _spawnTutorialSpider(romanStr: String, targetValue: int) -> void:
	if is_instance_valid(_spider):
		_spider.queue_free()

	_spiderPaused = false
	_spider = spiderScene.instantiate() as Enemy
	var tutorialEquationState := {
		"text": romanStr,
		"answer": targetValue,
		"contentLevel": 1,
		"difficultyLevel": 1
	}
	_spider.setup(1, [1], tutorialEquationState)
	_spider.position = SPIDER_SPAWN_POS
	spiderContainer.add_child(_spider)
	_spider.speed = 38.0

	var spiderWeb := _spider.get_node_or_null("SpiderWeb")
	if spiderWeb != null and spiderWeb.has_method("restore_start_position"):
		spiderWeb.call("restore_start_position", Vector2(SPIDER_SPAWN_POS.x, 0.0))

func _createEquationCanvas() -> void:
	var configuration: Configuration = GameManager.getConfiguration()

	if configuration.enableEquationTyping:
		_isTypingMode = true
		_equationCanvas = typingCanvasScene.instantiate()
		_equationCanvas.answerSubmitted.connect(onTypingSubmit)
	else:
		var backendPID: int = GameManager.getBackendPID()
		if backendPID == -1:
			_isTypingMode = true
			_equationCanvas = typingCanvasScene.instantiate()
			_equationCanvas.answerSubmitted.connect(onTypingSubmit)
			_apiErrorWarning()
		else:
			_isTypingMode = false
			_equationCanvas = painterCanvasScene.instantiate()

	if _equationCanvas:
		equationResolve.add_child(_equationCanvas)
		if _isTypingMode:
			var lineEdit := _equationCanvas.get_node_or_null("Panel/LineEdit") as LineEdit
			if lineEdit:
				lineEdit.text_changed.connect(_onTypingTextChanged)

func _onTypingTextChanged(newText: String) -> void:
	if _tutorialFinished or _stepTransitioning:
		return
	tutorialDrawingDemo.onUserInteracted(newText)
	if not newText.is_empty():
		feedbackLabel.modulate = Color(1, 0.95, 0.6, 1)
		feedbackLabel.text = "Agora aperte [ENTER] para enviar a resposta!"

func _apiErrorWarning() -> void:
	if _warningLabelShown:
		return
	_warningLabelShown = true

	var warning = warningLabelScene.instantiate()
	warning.setup("Erro no reconhecimento de imagens desenhadas. Modo de digitação ativado", 5)
	warning.global_position = warningLabelPosition.global_position
	add_child(warning)

func _configureImageRecognition() -> void:
	if not ImageRecognitionService.recognitionCompleted.is_connected(onRecognitionCompleted):
		ImageRecognitionService.recognitionCompleted.connect(onRecognitionCompleted)
	if not ImageRecognitionService.recognitionFailed.is_connected(onRecognitionFailed):
		ImageRecognitionService.recognitionFailed.connect(onRecognitionFailed)

func onTypingSubmit(number: int) -> void:
	if _tutorialFinished or _stepTransitioning:
		return
	_evaluateAnswer(number)

func onRecognitionCompleted(number: String) -> void:
	if _tutorialFinished or _stepTransitioning:
		return
	if number.is_valid_int():
		_evaluateAnswer(int(number))
	else:
		onRecognitionFailed("Formato inválido")

func onRecognitionFailed(_error: String) -> void:
	if _tutorialFinished or _stepTransitioning:
		return
	var stepData: Dictionary = STEPS_DATA[_currentStepIndex]
	var targetValue: int = stepData["value"]
	feedbackLabel.modulate = Color(1, 0.55, 0.55, 1)
	feedbackLabel.text = "Não foi possível reconhecer. Veja a demonstração e desenhe %d no centro!" % targetValue
	tutorialDrawingDemo.playDemo(_isTypingMode, targetValue)

func _evaluateAnswer(number: int) -> void:
	var stepData: Dictionary = STEPS_DATA[_currentStepIndex]
	var romanStr: String = stepData["roman"]
	var targetValue: int = stepData["value"]

	if number == targetValue:
		_stepTransitioning = true
		tutorialDrawingDemo.stopAll()
		_numberAnimation(str(number), 1)
		feedbackLabel.modulate = Color(0.45, 1, 0.55, 1)
		feedbackLabel.text = "Correto! '%s' vale %d! Eliminando a aranha..." % [romanStr, targetValue]
		_fireProjectileAndAdvance()
	else:
		_numberAnimation(str(number), 2)
		feedbackLabel.modulate = Color(1, 0.6, 0.4, 1)
		if _isTypingMode:
			feedbackLabel.text = "Você digitou %d. Como '%s' vale %d, digite %d e aperte [ENTER]!" % [number, romanStr, targetValue, targetValue]
		else:
			feedbackLabel.text = "Reconhecido: %d. Como '%s' vale %d, desenhe %d como na animação!" % [number, romanStr, targetValue, targetValue]
		tutorialDrawingDemo.playDemo(_isTypingMode, targetValue)

func _fireProjectileAndAdvance() -> void:
	if is_instance_valid(_spider):
		var projectile := projectileScene.instantiate() as Node2D
		if projectile != null:
			add_child(projectile)
			projectile.connect("target_reached", Callable(_spider, "destroy"), CONNECT_ONE_SHOT)
			projectile.call("launch", moth.global_position, _spider.global_position)
		else:
			_spider.destroy()

	await get_tree().create_timer(1.1).timeout
	if not is_inside_tree():
		return

	if _currentStepIndex + 1 < STEPS_DATA.size():
		_currentStepIndex += 1
		_startCurrentStep()
	else:
		_tutorialFinished = true
		_updateBadgesUI()
		replayDemoButton.disabled = true
		skipButton.disabled = true
		victoryOverlay.visible = true
		victoryOverlay.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_property(victoryOverlay, "modulate:a", 1.0, 0.3)

func _numberAnimation(number: String, animationIndex: int) -> void:
	if is_instance_valid(_currentNumberAnimationLabel):
		_currentNumberAnimationLabel.hide()

	var animation: Node2D = numberAnimationScene.instantiate()
	animation.setup(number, animationIndex)
	animation.global_position = resolvedNumberPosition.global_position
	add_child(animation)
	_currentNumberAnimationLabel = animation.get_node("NumberLabel") as Label

func _on_replay_demo_button_pressed() -> void:
	if _tutorialFinished or _stepTransitioning:
		return
	if _equationCanvas and _equationCanvas.has_method("_clearImage"):
		_equationCanvas.call_deferred("_clearImage")
	if _equationCanvas and _equationCanvas.has_method("clear"):
		_equationCanvas.call_deferred("clear")
	if _equationCanvas and _equationCanvas.has_method("focus"):
		_equationCanvas.call_deferred("focus")
	var targetValue: int = STEPS_DATA[_currentStepIndex]["value"]
	tutorialDrawingDemo.playDemo(_isTypingMode, targetValue)

func _on_skip_button_pressed() -> void:
	tutorialCompletedSignal.emit()

func _on_start_level_button_pressed() -> void:
	tutorialCompletedSignal.emit()

func _on_back_to_selection_button_pressed() -> void:
	var levelSave: LevelSave = GameManager.getLevelInfo()
	levelSave.tutorialCompleted = true
	GameManager.setLevelInfo(levelSave)
	goToLevelSelection.emit()
