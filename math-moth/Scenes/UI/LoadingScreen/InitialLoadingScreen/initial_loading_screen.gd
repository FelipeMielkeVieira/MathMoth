extends Control

signal finished(skipped: bool)

@onready var initializationPanel: Control = $MainPanel/InitializationPanel
@onready var skipLabel: Label = $MainPanel/SkipLabel

@export var minimumDuration: float = 3.0
@export var fadeDuration: float = 2.0

var _minimumTimeFinished := false
var _gameInitialized := false
var _finished := false

func _ready() -> void:
	skipLabel.hide()
	initializationPanel.modulate.a = 0
	
	if not GameManager.initializationFinished.is_connected(_onGameInitialized):
		GameManager.initializationFinished.connect(_onGameInitialized)

func _on_start_timer_timeout() -> void:
	# Começa com o painel invisível.
	initializationPanel.modulate.a = 0.0
	
	# Fade In
	var fadeInTween := create_tween()
	fadeInTween.tween_property(
		initializationPanel,
		"modulate:a",
		1.0,
		fadeDuration
	)
	
	# Inicia contagem do tempo mínimo
	_waitMinimumTime()

func _waitMinimumTime() -> void:
	await get_tree().create_timer(minimumDuration).timeout
	
	_minimumTimeFinished = true
	_tryFinish()

func _onGameInitialized() -> void:
	_gameInitialized = true
	_tryFinish()

func _tryFinish() -> void:
	if _finished:
		return
	
	if not _minimumTimeFinished:
		return
	
	if not _gameInitialized:
		return
	
	_finished = true
	var fadeOutTween := create_tween()
	
	fadeOutTween.tween_property(
		initializationPanel,
		"modulate:a",
		0.0,
		fadeDuration
	)
	
	await fadeOutTween.finished
	finished.emit(false)

func _forceSkip() -> void:
	if _finished:
		return
	
	if not _gameInitialized:
		return
	
	_finished = true
	finished.emit(true)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if !skipLabel.visible: skipLabel.visible = true
			else: _forceSkip()
