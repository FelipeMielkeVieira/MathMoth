extends Control

signal changeToConfiguration
signal changeToLevelSelectionMenu

func _on_options_button_pressed() -> void:
	changeToConfiguration.emit()

func _on_exit_game_button_pressed() -> void:
	GameManager.quitGame()

func _on_play_button_pressed() -> void:
	changeToLevelSelectionMenu.emit()
