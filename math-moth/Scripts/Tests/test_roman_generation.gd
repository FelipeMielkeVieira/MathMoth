extends SceneTree

func _init() -> void:
	var mathService = load("res://Scripts/Services/mathService.gd").new()
	var levelsSeen: Array[int] = []
	for config in mathService._configs:
		if config["conteudo"] != 1:
			continue
		if config["chanceUsarOperadores"] != 0:
			push_error("Roman numeral configurations must not enable arithmetic.")
			quit(1)
			return
		if not levelsSeen.has(config["levelNumber"]):
			levelsSeen.append(config["levelNumber"])
		mathService.setCurrentLevel(config["levelNumber"], 1)
		for sample in range(100):
			var equation: Equation = mathService.returnRandomQuestion(1, [config["dificuldade"]])
			if (
				not _isSingleRomanQuestion(equation)
				or (config["levelNumber"] <= 4 and equation.text.length() > 7)
				or equation.answer < config["numComeco"]
				or equation.answer > mini(config["numFim"], config["maxAnswer"])
				or equation.answer in config["numsExcluir"]
			):
				push_error("Invalid Roman numeral question for level %d." % config["levelNumber"])
				quit(1)
				return
	if levelsSeen.size() != 5:
		push_error("Expected Roman numeral configurations for all five package 1 levels.")
		quit(1)
		return

	var boundaryConfig := {
		"numComeco": 189,
		"numFim": 189,
		"maxAnswer": 189,
		"numsExcluir": [],
		"dificuldade": 1
	}
	var boundary: Equation = mathService._generateRomanQuestion(boundaryConfig, 4)
	if boundary == null or boundary.text != "CLXXXIX" or boundary.text.length() != 7:
		push_error("A seven-character Roman numeral must be allowed in level 4.")
		quit(1)
		return
	boundaryConfig["numComeco"] = 188
	boundaryConfig["numFim"] = 188
	if mathService._generateRomanQuestion(boundaryConfig, 4) != null:
		push_error("An eight-character or longer Roman numeral must not be generated in level 4.")
		quit(1)
		return
	for unrestrictedLevel in [5, 25]:
		var longEquation: Equation = mathService._generateRomanQuestion(boundaryConfig, unrestrictedLevel)
		if longEquation == null or longEquation.text.length() <= 7 or longEquation.answer != 188:
			push_error("Level %d must not impose the Roman numeral length limit." % unrestrictedLevel)
			quit(1)
			return
	boundaryConfig["numFim"] = 189
	boundaryConfig["numsExcluir"] = [189]
	if mathService._generateRomanQuestion(boundaryConfig, 4) != null:
		push_error("The length limit must not bypass configured exclusions.")
		quit(1)
		return

	var explicitLevelConfig := {
		"packageNumber": 1,
		"conteudo": 1,
		"dificuldade": 99,
		"fase": 4,
		"levelNumber": 4,
		"numComeco": 87,
		"numFim": 88,
		"maxAnswer": 88,
		"numsExcluir": []
	}
	mathService._configs.append(explicitLevelConfig)
	mathService.setCurrentLevel(5, 1)
	for sample in range(50):
		var equation: Equation = mathService.returnRandomQuestion(1, [99], 4)
		if equation == null or equation.answer != 87:
			push_error("Explicit level 4 requests must enforce the length limit.")
			quit(1)
			return

	var unrestrictedConfig: Dictionary = explicitLevelConfig.duplicate()
	unrestrictedConfig["dificuldade"] = 98
	unrestrictedConfig["fase"] = 5
	unrestrictedConfig["levelNumber"] = 5
	unrestrictedConfig["numComeco"] = 188
	unrestrictedConfig["numFim"] = 188
	unrestrictedConfig["maxAnswer"] = 188
	mathService._configs.append(unrestrictedConfig)
	for unrestrictedLevel in [5, 25]:
		var equation: Equation = mathService.returnRandomQuestion(1, [98], unrestrictedLevel)
		if equation == null or equation.answer != 188 or equation.text.length() <= 7:
			push_error("Level %d must generate longer Roman numerals when configured." % unrestrictedLevel)
			quit(1)
			return

	mathService.setCurrentLevel(25, 5)
	for difficulty in [1, 2, 3, 4]:
		for sample in range(50):
			if not _isSingleRomanQuestion(mathService.returnRandomQuestion(1, [difficulty], 25)):
				push_error("Invalid Roman numeral question in the final level.")
				quit(1)
				return

	var operatorConfig: Dictionary = mathService._createDefaultConfig(1, [1])
	operatorConfig["chanceUsarOperadores"] = 100
	for sample in range(50):
		if not _isSingleRomanQuestion(mathService._generateRomanQuestion(operatorConfig)):
			push_error("Roman numeral generation must not use configured operators.")
			quit(1)
			return
	mathService.free()
	print("Roman numeral generation tests passed.")
	quit(0)

func _isSingleRomanQuestion(equation: Equation) -> bool:
	if equation == null or equation.text.is_empty():
		return false
	var values := {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000}
	var total: int = 0
	var previous: int = 0
	for index in range(equation.text.length() - 1, -1, -1):
		var symbol: String = equation.text.substr(index, 1)
		if not values.has(symbol):
			return false
		var value: int = values[symbol]
		total += -value if value < previous else value
		previous = value
	return total == equation.answer
