extends Control

signal changeToConfiguration
signal changeToLevelSelectionMenu

@onready var playButton: Button = $Panel/PlayButton

const MOTH_SCENE: PackedScene = preload("res://Scenes/Characters/Moth/Moth.tscn")
const MOTH_DELAY: float = 3.0
const MOTH_SPEED: float = 35.0
const MOTH_MARGIN: float = 30.0
var _menuMoth: AnimatedSprite2D
var _mothTarget: Vector2
var _mothVelocity: Vector2 = Vector2.ZERO
var _mothTimer: float = MOTH_DELAY
var _mothTime: float = 0.0

func _process(delta: float) -> void:
	if not is_instance_valid(_menuMoth):
		_mothTimer -= delta
		if _mothTimer <= 0.0:
			_createMenuMoth()
		return

	_mothTime += delta
	if _menuMoth.position.distance_to(_mothTarget) < 20.0:
		_chooseMothTarget()
	var desired := _menuMoth.position.direction_to(_mothTarget) * MOTH_SPEED
	desired += Vector2(sin(_mothTime * 6.0), cos(_mothTime * 4.7)) * 8.0
	_mothVelocity = _mothVelocity.move_toward(desired, 55.0 * delta)
	_menuMoth.position += _mothVelocity * delta
	if not _mothVelocity.is_zero_approx():
		_menuMoth.rotation = _mothVelocity.angle() + PI / 2.0

func _createMenuMoth() -> void:
	var moth := MOTH_SCENE.instantiate()
	var source := moth.get_node("Sprite2D") as AnimatedSprite2D
	_menuMoth = AnimatedSprite2D.new()
	_menuMoth.sprite_frames = source.sprite_frames
	moth.free()
	_menuMoth.scale = Vector2.ONE * 0.18
	$Panel.add_child(_menuMoth)
	$Panel.move_child(_menuMoth, 1)
	var screenSize: Vector2 = get_viewport_rect().size
	_menuMoth.position = Vector2(-MOTH_MARGIN, randf_range(0.2, 0.8) * screenSize.y)
	_mothTarget = Vector2(randf_range(0.25, 0.75) * screenSize.x, randf_range(0.2, 0.8) * screenSize.y)
	_menuMoth.play("default")

func _chooseMothTarget() -> void:
	var screenSize: Vector2 = get_viewport_rect().size
	_mothTarget = Vector2(
		randf_range(-MOTH_MARGIN, screenSize.x + MOTH_MARGIN),
		randf_range(-MOTH_MARGIN, screenSize.y + MOTH_MARGIN)
	)

func _on_options_button_pressed() -> void:
	changeToConfiguration.emit()

func _on_exit_game_button_pressed() -> void:
	GameManager.quitGame()

func _on_play_button_pressed() -> void:
	playButton.disabled = true
	changeToLevelSelectionMenu.emit()
