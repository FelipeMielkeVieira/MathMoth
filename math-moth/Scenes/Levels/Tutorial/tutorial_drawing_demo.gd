extends CanvasLayer

@onready var drawingDemoContainer: Node2D = $DrawingDemoContainer
@onready var ghostNumberLabel: Label = $DrawingDemoContainer/GhostNumberLabel
@onready var drawingLine1: Line2D = $DrawingDemoContainer/DrawingLine1
@onready var drawingLine2: Line2D = $DrawingDemoContainer/DrawingLine2
@onready var handCursor: Node2D = $DrawingDemoContainer/HandCursor
@onready var demoStepLabel: Label = $DrawingDemoContainer/DemoStepLabel
@onready var submitKeyLabel: Label = $SubmitKeyLabel

@onready var typingOverlay: Control = $TypingDemoOverlay
@onready var typingPreviewLabel: Label = $TypingDemoOverlay/TypingPreviewLabel
@onready var typingEnterLabel: Label = $TypingDemoOverlay/TypingEnterLabel
@onready var typingHintLabel: Label = $TypingDemoOverlay/TypingHintLabel

var _demoTween: Tween
var _submitPulseTween: Tween
var _isTypingMode: bool = false
var _targetNumber: int = 1
var _isLooping: bool = false
var _waitingForSubmitOnly: bool = false

## Stroke definitions for numbers 1, 5, and 10 (relative to DrawingDemoContainer at 320, 195)
const STROKES := {
	1: [
		[Vector2(-8, -22), Vector2(0, -30), Vector2(0, 28)]
	],
	5: [
		[Vector2(14, -28), Vector2(-14, -28), Vector2(-14, -2), Vector2(10, -2), Vector2(16, 8), Vector2(10, 26), Vector2(-14, 26)]
	],
	10: [
		[Vector2(-24, -22), Vector2(-18, -28), Vector2(-18, 28)],
		[Vector2(16, -28), Vector2(4, -18), Vector2(4, 18), Vector2(16, 28), Vector2(28, 18), Vector2(28, -18), Vector2(16, -28)]
	]
}

func _ready() -> void:
	_stopAllTweens()

func _stopAllTweens() -> void:
	if _demoTween and _demoTween.is_valid():
		_demoTween.kill()
	if _submitPulseTween and _submitPulseTween.is_valid():
		_submitPulseTween.kill()

## Starts the continuous looping demonstration for the current target number
func playDemo(isTypingMode: bool, targetNumber: int) -> void:
	_isTypingMode = isTypingMode
	_targetNumber = targetNumber
	_isLooping = true
	_waitingForSubmitOnly = false
	visible = true

	_stopAllTweens()

	if _isTypingMode:
		drawingDemoContainer.visible = false
		submitKeyLabel.visible = false
		typingOverlay.visible = true
		_startTypingLoop()
	else:
		typingOverlay.visible = false
		drawingDemoContainer.visible = true
		submitKeyLabel.visible = true
		_startDrawingLoop()

## Called when the user starts drawing or typing: stops the number animation and highlights Enter/Space
func onUserInteracted(currentTypedText: String = "") -> void:
	if not _isLooping and _waitingForSubmitOnly:
		if _isTypingMode and currentTypedText.is_empty():
			# User erased all text, restart typing demo loop
			playDemo(_isTypingMode, _targetNumber)
		return

	_isLooping = false
	_waitingForSubmitOnly = true
	_stopAllTweens()

	if _isTypingMode:
		typingPreviewLabel.visible = false
		typingHintLabel.text = "Aperte [ENTER]!"
		_pulseLabelContinuously(typingEnterLabel)
	else:
		drawingLine1.clear_points()
		drawingLine2.clear_points()
		handCursor.visible = false
		ghostNumberLabel.visible = false
		demoStepLabel.text = ""
		submitKeyLabel.text = "Aperte [ ESPAÇO ] ou [ ENTER ] para enviar!"
		_pulseLabelContinuously(submitKeyLabel)

func stopAll() -> void:
	_isLooping = false
	_waitingForSubmitOnly = false
	_stopAllTweens()
	visible = false

