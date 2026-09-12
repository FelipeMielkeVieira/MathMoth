extends Control

@export var equationLevel: int = 1

@onready var equationLabel: Label = $EquationLabel

func _ready() -> void:
	equationLabel.text = MathService.returnRandomQuestion(equationLevel)
