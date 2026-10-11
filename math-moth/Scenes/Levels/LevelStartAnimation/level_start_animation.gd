extends Node2D
class_name LevelStartAnimation

@onready var numberLabel: Label = $Overlay/Control/NumberLabel

func play(duration: float) -> void:
	await get_tree().process_frame
	numberLabel.pivot_offset = numberLabel.size / 2.0

	var numberDuration: float = duration / 3.0
	for number in ["3", "2", "1"]:
		await _playNumber(number, numberDuration)

	queue_free()

func _playNumber(number: String, duration: float) -> void:
	numberLabel.text = number
	numberLabel.scale = Vector2.ONE * 0.35
	numberLabel.modulate.a = 0.0

	var popDuration: float = duration * 0.35
	var settleDuration: float = duration * 0.12
	var holdDuration: float = duration * 0.38
	var fadeDuration: float = duration * 0.15

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(
		numberLabel,
		"scale",
		Vector2.ONE * 1.2,
		popDuration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(
		numberLabel,
		"modulate:a",
		1.0,
		popDuration
	)

	tween.set_parallel(false)
	tween.tween_property(
		numberLabel,
		"scale",
		Vector2.ONE,
		settleDuration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(holdDuration)
	tween.tween_property(
		numberLabel,
		"modulate:a",
		0.0,
		fadeDuration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await tween.finished
