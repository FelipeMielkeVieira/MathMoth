extends Control

@export var _contentLevel: int = 1
@export var _contentPossibleDifficulties: Array = []

@onready var equationLabel: Label = $EquationLabel

var equation: Equation

func setup(contentLevel: int, contentPossibleDifficulties) -> void:
	_contentLevel = contentLevel
	_contentPossibleDifficulties = contentPossibleDifficulties

func _ready() -> void:
	print(_contentPossibleDifficulties)
	equation = MathService.returnRandomQuestion(_contentLevel, _contentPossibleDifficulties)
	equationLabel.text = equation.text
