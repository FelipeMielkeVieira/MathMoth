extends Node2D

signal nextLevel
signal levelSelection
signal goToMainMenu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

func setNextLevelAvailable(isAvailable: bool) -> void:
	$BackgroundPanel/MainPanel/NextLevelButton.visible = isAvailable

func _on_next_level_button_pressed() -> void:
	nextLevel.emit()

func _on_level_selection_button_pressed() -> void:
	levelSelection.emit()

func _on_main_menu_button_pressed() -> void:
	goToMainMenu.emit()
