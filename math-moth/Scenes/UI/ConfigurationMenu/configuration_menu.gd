extends Control

## ComboBox used to select the current window mode (Fullscreen, Borderless, Windowed)
@onready var _screenModeComboBox: OptionButton = $MainPanel/WindowPanel/FullscreenGroup/ScreenModeComboBox

## ComboBox to select the current window resolution
@onready var _resolutionComboBox: OptionButton = $MainPanel/WindowPanel/ResolutionGroup/ResolutionComboBox
## CheckBox used to determine whether the game is fullscreen
@onready var _fullscreenCheck: CheckBox = $MainPanel/WindowPanel/FullscreenGroup/FullscreenCheck

## List of all resolutions in the ComboBox
var _resolutionList = {
	"3840x2160": Vector2i(3840,2160),
	"2560x1440": Vector2i(2560,1440),
	"1920x1080": Vector2i(1920,1080),
	"1366x768": Vector2i(1366,768),
	"1280x720": Vector2i(1280,720),
	"1440x900": Vector2i(1440,900),
	"1600x900": Vector2i(1600,900),
	"1024x600": Vector2i(1024,600),
	"800x600": Vector2i(800,600)
}

## Configures the dynamic items and buttons, and gets the current player's Configuration
func _ready() -> void:
	_configureResolutionComboBox()
	_getPlayerConfiguration()

## Sets the items in the resolutionComboBox based on the _resolutionList
func _configureResolutionComboBox() -> void:
	for resolution in _resolutionList:
		_resolutionComboBox.add_item(resolution)

## Gets the player's current configuration object in GameManager and loads its data on all inputs
func _getPlayerConfiguration() -> void:
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	
	# Fullscreen
	_fullscreenCheck.button_pressed = playerConfig.fullscreen
	
	# Resolution
	## Index of the current resolution in the list
	var resolutionIndex: int = 0
	## Used to store the current resolution's index in the _resolutionList when found
	var selectedResolutionIndex: int = -1
	for resolution in _resolutionList:
		if _resolutionList[resolution] == playerConfig.resolution: selectedResolutionIndex = resolutionIndex
		resolutionIndex += 1
	
	if selectedResolutionIndex > -1:
		_resolutionComboBox.select(selectedResolutionIndex)

## Changes the game resolution when the ComboBox changes its selection
func _on_resolution_combo_box_item_selected(index: int) -> void:
	## Resolution key as String
	var key = _resolutionComboBox.get_item_text(index)
	ConfigurationService.setResolution(_resolutionList[key])
	
	# Saving to GameManager
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	playerConfig.resolution = _resolutionList[key]
	GameManager.setConfiguration(playerConfig)

## Toggles the fullscreen when the CheckBox is toggled
func _on_fullscreen_check_toggled(toggled_on: bool) -> void:
	if toggled_on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	
	# Saving to GameManager
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	playerConfig.fullscreen = toggled_on
	GameManager.setConfiguration(playerConfig)
