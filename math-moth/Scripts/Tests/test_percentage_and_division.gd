extends SceneTree

var failed: bool = false

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true

func _run() -> void:
	seed(8123)
	var math = root.get_node("MathService")
	for levelNumber in range(11, 16):
		var difficulty: int = mini(levelNumber - 10, 4)
		var config: Dictionary = math._findBestConfig(3, [difficulty], levelNumber)
		for percentage in config["percentages"]:
			var singlePercentage: Dictionary = config.duplicate()
			singlePercentage["percentages"] = [percentage]
			for sample in range(20):
				var equation: Equation = math._generatePercentageQuestion(singlePercentage)
				if equation == null:
					_check(false, "Level %d cannot generate configured %d%%." % [levelNumber, percentage])
					break
				var parts: PackedStringArray = equation.text.split("% de ")
				var base: int = parts[1].to_int()
				_check(parts[0].to_int() == percentage, "Percentage changed during generation.")
				_check(base >= config["numComeco"] and base <= config["numFim"], "Percentage base is out of bounds.")
				_check(not config["numsExcluir"].has(base), "Percentage base is excluded.")
				_check((percentage * base) % 100 == 0 and equation.answer * 100 == percentage * base, "Percentage answer is incorrect.")
				_check(equation.answer > 0 and equation.answer <= config["maxAnswer"] and not config["numsExcluir"].has(equation.answer), "Percentage answer is invalid.")

	var firstConfig: Dictionary = math._findBestConfig(3, [1], 11)
	for base in [10, 20]:
		var exact: Dictionary = firstConfig.duplicate()
		exact["percentages"] = [50]
		exact["numComeco"] = base
		exact["numFim"] = base
		var equation: Equation = math._generatePercentageQuestion(exact)
		_check(equation != null and equation.text == "50%% de %d" % base and equation.answer == base / 2.0, "Level 11 must allow 50%% de %d." % base)
	var seen: Array[int] = []
	math.setCurrentLevel(11, 3)
	for sample in range(500):
		var equation: Equation = math.returnRandomQuestion(3, [1], 11)
		if equation != null:
			var percentage: int = equation.text.split("%")[0].to_int()
			if not seen.has(percentage):
				seen.append(percentage)
	for percentage in firstConfig["percentages"]:
		_check(seen.has(percentage), "Level 11 did not generate configured %d%%." % percentage)
	var impossible: Dictionary = firstConfig.duplicate()
	impossible["percentages"] = [33]
	impossible["numComeco"] = 1
	impossible["numFim"] = 2
	_check(math._generatePercentageQuestion(impossible) == null, "A percentage without an integer answer must not be generated.")

	var level: Level = root.get_node("LevelService").returnLevel(8)
	_check(level.waves.size() == 4, "Level 8 must have four waves.")
	_check(level.waves[0]["enemies"] == ["Spider"] and level.waves[0]["enemyCount"] == 2, "Level 8 must begin with two spiders.")
	for index in range(4):
		_check(level.waves[index]["order"] == index + 1, "Level 8 wave order is incorrect.")
		_check(level.waves[index].get("operator", "") == ("/" if index < 3 else ""), "Level 8 division restriction is incorrect.")

	math.setCurrentLevel(8, 2)
	for difficulty in [1, 2, 3]:
		var config: Dictionary = math._findBestConfig(2, [difficulty], 8)
		for sample in range(100):
			var equation: Equation = math.returnRandomQuestion(2, [difficulty], 8, "/")
			if equation == null:
				_check(false, "Division generation failed for difficulty %d." % difficulty)
				break
			var parts: PackedStringArray = equation.text.split(" ÷ ")
			if parts.size() != 2:
				_check(false, "The division lesson must contain one division.")
				continue
			var dividend: int = parts[0].to_int()
			var divisor: int = parts[1].to_int()
			_check(divisor >= maxi(2, config["numComeco"]) and divisor <= config["divisionMaxDivisor"], "Division divisor is out of bounds.")
			_check(dividend >= maxi(2, config["numComeco"]) and dividend <= config["divisionMaxDividend"], "Division dividend is out of bounds.")
			_check(dividend % divisor == 0 and equation.answer * divisor == dividend, "Division answer is incorrect.")
			_check(equation.answer > 0 and equation.answer <= config["maxAnswer"] and not config["numsExcluir"].has(equation.answer), "Division answer is invalid.")
	var manager = load("res://Scenes/Levels/EnemySpawnManager/EnemySpawnManager.tscn").instantiate()
	root.add_child(manager)
	manager.levelInfo = level
	for enemyName in ["Spider", "Frog"]:
		manager._enemyObjectDict[enemyName] = load(root.get_node("LevelService").returnEnemyPath(enemyName))
	var savedStates: Array[Dictionary] = []
	for index in range(4):
		manager._startWave(index + 1)
		manager.spawnTimer.stop()
		while not manager._enemiesToSpawn.is_empty():
			manager._spawnEnemy()
			var enemy = manager.enemies.get_child(manager.enemies.get_child_count() - 1)
			var equation: Equation = enemy.returnEquationObject()
			_check(equation != null, "A level 8 enemy has no equation.")
			if equation != null and index < 3:
				_check(equation.text.contains(" ÷ ") and not equation.text.contains(" × "), "A division lesson enemy has a non-division question.")
			_check(enemy._equationOperator == ("/" if index < 3 else ""), "A spawned enemy lost its wave's operator.")
			if index == 0:
				var states: Array[Dictionary] = manager.returnEnemyStates()
				_check(not states.is_empty() and states.back()["equationOperator"] == "/", "Enemy restoration state lost its operator.")
				if not states.is_empty():
					savedStates = [states.back()]
			manager.enemies.remove_child(enemy)
			enemy.queue_free()

	if not savedStates.is_empty():
		manager._existingEnemyStates = savedStates
		manager._restoreExistingEnemies()
		var restored = manager.enemies.get_child(manager.enemies.get_child_count() - 1)
		_check(restored._equationOperator == "/", "A restored enemy lost its division restriction.")
		restored.replaceEquation()
		_check(restored.returnEquationObject() != null and restored.returnEquationObject().text.contains(" ÷ "), "A restored enemy generated a non-division replacement.")
		manager.enemies.remove_child(restored)
		restored.queue_free()

	var mixedOperators: Array[String] = []
	for sample in range(300):
		var equation: Equation = math.returnRandomQuestion(2, [2], 8)
		if equation != null:
			var symbol: String = "÷" if equation.text.contains("÷") else "×"
			if not mixedOperators.has(symbol):
				mixedOperators.append(symbol)
	_check(mixedOperators.has("÷") and mixedOperators.has("×"), "Level 8's last wave must retain mixed operations.")
	manager.queue_free()
	await process_frame
	print("Percentage and division tests failed." if failed else "Percentage and division tests passed.")
	quit(1 if failed else 0)
