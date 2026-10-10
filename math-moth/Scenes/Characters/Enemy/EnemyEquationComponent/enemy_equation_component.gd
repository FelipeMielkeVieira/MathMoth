extends Control

@export var _contentLevel: int = 1
@export var _contentPossibleDifficulties: Array = []
var _equationState: Dictionary = {}

@onready var equationLabel: Label = $EquationLabel

var equation: Equation

func setup(contentLevel: int, contentPossibleDifficulties, equationState: Dictionary = {}) -> void:
	_contentLevel = contentLevel
	_contentPossibleDifficulties = contentPossibleDifficulties
	_equationState = equationState

func _ready() -> void:
	if _equationState.is_empty():
		## Gets a random question in the current content
		equation = MathService.returnRandomQuestion(_contentLevel, _contentPossibleDifficulties)
	else:
		## Restores an existing Equation (when returning to a saved Level instance)
		equation = Equation.new(
			_equationState["text"],
			_equationState["answer"],
			_equationState["contentLevel"],
			_equationState["difficultyLevel"]
		)
	equationLabel.text = equation.text
