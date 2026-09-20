extends Node2D

signal continueGame
signal goToMainMenu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		continueGame.emit()

func _on_continue_button_pressed() -> void:
	continueGame.emit()

func _on_main_menu_button_pressed() -> void:
	goToMainMenu.emit() 
