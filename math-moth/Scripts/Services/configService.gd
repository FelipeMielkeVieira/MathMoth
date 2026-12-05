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
	if config.windowMode == Constants.WindowMode.WINDOWED:
		config.resolution = setResolution(config.resolution)
	
	# VSync
	setVSync(config.vsyncOn)
	setAudioVolumes(config)

## Applies independent linear volume levels without changing the operating system volume.
static func setAudioVolumes(config: Configuration) -> void:
	_setBusVolume("Master", config.masterVolume)
	_setBusVolume("Music", config.musicVolume)
	_setBusVolume("SoundEffects", config.soundEffectsVolume)

static func _setBusVolume(busName: String, volume: float) -> void:
	var busIndex: int = AudioServer.get_bus_index(busName)
	if busIndex < 0:
		push_error("Audio bus '%s' is missing." % busName)
		return
	if not is_finite(volume):
		push_error("Audio volume for '%s' must be finite." % busName)
		return
	AudioServer.set_bus_volume_linear(busIndex, clampf(volume, 0.0, 1.0))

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

static func getCurrentScreenSize() -> Vector2i:
	return DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())

static func getUsableScreenRect() -> Rect2i:
	var screen: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	if usable.size.x > 0 and usable.size.y > 0:
		return usable
	var screenSize: Vector2i = DisplayServer.screen_get_size(screen)
	if screenSize.x > 0 and screenSize.y > 0:
		return Rect2i(DisplayServer.screen_get_position(screen), screenSize)
	if DisplayServer.get_name() != "headless":
		push_warning("Could not determine the screen size; using the game's design size.")
	return Rect2i(Vector2i.ZERO, Vector2i(640, 360))

static func getWindowDecorationSize() -> Vector2i:
	var size: Vector2i = DisplayServer.window_get_size_with_decorations() - DisplayServer.window_get_size()
	return Vector2i(maxi(size.x, 0), maxi(size.y, 0))

static func getAvailableWindowSize() -> Vector2i:
	var available: Vector2i = getUsableScreenRect().size - getWindowDecorationSize()
	return Vector2i(maxi(available.x, 1), maxi(available.y, 1))

static func fitWindowResolution(resolution: Vector2i, available: Vector2i) -> Vector2i:
	if available.x <= 0 or available.y <= 0:
		push_error("Cannot fit a window to an empty screen area.")
		return Vector2i.ZERO
	if resolution.x <= 0 or resolution.y <= 0:
		resolution = Vector2i(640, 360)
	var factor: float = minf(1.0, minf(
		float(available.x) / resolution.x,
		float(available.y) / resolution.y
	))
	return Vector2i(maxi(1, floori(resolution.x * factor)), maxi(1, floori(resolution.y * factor)))

static func centeredWindowPosition(usable: Rect2i, outerSize: Vector2i, decorationOffset: Vector2i) -> Vector2i:
	var halfRemaining: Vector2i = Vector2i(Vector2(usable.size - outerSize) / 2.0)
	return usable.position + halfRemaining + decorationOffset

## Resizes and centers a window within the usable area of its current screen.
static func setResolution(resolution: Vector2i) -> Vector2i:
	var usable: Rect2i = getUsableScreenRect()
	var decorationSize: Vector2i = getWindowDecorationSize()
	var available: Vector2i = Vector2i(
		maxi(usable.size.x - decorationSize.x, 1),
		maxi(usable.size.y - decorationSize.y, 1)
	)
	var fitted: Vector2i = fitWindowResolution(resolution, available)
	DisplayServer.window_set_size(fitted)
	var decorationOffset: Vector2i = (
		DisplayServer.window_get_position() - DisplayServer.window_get_position_with_decorations()
	)
	var outerSize: Vector2i = fitted + decorationSize
	var position: Vector2i = centeredWindowPosition(usable, outerSize, decorationOffset)
	DisplayServer.window_set_position(position)
	return fitted

## Enables or disables the VSync
static func setVSync(vsyncOn: bool) -> void:
	if vsyncOn: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
