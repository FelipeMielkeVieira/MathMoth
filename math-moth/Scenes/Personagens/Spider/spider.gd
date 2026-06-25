extends CharacterBody2D

var speed: float = 0.2
@onready var questionLabel: Label = $QuestionLabel

func _ready() -> void:
	var question: String = MathService.returnRandomQuestion(1)
	questionLabel.text = question


func _physics_process(_delta: float) -> void:
	get_parent().set_progress(get_parent().get_progress() + speed)
	
	if get_parent().get_progress_ratio() == 1:
		queue_free()
