extends Control

signal changeToMainMenu
signal selectPackage(packageNumber: int)

@onready var packageContainer: HBoxContainer = $Panel/ScrollContainer/PackageContainer
@onready var mainMenuButton: Button = $Panel/MainMenuButton

const PACKAGE_CARD_SCENE: PackedScene = preload("res://Scenes/UI/PackageSelectionMenu/PackageCard.tscn")

func _ready() -> void:
	if not mainMenuButton.pressed.is_connected(_on_main_menu_button_pressed):
		mainMenuButton.pressed.connect(_on_main_menu_button_pressed)
	_load_packages()

func _load_packages() -> void:
	for child in packageContainer.get_children():
		child.queue_free()

	var levelInfo: LevelSave = GameManager.getLevelInfo()
	var currentLevelNumber: int = 1
	if levelInfo != null:
		currentLevelNumber = levelInfo.currentLevelNumber

	var packages: Array[Dictionary] = LevelService.getPackages()
	for pkgData in packages:
		var pkgNumber: int = pkgData.get("number", 1)
		var hasLevels: bool = LevelService.returnLevel(pkgData.get("firstLevel", 1)) != null
		var isUnlocked: bool = LevelService.isPackageUnlocked(pkgNumber, currentLevelNumber) or (
			OS.has_feature("editor") and GameManager.debugUnlockLevels and hasLevels
		)
		var completedCount: int = LevelService.getCompletedLevelsCountInPackage(pkgNumber, currentLevelNumber)
		var totalCount: int = LevelService.getTotalLevelsCountInPackage(pkgNumber)
		var isCompleted: bool = LevelService.isPackageCompleted(pkgNumber, currentLevelNumber)

		var card: Panel = PACKAGE_CARD_SCENE.instantiate()
		packageContainer.add_child(card)
		card.setup(pkgData, isUnlocked, hasLevels, completedCount, totalCount, isCompleted)
		card.packageSelected.connect(_on_package_card_selected)

func _on_main_menu_button_pressed() -> void:
	changeToMainMenu.emit()

func _on_package_card_selected(packageNumber: int) -> void:
	selectPackage.emit(packageNumber)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		changeToMainMenu.emit()
