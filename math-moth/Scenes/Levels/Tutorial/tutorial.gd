extends Node2D

signal goToLevelSelection
signal tutorialCompletedSignal(launchLevelAfterCompletion: bool)

const painterCanvasScene: PackedScene = preload("res://Scenes/Levels/PainterCanvas/painterCanvas.tscn")
const typingCanvasScene: PackedScene = preload("res://Scenes/Levels/TypingCanvas/TypingCanvas.tscn")
const numberAnimationScene: PackedScene = preload("res://Scenes/Levels/RecognizedNumberAnimation/RecognizedNumberAnimation.tscn")
const warningLabelScene: PackedScene = preload("res://Scenes/Levels/WarningLabel/WarningLabel.tscn")
const projectileScene: PackedScene = preload("res://Scenes/Characters/Moth/Projectile/Projectile.tscn")
const spiderScene: PackedScene = preload("res://Scenes/Characters/Spider/Spider.tscn")
const bookPopupScene: PackedScene = preload("res://Scenes/UI/Popups/BookPopup/BookPopup.tscn")

const SPIDER_SPAWN_POS := Vector2(320, 74)
const SPIDER_STOP_Y: float = 200.0
const STATIC_SPIDER_OFFSET: float = 72.0
const SPIDER_LOOP_PAUSE_SECONDS: float = 0.8
const PROJECTILE_LOOP_PAUSE_SECONDS: float = 1.5
const INTRO_STEPS: Array[Dictionary] = [
	{
		"title": "Inimigos",
		"text": "Inimigos aparecem em ondas e descem pela tela em direção a Ned. Se muitos chegarem perto, ele corre perigo!"
	},
	{
		"title": "Vidas e ataques",
		"text": "Ned tem três vidas. Quando um inimigo chega perto o bastante, ele ataca e tira uma vida. Ao decorrer dos níveis novos inimigos aparecerão."
	},
	{
		"title": "Equações dos inimigos",
		"text": "Cada inimigo traz uma equação. Descubra o resultado e envie esse número para acertar o inimigo certo."
	},
	{
		"title": "Desenhando a resposta",
		"text": "Com o modo de Desenho, desenhe a resposta na área central e pressione Espaço ou Enter. A demonstração mostra um exemplo."
	},
	{
		"title": "Digitando a resposta",
		"text": "Quando habilitado o modo de digitação, digite a resposta na caixa e pressione Enter. Você pode escolher digitação nas Opções."
	},
	{
		"title": "Derrote os inimigos",
		"text": "Quando sua resposta corresponder à equação de um inimigo, ele será eliminado. Respostas erradas não tiram vidas."
	},
	{
		"title": "Conteúdos e livro",
		"text": "As fases são separadas em 5 pacotes, que ensinam conteúdos matemáticos diferentes. Durante uma fase, abra o livro pelo ícone de livro para consultar o conteúdo do pacote."
	}
]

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
@onready var health: Node2D = $Health
@onready var popupCanvas: CanvasLayer = $PopupCanvas

@onready var instructionLabel: Label = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/InstructionLabel
@onready var titleLabel: Label = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/TitleLabel
@onready var badges: HBoxContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox
@onready var badgeI: PanelContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox/BadgeI
@onready var badgeV: PanelContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox/BadgeV
@onready var badgeX: PanelContainer = $TutorialUI/TopInstructionPanel/MarginContainer/VBoxContainer/HeaderHBox/BadgesHBox/BadgeX
@onready var feedbackLabel: Label = $TutorialUI/FeedbackLabel
@onready var skipButton: Button = $SkipButtonCanvas/SkipButton
@onready var continueButton: Button = $TutorialUI/TopButtonsContainer/ContinueButton
@onready var backButton: Button = $TutorialUI/TopButtonsContainer/BackButton
@onready var victoryOverlay: Control = $TutorialUI/VictoryOverlay
@onready var startLevelButton: Button = $TutorialUI/VictoryOverlay/MainPanel/StartLevelButton
@onready var backToSelectionButton: Button = $TutorialUI/VictoryOverlay/MainPanel/BackToSelectionButton
@onready var bookButton: Button = $BookButtonCanvas/BookButton
@onready var mechanicHighlight: Panel = $MechanicHighlightCanvas/MechanicHighlight
@onready var romanHintPanel: Control = $TutorialUI/RomanHintPanel

