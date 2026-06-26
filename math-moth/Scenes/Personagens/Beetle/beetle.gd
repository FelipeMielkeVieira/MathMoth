extends CharacterBody2D

var speed: float = 0.1
@onready var questionLabel: Label = $QuestionLabel

func _ready() -> void:
	var contents: Array[int] = []
	if GameManager.questions01: contents.append(1)
	if GameManager.questions02: contents.append(2)
	var content: int = randi_range(0, len(contents) - 1)
	
	var question: String = MathService.returnRandomQuestion(contents[content])
	questionLabel.text = question


func _physics_process(_delta: float) -> void:
	get_parent().set_progress(get_parent().get_progress() + speed)
	
	if get_parent().get_progress_ratio() == 1:
		queue_free()
