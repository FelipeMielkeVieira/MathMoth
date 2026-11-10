extends Node2D

signal changeToMainMenu
signal selectLevel
signal openTutorial

var lockTexture: Texture2D = preload("res://Assets/Sprites/UI/Icons/Lock/Lock.png")

func _ready() -> void:
	var levelInfo: LevelSave = GameManager.getLevelInfo()
	for levelButton: Button in get_tree().get_nodes_in_group("LevelButton"):
		
		var levelNumber: int = levelButton.text.to_int()
		if levelInfo.currentLevelNumber < levelNumber:
			levelButton.disabled = true
			levelButton.text = ""
			levelButton.icon = lockTexture
			levelButton.add_theme_color_override("icon_disabled_color", Color.WHITE)
			levelButton.add_theme_constant_override("icon_max_width", 12)
			continue
		
		if LevelService.returnLevel(levelNumber) == null:
			levelButton.disabled = true
			continue

		var pressedCallback := _on_level_button_pressed.bind(levelButton)
		if not levelButton.pressed.is_connected(pressedCallback):
			levelButton.pressed.connect(pressedCallback)

func _on_main_menu_button_pressed() -> void:
	changeToMainMenu.emit()

func _on_tutorial_button_pressed() -> void:
	openTutorial.emit()

func _on_level_button_pressed(levelButton: Button) -> void:
	var levelNumber: int = levelButton.text.to_int()
	if levelNumber <= 0:
		return
	if LevelService.returnLevel(levelNumber) == null:
		return
	selectLevel.emit({"levelNumber": levelNumber})

func _input(event: InputEvent) -> void:
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		changeToMainMenu.emit()