var _spider: Enemy
var _bookPopup: Node2D
var _bookHiddenEquation: Control
var _bookEquationWasVisible: bool = false
var _introAnimationTimer: Timer
var _spiderPaused: bool = false
var _introStepIndex: int = 0
var _currentStepIndex: int = 0
var _stepTransitioning: bool = false
var _tutorialFinished: bool = false
var _practiceStarted: bool = false
var _isTypingMode: bool = false
var _warningLabelShown: bool = false
var _currentNumberAnimationLabel: Label
var _equationCanvas: Node
var _launchLevelAfterCompletion: bool = false

func setup(parameters: Dictionary) -> void:
	_launchLevelAfterCompletion = parameters.get("launchLevelAfterCompletion", false)

func _ready() -> void:
	victoryOverlay.visible = false
	backgroundCanvas.setup(1)
	health.setLevel(1)
	tutorialDrawingDemo.stopAll()
	_introAnimationTimer = Timer.new()
	_introAnimationTimer.one_shot = true
	_introAnimationTimer.timeout.connect(_on_intro_animation_timer_timeout)
	add_child(_introAnimationTimer)
	skipButton.text = "Pular Tutorial"
	bookButton.hide()
	mechanicHighlight.hide()
	feedbackLabel.offset_left = 90.0
	feedbackLabel.offset_right = 480.0
	_showIntroStep()

func _exit_tree() -> void:
	if is_instance_valid(_bookPopup):
		_bookPopup.queue_free()
	if ImageRecognitionService.recognitionCompleted.is_connected(onRecognitionCompleted):
		ImageRecognitionService.recognitionCompleted.disconnect(onRecognitionCompleted)
	if ImageRecognitionService.recognitionFailed.is_connected(onRecognitionFailed):
		ImageRecognitionService.recognitionFailed.disconnect(onRecognitionFailed)

func _physics_process(_delta: float) -> void:
	if not _spiderPaused and is_instance_valid(_spider):
		var stopPositionY: float = (
			SPIDER_STOP_Y
			if _introStepIndex == 0
			else SPIDER_SPAWN_POS.y + STATIC_SPIDER_OFFSET
		)
		if _spider.global_position.y >= stopPositionY:
			_spider.speed = 0.0
			_spider.velocity = Vector2.ZERO
			_spiderPaused = true
			if _introStepIndex == 0:
				_introAnimationTimer.start(SPIDER_LOOP_PAUSE_SECONDS)

func _input(event: InputEvent) -> void:
	if is_instance_valid(_bookPopup):
		if event.is_action_pressed("ui_cancel"):
			_closeBookPopup()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		goToLevelSelection.emit()
		return

	## In drawing mode, when the player clicks on the drawing area, stop the drawing loop and highlight Enter/Space
	if _practiceStarted and not _isTypingMode and not _tutorialFinished and not _stepTransitioning:
		if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
			var mousePos: Vector2 = get_viewport().get_mouse_position()
			if mousePos.y > 76.0:
				tutorialDrawingDemo.onUserInteracted()
				feedbackLabel.modulate = Color(1, 0.95, 0.6, 1)
				feedbackLabel.text = "Quando terminar o desenho, aperte [Espaço] ou [ENTER] para enviar!"

func _showIntroStep() -> void:
	_practiceStarted = false
	_stepTransitioning = false
	badges.hide()
	titleLabel.text = "%d/7 - %s" % [
		_introStepIndex + 1,
		INTRO_STEPS[_introStepIndex]["title"]
	]
	instructionLabel.text = INTRO_STEPS[_introStepIndex]["text"]
	feedbackLabel.modulate = Color(1, 0.95, 0.65, 1)
	feedbackLabel.text = ""
	continueButton.visible = true
	backButton.visible = _introStepIndex > 0
	skipButton.visible = true
	bookButton.visible = _introStepIndex == 6
	mechanicHighlight.hide()
	if is_instance_valid(_equationCanvas):
		var typingPanel := _equationCanvas.get_node_or_null("Panel") as Control
		if typingPanel != null:
			typingPanel.hide()
	tutorialDrawingDemo.layer = 2
	tutorialDrawingDemo.stopAll()
	_introAnimationTimer.stop()
	romanHintPanel.visible = _introStepIndex == 2

	match _introStepIndex:
		0:
			_spawnTutorialSpider("I", 1)
			_setTutorialEquationVisible(false)
		1:
			_spawnTutorialSpider("I", 1)
			_setTutorialEquationVisible(false)
			_showHealthHighlight()
		2:
			_spawnTutorialSpider("V", 5)
			_spider.call("stopAnimationLoopAfterCurrent")
			_setTutorialEquationVisible(true)
		3:
			tutorialDrawingDemo.playDemo(false, 5)
		4:
			_showTypingCanvasPreview()
			var typingPanel: Control
			if is_instance_valid(_equationCanvas):
				typingPanel = _equationCanvas.get_node_or_null("Panel") as Control
			_showControlHighlight(typingPanel, 4.0)
			tutorialDrawingDemo.layer = 11
			tutorialDrawingDemo.playDemo(true, 5)
		5:
			tutorialDrawingDemo.stopAll()
			_spawnProjectileExampleSpider()
			_showProjectileExample()
		6:
			tutorialDrawingDemo.stopAll()
			_showControlHighlight(bookButton, 4.0)

