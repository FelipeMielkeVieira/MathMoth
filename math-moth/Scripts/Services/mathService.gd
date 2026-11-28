extends Node

## MathService handles question generation for each package and level
## using JSON configuration files located in res://Data/Levels/

const LEVELS_DATA_DIR: String = "res://Data/Levels/"

## All level configurations loaded from JSON packages
var _configs: Array[Dictionary] = []

## Current active level and package numbers (set by level scene)
var _currentLevelNumber: int = 1
var _currentPackageNumber: int = 1

## Recent questions history to prevent immediate consecutive duplicates
var _recentQuestionTexts: Array[String] = []
const MAX_RECENT_QUESTIONS: int = 10

## Roman numerals symbol table
const ROMAN_SYMBOLS: Array[Dictionary] = [
	{"val": 1000, "sym": "M"},
	{"val": 900, "sym": "CM"},
	{"val": 500, "sym": "D"},
	{"val": 400, "sym": "CD"},
	{"val": 100, "sym": "C"},
	{"val": 90, "sym": "XC"},
	{"val": 50, "sym": "L"},
	{"val": 40, "sym": "XL"},
	{"val": 10, "sym": "X"},
	{"val": 9, "sym": "IX"},
	{"val": 5, "sym": "V"},
	{"val": 4, "sym": "IV"},
	{"val": 1, "sym": "I"}
]

func _init() -> void:
	loadAllPackageConfigs()

## Loads all package_*.json files in res://Data/Levels/
func loadAllPackageConfigs() -> void:
	_configs.clear()
	var dir := DirAccess.open(LEVELS_DATA_DIR)
	if dir:
		dir.list_dir_begin()
		var fileName := dir.get_next()
		while fileName != "":
			if not dir.current_is_dir() and fileName.ends_with(".json"):
				_loadPackageFile(LEVELS_DATA_DIR + fileName)
			fileName = dir.get_next()
		dir.list_dir_end()
	else:
		push_warning("MathService: Could not open directory %s" % LEVELS_DATA_DIR)

	## Fallback: if no configs loaded, attempt loading package 1 to 5 directly
	if _configs.is_empty():
		for p in range(1, 6):
			var directPath := "%spackage_%02d.json" % [LEVELS_DATA_DIR, p]
			if FileAccess.file_exists(directPath):
				_loadPackageFile(directPath)

## Parses a single package JSON file and populates _configs
func _loadPackageFile(filePath: String) -> void:
	var file := FileAccess.open(filePath, FileAccess.READ)
	if not file:
		push_warning("MathService: Failed to open %s" % filePath)
		return

	var jsonText := file.get_as_text()
	var json := JSON.new()
	var parseError := json.parse(jsonText)
	if parseError != OK:
		push_warning("MathService: Error parsing JSON in %s: line %d: %s" % [filePath, json.get_error_line(), json.get_error_message()])
		return

	var data = json.data
	if data is Dictionary:
		var packageNum: int = int(data.get("packageNumber", 1))
		var defaultContent: int = int(data.get("content", data.get("conteudo", packageNum)))
		if data.has("levels") and data["levels"] is Array:
			for item in data["levels"]:
				if item is Dictionary:
					_registerLevelConfig(item, packageNum, defaultContent)
		else:
			_registerLevelConfig(data, packageNum, defaultContent)
	elif data is Array:
		for item in data:
			if item is Dictionary:
				var pkg: int = int(item.get("packageNumber", 1))
				var defaultContent: int = int(item.get("content", item.get("conteudo", pkg)))
				_registerLevelConfig(item, pkg, defaultContent)

