extends RefCounted
class_name Equation

## Complete text of the equation/question
@export var text: String = ""
## Integer result of the current equation
@export var answer: int = 0
## Equation content level
@export var contentLevel: int = 1
## Difficulty level inside the current content
@export var difficultyLevel: int = 1

func _init(_text: String, _answer: int, _contentLevel: int, _difficultyLevel: int):
	text = _text
	answer = _answer
	contentLevel = _contentLevel
	difficultyLevel = _difficultyLevel
