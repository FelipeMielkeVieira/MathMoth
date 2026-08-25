extends Control

signal changeToConfiguration

func _on_options_button_pressed() -> void:
	changeToConfiguration.emit()
