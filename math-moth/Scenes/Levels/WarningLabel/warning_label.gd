extends Control

@onready var label: Label = $Label

var _text: String = ""
var _disappearTime: float = 0.0

func setup(text: String, disappearTime: float = 0.0) -> void:
	_text = text
	_disappearTime = disappearTime

func _ready() -> void:
	label.text = _text
	
	## Disappears after the configured delay
	if _disappearTime > 0:
		get_tree().create_timer(_disappearTime).timeout.connect(disappear)

## Fades out the warning before freeing its scene.
func disappear() -> void:
	var tween := create_tween()
	
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	
	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		1
	)
	
	await tween.finished
	queue_free()
