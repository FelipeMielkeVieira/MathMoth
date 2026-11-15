extends Node2D

signal changeToMainMenu
signal selectLevel
signal openTutorial

var lockTexture: Texture2D = preload("res://Assets/Sprites/UI/Icons/Lock/Lock.png")
const tooltipFont: FontFile = preload("res://Assets/Fonts/PixelPurl.ttf")

func _ready() -> void:
	_styleTutorialTooltip()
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

func _styleTutorialTooltip() -> void:
	var tutorialButton := $Panel/TutorialButton as Button
	if tutorialButton == null or tutorialButton.theme == null:
		push_error("The level selection tutorial button requires a theme.")
		return

	var tooltipTheme := tutorialButton.theme.duplicate() as Theme
	if tooltipTheme == null:
		push_error("Could not duplicate the level selection button theme.")
		return

	var tooltipPanel := StyleBoxFlat.new()
	tooltipPanel.bg_color = Color(0.16, 0.13, 0.25, 0.98)
	tooltipPanel.border_color = Color(0.92, 0.78, 0.43, 1.0)
	tooltipPanel.set_border_width_all(2)
	tooltipPanel.set_content_margin_all(6.0)
	tooltipTheme.set_stylebox("panel", "TooltipPanel", tooltipPanel)
	tooltipTheme.set_font("font", "TooltipLabel", tooltipFont)
	tooltipTheme.set_font_size("font_size", "TooltipLabel", 12)
	tooltipTheme.set_color("font_color", "TooltipLabel", Color(1.0, 0.94, 0.72, 1.0))
	tutorialButton.theme = tooltipTheme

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
