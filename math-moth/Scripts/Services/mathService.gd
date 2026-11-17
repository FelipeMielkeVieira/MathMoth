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
	var endNumVal: int = int(raw.get("endNumber", raw.get("numFim", 10)))
	var maxAnsVal: int = int(raw.get("maxAnswer", raw.get("maxResult", raw.get("limiteResposta", endNumVal))))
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
		"numsExcluir": [],
		"operadores": [],
		"chanceUsarOperadores": int(raw.get("chanceUseOperators", raw.get("operatorChance", raw.get("chanceUsarOperadores", 0))))
	}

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

## Returns a random Math equation for the given content and difficulty levels
func returnRandomQuestion(content: int, difficulty: Array = [], levelNumber: int = -1) -> Equation:
	var targetLevel := levelNumber if levelNumber > 0 else _currentLevelNumber
	var matchedConfig: Dictionary = _findBestConfig(content, difficulty, targetLevel)

	if matchedConfig.is_empty():
		push_warning("MathService: No config found for content %d, difficulties %s. Using default." % [content, str(difficulty)])
		matchedConfig = _createDefaultConfig(content, difficulty)

	var maxLimit: int = matchedConfig.get("maxAnswer", matchedConfig.get("numFim", 50))

	## Generate equation with duplicate prevention retry
	var equation: Equation = null
	for attempt in range(5):
		equation = _generateEquationForContent(matchedConfig)
		if equation != null and equation.answer >= 0 and equation.answer <= maxLimit:
			if not _recentQuestionTexts.has(equation.text):
				break

	if equation == null or equation.answer < 0 or equation.answer > maxLimit:
		equation = _getFallbackEquation(content, matchedConfig.get("dificuldade", 1), maxLimit)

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
	var numComeco: int = maxi(1, config.get("numComeco", 1))
	var numFim: int = config.get("numFim", 20)
	var maxAnswer: int = config.get("maxAnswer", numFim)
	var effectiveMax: int = mini(numFim, maxAnswer)
	if effectiveMax < numComeco:
		effectiveMax = maxAnswer

	var numsExcluir: Array = config.get("numsExcluir", [])
	var operadores: Array = config.get("operadores", ["+", "-"])
	var chanceUsarOperadores: int = config.get("chanceUsarOperadores", 0)
	var dificuldade: int = config.get("dificuldade", 1)

	var useOperator: bool = (not operadores.is_empty()) and (randi_range(1, 100) <= chanceUsarOperadores)

	if not useOperator:
		var answer := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)
		return Equation.new(_toRoman(answer), answer, 1, dificuldade)

	var op: String = str(operadores.pick_random())
	if op == "+":
		var minAns := maxi(2, numComeco)
		var answer := _pickRandomNumber(minAns, effectiveMax, numsExcluir)
		var a := randi_range(1, answer - 1)
		var b := answer - a
		var text := "%s + %s" % [_toRoman(a), _toRoman(b)]
		return Equation.new(text, answer, 1, dificuldade)
	else:
		var answer := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)
		var maxB := maxi(1, mini(10, int(effectiveMax * 0.3)))
		var b := randi_range(1, maxB)
		var a := answer + b
		var text := "%s - %s" % [_toRoman(a), _toRoman(b)]
		return Equation.new(text, answer, 1, dificuldade)

# ==============================================================================
# 2. MULTIPLICAÇÃO E DIVISÃO (CONTEÚDO 2)
# ==============================================================================

