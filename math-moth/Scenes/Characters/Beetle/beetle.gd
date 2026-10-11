extends Enemy

var _health: int = 2

func _ready() -> void:
	speed = 15.0
	super._ready()

## The Beetle needs two damages to be destroyed
func destroy() -> void:
	_health -= 1
	if _health > 0: 
		_play_hit_shake()
		replaceEquation()
	else: queue_free()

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
