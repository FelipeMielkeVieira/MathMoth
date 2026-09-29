extends Node2D

@onready var numberLabel: Label = $NumberLabel
@export var _number: String

@export var displayDuration: float = 1.0
@export var animationDuration: float = 0.35
@export var fadeOutDuration: float = 0.3

@export var initialScale: float = 0.3
@export var overshootScale: float = 1.15
@export var finalScale: float = 1.0

@onready var cpuParticles: CPUParticles2D = $CPUParticles2D

func setup(number: String) -> void:
	_number = number

func _ready() -> void:
	cpuParticles.emitting = true
	numberLabel.text = _number
	
	await get_tree().process_frame
	numberLabel.pivot_offset = numberLabel.size / 2.0
	
	_playAnimation()

func _playAnimation() -> void:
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

func _destroy() -> void:
	queue_free()
