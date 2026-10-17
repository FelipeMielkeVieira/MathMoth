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

	## --- 2. Multiplication and division ---
	## Very Easy: basic facts with small numbers
	_questionBank.append(Equation.new("2 × 3", 6, 2, 1))
	_questionBank.append(Equation.new("2 × 4", 8, 2, 1))
	_questionBank.append(Equation.new("2 × 6", 12, 2, 1))
	_questionBank.append(Equation.new("3 × 3", 9, 2, 1))
	_questionBank.append(Equation.new("3 × 5", 15, 2, 1))
	_questionBank.append(Equation.new("4 × 4", 16, 2, 1))
	_questionBank.append(Equation.new("4 × 7", 28, 2, 1))
	_questionBank.append(Equation.new("5 × 6", 30, 2, 1))
	_questionBank.append(Equation.new("6 × 8", 48, 2, 1))
	_questionBank.append(Equation.new("7 × 9", 63, 2, 1))
	_questionBank.append(Equation.new("12 ÷ 2", 6, 2, 1))
	_questionBank.append(Equation.new("15 ÷ 3", 5, 2, 1))
	_questionBank.append(Equation.new("24 ÷ 4", 6, 2, 1))
	_questionBank.append(Equation.new("28 ÷ 7", 4, 2, 1))
	_questionBank.append(Equation.new("32 ÷ 8", 4, 2, 1))
	_questionBank.append(Equation.new("36 ÷ 6", 6, 2, 1))
	_questionBank.append(Equation.new("45 ÷ 5", 9, 2, 1))
	_questionBank.append(Equation.new("56 ÷ 7", 8, 2, 1))
	_questionBank.append(Equation.new("63 ÷ 9", 7, 2, 1))
	_questionBank.append(Equation.new("72 ÷ 8", 9, 2, 1))

	## Easy: somewhat larger numbers and a few mixed operations
	_questionBank.append(Equation.new("12 × 3", 36, 2, 2))
	_questionBank.append(Equation.new("15 × 4", 60, 2, 2))
	_questionBank.append(Equation.new("18 × 5", 90, 2, 2))
	_questionBank.append(Equation.new("24 × 3", 72, 2, 2))
	_questionBank.append(Equation.new("32 × 2", 64, 2, 2))
	_questionBank.append(Equation.new("25 × 4", 100, 2, 2))
	_questionBank.append(Equation.new("36 ÷ 6 × 2", 12, 2, 2))
	_questionBank.append(Equation.new("48 ÷ 8 × 5", 30, 2, 2))
	_questionBank.append(Equation.new("7 × 8 ÷ 4", 14, 2, 2))
	_questionBank.append(Equation.new("9 × 6 ÷ 3", 18, 2, 2))
	_questionBank.append(Equation.new("12 × 5 ÷ 2", 30, 2, 2))
	_questionBank.append(Equation.new("40 ÷ 5 × 3", 24, 2, 2))
	_questionBank.append(Equation.new("6 × 7 ÷ 2", 21, 2, 2))
	_questionBank.append(Equation.new("8 × 9 ÷ 4", 18, 2, 2))
	_questionBank.append(Equation.new("72 ÷ 8 × 6", 54, 2, 2))
	_questionBank.append(Equation.new("5 × 12 ÷ 3", 20, 2, 2))
	_questionBank.append(Equation.new("16 × 3 ÷ 4", 12, 2, 2))
	_questionBank.append(Equation.new("84 ÷ 7 × 2", 24, 2, 2))
	_questionBank.append(Equation.new("10 × 9 ÷ 5", 18, 2, 2))
	_questionBank.append(Equation.new("56 ÷ 7 × 4", 32, 2, 2))

	## Medium: more varied combinations of familiar facts
	_questionBank.append(Equation.new("14 × 6", 84, 2, 3))
	_questionBank.append(Equation.new("45 ÷ 5 × 6", 54, 2, 3))
	_questionBank.append(Equation.new("16 × 5 ÷ 4", 20, 2, 3))
	_questionBank.append(Equation.new("7 × 12 × 2", 168, 2, 3))
	_questionBank.append(Equation.new("96 ÷ 8 × 7", 84, 2, 3))
	_questionBank.append(Equation.new("18 × 4 ÷ 6", 12, 2, 3))
	_questionBank.append(Equation.new("9 × 8 × 3", 216, 2, 3))
	_questionBank.append(Equation.new("120 ÷ 6 ÷ 4 × 3", 15, 2, 3))
	_questionBank.append(Equation.new("25 × 4 ÷ 5 × 3", 60, 2, 3))
	_questionBank.append(Equation.new("15 × 6 ÷ 3 × 4", 120, 2, 3))
	_questionBank.append(Equation.new("144 ÷ 12 × 5 ÷ 3", 20, 2, 3))
	_questionBank.append(Equation.new("8 × 7 × 5 ÷ 4", 70, 2, 3))
	_questionBank.append(Equation.new("11 × 6 ÷ 3", 22, 2, 3))
	_questionBank.append(Equation.new("84 ÷ 7 × 5 ÷ 3", 20, 2, 3))
	_questionBank.append(Equation.new("12 × 9 ÷ 6 × 5", 90, 2, 3))
	_questionBank.append(Equation.new("20 × 8 ÷ 4 × 3", 120, 2, 3))
	_questionBank.append(Equation.new("108 ÷ 9 × 8 ÷ 4", 24, 2, 3))
	_questionBank.append(Equation.new("6 × 15 ÷ 5 × 4", 72, 2, 3))
	_questionBank.append(Equation.new("13 × 4 ÷ 2 × 3", 78, 2, 3))
	_questionBank.append(Equation.new("180 ÷ 5 ÷ 6 × 4", 24, 2, 3))

	## Hard: a small step up, combining familiar facts in less obvious ways
	_questionBank.append(Equation.new("12 × 8 ÷ 4 × 3", 72, 2, 4))
	_questionBank.append(Equation.new("15 × 8 ÷ 6 × 4", 80, 2, 4))
	_questionBank.append(Equation.new("18 × 5 ÷ 3 × 4", 120, 2, 4))
	_questionBank.append(Equation.new("24 × 5 ÷ 8 × 6", 90, 2, 4))
	_questionBank.append(Equation.new("14 × 6 ÷ 7 × 5", 60, 2, 4))
	_questionBank.append(Equation.new("16 × 9 ÷ 8 × 5", 90, 2, 4))
	_questionBank.append(Equation.new("21 × 4 ÷ 6 × 5", 70, 2, 4))
	_questionBank.append(Equation.new("32 × 6 ÷ 8 × 5", 120, 2, 4))
	_questionBank.append(Equation.new("25 × 8 ÷ 10 × 6", 120, 2, 4))
	_questionBank.append(Equation.new("36 × 5 ÷ 9 × 4", 80, 2, 4))
	_questionBank.append(Equation.new("240 ÷ 8 × 3 ÷ 5", 18, 2, 4))
	_questionBank.append(Equation.new("360 ÷ 6 ÷ 5 × 4", 48, 2, 4))
	_questionBank.append(Equation.new("420 ÷ 7 × 3 ÷ 6", 30, 2, 4))
	_questionBank.append(Equation.new("560 ÷ 8 ÷ 7 × 6", 60, 2, 4))
	_questionBank.append(Equation.new("720 ÷ 9 ÷ 4 × 3", 60, 2, 4))
	_questionBank.append(Equation.new("840 ÷ 7 ÷ 5 × 2", 48, 2, 4))
	_questionBank.append(Equation.new("960 ÷ 8 ÷ 6 × 3", 60, 2, 4))
	_questionBank.append(Equation.new("630 ÷ 9 × 4 ÷ 7", 40, 2, 4))
	_questionBank.append(Equation.new("480 ÷ 6 × 5 ÷ 8", 50, 2, 4))
	_questionBank.append(Equation.new("540 ÷ 9 ÷ 3 × 4", 80, 2, 4))
	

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
