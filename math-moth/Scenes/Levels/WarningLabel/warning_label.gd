extends Control

@onready var label: Label = $Label

var _text: String = ""
var _disappearTime: float = 0.0
var _textColor: Color = Color.WHITE

func setup(text: String, disappearTime: float = 0.0, textColor: Color = Color.WHITE) -> void:
	_text = text
	_disappearTime = disappearTime
	_textColor = textColor

func _ready() -> void:
	label.text = _text
	label.add_theme_color_override("font_color", _textColor)
	
	## Disappears after the configured delay
	if _disappearTime > 0:
		get_tree().create_timer(_disappearTime, false).timeout.connect(disappear)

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