func _setTutorialEquationVisible(shouldBeVisible: bool) -> void:
	if not is_instance_valid(_spider):
		return
	var equationComponent: Node = _spider.get_node_or_null("EnemyEquationComponent")
	if equationComponent != null:
		equationComponent.visible = shouldBeVisible

func _showTypingCanvasPreview() -> void:
	if not is_instance_valid(_equationCanvas):
		_equationCanvas = typingCanvasScene.instantiate()
		if _equationCanvas == null:
			push_error("Could not instantiate the tutorial TypingCanvas preview.")
			return
		_equationCanvas.call("setupPreview")
		equationResolve.add_child(_equationCanvas)

	var typingPanel := _equationCanvas.get_node_or_null("Panel") as Control
	var lineEdit := _equationCanvas.get_node_or_null("Panel/LineEdit") as LineEdit
	if typingPanel == null or lineEdit == null:
		push_error("The tutorial TypingCanvas preview is missing its panel or input.")
		return
	typingPanel.show()
	lineEdit.editable = false
	lineEdit.focus_mode = Control.FOCUS_NONE
	lineEdit.clear()

func _showMechanicHighlight(highlightRect: Rect2) -> void:
	mechanicHighlight.position = highlightRect.position
	mechanicHighlight.size = highlightRect.size
	mechanicHighlight.show()

func _showControlHighlight(control: Control, padding: float) -> void:
	if control == null:
		return
	var controlRect: Rect2 = (
		control.get_global_transform_with_canvas()
		* Rect2(Vector2.ZERO, control.size)
	)
	_showMechanicHighlight(controlRect.grow(padding))

func _showHealthHighlight() -> void:
	var healthRect := Rect2()
	var hasVisibleBounds := false
	for heartName in ["Heart01", "Heart02", "Heart03"]:
		var heart := health.get_node_or_null(heartName) as AnimatedSprite2D
		if heart == null or heart.sprite_frames == null:
			continue
		var texture := heart.sprite_frames.get_frame_texture(heart.animation, heart.frame)
		if texture == null:
			continue
		var localRect := Rect2(
			heart.offset - texture.get_size() / 2.0,
			texture.get_size()
		)
		var heartRect: Rect2 = heart.get_global_transform_with_canvas() * localRect
		healthRect = heartRect if not hasVisibleBounds else healthRect.merge(heartRect)
		hasVisibleBounds = true
	if not hasVisibleBounds:
		push_error("Could not determine the tutorial health display bounds.")
		return
	var viewportRect: Rect2 = healthRect
	_showMechanicHighlight(viewportRect.grow(4.0))

func _spawnProjectileExampleSpider() -> void:
	_spawnTutorialSpider("V", 5)
	_spider.global_position = Vector2(
		SPIDER_SPAWN_POS.x,
		SPIDER_SPAWN_POS.y + STATIC_SPIDER_OFFSET
	)
	_spider.speed = 0.0
	_spiderPaused = true
	var spiderWeb := _spider.get_node_or_null("SpiderWeb")
	if spiderWeb != null and spiderWeb.has_method("restore_start_position"):
		spiderWeb.call(
			"restore_start_position",
			Vector2(
				SPIDER_SPAWN_POS.x,
				SPIDER_SPAWN_POS.y + STATIC_SPIDER_OFFSET - 14.0
			)
		)
	_setTutorialEquationVisible(true)

func _on_intro_animation_timer_timeout() -> void:
	if _practiceStarted or _tutorialFinished:
		return
	if _introStepIndex == 0 and is_instance_valid(_spider):
		_spider.global_position = SPIDER_SPAWN_POS
		_spider.velocity = Vector2.ZERO
		_spider.speed = 38.0
		var spiderWeb := _spider.get_node_or_null("SpiderWeb")
		if spiderWeb != null and spiderWeb.has_method("restore_start_position"):
			spiderWeb.call(
				"restore_start_position",
				Vector2(SPIDER_SPAWN_POS.x, 0.0)
			)
		_spiderPaused = false
	elif _introStepIndex == 5:
		_spawnProjectileExampleSpider()
		_showProjectileExample()