func _registerLevelConfig(raw: Dictionary, defaultPackage: int, defaultContent: int) -> void:
	var stageVal: int = int(raw.get("stage", raw.get("fase", 1)))
	# startNumber/endNumber bound equation operands; maxNumber (or legacy maxAnswer) bounds results.
	var endNumVal: int = int(raw.get("endNumber", raw.get("numFim", 10)))
	var maxAnsVal: int = int(raw.get(
		"maxNumber",
		raw.get("maxAnswer", raw.get("maxResult", raw.get("limiteResposta", endNumVal)))
	))
	if maxAnsVal <= 0:
		maxAnsVal = endNumVal

	var cfg: Dictionary = {
		"packageNumber": int(raw.get("packageNumber", defaultPackage)),
		"conteudo": int(raw.get("content", raw.get("conteudo", defaultContent))),
		"dificuldade": int(raw.get("difficulty", raw.get("dificuldade", 1))),
		"fase": stageVal,
		"levelNumber": int(raw.get("levelNumber", stageVal)),
		"numComeco": maxi(1, int(raw.get("startNumber", raw.get("numComeco", 1)))),
		"numFim": endNumVal,
		"maxAnswer": maxAnsVal,
		"percentages": [],
		"multiplicationMaxOperand": int(raw.get("multiplicationMaxOperand", endNumVal)),
		"divisionMaxDividend": int(raw.get("divisionMaxDividend", endNumVal)),
		"divisionMaxDivisor": int(raw.get("divisionMaxDivisor", endNumVal)),
		"numsExcluir": [],
		"operadores": [],
		"chainedOperationChance": clampi(int(raw.get("chainedOperationChance", 0)), 0, 100),
		"chanceUsarOperadores": int(raw.get("chanceUseOperators", raw.get("operatorChance", raw.get("chanceUsarOperadores", 0))))
	}

	var percentagesArray = raw.get("percentages", raw.get("porcentagens", []))
	if percentagesArray is Array:
		for percentage in percentagesArray:
			cfg["percentages"].append(int(percentage))

	var excludedArray = raw.get("excludedNumbers", raw.get("numsExcluir", []))
	if excludedArray is Array:
		for n in excludedArray:
			cfg["numsExcluir"].append(int(n))

	var opsArray = raw.get("operators", raw.get("operadores", []))
	if opsArray is Array:
		for op in opsArray:
			cfg["operadores"].append(str(op))

	_configs.append(cfg)

## Sets the currently active level and package
func setCurrentLevel(levelNumber: int, packageNumber: int = -1) -> void:
	_currentLevelNumber = levelNumber
	if packageNumber > 0:
		_currentPackageNumber = packageNumber

## Checks if questions can be generated for the given content and difficulty
func hasQuestion(content: int, difficulty: Array = []) -> bool:
	for cfg in _configs:
		if cfg["conteudo"] != content:
			continue
		if difficulty.is_empty() or (cfg["dificuldade"] in difficulty):
			return true
	return false

## Checks if questions can be generated for the given content and difficulty in the active level
func hasQuestionForCurrentLevel(content: int, difficulty: Array = []) -> bool:
	for cfg in _configs:
		if cfg["conteudo"] != content:
			continue
		if cfg["packageNumber"] != _currentPackageNumber:
			continue
		if not difficulty.is_empty() and cfg["dificuldade"] not in difficulty:
			continue
		if cfg["levelNumber"] == _currentLevelNumber or cfg["fase"] == _currentLevelNumber:
			return true
	return false

## Returns a random Math equation for the given content and difficulty levels
func returnRandomQuestion(content: int, difficulty: Array = [], levelNumber: int = -1, requiredOperator: String = "") -> Equation:
	var targetLevel := levelNumber if levelNumber > 0 else _currentLevelNumber
	var matchedConfig: Dictionary = _findBestConfig(content, difficulty, targetLevel)

	if matchedConfig.is_empty():
		push_warning("MathService: No config found for content %d, difficulties %s. Using default." % [content, str(difficulty)])
		matchedConfig = _createDefaultConfig(content, difficulty)

	if not requiredOperator.is_empty():
		if content != 2 or requiredOperator != "/" or not matchedConfig.get("operadores", []).has(requiredOperator):
			push_error("MathService: Operator '%s' is not configured for content %d, level %d." % [requiredOperator, content, targetLevel])
			return null
		matchedConfig = matchedConfig.duplicate()
		matchedConfig["operadores"] = [requiredOperator]
		matchedConfig["chainedOperationChance"] = 0
		matchedConfig["_requiredDivision"] = true

	var maxLimit: int = matchedConfig.get("maxAnswer", matchedConfig.get("numFim", 50))

	## Generate equation with duplicate prevention retry
	var equation: Equation = null
	for attempt in range(5):
		equation = _generateEquationForContent(matchedConfig)
		if equation != null and equation.answer >= 0 and equation.answer <= maxLimit:
			if not _recentQuestionTexts.has(equation.text):
				break

	if equation == null or equation.answer < 0 or equation.answer > maxLimit:
		push_error(
			"MathService: Could not generate a valid equation for content %d, level %d, within max answer %d."
			% [content, targetLevel, maxLimit]
		)
		return null

	_recordRecentQuestion(equation.text)
	return equation

