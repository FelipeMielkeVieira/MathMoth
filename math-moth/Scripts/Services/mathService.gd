extends Node

var _questionBank: Array[Equation] = []

## Used to initialize the class when the game loads
## Creates all equations and saves them in the questionBank
func _init() -> void:
	## --- 1. Roman numerals ---
	## Very Easy
	_questionBank.append(Equation.new("I", 1, 1, 1))
	_questionBank.append(Equation.new("II", 2, 1, 1))
	_questionBank.append(Equation.new("III", 3, 1, 1))
	_questionBank.append(Equation.new("V", 5, 1, 1))
	_questionBank.append(Equation.new("X", 10, 1, 1))
	_questionBank.append(Equation.new("XX", 20, 1, 1))
	_questionBank.append(Equation.new("XXX", 30, 1, 1))

	## Easy
	_questionBank.append(Equation.new("IV", 4, 1, 2))
	_questionBank.append(Equation.new("VI", 6, 1, 2))
	_questionBank.append(Equation.new("VII", 7, 1, 2))
	_questionBank.append(Equation.new("VIII", 8, 1, 2))
	_questionBank.append(Equation.new("IX", 9, 1, 2))
	_questionBank.append(Equation.new("XI", 11, 1, 2))
	_questionBank.append(Equation.new("XII", 12, 1, 2))
	_questionBank.append(Equation.new("XIII", 13, 1, 2))
	_questionBank.append(Equation.new("XV", 15, 1, 2))
	_questionBank.append(Equation.new("XXI", 21, 1, 2))
	_questionBank.append(Equation.new("XXII", 22, 1, 2))
	_questionBank.append(Equation.new("XXIII", 23, 1, 2))
	_questionBank.append(Equation.new("XXV", 25, 1, 2))
	_questionBank.append(Equation.new("XXXI", 31, 1, 2))
	_questionBank.append(Equation.new("XXXII", 32, 1, 2))
	_questionBank.append(Equation.new("XXXIII", 33, 1, 2))
	_questionBank.append(Equation.new("XXXV", 35, 1, 2))

	## Medium
	_questionBank.append(Equation.new("L", 50, 1, 3))
	_questionBank.append(Equation.new("XIV", 14, 1, 3))
	_questionBank.append(Equation.new("XVI", 16, 1, 3))
	_questionBank.append(Equation.new("XVII", 17, 1, 3))
	_questionBank.append(Equation.new("XVIII", 18, 1, 3))
	_questionBank.append(Equation.new("XIX", 19, 1, 3))
	_questionBank.append(Equation.new("XXIV", 24, 1, 3))
	_questionBank.append(Equation.new("XXVI", 26, 1, 3))
	_questionBank.append(Equation.new("XXVII", 27, 1, 3))
	_questionBank.append(Equation.new("XXVIII", 28, 1, 3))
	_questionBank.append(Equation.new("XXIX", 29, 1, 3))
	_questionBank.append(Equation.new("XXXIV", 34, 1, 3))
	_questionBank.append(Equation.new("XXXVI", 36, 1, 3))
	_questionBank.append(Equation.new("XXXVII", 37, 1, 3))
	_questionBank.append(Equation.new("XXXVIII", 38, 1, 3))
	_questionBank.append(Equation.new("XXXIX", 39, 1, 3))
	_questionBank.append(Equation.new("XL", 40, 1, 3))
	_questionBank.append(Equation.new("LX", 60, 1, 3))
	_questionBank.append(Equation.new("LXX", 70, 1, 3))
	_questionBank.append(Equation.new("LXXX", 80, 1, 3))

	## Hard
	_questionBank.append(Equation.new("C", 100, 1, 4))
	_questionBank.append(Equation.new("D", 500, 1, 4))
	_questionBank.append(Equation.new("M", 1000, 1, 4))
	_questionBank.append(Equation.new("XCIX", 99, 1, 4))
	_questionBank.append(Equation.new("LXXXIII", 83, 1, 4))
	_questionBank.append(Equation.new("LXXVI", 76, 1, 4))
	_questionBank.append(Equation.new("XLI", 41, 1, 4))
	_questionBank.append(Equation.new("XLIX", 49, 1, 4))
	_questionBank.append(Equation.new("XCVII", 97, 1, 4))
	_questionBank.append(Equation.new("LI + XIV", 65, 1, 4))
	_questionBank.append(Equation.new("LXVIII", 68, 1, 4))
	_questionBank.append(Equation.new("LIX", 59, 1, 4))
	_questionBank.append(Equation.new("LXXV", 75, 1, 4))
	_questionBank.append(Equation.new("XLV", 45, 1, 4))
	_questionBank.append(Equation.new("XCI", 91, 1, 4))
	_questionBank.append(Equation.new("IX + V", 14, 1, 4))
	_questionBank.append(Equation.new("LVI", 56, 1, 4))
	_questionBank.append(Equation.new("LXVI", 66, 1, 4))
	_questionBank.append(Equation.new("LXXXIX", 89, 1, 4))
	_questionBank.append(Equation.new("X + XXXI", 41, 1, 4)) 
	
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
func returnRandomQuestion(content: int, difficulty: Array = []) -> Equation:
	var randomItem = _questionBank.filter(
		func(equation): 
			if len(difficulty) == 0: return equation.contentLevel == content
			else: return equation.contentLevel == content and equation.difficultyLevel in difficulty
	).pick_random()
	
	if randomItem: return randomItem
	else: return null

## Returns whether an equation exists for the given content and difficulty levels
func hasQuestion(content: int, difficulty: Array = []) -> bool:
	for equation: Equation in _questionBank:
		if equation.contentLevel != content:
			continue
		if difficulty.is_empty() or equation.difficultyLevel in difficulty:
			return true
	return false
