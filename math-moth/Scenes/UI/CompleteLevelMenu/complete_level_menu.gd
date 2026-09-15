extends Node2D

signal goToMainMenu

#func _ready() -> void:
	#process_mode = Node.PROCESS_MODE_WHEN_PAUSED

func _on_main_menu_button_pressed() -> void:
	goToMainMenu.emit()
