extends Node2D

const LIT_FRAMES: Array[Texture2D] = [
	preload("res://Assets/Sprites/UI/Lamp/lampada1.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada2.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada3.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada4.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada5.png")
]
const POWER_OFF_FRAMES: Array[Texture2D] = [
	preload("res://Assets/Sprites/UI/Lamp/lampada9.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada6.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada10.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada7.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada9.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada8.png"),
	preload("res://Assets/Sprites/UI/Lamp/lampada11.png")
]

@onready var _animatedSprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var frames := SpriteFrames.new()
	frames.add_animation("light_on")
	frames.set_animation_speed("light_on", 1.25)
	frames.set_animation_loop("light_on", true)
	for texture: Texture2D in LIT_FRAMES:
		frames.add_frame("light_on", texture)

	frames.add_animation("power_off")
	frames.set_animation_speed("power_off", 10.0)
	frames.set_animation_loop("power_off", false)
	for index in range(POWER_OFF_FRAMES.size()):
		var frameDuration: float = 3.0 if index == POWER_OFF_FRAMES.size() - 1 else 1.0
		frames.add_frame("power_off", POWER_OFF_FRAMES[index], frameDuration)

	_animatedSprite.sprite_frames = frames
	_animatedSprite.play("light_on")
