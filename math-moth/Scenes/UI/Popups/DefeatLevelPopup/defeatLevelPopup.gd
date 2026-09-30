extends Node2D

signal restartLevel
signal levelSelection
signal goToMainMenu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

func _on_restart_level_button_pressed() -> void:
	restartLevel.emit()

func _on_level_selection_button_pressed() -> void:
	levelSelection.emit()

func _on_main_menu_button_pressed() -> void:
	goToMainMenu.emit()
