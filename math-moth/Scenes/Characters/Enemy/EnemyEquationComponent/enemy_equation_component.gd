extends Control

@export var _contentLevel: int = 1

@onready var equationLabel: Label = $EquationLabel

var _equation: Equation

func setup(contentLevel: int) -> void:
	_contentLevel = contentLevel

func _ready() -> void:
	_equation = MathService.returnRandomQuestion(_contentLevel)
	equationLabel.text = _equation.text
