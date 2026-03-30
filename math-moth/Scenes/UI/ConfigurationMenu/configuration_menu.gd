extends Control

## ComboBox used to select the current window mode (Fullscreen, Borderless, Windowed)
@onready var _screenModeComboBox: OptionButton = $MainPanel/WindowPanel/FullscreenGroup/ScreenModeComboBox

## ComboBox to select the current window resolution
@onready var _resolutionComboBox: OptionButton = $MainPanel/WindowPanel/ResolutionGroup/ResolutionComboBox

var _screenModeList: Dictionary[String, String] = {
	"FULLSCREEN": "Tela-Cheia",
	"WINDOWED": "Janela"
}

## Dictionary of all resolutions in the ComboBox
var _resolutionList: Dictionary[String, Vector2i] = {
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
	_configureScreenModeComboBox()
	_getPlayerConfiguration()

func _configureScreenModeComboBox() -> void:
	for screenMode in _screenModeList:
		_screenModeComboBox.add_item(_screenModeList[screenMode])

## Sets the items in the resolutionComboBox based on the _resolutionList
func _configureResolutionComboBox(windowMode: Constants.WindowMode) -> void:
	_resolutionComboBox.clear()
		
	if windowMode == Constants.WindowMode.FULLSCREEN:
		_resolutionComboBox.disabled = true

		var resolutionKey = "";
		for resolution in _resolutionList: if _resolutionList[resolution] == DisplayServer.window_get_size(): resolutionKey = resolution
		_resolutionComboBox.add_item(resolutionKey)
	
	if windowMode == Constants.WindowMode.WINDOWED:
		_resolutionComboBox.disabled = false
		
		for resolution in _resolutionList:
			_resolutionComboBox.add_item(resolution)

## Gets the player's current configuration object in GameManager and loads its data on all inputs
func _getPlayerConfiguration() -> void:
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	
	# WindowMode
	## Index of the current screenMode in the list
	var screenModeIndex: int = 0
	## Used to store the current screenMode's index in the _screenModeList when found
	var selectedScreenModeIndex: int = -1
	for screenMode in _screenModeList:
		if screenMode == str(playerConfig.windowMode): selectedScreenModeIndex = screenModeIndex
		screenModeIndex += 1
	
	if selectedScreenModeIndex > -1:
		_screenModeComboBox.select(selectedScreenModeIndex)
	
	# Resolution
	_configureResolutionComboBox(playerConfig.windowMode)
	_selectResolutionComboBox(playerConfig.resolution)

func _selectResolutionComboBox(resolution: Vector2i):
	## Index of the current resolution in the list
	var resolutionIndex: int = 0
	## Used to store the current resolution's index in the _resolutionList when found
	var selectedResolutionIndex: int = -1
	for currentResolution in _resolutionList:
		if _resolutionList[currentResolution] == resolution: selectedResolutionIndex = resolutionIndex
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

func _on_screen_mode_combo_box_item_selected(index: int) -> void:
	var screenModeLabel: String = _screenModeComboBox.get_item_text(index)
	var key: String = ""
	for screenMode in _screenModeList: if _screenModeList[screenMode] == screenModeLabel: key = screenMode
	
	if not Constants.WindowMode.has(key): return
	var windowMode = Constants.WindowMode.get(key)
	ConfigurationService.setWindowMode(windowMode)
	
	_configureResolutionComboBox(windowMode)
	
	# Saving to GameManager
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	playerConfig.windowMode = windowMode
	GameManager.setConfiguration(playerConfig)