func _recordRecentQuestion(qText: String) -> void:
	_recentQuestionTexts.append(qText)
	if _recentQuestionTexts.size() > MAX_RECENT_QUESTIONS:
		_recentQuestionTexts.pop_front()

## Finds the best matching configuration for the request
func _findBestConfig(content: int, difficulty: Array, targetLevel: int) -> Dictionary:
	var candidatesLevelDiff: Array[Dictionary] = []
	var candidatesLevelOnly: Array[Dictionary] = []
	var candidatesDiffOnly: Array[Dictionary] = []
	var candidatesContentOnly: Array[Dictionary] = []

	for cfg in _configs:
		if cfg["conteudo"] != content:
			continue

		var matchesDiff: bool = difficulty.is_empty() or (cfg["dificuldade"] in difficulty)
		var matchesLevel: bool = (cfg["levelNumber"] == targetLevel) or (cfg["fase"] == targetLevel)

		if matchesLevel and matchesDiff:
			candidatesLevelDiff.append(cfg)
		elif matchesLevel:
			candidatesLevelOnly.append(cfg)
		elif matchesDiff:
			candidatesDiffOnly.append(cfg)
		else:
			candidatesContentOnly.append(cfg)

	if not candidatesLevelDiff.is_empty():
		return candidatesLevelDiff.pick_random()
	if not candidatesLevelOnly.is_empty():
		return candidatesLevelOnly.pick_random()
	if not candidatesDiffOnly.is_empty():
		return candidatesDiffOnly.pick_random()
	if not candidatesContentOnly.is_empty():
		return candidatesContentOnly.pick_random()

	return {}

func _createDefaultConfig(content: int, difficulty: Array) -> Dictionary:
	var diff: int = 1 if difficulty.is_empty() else int(difficulty[0])
	return {
		"conteudo": content,
		"dificuldade": diff,
		"numComeco": 1,
		"numFim": 20,
		"maxAnswer": 50,
		"numsExcluir": [],
		"operadores": ["+", "-"],
		"chanceUsarOperadores": 20
	}

## Dispatches generation to the specific content algorithm
func _generateEquationForContent(config: Dictionary) -> Equation:
	var content: int = config.get("conteudo", 1)
	match content:
		1:
			return _generateRomanQuestion(config)
		2:
			return _generateMultDivQuestion(config)
		3:
			return _generatePercentageQuestion(config)
		4:
			return _generatePowerRootQuestion(config)
		5:
			return _generateLinearFunctionQuestion(config)
		_:
			return _generateMultDivQuestion(config)

# ==============================================================================
# 1. ROMAN NUMERALS (CONTEÚDO 1)
# ==============================================================================

func _toRoman(n: int) -> String:
	if n <= 0:
		return "I"
	var remaining := n
	var result := ""
	for item in ROMAN_SYMBOLS:
		while remaining >= item["val"]:
			result += item["sym"]
			remaining -= item["val"]
	return result

func _generateRomanQuestion(config: Dictionary) -> Equation:
	var minOperand: int = maxi(1, config.get("numComeco", 1))
	var maxOperand: int = config.get("numFim", 20)
	if minOperand > maxOperand:
		return null
	var maxAnswer: int = maxi(1, config.get("maxAnswer", maxOperand))
	var numsExcluir: Array = config.get("numsExcluir", [])
	var operadores: Array = config.get("operadores", ["+", "-"])
	var chanceUsarOperadores: int = config.get("chanceUsarOperadores", 0)
	var dificuldade: int = config.get("dificuldade", 1)

	var useOperator: bool = (not operadores.is_empty()) and (randi_range(1, 100) <= chanceUsarOperadores)

	if not useOperator:
		var standaloneMax: int = mini(maxOperand, maxAnswer)
		if standaloneMax < minOperand:
			return null
		var answer := _pickRandomNumber(minOperand, standaloneMax, numsExcluir)
		return Equation.new(_toRoman(answer), answer, 1, dificuldade)

	for _attempt in range(60):
		var op: String = str(operadores.pick_random())
		if op not in ["+", "-"]:
			continue

		var a: int = randi_range(minOperand, maxOperand)
		var b: int = randi_range(minOperand, maxOperand)
		var answer: int = a + b if op == "+" else a - b
		if answer < 1 or answer > maxAnswer or numsExcluir.has(answer):
			continue

		var text: String = "%s %s %s" % [
			_toRoman(a),
			op,
			_toRoman(b)
		]
		return Equation.new(text, answer, 1, dificuldade)

	return null

