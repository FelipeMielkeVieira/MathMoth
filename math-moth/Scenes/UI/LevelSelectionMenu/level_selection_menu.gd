extends Control

signal changeToPackageSelection
signal changeToMainMenu
signal selectLevel(parameters: Dictionary)
signal openTutorial

@onready var packageTitleLabel: Label = $Panel/PackageTitleLabel
@onready var tutorialButton: Button = $Panel/TutorialButton
@onready var buttonsContainer: HBoxContainer = $Panel/ButtonsContainer

var lockTexture: Texture2D = preload("res://Assets/Sprites/UI/Icons/Lock/Lock.png")
var _packageNumber: int = 1

func setup(parameters: Dictionary) -> void:
	_packageNumber = parameters.get("packageNumber", 1)
	if is_node_ready():
		_refresh_levels()

func _ready() -> void:
	_refresh_levels()

func _refresh_levels() -> void:
	var pkgData: Dictionary = LevelService.getPackage(_packageNumber)
	if not pkgData.is_empty():
		packageTitleLabel.text = "Pacote %02d: %s" % [_packageNumber, pkgData.get("name", "")]
	else:
		packageTitleLabel.text = "Pacote %02d" % _packageNumber

	if tutorialButton != null:
		tutorialButton.visible = (_packageNumber == 1)

	var levelInfo: LevelSave = GameManager.getLevelInfo()
	var currentLevelNumber: int = 1
	if levelInfo != null:
		currentLevelNumber = levelInfo.currentLevelNumber

	var pkgLevels: Array[Level] = LevelService.getLevelsForPackage(_packageNumber)
	var buttons = buttonsContainer.get_children()

	for i in range(buttons.size()):
		var button: Button = buttons[i]
		if i < pkgLevels.size():
			var level: Level = pkgLevels[i]
			button.visible = true
			var levelNum: int = level.number

			# Clear existing pressed connections
			for conn in button.pressed.get_connections():
				button.pressed.disconnect(conn["callable"])

			if currentLevelNumber < levelNum:
				button.disabled = true
				button.text = ""
				button.icon = lockTexture
				button.add_theme_color_override("icon_disabled_color", Color.WHITE)
				button.add_theme_constant_override("icon_max_width", 12)
			else:
				button.disabled = false
				button.text = "%02d" % levelNum
				button.icon = null
				button.pressed.connect(_on_level_button_pressed.bind(levelNum))
		else:
			button.visible = false

func _on_main_menu_button_pressed() -> void:
	changeToPackageSelection.emit()
	changeToMainMenu.emit()

func _on_tutorial_button_pressed() -> void:
	openTutorial.emit()

func _on_level_button_pressed(levelNumber: int) -> void:
	if levelNumber <= 0:
		return
	if LevelService.returnLevel(levelNumber) == null:
		return
	selectLevel.emit({"levelNumber": levelNumber})

func _input(event: InputEvent) -> void:
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		changeToMainMenu.emit()
