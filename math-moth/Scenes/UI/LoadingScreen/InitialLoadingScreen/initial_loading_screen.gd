extends Control

signal finished

@onready var initializationPanel: Control = $MainPanel/InitializationPanel

@export var minimumDuration: float = 1.5
@export var fadeDuration: float = 2.0

var _minimumTimeFinished := false
var _gameInitialized := false
var _finished := false

func _ready() -> void:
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
	finished.emit()
