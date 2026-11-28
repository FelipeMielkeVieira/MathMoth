extends SceneTree

func _init() -> void:
	print("--- INICIANDO TESTES DO MATH SERVICE (operandos & resultados) ---")

	var mathServiceScript = load("res://Scripts/Services/mathService.gd")
	var mathService: Node = mathServiceScript.new()

	print("Configurações carregadas: ", mathService._configs.size())
	if mathService._configs.is_empty():
		push_error("ERRO: Nenhuma configuração carregada dos JSONs!")
		quit(1)
		return

	# 1. Testar hasQuestion para todos os 5 conteúdos
	for content in range(1, 6):
		if not mathService.hasQuestion(content, [1]):
			push_error("ERRO: hasQuestion falhou para conteúdo %d" % content)
			quit(1)
			return
		print("hasQuestion(conteudo: %d, [1]) = OK" % content)

	# 1.1 Verify package 3 uses the configured percentage list
	mathService.setCurrentLevel(11, 3)
	var level11Config: Dictionary = mathService._findBestConfig(3, [1], 11)
	if level11Config.get("percentages") != [10, 20, 50, 100, 150]:
		push_error("ERRO: Lista de porcentagens do nível 11 não foi carregada.")
		quit(1)
		return
	for sample in range(100):
		var percentageEquation: Equation = mathService.returnRandomQuestion(3, [1], 11)
		var percentageText: String = percentageEquation.text.split("%")[0]
		var percentageValue: int = percentageText.to_int()
		if percentageValue not in [10, 20, 50, 100, 150]:
			push_error(
				"ERRO: Porcentagem fora da configuração no nível 11: %s"
				% percentageEquation.text
			)
			quit(1)
			return

	mathService.setCurrentLevel(12, 3)
	var level12ExcludedNumbers: Array = [32, 34, 35, 36, 38]
	for sample in range(200):
		var percentageEquation: Equation = mathService.returnRandomQuestion(3, [2], 12)
		if percentageEquation == null:
			push_error("ERRO: Equação nula retornada no nível 12 de porcentagem.")
			quit(1)
			return
		for excludedNumber in level12ExcludedNumbers:
			if (
				percentageEquation.text.ends_with(" de " + str(excludedNumber))
				or percentageEquation.answer == excludedNumber
			):
				push_error(
					"ERRO: Número excluído %d apareceu na porcentagem: %s"
					% [excludedNumber, percentageEquation.text]
				)
				quit(1)
				return

	mathService.setCurrentLevel(14, 3)
	var level14Config: Dictionary = mathService._findBestConfig(3, [4], 14)
	if (
		not level14Config.get("numsExcluir", []).has(35)
		or not level14Config.get("percentages", []).has(40)
	):
		push_error("ERRO: Configuração do nível 14 não contém 35 excluído e 40%.")
		quit(1)
		return
	for sample in range(200):
		var percentageEquation: Equation = mathService.returnRandomQuestion(3, [4], 14)
		if percentageEquation == null:
			push_error("ERRO: Equação nula retornada no nível 14 de porcentagem.")
			quit(1)
			return
		if percentageEquation.text.ends_with(" de 35"):
			push_error(
				"ERRO: Valor-base excluído 35 apareceu no nível 14: %s"
				% percentageEquation.text
			)
			quit(1)
			return

	# 2. Testar geração, limites de maxAnswer e não-negatividade em todos os 5 conteúdos
	for content in range(1, 6):
		print("\n--- Testando Conteúdo %d ---" % content)
		for diff in [1, 2, 3, 4]:
			for sample in range(15):
				var eq: Equation = mathService.returnRandomQuestion(content, [diff])
				if eq == null:
					push_error("ERRO: Equação nula retornada para conteúdo %d, diff %d" % [content, diff])
					quit(1)
					return

				# Validação Não-Negativo
				if eq.answer < 0:
					push_error("ERRO: Resposta negativa detectada (%d) para: %s" % [eq.answer, eq.text])
					quit(1)
					return
				if eq.answer == 0:
					push_error("ERRO: Resposta zero detectada (%d) para: %s" % [eq.answer, eq.text])
					quit(1)
					return

				# Validação de texto sem termos negativos inválidos
				if "+ -" in eq.text or "- -" in eq.text:
					push_error("ERRO: Sintaxe inválida de sinais no texto: %s" % eq.text)
					quit(1)
					return

				if sample == 0:
					print("  Diff %d: Exemplo: %s = %d" % [diff, eq.text, eq.answer])

	# 3. Teste estrito de maxAnswer = 50
	print("\n--- Testando limite estrito de maxAnswer = 50 ---")
	var testConfig: Dictionary = {
		"packageNumber": 99,
		"conteudo": 1,
		"dificuldade": 4,
		"fase": 1,
		"levelNumber": 99,
		"numComeco": 1,
		"numFim": 500,
		"maxAnswer": 50,
		"numsExcluir": [],
		"operadores": ["+", "-"],
		"chanceUsarOperadores": 100
	}
	mathService._configs.append(testConfig)

	for testCount in range(50):
		var eq: Equation = mathService.returnRandomQuestion(1, [4], 99)
		if eq.answer > 50:
			push_error("ERRO: maxAnswer violado! Resposta %d > 50 para: %s" % [eq.answer, eq.text])
			quit(1)
			return
		if eq.answer <= 0:
			push_error("ERRO: Resposta negativa ou zero! %d para: %s" % [eq.answer, eq.text])
			quit(1)
			return

	print("Limite maxAnswer = 50 respeitado em 50 sorteios consecutivos.")

	# 4. Verify startNumber/endNumber bound operands independently of maxNumber.
	var operandRangeConfig: Dictionary = {
		"levelNumber": 99,
		"content": 2,
		"difficulty": 1,
		"startNumber": 2,
		"endNumber": 5,
		"maxNumber": 100,
		"operators": ["*"]
	}
	mathService._registerLevelConfig(operandRangeConfig, 99, 2)
	var parsedOperandRangeConfig: Dictionary = mathService._findBestConfig(2, [1], 99)
	if parsedOperandRangeConfig.get("maxAnswer") != 100:
		push_error("ERRO: maxNumber não foi carregado como limite do resultado.")
		quit(1)
		return

	var resultAboveOperandLimitFound: bool = false
	for sample in range(100):
		var eq: Equation = mathService.returnRandomQuestion(2, [1], 99)
		var tokens := eq.text.split(" ")
		if tokens.size() != 3:
			push_error("ERRO: Equação de multiplicação inválida: %s" % eq.text)
			quit(1)
			return
		for operandIndex in [0, 2]:
			var operand: int = tokens[operandIndex].to_int()
			if operand < 2 or operand > 5:
				push_error("ERRO: Operando fora de [2, 5]: %s" % eq.text)
				quit(1)
				return
		if eq.answer > 100:
			push_error("ERRO: Resultado excedeu maxNumber: %d" % eq.answer)
			quit(1)
			return
		if eq.answer > 5:
			resultAboveOperandLimitFound = true

	if not resultAboveOperandLimitFound:
		push_error("ERRO: O resultado não ultrapassou endNumber apesar do maxNumber maior.")
		quit(1)
		return

	# 5. Testar exclusão de números (numsExcluir) no Conteúdo 2
	print("\n--- Testando numsExcluir do Nível 7 no Conteúdo 2 ---")
	mathService.setCurrentLevel(7, 2)
	for testCount in range(50):
		var eq: Equation = mathService.returnRandomQuestion(2, [2], 7)
		if eq.answer in [7, 14, 16]:
			push_error("ERRO: Número excluído foi sorteado como resposta! %d em %s" % [eq.answer, eq.text])
			quit(1)
			return

	print("Exclusão de números verificada com sucesso em 50 sorteios.")

	# 6. Testar Nível 3 e o limite máximo do resultado
	print("\n--- Testando Nível 3 (limite de resultado) ---")
	mathService.setCurrentLevel(3, 1)
	for waveDiff in [[1], [2], [3]]:
		print("  Onda com diff %s:" % str(waveDiff))
		for sample in range(3):
			var eq: Equation = mathService.returnRandomQuestion(1, waveDiff, 3)
			print("    Questão: %s = %d" % [eq.text, eq.answer])
			if eq.answer < 1 or eq.answer > 50:
				push_error("ERRO: Resposta fora do limite maxNumber no Nível 3: %d" % eq.answer)
				quit(1)
				return
			if waveDiff[0] == 3 and eq.answer < 10:
				push_error("ERRO: Operando romano ficou abaixo de startNumber no Nível 3: %d" % eq.answer)
				quit(1)
				return
			if eq.answer == 49:
				push_error("ERRO: Número excluído 49 foi sorteado!")
				quit(1)
				return

	# 7. Testar as chances configuradas de operações encadeadas nos Níveis 9 e 10
	print("\n--- Testando chances de operações encadeadas nos Níveis 9 e 10 ---")
	var level8Config: Dictionary = mathService._findBestConfig(2, [3], 8)
	var level9Config: Dictionary = mathService._findBestConfig(2, [3], 9)
	var level10Config: Dictionary = mathService._findBestConfig(2, [4], 10)
	if level9Config.get("chainedOperationChance", -1) != 20:
		push_error("ERRO: Nível 9 deveria ter 20% de chance de operações encadeadas.")
		quit(1)
		return
	if level10Config.get("chainedOperationChance", -1) != 30:
		push_error("ERRO: Nível 10, dificuldade 4, deveria ter 30% de chance de operações encadeadas.")
		quit(1)
		return
	var level10Difficulty3Config: Dictionary = mathService._findBestConfig(2, [3], 10)
	if level10Difficulty3Config.get("chainedOperationChance", -1) != 50:
		push_error("ERRO: Nível 10, dificuldade 3, deveria ter 50% de chance de operações encadeadas.")
		quit(1)
		return
	for config in [
		level8Config,
		level9Config,
		level10Config,
		level10Difficulty3Config
	]:
		if (
			config.get("multiplicationMaxOperand", -1) != 12
			or config.get("divisionMaxDividend", -1) != 100
			or config.get("divisionMaxDivisor", -1) != 12
		):
			push_error("ERRO: Limites de multiplicação/divisão incorretos nos Níveis 9 e 10.")
			quit(1)
			return

	mathService.setCurrentLevel(9, 2)
	if not mathService.hasQuestionForCurrentLevel(2, [2]):
		push_error("ERRO: Nível 9 deveria permitir a dificuldade reduzida 2 para o MinorGecko.")
		quit(1)
		return
	mathService.setCurrentLevel(10, 2)
	if mathService.hasQuestionForCurrentLevel(2, [1]):
		push_error("ERRO: Nível 10 não possui dificuldade 1 para o MinorGecko.")
		quit(1)
		return
	if not mathService.hasQuestionForCurrentLevel(2, [2]):
		push_error("ERRO: Nível 10 deveria permitir a dificuldade 2 para o fallback do MinorGecko.")
		quit(1)
		return

	var tooDifficultExample: PackedStringArray = PackedStringArray(["44", "×", "9", "÷", "6"])
	if _areMultDivOperandsInRange(tooDifficultExample, 2, 12, 100, 12):
		push_error("ERRO: A faixa permitiu a operação difícil 44 × 9 ÷ 6.")
		quit(1)
		return
	if not _areMultDivOperandsInRange(
		PackedStringArray(["100", "÷", "10"]),
		2,
		12,
		100,
		12
	):
		push_error("ERRO: A faixa de divisão não permitiu dividendos até 100.")
		quit(1)
		return
	if _isValidChainedEquation(
		Equation.new("32 ÷ 2 × 6", 96, 2, 3),
		2,
		12,
		100,
		12
	):
		push_error("ERRO: O resultado intermediário 16 excedeu o limite de multiplicação 12.")
		quit(1)
		return
	if not _isValidChainedEquation(
		Equation.new("10 × 10 ÷ 10", 10, 2, 3),
		2,
		12,
		100,
		12
	):
		push_error("ERRO: O limite de dividendo 100 não foi permitido no resultado intermediário.")
		quit(1)
		return

	print("\n--- Testando os limites de operações do Nível 8 ---")
	for waveDiff in [[1], [2], [3]]:
		for sample in range(100):
			var eq: Equation = mathService.returnRandomQuestion(2, waveDiff, 8)
			if (
				eq == null
				or not _areMultDivOperandsInRange(eq.text.split(" "), 2, 12, 100, 12)
			):
				push_error("ERRO: Operação fora dos limites no Nível 8.")
				quit(1)
				return

	var sampleCount: int = 1000
	var level9ChainedCount: int = 0
	mathService.setCurrentLevel(9, 2)
	for sample in range(sampleCount):
		var eq: Equation = mathService.returnRandomQuestion(2, [3], 9)
		var tokens := eq.text.split(" ")
		if eq.answer > 100:
			push_error("ERRO: Resposta excedeu maxNumber no Nível 9: %d" % eq.answer)
			quit(1)
			return
		if tokens.size() == 5:
			level9ChainedCount += 1
			if not _isValidChainedEquation(eq, 2, 12, 100, 12):
				push_error("ERRO: Equação encadeada inválida no Nível 9: %s" % eq.text)
				quit(1)
				return
		elif (
			tokens.size() != 3
			or not _areMultDivOperandsInRange(tokens, 2, 12, 100, 12)
		):
			push_error("ERRO: Formato de equação inválido no Nível 9: %s" % eq.text)
			quit(1)
			return

	var level9ObservedChance: float = float(level9ChainedCount) / float(sampleCount) * 100.0
	if absf(level9ObservedChance - 20.0) > 5.0:
		push_error("ERRO: Chance observada no Nível 9 fora da tolerância: %.1f%%" % level9ObservedChance)
		quit(1)
		return

	# 8. Testar Nível 10 com operações encadeadas e resultados válidos
	print("\n--- Testando Nível 10 (chances de operações encadeadas por dificuldade) ---")
	mathService.setCurrentLevel(10, 2)
	var level10ChainedCount: int = 0
	var level10SampleCount: int = 0
	for waveDiff in [[2], [3], [4]]:
		print("  Onda com diff %s:" % str(waveDiff))
		for sample in range(334):
			level10SampleCount += 1
			var eq: Equation = mathService.returnRandomQuestion(2, waveDiff, 10)
			var tokens := eq.text.split(" ")
			if tokens.size() == 5:
				level10ChainedCount += 1
				if not _isValidChainedEquation(eq, 2, 12, 100, 12):
					push_error("ERRO: Equação encadeada inválida no Nível 10: %s" % eq.text)
					quit(1)
					return
			elif (
				tokens.size() != 3
				or not (tokens[1] in ["×", "÷"])
				or not _areMultDivOperandsInRange(tokens, 2, 12, 100, 12)
			):
				push_error("ERRO: Formato de equação inválido no Nível 10: %s" % eq.text)
				quit(1)
				return

			if eq.answer < 1 or eq.answer > 120:
				push_error("ERRO: Resposta excedeu maxNumber no Nível 10: %d" % eq.answer)
				quit(1)
				return

	var level10ObservedChance: float = float(level10ChainedCount) / float(level10SampleCount) * 100.0
	if absf(level10ObservedChance - (50.0 + 30.0) / 3.0) > 5.0:
		push_error("ERRO: Chance observada no Nível 10 fora da tolerância: %.1f%%" % level10ObservedChance)
		quit(1)
		return

	print("\nTODOS OS TESTES (operandos, resultados e conteúdo) PASSARAM COM SUCESSO!")
	mathService.queue_free()
	quit(0)

