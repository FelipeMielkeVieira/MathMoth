extends Control

signal changeToPackageSelection
signal changeToMainMenu
signal selectLevel(parameters: Dictionary)
signal openTutorial

@onready var backgroundSprite: Sprite2D = $Panel/Background
@onready var packageTitleLabel: Label = $Panel/PackageTitleLabel
@onready var packageProgressLabel: Label = $Panel/PackageProgressLabel
@onready var tutorialButton: Button = $Panel/TutorialButton
@onready var buttonsContainer: HBoxContainer = $Panel/ButtonsContainer

var lockTexture: Texture2D = preload("res://Assets/Sprites/UI/Icons/Lock/Lock.png")
const tooltipFont: FontFile = preload("res://Assets/Fonts/PixelPurl.ttf")
var _packageNumber: int = 1

func setup(parameters: Dictionary) -> void:
	_packageNumber = parameters.get("packageNumber", 1)
	if is_node_ready():
		_refresh_levels()

func _ready() -> void:
	_styleTutorialTooltip()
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

	var completedCount: int = LevelService.getCompletedLevelsCountInPackage(_packageNumber, currentLevelNumber)
	var totalCount: int = LevelService.getTotalLevelsCountInPackage(_packageNumber)
	var isCompleted: bool = LevelService.isPackageCompleted(_packageNumber, currentLevelNumber)

	if packageProgressLabel != null:
		if isCompleted:
			packageProgressLabel.text = "Pacote Concluído! (%d / %d fases)" % [completedCount, totalCount]
			packageProgressLabel.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25, 1.0))
		else:
			packageProgressLabel.text = "Progresso: %d / %d fases concluídas" % [completedCount, totalCount]
			packageProgressLabel.add_theme_color_override("font_color", Color(0.84, 0.92, 0.86, 0.95))

	if backgroundSprite != null:
		var bgPath: String = LevelService.getPackageBackgroundPath(_packageNumber, currentLevelNumber)
		if ResourceLoader.exists(bgPath):
			backgroundSprite.texture = load(bgPath)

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

			if currentLevelNumber < levelNum and not (
				OS.has_feature("editor") and GameManager.debugUnlockLevels
			):
				button.disabled = true
				button.text = ""
				button.icon = lockTexture
				button.add_theme_color_override("icon_disabled_color", Color.WHITE)
				button.add_theme_constant_override("icon_max_width", 12)
			else:
				button.disabled = false
				button.text = "%02d" % levelNum
				button.icon = null
				if currentLevelNumber > levelNum:
					button.add_theme_color_override("font_color", Color(0.55, 0.95, 0.58, 1.0))
				else:
					button.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
				button.pressed.connect(_on_level_button_pressed.bind(levelNum))
		else:
			button.visible = false

func _styleTutorialTooltip() -> void:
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
	## Pressing Esc to return to package selection
	if event.is_action_pressed("ui_cancel"):
		changeToPackageSelection.emit()
		changeToMainMenu.emit()
