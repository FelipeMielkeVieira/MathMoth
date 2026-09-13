extends Node

var _questionBank: Array[Equation] = []

## Used to initialize the class when the game loads
## Creates all equations and saves them in the questionBank
func _init() -> void:
	## Roman numerals
	_questionBank.append(Equation.new("V", 5, 1, 1))
	_questionBank.append(Equation.new("II", 2, 1, 1))
	_questionBank.append(Equation.new("IV", 4, 1, 1))
	_questionBank.append(Equation.new("X", 10, 1, 1))
	_questionBank.append(Equation.new("VI", 6, 1, 1))
	_questionBank.append(Equation.new("I", 1, 1, 1))
	_questionBank.append(Equation.new("C", 100, 1, 2))
	_questionBank.append(Equation.new("XX", 20, 1, 2))
	_questionBank.append(Equation.new("I + II", 3, 1, 2))
	_questionBank.append(Equation.new("V - I", 4, 1, 2))
	_questionBank.append(Equation.new("IX", 9, 1, 2))
	_questionBank.append(Equation.new("VIII", 8, 1, 2))
	_questionBank.append(Equation.new("XVI", 16, 1, 2))
	_questionBank.append(Equation.new("D", 500, 1, 2))
	_questionBank.append(Equation.new("CC", 200, 1, 2))
	_questionBank.append(Equation.new("XXXII", 32, 1, 3))
	_questionBank.append(Equation.new("M", 1000, 1, 3))
	
	## Square
	_questionBank.append(Equation.new("√4", 2, 2, 1))
	_questionBank.append(Equation.new("√1", 1, 2, 1))
	_questionBank.append(Equation.new("√9", 3, 2, 1))
	_questionBank.append(Equation.new("√16", 4, 2, 1))
	_questionBank.append(Equation.new("√25", 5, 2, 1))
	_questionBank.append(Equation.new("√100", 10, 2, 1))
	_questionBank.append(Equation.new("√36", 6, 2, 2))
	_questionBank.append(Equation.new("√49", 7, 2, 2))
	_questionBank.append(Equation.new("√64", 8, 2, 2))
	_questionBank.append(Equation.new("√81", 9, 2, 2))
	_questionBank.append(Equation.new("√144", 12, 2, 3))
	_questionBank.append(Equation.new("√121", 11, 2, 3))
	_questionBank.append(Equation.new("√4 + √1", 3, 2, 3))
	_questionBank.append(Equation.new("√25 - √9", 2, 2, 3))
	_questionBank.append(Equation.new("√100 * √16", 40, 2, 3))

## Returns a random Math equation inside a determined content
## The difficulty parameter can receive an array with the difficulty levels accepted
func returnRandomQuestion(content: int, difficulty: Array[int] = []) -> Equation:
	var randomItem = _questionBank.filter(
		func(equation): 
			if len(difficulty) == 0: return equation.contentLevel == content
			else: return equation.contentLevel == content and equation.difficultyLevel in difficulty
	).pick_random()
	
	if randomItem: return randomItem
	else: return null
