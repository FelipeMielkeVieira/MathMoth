## Service Class used for the player's Configuration
##
## Public method [method createDefaultConfig] creates a new Configuration Object
## Public method [method loadConfig] loads a Configuration object
extends Node
class_name ConfigurationService

## Creates the default Configuration for the player, when there is no saveFile created
static func createDefaultConfig() -> Configuration:
	## New Configuration object to be saved
	var newConfig = Configuration.new()
	
	newConfig.windowMode = Constants.WindowMode.FULLSCREEN
	newConfig.resolution = DisplayServer.screen_get_size()
	newConfig.vsyncOn = true
	newConfig.enableEquationTyping = false
	
	return newConfig

## Loads a Configuration object into the current system
static func loadConfig(config: Configuration) -> void:
	# WindowMode
	setWindowMode(config.windowMode)
	
	# Resolution
	setResolution(config.resolution)
	
	# VSync
	setVSync(config.vsyncOn)

## Sets the WindowMode of the current game, using the Enum WindowMode
## 1. Fullscreen
## 2. Windowed
static func setWindowMode(windowMode: Constants.WindowMode, resolution: Vector2i = Vector2i.ZERO) -> void:
	if windowMode == Constants.WindowMode.FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if windowMode == Constants.WindowMode.WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		if resolution != Vector2i.ZERO: setResolution(resolution)

## Loads a resolution passed as a parameter [param resolution]
static func setResolution(resolution: Vector2i) -> void:
	DisplayServer.window_set_size(resolution)

	## Screen ID of the current window
	var screen: int = DisplayServer.window_get_current_screen()
	## Vector2i indicating the size of the current screen
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)
	
	# Repositioning the window to be in the center of the screen
	## Calculated central position
	var centralPosition: Vector2i = (screen_size - resolution) / 2.0
	centralPosition.x = max(centralPosition.x, 0)
	centralPosition.y = max(centralPosition.y, 0)
	
	DisplayServer.window_set_position(centralPosition)

## Enables or disables the VSync
static func setVSync(vsyncOn: bool) -> void:
	if vsyncOn: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
