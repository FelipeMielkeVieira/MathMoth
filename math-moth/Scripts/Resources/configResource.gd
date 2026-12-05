extends Resource
class_name Configuration

## Enum value indicating the windowMode (FULLSCREEN, WINDOWED, BORDERLESS)
@export var windowMode: Constants.WindowMode = Constants.WindowMode.FULLSCREEN
## Vector2i value indicating the window resolution, by default being the monitor's window size
@export var resolution: Vector2i = Vector2i.ZERO
## Boolean value defining if the VSync config is checked
@export var vsyncOn: bool = true

## Linear volume levels from 0.0 (silent) to 1.0 (full).
@export_range(0.0, 1.0) var masterVolume: float = 0.25
@export_range(0.0, 1.0) var musicVolume: float = 1.0
@export_range(0.0, 1.0) var soundEffectsVolume: float = 0.65

## Boolean value defining if the current player is using the Type function instead of painting (on Level)
@export var enableEquationTyping: bool = false
