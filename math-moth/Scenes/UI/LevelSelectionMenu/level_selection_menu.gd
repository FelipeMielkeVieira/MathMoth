extends Node2D

signal changeToMainMenu
signal selectLevel

func _ready() -> void:
	var levelInfo: LevelSave = GameManager.getLevelInfo()
	for levelButton: Button in get_tree().get_nodes_in_group("LevelButton"):
		
		var levelNumber: int = levelButton.text.to_int()
		if levelInfo.currentLevelNumber < levelNumber:
			levelButton.disabled = true
			continue
		
		var pressedCallback := _on_level_button_pressed.bind(levelButton)
		if not levelButton.pressed.is_connected(pressedCallback):
			levelButton.pressed.connect(pressedCallback)

func _on_main_menu_button_pressed() -> void:
	changeToMainMenu.emit()

func _on_level_button_pressed(levelButton: Button) -> void:
	var levelNumber: int = levelButton.text.to_int()
	if levelNumber <= 0:
		return
	selectLevel.emit({"levelNumber": levelNumber})
