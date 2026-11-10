extends Control

const COMBO_BOX_ARROW_CLOSED: Texture2D = preload("res://Assets/Sprites/UI/Botoes/ComboBox/arrow.png")
const COMBO_BOX_ARROW_OPEN: Texture2D = preload("res://Assets/Sprites/UI/Botoes/ComboBox/arrowOpened.png")

## ComboBox used to select the current window mode (Fullscreen, Borderless, Windowed)
@onready var _screenModeComboBox: OptionButton = $MainPanel/WindowBlock/ScreenModeComboBox

## ComboBox to select the current window resolution
@onready var _resolutionComboBox: OptionButton = $MainPanel/WindowBlock/ResolutionComboBox

@onready var vsyncCheckbox: CheckBox = $MainPanel/WindowBlock/VSyncCheckbox
@onready var typingModeCheckbox: CheckBox = $MainPanel/GameplayBlock/TypingModeCheckbox

signal changeToMainMenu

var _currentWindowMode: Constants.WindowMode = Constants.WindowMode.FULLSCREEN

var _screenModeList: Dictionary[String, String] = {
	"FULLSCREEN": "Tela-Cheia",
	"WINDOWED": "Janela"
}

## Dictionary of all resolutions in the ComboBox
var _resolutionList: Dictionary[String, Vector2i] = {
	"3840x2160": Vector2i(3840,2160),
	"2560x1440": Vector2i(2560,1440),
	"1920x1080": Vector2i(1920,1080),
	"1600x900": Vector2i(1600,900),
	"1440x900": Vector2i(1440,900),
	"1366x768": Vector2i(1366,768),
	"1360x768": Vector2i(1360,768),
	"1280x720": Vector2i(1280,720),
	"1024x600": Vector2i(1024,600),
	"800x600": Vector2i(800,600)
}

## Configures the dynamic items and buttons, and gets the current player's Configuration
func _ready() -> void:
	_getPlayerConfiguration()
	_configureComboBoxPopup(_screenModeComboBox)
	_configureComboBoxPopup(_resolutionComboBox)

func _configureComboBoxPopup(comboBox: OptionButton) -> void:
	var popup: PopupMenu = comboBox.get_popup()
	popup.about_to_popup.connect(_on_combo_box_popup_about_to_show.bind(comboBox))
	popup.popup_hide.connect(_on_combo_box_popup_hidden.bind(comboBox))
	popup.window_input.connect(_on_combo_box_popup_window_input)
	popup.mouse_entered.connect(_on_combo_box_popup_mouse_entered)
	popup.mouse_exited.connect(_on_combo_box_popup_mouse_exited)

func _on_combo_box_popup_about_to_show(comboBox: OptionButton) -> void:
	comboBox.add_theme_icon_override("arrow", COMBO_BOX_ARROW_OPEN)
	var popup: PopupMenu = comboBox.get_popup()
	for itemIndex in range(popup.get_item_count()):
		popup.set_item_as_radio_checkable(itemIndex, false)
		popup.set_item_as_checkable(itemIndex, false)

func _on_combo_box_popup_hidden(comboBox: OptionButton) -> void:
	DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)
	comboBox.add_theme_icon_override("arrow", COMBO_BOX_ARROW_CLOSED)

func _on_combo_box_popup_mouse_exited() -> void:
	DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)

func _on_combo_box_popup_mouse_entered() -> void:
	call_deferred("_set_combo_box_popup_cursor")

func _on_combo_box_popup_window_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		call_deferred("_set_combo_box_popup_cursor")

func _set_combo_box_popup_cursor() -> void:
	DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND)

## Gets the player's current configuration object in GameManager and loads its data on all inputs
func _getPlayerConfiguration() -> void:
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	
	# WindowMode
	_configureScreenModeComboBox(playerConfig.windowMode)
	
	# Resolution
	_configureResolutionComboBox(playerConfig.windowMode)
	if playerConfig.windowMode != Constants.WindowMode.FULLSCREEN:
		_selectResolutionComboBox(playerConfig.resolution)
	
	# VSync
	if playerConfig.vsyncOn: vsyncCheckbox.button_pressed = true
	else: vsyncCheckbox.button_pressed = false
	
	# Typing Mode
	if playerConfig.enableEquationTyping: typingModeCheckbox.button_pressed = true
	else: typingModeCheckbox.button_pressed = false