func _generateMultDivQuestion(config: Dictionary) -> Equation:
	var numComeco: int = maxi(1, config.get("numComeco", 1))
	var numFim: int = config.get("numFim", 20)
	var maxAnswer: int = config.get("maxAnswer", numFim)
	var effectiveMax: int = mini(numFim, maxAnswer)
	if effectiveMax < numComeco:
		effectiveMax = maxAnswer

	var numsExcluir: Array = config.get("numsExcluir", [])
	var operadores: Array = config.get("operadores", ["*", "/"])
	var dificuldade: int = config.get("dificuldade", 1)

	if operadores.is_empty():
		operadores = ["*", "/"]

	var op: String = str(operadores.pick_random())

	# GERAÇÃO DE MULTIPLICAÇÃO (A × B = ans): Estritamente 1 operador e 2 números (A >= 2, B >= 2)
	if op == "*":
		for _attempt in range(30):
			var ans := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)
			var factors := _findFactorPair(ans)
			if factors[0] >= 2 and factors[1] >= 2:
				return Equation.new("%d × %d" % [factors[0], factors[1]], ans, 2, dificuldade)

		# Sorteio direto de fatores para evitar falhas com números primos
		var maxFactorA := maxi(3, int(sqrt(effectiveMax)) + 2)
		for _attempt in range(30):
			var a := randi_range(2, maxFactorA)
			var maxB := maxi(2, floori(float(effectiveMax) / float(a)))
			var minB := maxi(2, int(ceil(float(numComeco) / float(a))))
			if minB <= maxB:
				var factorB := randi_range(minB, maxB)
				var ans := a * factorB
				if ans >= numComeco and ans <= effectiveMax and not numsExcluir.has(ans):
					return Equation.new("%d × %d" % [a, factorB], ans, 2, dificuldade)

		# Fallback seguro para divisão se só houver primos
		if operadores.has("/"):
			var ans := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)
			var div := randi_range(2, 6)
			return Equation.new("%d ÷ %d" % [ans * div, div], ans, 2, dificuldade)
		else:
			var a := 2
			var fallbackFactorB := maxi(2, floori(float(numComeco) / 2.0))
			var ans := a * fallbackFactorB
			return Equation.new("%d × %d" % [a, fallbackFactorB], ans, 2, dificuldade)

	# GERAÇÃO DE DIVISÃO (A ÷ B = ans): Estritamente 1 operador e 2 números (B >= 2)
	else:
		var ans := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)
		var minDiv := 2
		var maxDiv := 6
		if dificuldade == 2:
			maxDiv = 9
		elif dificuldade == 3:
			maxDiv = 12
		elif dificuldade >= 4:
			maxDiv = 15

		var divisor := randi_range(minDiv, maxDiv)
		var dividend := ans * divisor
		return Equation.new("%d ÷ %d" % [dividend, divisor], ans, 2, dificuldade)

func _getDivisors(val: int) -> Array[int]:
	var res: Array[int] = []
	for d in range(2, mini(12, val + 1)):
		if val % d == 0:
			res.append(d)
	return res

func _findFactorPair(n: int) -> Array[int]:
	var pairs: Array = []
	for i in range(2, int(sqrt(n)) + 1):
		if n % i == 0:
			pairs.append([i, floori(float(n) / float(i))])
	if pairs.is_empty():
		return [n, 1]
	var chosen: Array = pairs.pick_random()
	return [int(chosen[0]), int(chosen[1])]

# ==============================================================================
# 3. PORCENTAGEM (CONTEÚDO 3)
# ==============================================================================

func _generatePercentageQuestion(config: Dictionary) -> Equation:
	var numComeco: int = maxi(1, config.get("numComeco", 1))
	var numFim: int = config.get("numFim", 30)
	var maxAnswer: int = config.get("maxAnswer", numFim)
	var effectiveMax: int = mini(numFim, maxAnswer)
	if effectiveMax < numComeco:
		effectiveMax = maxAnswer

	var numsExcluir: Array = config.get("numsExcluir", [])
	var dificuldade: int = config.get("dificuldade", 1)

	var percentPool: Array[int]
	match dificuldade:
		1:
			percentPool = [10, 20, 50, 100]
		2:
			percentPool = [10, 20, 25, 30, 40, 50, 75, 100]
		3:
			percentPool = [5, 15, 25, 35, 45, 50, 60, 75, 80]
		_:
			percentPool = [5, 12, 15, 16, 25, 35, 45, 60, 70, 75, 80, 90]

	for _i in range(35):
		var p: int = percentPool.pick_random()
		var g := _gcd(p, 100)
		var step := floori(100.0 / float(g))

		# V must be a multiple of step so (P * V) % 100 == 0
		var minK := 1
		var maxK := maxi(2, floori(float(effectiveMax * 100) / float(p * step)))
		var k := randi_range(minK, maxK)
		var v := k * step
		var ans := floori(float(p * v) / 100.0)

		if ans >= numComeco and ans <= effectiveMax and not numsExcluir.has(ans):
			var text := "%d%% de %d" % [p, v]
			return Equation.new(text, ans, 3, dificuldade)

	# Safe fallback
	var safeAns := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)
	var safeV := safeAns * 2
	return Equation.new("50%% de %d" % safeV, safeAns, 3, dificuldade)

