extends Node2D

signal changeToMainMenu
signal selectLevel

func _on_main_menu_button_pressed() -> void:
	changeToMainMenu.emit()

func _on_level_01_button_pressed() -> void:
	var parameters = {"levelNumber": 1}
	selectLevel.emit(parameters)

func _on_level_02_button_pressed() -> void:
	var parameters = {"levelNumber": 2}
	selectLevel.emit(parameters)

func _on_level_03_button_pressed() -> void:
	var parameters = {"levelNumber": 3}
	selectLevel.emit(parameters)