func _configureScreenModeComboBox(windowMode: Constants.WindowMode) -> void:
	for screenMode in _screenModeList:
		_screenModeComboBox.add_item(_screenModeList[screenMode])
	
	## Index of the current screenMode in the list
	var screenModeIndex: int = 0
	## Used to store the current screenMode's index in the _screenModeList when found
	var selectedScreenModeIndex: int = -1
	for screenMode in _screenModeList:
		if screenMode == str(Constants.WindowMode.find_key(windowMode)): 
			selectedScreenModeIndex = screenModeIndex
			_currentWindowMode = Constants.WindowMode.get(screenMode)
		screenModeIndex += 1
	
	if selectedScreenModeIndex > -1:
		_screenModeComboBox.select(selectedScreenModeIndex)

## Sets the items in the resolutionComboBox based on the _resolutionList
func _configureResolutionComboBox(windowMode: Constants.WindowMode) -> void:
	_resolutionComboBox.clear()
	var screenSize: Vector2i = DisplayServer.screen_get_size()
		
	if windowMode == Constants.WindowMode.FULLSCREEN:
		_resolutionComboBox.disabled = true

		var resolutionKey = "";
		for resolution in _resolutionList: if _resolutionList[resolution] == screenSize: resolutionKey = resolution
		_resolutionComboBox.add_item(resolutionKey)
	
	if windowMode == Constants.WindowMode.WINDOWED:
		_resolutionComboBox.disabled = false
		
		for resolution in _resolutionList:
			if _resolutionList[resolution].x < screenSize.x and _resolutionList[resolution].y < screenSize.y:
				_resolutionComboBox.add_item(resolution)

func _selectResolutionComboBox(resolution: Vector2i = Vector2i.ZERO):
	## Index of the current resolution in the list
	var resolutionIndex: int = 0
	## Used to store the current resolution's index in the _resolutionList when found
	var selectedResolutionIndex: int = -1
	var screenSize: Vector2i = DisplayServer.screen_get_size()
	for currentResolution in _resolutionList:
		
		if _currentWindowMode == Constants.WindowMode.WINDOWED:
			if _resolutionList[currentResolution].x < screenSize.x and _resolutionList[currentResolution].y < screenSize.y:
				if _resolutionList[currentResolution] == resolution: selectedResolutionIndex = resolutionIndex
				resolutionIndex += 1
		else:
			if _resolutionList[currentResolution] == resolution: selectedResolutionIndex = resolutionIndex
			resolutionIndex += 1
	
	if selectedResolutionIndex > -1:
		_resolutionComboBox.select(selectedResolutionIndex)
	if resolution == Vector2i.ZERO:
		_resolutionComboBox.select(0)

func _on_button_pressed() -> void:
	changeToMainMenu.emit()

func _input(event: InputEvent) -> void:
	## Pressing Esc to toggle pause
	if event.is_action_pressed("ui_cancel"):
		changeToMainMenu.emit()

## Changes the game resolution when the ComboBox changes its selection
func _on_resolution_combo_box_item_selected(index: int) -> void:
	_changeResolution(index)

func _changeResolution(index: int) -> void:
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
	var windowMode: Constants.WindowMode = Constants.WindowMode.get(key)
	_currentWindowMode = windowMode
	ConfigurationService.setWindowMode(windowMode)
	
	_configureResolutionComboBox(windowMode)
	if windowMode != Constants.WindowMode.FULLSCREEN: _changeResolution(index)
	
	# Saving to GameManager
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	playerConfig.windowMode = windowMode
	GameManager.setConfiguration(playerConfig)

func _on_v_sync_checkbox_toggled(toggled_on: bool) -> void:
	ConfigurationService.setVSync(toggled_on)
	
	# Saving to GameManager
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	playerConfig.vsyncOn = toggled_on
	GameManager.setConfiguration(playerConfig)

func _on_typing_mode_checkbox_toggled(toggled_on: bool) -> void:
	# Saving to GameManager
	## Configuration object got from GameManager
	var playerConfig: Configuration = GameManager.getConfiguration()
	playerConfig.enableEquationTyping = toggled_on
	GameManager.setConfiguration(playerConfig)