func _showProjectileExample() -> void:
	if not is_instance_valid(_spider):
		return
	var projectile := projectileScene.instantiate() as Node2D
	if projectile == null:
		push_error("Could not instantiate the tutorial projectile.")
		return
	add_child(projectile)
	var connectionError: Error = projectile.connect(
		"target_reached",
		_on_tutorial_projectile_reached,
		CONNECT_ONE_SHOT
	)
	if connectionError != OK:
		push_error("Could not connect the tutorial projectile to the enemy.")
		projectile.queue_free()
		return
	projectile.call("launch", moth.global_position, _spider.global_position)

func _on_tutorial_projectile_reached() -> void:
	if is_instance_valid(_spider):
		_spider.destroy()
	if _introStepIndex == 5 and not _practiceStarted:
		_introAnimationTimer.start(PROJECTILE_LOOP_PAUSE_SECONDS)

func _on_continue_button_pressed() -> void:
	if _practiceStarted or _tutorialFinished:
		return
	if _introStepIndex + 1 < INTRO_STEPS.size():
		_introStepIndex += 1
		_showIntroStep()
		return
	_beginPractice()

func _on_back_button_pressed() -> void:
	if _practiceStarted or _tutorialFinished or _introStepIndex <= 0:
		return
	if is_instance_valid(_bookPopup):
		_closeBookPopup()
	_introStepIndex -= 1
	_showIntroStep()

func _beginPractice() -> void:
	_practiceStarted = true
	mechanicHighlight.hide()
	bookButton.hide()
	backButton.hide()
	feedbackLabel.offset_left = 0.0
	feedbackLabel.offset_right = 480.0
	romanHintPanel.hide()
	_createEquationCanvas()
	_configureImageRecognition()
	continueButton.hide()
	skipButton.text = "Pular Tutorial"
	badges.show()
	_currentStepIndex = 0
	_startCurrentStep()

func _startCurrentStep() -> void:
	_stepTransitioning = false
	var stepData: Dictionary = STEPS_DATA[_currentStepIndex]
	var romanStr: String = stepData["roman"]
	var targetValue: int = stepData["value"]

	_updateBadgesUI()
	titleLabel.text = "Prática - números"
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
	var badgeNodes: Array[PanelContainer] = [badgeI, badgeV, badgeX]
	for i in range(badgeNodes.size()):
		var b: PanelContainer = badgeNodes[i]
		var lbl := b.get_node_or_null("Label") as Label
		if i < _currentStepIndex or _tutorialFinished:
			# Already completed: preserve pixel-art box, green label text
			b.modulate = Color(0.95, 1.0, 0.95, 1.0)
			b.scale = Vector2.ONE
			if lbl:
				lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55, 1.0))
		elif i == _currentStepIndex:
			# Active step: preserve pixel-art box, golden label text
			b.modulate = Color(1.0, 1.0, 1.0, 1.0)
			b.scale = Vector2(1.05, 1.05)
			if lbl:
				lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.4, 1.0))
		else:
			# Upcoming step: dimmed box and label
			b.modulate = Color(0.75, 0.75, 0.75, 0.78)
			b.scale = Vector2.ONE
			if lbl:
				lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.9))

func _updateInstructionText(romanStr: String, targetValue: int) -> void:
	var stepNum: int = _currentStepIndex + 1
	if _isTypingMode:
		instructionLabel.text = "Passo %d/3: A Aranha traz o algarismo romano '%s' (que vale %d).\nDigite %d na caixa abaixo e aperte [ENTER] para eliminá-la!" % [stepNum, romanStr, targetValue, targetValue]
		feedbackLabel.modulate = Color(1, 0.95, 0.65, 1)
		feedbackLabel.text = "Digite %d na caixa à direita e aperte [ENTER]." % targetValue
	else:
		instructionLabel.text = "Passo %d/3: A Aranha traz o algarismo romano '%s' (que vale %d).\nDesenhe o número %d na tela e aperte [Espaço] ou [ENTER]!" % [stepNum, romanStr, targetValue, targetValue]
		feedbackLabel.modulate = Color(1, 0.95, 0.65, 1)
		feedbackLabel.text = "Desenhe o número %d no centro da tela e aperte [Espaço] ou [ENTER]." % targetValue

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
	if _introStepIndex > 2 or _practiceStarted:
		_spider.call("stopAnimations")

	var spiderWeb := _spider.get_node_or_null("SpiderWeb")
	if spiderWeb != null and spiderWeb.has_method("restore_start_position"):
		spiderWeb.call("restore_start_position", Vector2(SPIDER_SPAWN_POS.x, 0.0))