func _pulseLabelContinuously(label: Control) -> void:
	if _submitPulseTween and _submitPulseTween.is_valid():
		_submitPulseTween.kill()
	label.scale = Vector2.ONE
	label.modulate = Color(1, 1, 1, 0.45)
	_submitPulseTween = create_tween().set_loops()
	_submitPulseTween.tween_property(label, "scale", Vector2(1.05, 1.05), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_submitPulseTween.parallel().tween_property(label, "modulate", Color(0.75, 1.0, 0.75, 0.8), 0.4)
	_submitPulseTween.tween_property(label, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_submitPulseTween.parallel().tween_property(label, "modulate", Color(1.0, 1.0, 1.0, 0.45), 0.4)

func _startDrawingLoop() -> void:
	if not _isLooping:
		return

	_stopAllTweens()
	drawingLine1.clear_points()
	drawingLine2.clear_points()
	ghostNumberLabel.text = str(_targetNumber)
	ghostNumberLabel.visible = true
	demoStepLabel.text = "Desenhe o número " + str(_targetNumber) + " aqui no centro"
	submitKeyLabel.text = "[ ESPAÇO ]  ou  [ ENTER ]"
	submitKeyLabel.scale = Vector2.ONE
	submitKeyLabel.modulate = Color(1, 1, 1, 0.55)

	var strokeList: Array = STROKES.get(_targetNumber, STROKES[1])
	var firstStroke: Array = strokeList[0]

	handCursor.position = firstStroke[0] + Vector2(14, -14)
	handCursor.modulate.a = 0.0
	handCursor.scale = Vector2.ONE
	handCursor.visible = true

	_demoTween = create_tween()
	_demoTween.tween_property(handCursor, "modulate:a", 1.0, 0.2)
	_demoTween.tween_property(handCursor, "position", firstStroke[0], 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_demoTween.tween_callback(func():
		handCursor.scale = Vector2(0.9, 0.9)
		drawingLine1.clear_points()
		drawingLine1.add_point(firstStroke[0])
	)

	# Animate points of Stroke 1
	for i in range(1, firstStroke.size()):
		var fromPt: Vector2 = firstStroke[i - 1]
		var toPt: Vector2 = firstStroke[i]
		var dist: float = fromPt.distance_to(toPt)
		var duration: float = clampf(dist / 95.0, 0.12, 0.45)
		_demoTween.tween_method(_addPointToLine1, fromPt, toPt, duration)

	# If there is a second stroke (e.g. number 10)
	if strokeList.size() > 1:
		var secondStroke: Array = strokeList[1]
		_demoTween.tween_callback(func():
			handCursor.scale = Vector2.ONE
		)
		_demoTween.tween_property(handCursor, "position", secondStroke[0], 0.22).set_trans(Tween.TRANS_SINE)
		_demoTween.tween_callback(func():
			handCursor.scale = Vector2(0.9, 0.9)
			drawingLine2.clear_points()
			drawingLine2.add_point(secondStroke[0])
		)
		for i in range(1, secondStroke.size()):
			var fromPt: Vector2 = secondStroke[i - 1]
			var toPt: Vector2 = secondStroke[i]
			var dist: float = fromPt.distance_to(toPt)
			var duration: float = clampf(dist / 110.0, 0.10, 0.35)
			_demoTween.tween_method(_addPointToLine2, fromPt, toPt, duration)

	# Finish stroke and pulse Enter/Space text
	_demoTween.tween_callback(func():
		handCursor.scale = Vector2.ONE
		demoStepLabel.text = "Depois aperte [ESPAÇO] ou [ENTER]!"
	)
	_demoTween.tween_property(submitKeyLabel, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_demoTween.parallel().tween_property(submitKeyLabel, "modulate", Color(0.65, 1.0, 0.65, 0.85), 0.18)
	_demoTween.tween_property(submitKeyLabel, "scale", Vector2(0.96, 0.96), 0.1)
	_demoTween.tween_property(submitKeyLabel, "scale", Vector2.ONE, 0.15)
	_demoTween.parallel().tween_property(submitKeyLabel, "modulate", Color(1, 1, 1, 0.55), 0.15)
	_demoTween.tween_interval(0.55)
	_demoTween.tween_callback(func():
		if _isLooping:
			_startDrawingLoop()
	)

func _startTypingLoop() -> void:
	if not _isLooping:
		return

	_stopAllTweens()
	var targetStr := str(_targetNumber)
	typingPreviewLabel.visible = true
	typingPreviewLabel.text = ""
	typingPreviewLabel.modulate = Color(0.88, 0.95, 0.88, 0.65)
	typingHintLabel.text = "Digite " + targetStr + " aqui:"
	typingEnterLabel.scale = Vector2.ONE
	typingEnterLabel.modulate = Color(1, 1, 1, 0.55)

	_demoTween = create_tween()
	_demoTween.tween_interval(0.3)

	# Type each digit one by one with the game's font
	for i in range(targetStr.length()):
		var partialStr := targetStr.substr(0, i + 1)
		_demoTween.tween_callback(func():
			typingPreviewLabel.text = partialStr
			typingPreviewLabel.scale = Vector2(1.12, 1.12)
		)
		_demoTween.tween_property(typingPreviewLabel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_demoTween.tween_interval(0.35)

	# Highlight Enter key press
	_demoTween.tween_callback(func():
		typingHintLabel.text = "E aperte [ENTER]!"
	)
	_demoTween.tween_property(typingEnterLabel, "scale", Vector2(1.08, 1.08), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_demoTween.parallel().tween_property(typingEnterLabel, "modulate", Color(0.65, 1.0, 0.65, 0.85), 0.18)
	_demoTween.tween_property(typingEnterLabel, "scale", Vector2(0.96, 0.96), 0.1)
	_demoTween.tween_property(typingEnterLabel, "scale", Vector2.ONE, 0.15)
	_demoTween.parallel().tween_property(typingEnterLabel, "modulate", Color(1, 1, 1, 0.55), 0.15)
	_demoTween.tween_interval(0.6)
	_demoTween.tween_callback(func():
		if _isLooping:
			_startTypingLoop()
	)

func _addPointToLine1(pos: Vector2) -> void:
	handCursor.position = pos
	if drawingLine1.get_point_count() == 0 or drawingLine1.get_point_position(drawingLine1.get_point_count() - 1).distance_to(pos) >= 1.5:
		drawingLine1.add_point(pos)

func _addPointToLine2(pos: Vector2) -> void:
	handCursor.position = pos
	if drawingLine2.get_point_count() == 0 or drawingLine2.get_point_position(drawingLine2.get_point_count() - 1).distance_to(pos) >= 1.5:
		drawingLine2.add_point(pos)
