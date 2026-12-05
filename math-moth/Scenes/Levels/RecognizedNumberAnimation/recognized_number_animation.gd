extends Node2D

@onready var numberLabel: Label = $NumberLabel
@export var _number: String
## Success = 1, Fail = 2
@export var _animationIndex: int = 1

@export var displayDuration: float = 1.0
@export var animationDuration: float = 0.35
@export var fadeOutDuration: float = 0.3

@export var initialScale: float = 0.3
@export var overshootScale: float = 1.15
@export var finalScale: float = 1.0

@onready var cpuParticles: CPUParticles2D = $CPUParticles2D

func setup(number: String, animationIndex: int) -> void:
	_number = number
	_animationIndex = animationIndex

func _ready() -> void:
	cpuParticles.emitting = _animationIndex == 1
	numberLabel.text = _number
	
	await get_tree().process_frame
	numberLabel.pivot_offset = numberLabel.size / 2.0
	
	if _animationIndex == 1: _playSuccessAnimation()
	else: _playFailedAnimation()

func _playSuccessAnimation() -> void:
	numberLabel.modulate.a = 0.0
	numberLabel.scale = Vector2.ONE * initialScale
	
	var tween := create_tween()
	
	# Aparece e cresce
	tween.set_parallel(true)
	
	tween.tween_property(
		numberLabel,
		"modulate:a",
		1.0,
		animationDuration
	)
	
	tween.tween_property(
		numberLabel,
		"scale",
		Vector2.ONE * overshootScale,
		animationDuration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	tween.set_parallel(false)
	
	# Volta do overshoot para o tamanho normal
	tween.tween_property(
		numberLabel,
		"scale",
		Vector2.ONE * finalScale,
		0.15
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if _number == "67":
		for angle in [-0.12, 0.12, -0.08, 0.0]:
			tween.tween_property(numberLabel, "rotation", angle, 0.1).set_trans(Tween.TRANS_SINE)
	
	# Mantém o número na tela
	tween.tween_interval(displayDuration)
	
	# Desaparece
	tween.tween_property(
		numberLabel,
		"modulate:a",
		0.0,
		fadeOutDuration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	await tween.finished
	await cpuParticles.finished
	
	_destroy()

func _playFailedAnimation() -> void:
	var originalPosition: Vector2 = numberLabel.position
	numberLabel.modulate = Color(1.0, 0.2, 0.2, 1.0)
	var tween := create_tween()
	var shakeDistance: float = 8.0
	var shakeDuration: float = 0.055

	for direction in [-1.0, 1.0, -1.0, 1.0, 0.0]:
		tween.tween_property(
			numberLabel,
			"position:x",
			originalPosition.x + shakeDistance * direction,
			shakeDuration
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	displayDuration = 0.4
	tween.tween_interval(displayDuration)
	
	fadeOutDuration = 0.2
	tween.tween_property(
		numberLabel,
		"modulate:a",
		0.0,
		fadeOutDuration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await tween.finished
	_destroy()

func _destroy() -> void:
	queue_free()