func _gcd(a: int, b: int) -> int:
	while b != 0:
		var temp := b
		b = a % b
		a = temp
	return a

# ==============================================================================
# 4. POTENCIAÇÃO E RAIZ QUADRADA (CONTEÚDO 4)
# ==============================================================================

func _generatePowerRootQuestion(config: Dictionary) -> Equation:
	var numComeco: int = maxi(1, config.get("numComeco", 1))
	var numFim: int = config.get("numFim", 30)
	var maxAnswer: int = config.get("maxAnswer", numFim)
	var effectiveMax: int = mini(numFim, maxAnswer)
	if effectiveMax < numComeco:
		effectiveMax = maxAnswer

	var numsExcluir: Array = config.get("numsExcluir", [])
	var operadores: Array = config.get("operadores", ["^"])
	var dificuldade: int = config.get("dificuldade", 1)

	var canUseSqrt: bool = operadores.has("sqrt()") and (dificuldade >= 2)
	var chosenOp: String = "sqrt()" if (canUseSqrt and randf() < 0.5) else "^"

	if chosenOp == "sqrt()":
		for _i in range(30):
			var maxRoot := mini(effectiveMax, 30)
			var root := _pickRandomNumber(maxi(1, numComeco), maxRoot, numsExcluir)
			var square := root * root
			if root >= numComeco and root <= effectiveMax and not numsExcluir.has(root):
				return Equation.new("sqrt(%d)" % square, root, 4, dificuldade)

	# Exponentiation (^)
	for _i in range(35):
		var base: int
		var expVal: int
		if dificuldade <= 1:
			base = randi_range(2, mini(6, int(sqrt(effectiveMax)) + 1))
			expVal = 2 if base >= 4 else randi_range(2, 3)
		elif dificuldade == 2:
			base = randi_range(2, mini(8, int(sqrt(effectiveMax)) + 1))
			expVal = 2 if base >= 5 else randi_range(2, 3)
		else:
			base = randi_range(2, mini(10, int(sqrt(effectiveMax)) + 1))
			expVal = randi_range(2, 4) if base <= 3 else 2

		var ans: int = int(pow(base, expVal))
		if ans >= numComeco and ans <= effectiveMax and not numsExcluir.has(ans):
			return Equation.new("%d^%d" % [base, expVal], ans, 4, dificuldade)

	# Safe fallback
	var safeBase := 2
	var safeExp := 2 if 4 <= effectiveMax else 1
	var safeAns := int(pow(safeBase, safeExp))
	return Equation.new("%d^%d" % [safeBase, safeExp], safeAns, 4, dificuldade)

# ==============================================================================
# 5. FUNÇÃO DE 1º GRAU (CONTEÚDO 5)
# ==============================================================================

