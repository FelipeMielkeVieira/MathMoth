## FeedbackPanel — shown briefly after each OCR recognition.
## Emits [signal confirmed] if the player says the prediction was correct,
## or [signal corrected] with the real digit(s) if they say it was wrong.
extends Control

signal confirmed
signal corrected(correct_digit: String)

## How many seconds to wait before auto-hiding when the player does nothing
@export var auto_hide_seconds: float = 4.0

@onready var _label:       Label         = $Panel/VBox/PredictionLabel
@onready var _okButton:    Button        = $Panel/VBox/HBox/OkButton
@onready var _wrongButton: Button        = $Panel/VBox/HBox/WrongButton
@onready var _correction:  HBoxContainer = $Panel/VBox/CorrectionRow
@onready var _lineEdit:    LineEdit      = $Panel/VBox/CorrectionRow/LineEdit
@onready var _sendButton:  Button        = $Panel/VBox/CorrectionRow/SendButton
@onready var _timer:       Timer         = $AutoHideTimer

func _ready() -> void:
	hide()
	_correction.hide()
	_okButton.pressed.connect(_on_ok_pressed)
	_wrongButton.pressed.connect(_on_wrong_pressed)
	_sendButton.pressed.connect(_on_send_pressed)
	_timer.wait_time = auto_hide_seconds
	_timer.one_shot  = true
	_timer.timeout.connect(_auto_hide)

## Show the panel with [param predicted] as the OCR result.
func show_for(predicted: String) -> void:
	_label.text = "A API leu: " + predicted
	_correction.hide()
	_lineEdit.clear()
	show()
	_timer.start()

func _on_ok_pressed() -> void:
	_timer.stop()
	hide()
	confirmed.emit()

func _on_wrong_pressed() -> void:
	_timer.stop()
	_correction.show()
	_lineEdit.grab_focus()

func _on_send_pressed() -> void:
	var value := _lineEdit.text.strip_edges()
	if value.is_empty():
		return
	hide()
	corrected.emit(value)

func _auto_hide() -> void:
	hide()
	confirmed.emit()   # treat silence as "correct"
