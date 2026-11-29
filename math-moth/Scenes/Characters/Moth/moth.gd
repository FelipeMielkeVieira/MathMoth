extends CharacterBody2D

signal takeDamage
signal damageAttributed(source: Enemy)

@onready var sprite: AnimatedSprite2D = $Sprite2D
@export var idleHorizontalDrift: float = 2.0
@export var idleVerticalDrift: float = 2.0
@export var idleDriftSpeed: float = 2.0

var _idleTime: float = 0.0
var _spriteOffsetAnchor: Vector2

func _ready() -> void:
	_spriteOffsetAnchor = sprite.offset

func _process(delta: float) -> void:
	## Plays an offset "animation" to move the Moth sideways during the flight
	_idleTime += delta
	sprite.offset = _spriteOffsetAnchor + Vector2(
		sin(_idleTime * idleDriftSpeed) * idleHorizontalDrift,
		sin(_idleTime * idleDriftSpeed * 1.4 + PI / 2.0) * idleVerticalDrift
	)

## Moth has taken damage from an Enemy
func takeDamageFunction(source: Enemy = null) -> void:
	if is_instance_valid(source):
		source._hasAttackedMoth = true
	_play_hit_shake()
	## TakeDamage is emitted externally to update the Health component in the Level
	damageAttributed.emit(source)
	takeDamage.emit()

## Plays a damage animation when the moth is hit
func _play_hit_shake(duration: float = 0.2, strength: float = 8.0) -> void:
	var tween = create_tween()
	
	var shake_count = 5
	var time_per_shake = duration / shake_count
	
	for i in range(shake_count):
		var random_offset = Vector2(
			randf_range(-strength, strength),
			randf_range(-strength, strength)
		)
		
		tween.tween_property(sprite, "position", sprite.position + random_offset, time_per_shake)
	
	tween.tween_property(sprite, "position", sprite.position, time_per_shake)