func _generateLinearFunctionQuestion(config: Dictionary) -> Equation:
	var numComeco: int = maxi(1, config.get("numComeco", 1))
	var numFim: int = config.get("numFim", 15)
	var maxAnswer: int = config.get("maxAnswer", numFim)
	var effectiveMax: int = mini(numFim, maxAnswer)
	if effectiveMax < numComeco:
		effectiveMax = maxAnswer

	var numsExcluir: Array = config.get("numsExcluir", [])
	var dificuldade: int = config.get("dificuldade", 1)

	# Pick x strictly positive and <= effectiveMax
	var x := _pickRandomNumber(numComeco, effectiveMax, numsExcluir)

	# Difficulty 1: 1-step equations (x + a = c, x - a = c, ax = c)
	if dificuldade <= 1:
		var type := randi_range(1, 3)
		if type == 1:
			var a := randi_range(1, 9)
			var additionResult := x + a
			return Equation.new("x + %d = %d" % [a, additionResult], x, 5, dificuldade)
		elif type == 2 and x > 1:
			var a := randi_range(1, x - 1)
			var subtractionResult := x - a
			return Equation.new("x - %d = %d" % [a, subtractionResult], x, 5, dificuldade)
		else:
			var a := randi_range(2, 5)
			var multiplicationResult := a * x
			return Equation.new("%dx = %d" % [a, multiplicationResult], x, 5, dificuldade)

	# Difficulty 2: 2-step equations (ax + b = c, ax - b = c)
	if dificuldade == 2:
		var a := randi_range(2, 4)
		var maxB := maxi(1, a * x - 1)
		var termB := randi_range(1, mini(10, maxB))
		if randf() < 0.5:
			var additionResult := a * x + termB
			return Equation.new("%dx + %d = %d" % [a, termB, additionResult], x, 5, dificuldade)
		else:
			var subtractionResult := a * x - termB
			if subtractionResult > 0:
				return Equation.new("%dx - %d = %d" % [a, termB, subtractionResult], x, 5, dificuldade)
			else:
				var positiveResult := a * x + termB
				return Equation.new("%dx + %d = %d" % [a, termB, positiveResult], x, 5, dificuldade)

	# Difficulty 3: Larger coefficients and terms
	if dificuldade == 3:
		var a := randi_range(3, 8)
		if randf() < 0.4:
			# b + ax = c
			var leadingTerm := randi_range(2, 15)
			var leadingEquationResult := leadingTerm + a * x
			return Equation.new("%d + %dx = %d" % [leadingTerm, a, leadingEquationResult], x, 5, dificuldade)
		elif randf() < 0.7 and a * x > 2:
			# ax - b = c where b < a*x so c > 0
			var subtrahend := randi_range(1, a * x - 1)
			var subtractionEquationResult := a * x - subtrahend
			return Equation.new("%dx - %d = %d" % [a, subtrahend, subtractionEquationResult], x, 5, dificuldade)
		var constantTerm := randi_range(2, 15)
		var additionEquationResult := a * x + constantTerm
		return Equation.new("%dx + %d = %d" % [a, constantTerm, additionEquationResult], x, 5, dificuldade)

	# Difficulty 4+: Both sides or parentheses (ax + b = cx + d, a(x + b) = c)
	if randf() < 0.5:
		var cCoeff := randi_range(1, 3)
		var diffA := randi_range(1, 3)
		var aCoeff := cCoeff + diffA
		var bConst := randi_range(1, 10)
		var dConst := bConst + diffA * x
		return Equation.new("%dx + %d = %dx + %d" % [aCoeff, bConst, cCoeff, dConst], x, 5, dificuldade)

	var aP := randi_range(2, 4)
	var bP := randi_range(1, 6)
	var cTotal := aP * (x + bP)
	return Equation.new("%d(x + %d) = %d" % [aP, bP, cTotal], x, 5, dificuldade)

# ==============================================================================
# HELPERS & FALLBACKS
# ==============================================================================

func _pickRandomNumber(numComeco: int, numFim: int, numsExcluir: Array) -> int:
	var safeStart := maxi(1, numComeco)
	var safeEnd := maxi(safeStart, numFim)
	var pool: Array[int] = []
	for n in range(safeStart, safeEnd + 1):
		if not numsExcluir.has(n):
			pool.append(n)
	if pool.is_empty():
		return randi_range(safeStart, safeEnd)
	return pool.pick_random()

func _getFallbackEquation(content: int, difficulty: int, maxLimit: int = 50) -> Equation:
	match content:
		1:
			var ans := mini(10, maxLimit)
			return Equation.new(_toRoman(ans), ans, 1, difficulty)
		2:
			var ans := mini(6, maxLimit)
			return Equation.new("%d × 1" % ans, ans, 2, difficulty)
		3:
			var ans := mini(10, maxLimit)
			return Equation.new("50%% de %d" % (ans * 2), ans, 3, difficulty)
		4:
			var ans := 8 if maxLimit >= 8 else 4
			return Equation.new("2^3", ans, 4, difficulty)
		5:
			var ans := mini(4, maxLimit)
			return Equation.new("x + 1 = %d" % (ans + 1), ans, 5, difficulty)
		_:
			var ans := mini(4, maxLimit)
			return Equation.new("x = %d" % ans, ans, content, difficulty)