# ==============================================================================
# 2. MULTIPLICAÇÃO E DIVISÃO (CONTEÚDO 2)
# ==============================================================================

func _generateMultDivQuestion(config: Dictionary) -> Equation:
	var minOperand: int = maxi(2, config.get("numComeco", 1))
	var maxOperand: int = config.get("numFim", 20)
	if minOperand > maxOperand:
		return null
	var multiplicationMaxOperand: int = mini(
		maxOperand,
		int(config.get("multiplicationMaxOperand", maxOperand))
	)
	var divisionMaxDividend: int = int(config.get("divisionMaxDividend", maxOperand))
	var divisionMaxDivisor: int = int(config.get("divisionMaxDivisor", maxOperand))
	var maxAnswer: int = maxi(1, config.get("maxAnswer", maxOperand))
	var numsExcluir: Array = config.get("numsExcluir", [])
	var operadores: Array = config.get("operadores", ["*", "/"])
	var dificuldade: int = config.get("dificuldade", 1)

	if operadores.is_empty():
		operadores = ["*", "/"]

	if config.get("_requiredDivision", false):
		var validDivisions: Array[Vector2i] = []
		for divisor in range(minOperand, divisionMaxDivisor + 1):
			for quotient in range(1, mini(maxAnswer, floori(float(divisionMaxDividend) / divisor)) + 1):
				var dividend: int = divisor * quotient
				if dividend >= minOperand and not numsExcluir.has(quotient):
					validDivisions.append(Vector2i(dividend, divisor))
		if validDivisions.is_empty():
			return null
		var division: Vector2i = validDivisions.pick_random()
		return Equation.new(
			"%d ÷ %d" % [division.x, division.y],
			floori(float(division.x) / division.y),
			2,
			dificuldade
		)

	var chainedOperationChance: int = config.get("chainedOperationChance", 0)
	if chainedOperationChance > 0 and randi_range(1, 100) <= chainedOperationChance:
		var chainedEquation: Equation = _generateChainedMultDivQuestion(
			operadores,
			minOperand,
			maxAnswer,
			numsExcluir,
			dificuldade,
			multiplicationMaxOperand,
			divisionMaxDividend,
			divisionMaxDivisor
		)
		if chainedEquation != null:
			return chainedEquation

	for _attempt in range(100):
		var op: String = str(operadores.pick_random())
		var firstOperandMax: int
		var secondOperandMax: int
		if op == "*":
			firstOperandMax = multiplicationMaxOperand
			secondOperandMax = multiplicationMaxOperand
		elif op == "/":
			firstOperandMax = divisionMaxDividend
			secondOperandMax = divisionMaxDivisor
		else:
			continue
		if firstOperandMax < minOperand or secondOperandMax < minOperand:
			continue

		var firstOperand: int = randi_range(minOperand, firstOperandMax)
		var secondOperand: int = randi_range(minOperand, secondOperandMax)
		var answer: int
		var symbol: String

		if op == "*":
			answer = firstOperand * secondOperand
			symbol = "×"
		elif op == "/":
			if firstOperand % secondOperand != 0:
				continue
			answer = floori(float(firstOperand) / float(secondOperand))
			symbol = "÷"
		else:
			continue

		if answer < 1 or answer > maxAnswer or numsExcluir.has(answer):
			continue
		return Equation.new(
			"%d %s %d" % [firstOperand, symbol, secondOperand],
			answer,
			2,
			dificuldade
		)

	return null

