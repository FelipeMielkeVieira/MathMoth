extends Resource
class_name Configuration

## Enum value indicating the windowMode (FULLSCREEN, WINDOWED, BORDERLESS)
@export var windowMode: Constants.WindowMode = Constants.WindowMode.FULLSCREEN
## Vector2i value indicating the window resolution, by default being the monitor's window size
@export var resolution: Vector2i = Vector2i.ZERO
## Boolean value defining if the VSync config is checked
@export var vsyncOn: bool = true

## Boolean value defining if the current player is using the Type function instead of painting (on Level)
@export var enableEquationTyping: bool = false
