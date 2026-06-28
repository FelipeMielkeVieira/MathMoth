extends CharacterBody2D

var speed: float = 70
@onready var questionLabel: Label = $Node/QuestionLabel
@onready var animationPlayer: AnimationPlayer = $AnimationPlayer
@onready var sprite: Sprite2D = $Node/Sprite2D

var visibleMode: bool = true

func _ready() -> void:
	sprite.modulate.a = 0
	
	var contents: Array[int] = []
	if GameManager.questions01: contents.append(1)
	if GameManager.questions02: contents.append(2)
	var content: int = randi_range(0, len(contents) - 1)
	
	var question: String = MathService.returnRandomQuestion(contents[content])
	questionLabel.text = question
	
	animationPlayer.play("fade_in")


func _physics_process(_delta: float) -> void:
	if get_parent().get_progress_ratio() == 1:
		queue_free()

func _on_timer_timeout() -> void:
	visibleMode = !visibleMode
	
	if visibleMode:
		get_parent().set_progress(get_parent().get_progress() + speed)
		animationPlayer.play("fade_in")
	if not visibleMode:
		animationPlayer.play("fade_out")