func _generateChainedMultDivQuestion(
	operadores: Array,
	minOperand: int,
	maxAnswer: int,
	numsExcluir: Array,
	dificuldade: int,
	multiplicationMaxOperand: int,
	divisionMaxDividend: int,
	divisionMaxDivisor: int
) -> Equation:
	var validOperators: Array[String] = []
	for operator in operadores:
		var operatorText: String = str(operator)
		if operatorText in ["*", "/"]:
			validOperators.append(operatorText)

	if validOperators.is_empty():
		return null

	if (
		multiplicationMaxOperand < minOperand
		or divisionMaxDividend < minOperand
		or divisionMaxDivisor < minOperand
	):
		return null

	for _attempt in range(60):
		var answer: int = randi_range(1, maxAnswer)
		var firstOperator: String = validOperators.pick_random()
		var secondOperator: String = validOperators.pick_random()
		var secondNumberMax: int = (
			multiplicationMaxOperand if firstOperator == "*" else divisionMaxDivisor
		)
		var thirdNumberMax: int = (
			multiplicationMaxOperand if secondOperator == "*" else divisionMaxDivisor
		)
		var secondNumber: int = randi_range(minOperand, secondNumberMax)
		var thirdNumber: int = randi_range(minOperand, thirdNumberMax)
		var intermediate: int

		if secondOperator == "*":
			if answer % thirdNumber != 0:
				continue
			intermediate = floori(float(answer) / float(thirdNumber))
		else:
			intermediate = answer * thirdNumber

		var firstNumber: int
		if firstOperator == "*":
			if intermediate % secondNumber != 0:
				continue
			firstNumber = floori(float(intermediate) / float(secondNumber))
		else:
			firstNumber = intermediate * secondNumber

		var intermediateMax: int = (
			multiplicationMaxOperand
			if secondOperator == "*"
			else divisionMaxDividend
		)
		if intermediate < minOperand or intermediate > intermediateMax:
			continue

		var firstNumberMax: int = (
			multiplicationMaxOperand if firstOperator == "*" else divisionMaxDividend
		)
		if (
			firstNumber < minOperand
			or firstNumber > firstNumberMax
			or numsExcluir.has(answer)
		):
			continue

		var firstSymbol: String = "×" if firstOperator == "*" else "÷"
		var secondSymbol: String = "×" if secondOperator == "*" else "÷"
		var equationText: String = "%d %s %d %s %d" % [
			firstNumber,
			firstSymbol,
			secondNumber,
			secondSymbol,
			thirdNumber
		]
		return Equation.new(equationText, answer, 2, dificuldade)

	return null

# ==============================================================================
# 3. PORCENTAGEM (CONTEÚDO 3)
# ==============================================================================

func _generatePercentageQuestion(config: Dictionary) -> Equation:
	var minOperand: int = maxi(1, config.get("numComeco", 1))
	var maxOperand: int = config.get("numFim", 30)
	if minOperand > maxOperand:
		return null
	var maxAnswer: int = maxi(1, config.get("maxAnswer", maxOperand))
	var numsExcluir: Array = config.get("numsExcluir", [])
	var dificuldade: int = config.get("dificuldade", 1)

	var percentPool: Array[int] = []
	for percentage in config.get("percentages", []):
		var parsedPercentage: int = int(percentage)
		if parsedPercentage > 0 and not percentPool.has(parsedPercentage):
			percentPool.append(parsedPercentage)

	if percentPool.is_empty():
		match dificuldade:
			1:
				percentPool = [10, 20, 50, 100]
			2:
				percentPool = [10, 20, 25, 30, 40, 50, 75, 100]
			3:
				percentPool = [5, 15, 25, 35, 45, 50, 60, 75, 80]
			_:
				percentPool = [5, 12, 15, 16, 25, 35, 45, 60, 70, 75, 80, 90]

	var validOperandsByPercentage: Dictionary = {}
	for percentage in percentPool:
		var validOperands: Array[int] = []
		for value in range(minOperand, maxOperand + 1):
			if numsExcluir.has(value) or (percentage * value) % 100 != 0:
				continue
			var possibleAnswer: int = floori(float(percentage * value) / 100.0)
			if possibleAnswer >= 1 and possibleAnswer <= maxAnswer and not numsExcluir.has(possibleAnswer):
				validOperands.append(value)
		if not validOperands.is_empty():
			validOperandsByPercentage[percentage] = validOperands
	if validOperandsByPercentage.is_empty():
		return null

	var percentage: int = validOperandsByPercentage.keys().pick_random()
	var value: int = validOperandsByPercentage[percentage].pick_random()
	var answer: int = floori(float(percentage * value) / 100.0)
	return Equation.new("%d%% de %d" % [percentage, value], answer, 3, dificuldade)