func _createEquationCanvas() -> void:
	var configuration: Configuration = GameManager.getConfiguration()
	var useTypingCanvas: bool = configuration != null and configuration.enableEquationTyping

	if not useTypingCanvas:
		useTypingCanvas = GameManager.getBackendPID() == -1
		if useTypingCanvas:
			_apiErrorWarning()

	_isTypingMode = useTypingCanvas
	if _isTypingMode:
		if not is_instance_valid(_equationCanvas):
			_equationCanvas = typingCanvasScene.instantiate()
			equationResolve.add_child(_equationCanvas)
		var answerSubmittedCallback := Callable(self, "onTypingSubmit")
		if not _equationCanvas.is_connected("answerSubmitted", answerSubmittedCallback):
			_equationCanvas.connect("answerSubmitted", answerSubmittedCallback)
		var typingPanel := _equationCanvas.get_node_or_null("Panel") as Control
		var lineEdit := _equationCanvas.get_node_or_null("Panel/LineEdit") as LineEdit
		if typingPanel != null:
			typingPanel.show()
		if lineEdit != null:
			lineEdit.editable = true
			lineEdit.focus_mode = Control.FOCUS_ALL
			if not lineEdit.text_changed.is_connected(_onTypingTextChanged):
				lineEdit.text_changed.connect(_onTypingTextChanged)
	else:
		if is_instance_valid(_equationCanvas):
			_equationCanvas.queue_free()
			_equationCanvas = null
		_equationCanvas = painterCanvasScene.instantiate()
		equationResolve.add_child(_equationCanvas)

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
		skipButton.disabled = true
		skipButton.hide()
		continueButton.hide()
		victoryOverlay.visible = true
		victoryOverlay.modulate.a = 0.0
		startLevelButton.text = (
			"Iniciar Nível 01"
			if _launchLevelAfterCompletion
			else "Voltar à seleção"
		)
		backToSelectionButton.visible = _launchLevelAfterCompletion
		$TutorialUI/VictoryOverlay/MainPanel/DescriptionLabel.text = (
			"Você já conhece inimigos, vidas, equações e as duas formas de responder. Vamos jogar!"
			if _launchLevelAfterCompletion
			else "Tutorial concluído! Você pode rever estas etapas quando quiser."
		)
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

func _on_skip_button_pressed() -> void:
	tutorialCompletedSignal.emit(_launchLevelAfterCompletion)

func _on_start_level_button_pressed() -> void:
	tutorialCompletedSignal.emit(_launchLevelAfterCompletion)

func _on_back_to_selection_button_pressed() -> void:
	tutorialCompletedSignal.emit(false)

func _on_book_button_pressed() -> void:
	if _introStepIndex != 6 or _practiceStarted:
		return
	if is_instance_valid(_bookPopup):
		_closeBookPopup()
		return

	_bookPopup = bookPopupScene.instantiate() as Node2D
	if _bookPopup == null:
		push_error("Could not instantiate the tutorial book popup.")
		return
	if not _bookPopup.call("setPackageNumber", 1):
		_bookPopup.queue_free()
		_bookPopup = null
		return
	var exitConnectionError: Error = _bookPopup.connect(
		"exit",
		Callable(self, "_closeBookPopup")
	)
	if exitConnectionError != OK:
		push_error("Could not connect the tutorial book popup close signal.")
		_bookPopup.queue_free()
		_bookPopup = null
		return
	popupCanvas.add_child(_bookPopup)
	if is_instance_valid(_spider):
		_bookHiddenEquation = _spider.get_node_or_null("EnemyEquationComponent") as Control
		if is_instance_valid(_bookHiddenEquation):
			_bookEquationWasVisible = _bookHiddenEquation.visible
			_bookHiddenEquation.hide()

func _closeBookPopup() -> void:
	if is_instance_valid(_bookPopup):
		_bookPopup.queue_free()
	_bookPopup = null
	if is_instance_valid(_bookHiddenEquation):
		_bookHiddenEquation.visible = _bookEquationWasVisible
	_bookHiddenEquation = null
