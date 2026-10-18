extends Node2D

signal confirmed
signal cancelled

@onready var titleLabel: Label = $BackgroundPanel/MainPanel/Title
@onready var messageLabel: Label = $BackgroundPanel/MainPanel/Message
@onready var confirmButton: Button = $BackgroundPanel/MainPanel/ConfirmButton
@onready var cancelButton: Button = $BackgroundPanel/MainPanel/CancelButton

var _title: String = "Deseja voltar ao menu principal?"
var _message: String = "Seu progresso será perdido."
var _confirmText: String = "Confirmar"
var _cancelText: String = "Cancelar"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_updateUI()

func setup(
	title_or_params = "Deseja voltar ao menu principal?",
	message: String = "Seu progresso será perdido.",
	confirmText: String = "Confirmar",
	cancelText: String = "Cancelar"
) -> void:
	if title_or_params is Dictionary:
		_title = title_or_params.get("title", _title)
		_message = title_or_params.get("message", _message)
		_confirmText = title_or_params.get("confirmText", _confirmText)
		_cancelText = title_or_params.get("cancelText", _cancelText)
	elif title_or_params is String:
		_title = title_or_params
		_message = message
		_confirmText = confirmText
		_cancelText = cancelText
	_updateUI()

func _updateUI() -> void:
	if is_node_ready():
		if is_instance_valid(titleLabel):
			titleLabel.text = _title
		if is_instance_valid(messageLabel):
			messageLabel.text = _message
		if is_instance_valid(confirmButton):
			confirmButton.text = _confirmText
		if is_instance_valid(cancelButton):
			cancelButton.text = _cancelText

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		cancelled.emit()
		get_viewport().set_input_as_handled()

func _on_confirm_button_pressed() -> void:
	confirmed.emit()

func _on_cancel_button_pressed() -> void:
	cancelled.emit()