# ==============================================================================
# 4. POTENCIAÇÃO E RAIZ QUADRADA (CONTEÚDO 4)
# ==============================================================================

func _generatePowerRootQuestion(config: Dictionary) -> Equation:
	var minOperand: int = maxi(1, config.get("numComeco", 1))
	var maxOperand: int = config.get("numFim", 30)
	if minOperand > maxOperand:
		return null
	var maxAnswer: int = maxi(1, config.get("maxAnswer", maxOperand))
	var numsExcluir: Array = config.get("numsExcluir", [])
	var operadores: Array = config.get("operadores", ["^"])
	var dificuldade: int = config.get("dificuldade", 1)

	var canUseSqrt: bool = (
		(operadores.has("sqrt()") or operadores.has("√"))
		and dificuldade >= 2
	)
	var chosenOp: String = "√" if (canUseSqrt and randf() < 0.5) else "^"

	if chosenOp == "√":
		for _i in range(30):
			var root: int = randi_range(1, mini(maxAnswer, int(sqrt(maxOperand))))
			var square: int = root * root
			if square >= minOperand and square <= maxOperand and not numsExcluir.has(root):
				return Equation.new("√%d" % square, root, 4, dificuldade)

	var baseLimit: int = 6 if dificuldade <= 1 else (8 if dificuldade == 2 else 10)
	var exponentLimit: int = 3 if dificuldade <= 2 else 4
	var minBase: int = maxi(2, minOperand)
	var minExponent: int = maxi(2, minOperand)
	var maxBase: int = mini(maxOperand, baseLimit)
	var maxExponent: int = mini(maxOperand, exponentLimit)

	if minBase > maxBase or minExponent > maxExponent:
		return null

	for _i in range(100):
		var base: int = randi_range(minBase, maxBase)
		var exponent: int = randi_range(minExponent, maxExponent)
		var answer: int = int(pow(base, exponent))
		if answer <= maxAnswer and not numsExcluir.has(answer):
			return Equation.new("%d^%d" % [base, exponent], answer, 4, dificuldade)

	if canUseSqrt and chosenOp != "√":
		for _i in range(30):
			var root: int = randi_range(1, mini(maxAnswer, int(sqrt(maxOperand))))
			var square: int = root * root
			if square >= minOperand and square <= maxOperand and not numsExcluir.has(root):
				return Equation.new("√%d" % square, root, 4, dificuldade)

	return null

# ==============================================================================
# 5. FUNÇÃO DE 1º GRAU (CONTEÚDO 5)
# ==============================================================================

