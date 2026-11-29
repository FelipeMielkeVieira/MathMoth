extends Node2D

signal continueGame
signal restartLevel
signal goToMainMenu
signal goToOptions

const PACKAGE_BACKGROUND_COLORS: Dictionary = {
	1: Color(0.46, 0.41, 0.48, 0.82),
	2: Color(0.70, 0.55, 0.26, 0.82),
	3: Color(0.31, 0.60, 0.55, 0.82),
	4: Color(0.29, 0.63, 0.25, 0.82),
	5: Color(0.80, 0.84, 0.69, 0.82)
}

@onready var backgroundPanel: Panel = $BackgroundPanel

var _packageNumber: int = 1
var _backgroundStyleBox: StyleBoxFlat

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_backgroundStyleBox = backgroundPanel.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if _backgroundStyleBox == null:
		push_error("PausePopup background requires a StyleBoxFlat.")
		return
	backgroundPanel.add_theme_stylebox_override("panel", _backgroundStyleBox)
	_applyPackageBackgroundColor()

func setPackageNumber(packageNumber: int) -> void:
	_packageNumber = packageNumber
	if is_node_ready():
		_applyPackageBackgroundColor()

func _applyPackageBackgroundColor() -> void:
	_backgroundStyleBox.bg_color = PACKAGE_BACKGROUND_COLORS.get(
		_packageNumber,
		PACKAGE_BACKGROUND_COLORS[1]
	)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		continueGame.emit()

func _on_continue_button_pressed() -> void:
	continueGame.emit()

func _on_restart_button_pressed() -> void:
	restartLevel.emit()

func _on_main_menu_button_pressed() -> void:
	goToMainMenu.emit() 

func _on_options_button_pressed() -> void:
	goToOptions.emit()