func _areMultDivOperandsInRange(
	tokens: PackedStringArray,
	minOperand: int,
	multiplicationMaxOperand: int,
	divisionMaxDividend: int,
	divisionMaxDivisor: int
) -> bool:
	if tokens.size() != 3 and tokens.size() != 5:
		return false

	var firstOperator: String = tokens[1]
	var firstOperandMax: int = (
		multiplicationMaxOperand if firstOperator == "×" else divisionMaxDividend
	)
	var firstOperand: int = tokens[0].to_int()
	if firstOperator not in ["×", "÷"] or firstOperand < minOperand or firstOperand > firstOperandMax:
		return false

	for operatorIndex in range(1, tokens.size(), 2):
		var operator: String = tokens[operatorIndex]
		if operator not in ["×", "÷"]:
			return false
		var operandMax: int = (
			multiplicationMaxOperand if operator == "×" else divisionMaxDivisor
		)
		var operand: int = tokens[operatorIndex + 1].to_int()
		if operand < minOperand or operand > operandMax:
			return false
	return true

func _isValidChainedEquation(
	equation: Equation,
	minOperand: int,
	multiplicationMaxOperand: int,
	divisionMaxDividend: int,
	divisionMaxDivisor: int
) -> bool:
	var tokens := equation.text.split(" ")
	if (
		tokens.size() != 5
		or not _areMultDivOperandsInRange(
			tokens,
			minOperand,
			multiplicationMaxOperand,
			divisionMaxDividend,
			divisionMaxDivisor
		)
	):
		return false

	var calculatedAnswer: int = tokens[0].to_int()
	for operatorIndex in [1, 3]:
		var nextNumber: int = tokens[operatorIndex + 1].to_int()
		if tokens[operatorIndex] == "×":
			calculatedAnswer *= nextNumber
		elif tokens[operatorIndex] == "÷" and calculatedAnswer % nextNumber == 0:
			calculatedAnswer = floori(float(calculatedAnswer) / float(nextNumber))
		else:
			return false

		if operatorIndex == 1:
			var intermediateMax: int = (
				multiplicationMaxOperand
				if tokens[3] == "×"
				else divisionMaxDividend
			)
			if calculatedAnswer < minOperand or calculatedAnswer > intermediateMax:
				return false

	return calculatedAnswer == equation.answer