func _generateLinearFunctionQuestion(config: Dictionary) -> Equation:
	var minOperand: int = maxi(1, config.get("numComeco", 1))
	var maxOperand: int = config.get("numFim", 15)
	if minOperand > maxOperand:
		return null
	var maxAnswer: int = maxi(1, config.get("maxAnswer", maxOperand))
	var numsExcluir: Array = config.get("numsExcluir", [])
	var dificuldade: int = config.get("dificuldade", 1)

	var constantLimit: int = 9 if dificuldade <= 1 else (10 if dificuldade == 2 or dificuldade >= 4 else 15)
	var maxConstant: int = maxi(minOperand, mini(maxOperand, constantLimit))
	for _attempt in range(100):
		var x: int = _pickRandomNumber(1, maxAnswer, numsExcluir)
		var firstOperand: int = randi_range(minOperand, maxConstant)

		if dificuldade <= 1:
			var operationType: int = randi_range(1, 3)
			if operationType == 1:
				var result: int = x + firstOperand
				if result <= maxAnswer:
					return Equation.new("x + %d = %d" % [firstOperand, result], x, 5, dificuldade)
			elif operationType == 2:
				var result: int = x - firstOperand
				if result > 0 and result <= maxAnswer:
					return Equation.new("x - %d = %d" % [firstOperand, result], x, 5, dificuldade)
			else:
				var coefficientMin: int = maxi(2, minOperand)
				var coefficientMax: int = mini(5, maxOperand)
				if coefficientMin <= coefficientMax:
					var coefficient: int = randi_range(coefficientMin, coefficientMax)
					var result: int = coefficient * x
					if result <= maxAnswer:
						return Equation.new("%dx = %d" % [coefficient, result], x, 5, dificuldade)
			continue

		if dificuldade == 2:
			var coefficientMin: int = maxi(2, minOperand)
			var coefficientMax: int = mini(4, maxOperand)
			if coefficientMin > coefficientMax:
				continue
			var coefficient: int = randi_range(coefficientMin, coefficientMax)
			var result: int = coefficient * x
			if randf() < 0.5:
				result += firstOperand
				if result <= maxAnswer:
					return Equation.new(
						"%dx + %d = %d" % [coefficient, firstOperand, result],
						x,
						5,
						dificuldade
					)
			else:
				result -= firstOperand
				if result > 0 and result <= maxAnswer:
					return Equation.new(
						"%dx - %d = %d" % [coefficient, firstOperand, result],
						x,
						5,
						dificuldade
					)
			continue

		if dificuldade == 3:
			var coefficientMin: int = maxi(3, minOperand)
			var coefficientMax: int = mini(8, maxOperand)
			if coefficientMin > coefficientMax:
				continue
			var coefficient: int = randi_range(coefficientMin, coefficientMax)
			var result: int = coefficient * x
			if randf() < 0.5:
				result += firstOperand
				if result <= maxAnswer:
					return Equation.new(
						"%d + %dx = %d" % [firstOperand, coefficient, result],
						x,
						5,
						dificuldade
					)
			else:
				result -= firstOperand
				if result > 0 and result <= maxAnswer:
					return Equation.new(
						"%dx - %d = %d" % [coefficient, firstOperand, result],
						x,
						5,
						dificuldade
					)
			continue

		if randf() < 0.5 and maxOperand > minOperand:
			var difference: int = randi_range(1, maxOperand - minOperand)
			var rightCoefficientMax: int = mini(3, maxOperand - difference)
			var rightCoefficientMin: int = maxi(1, minOperand)
			if rightCoefficientMin > rightCoefficientMax:
				continue
			var rightCoefficient: int = randi_range(rightCoefficientMin, rightCoefficientMax)
			var leftCoefficient: int = rightCoefficient + difference
			var leftConstant: int = firstOperand
			var rightConstant: int = leftConstant + difference * x
			var result: int = leftCoefficient * x + leftConstant
			if rightConstant <= maxOperand and result <= maxAnswer:
				return Equation.new(
					"%dx + %d = %dx + %d"
					% [leftCoefficient, leftConstant, rightCoefficient, rightConstant],
					x,
					5,
					dificuldade
				)
		else:
			var coefficientMin: int = maxi(2, minOperand)
			var coefficientMax: int = mini(4, maxOperand)
			if coefficientMin > coefficientMax:
				continue
			var coefficient: int = randi_range(coefficientMin, coefficientMax)
			var parentheticalMax: int = maxi(minOperand, mini(maxOperand, 6))
			var parentheticalOperand: int = randi_range(minOperand, parentheticalMax)
			var result: int = coefficient * (x + parentheticalOperand)
			if result <= maxAnswer:
				return Equation.new(
					"%d(x + %d) = %d" % [coefficient, parentheticalOperand, result],
					x,
					5,
					dificuldade
				)

	return null

# ==============================================================================
# HELPERS & FALLBACKS
# ==============================================================================

func _pickRandomNumber(numComeco: int, numFim: int, numsExcluir: Array) -> int:
	var safeStart := maxi(1, numComeco)
	var safeEnd := maxi(safeStart, numFim)
	if numsExcluir.is_empty():
		return randi_range(safeStart, safeEnd)
	var pool: Array[int] = []
	for n in range(safeStart, safeEnd + 1):
		if not numsExcluir.has(n):
			pool.append(n)
	if pool.is_empty():
		return randi_range(safeStart, safeEnd)
	return pool.pick_random()
