extends SceneTree

func _init() -> void:
	print("--- INICIANDO TESTES DO MATH SERVICE (maxAnswer & Não-Negativos) ---")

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

	# 4. Testar exclusão de números (numsExcluir) no Conteúdo 2
	print("\n--- Testando numsExcluir = [9, 14, 4] no Conteúdo 2 ---")
	mathService.setCurrentLevel(7, 2)
	for testCount in range(50):
		var eq: Equation = mathService.returnRandomQuestion(2, [2], 7)
		if eq.answer in [9, 14, 4]:
			push_error("ERRO: Número excluído foi sorteado como resposta! %d em %s" % [eq.answer, eq.text])
			quit(1)
			return

	print("Exclusão de números verificada com sucesso em 50 sorteios.")

	# 5. Testar Nível 3 especificamente (startNumber: 10, endNumber: 50, chanceUseOperators: 90)
	print("\n--- Testando Nível 3 (Romanos 10 a 50 com 90% operadores) ---")
	mathService.setCurrentLevel(3, 1)
	for waveDiff in [[1], [2], [3]]:
		print("  Onda com diff %s:" % str(waveDiff))
		for sample in range(3):
			var eq: Equation = mathService.returnRandomQuestion(1, waveDiff, 3)
			print("    Questão: %s = %d" % [eq.text, eq.answer])
			if eq.answer < 10 or eq.answer > 50:
				push_error("ERRO: Resposta fora da faixa 10 a 50 no Nível 3: %d" % eq.answer)
				quit(1)
				return
			if eq.answer == 49:
				push_error("ERRO: Número excluído 49 foi sorteado!")
				quit(1)
				return

	# 6. Testar Nível 10 especificamente (Multiplicação e Divisão: estritamente 1 operador e 2 números)
	print("\n--- Testando Nível 10 (Multiplicação e Divisão: estritamente 1 operador e 2 números) ---")
	mathService.setCurrentLevel(10, 2)
	for waveDiff in [[2], [3], [4]]:
		print("  Onda com diff %s:" % str(waveDiff))
		for sample in range(10):
			var eq: Equation = mathService.returnRandomQuestion(2, waveDiff, 10)
			print("    Questão: %s = %d" % [eq.text, eq.answer])
			var tokens := eq.text.split(" ")
			if tokens.size() != 3:
				push_error("ERRO: Questão não possui exatamente 2 números e 1 operador (esperado 3 tokens, obteve %d): %s" % [tokens.size(), eq.text])
				quit(1)
				return
			if not (tokens[1] in ["×", "÷"]):
				push_error("ERRO: Operador inválido em: %s" % eq.text)
				quit(1)
				return
			if tokens[1] == "×" and (tokens[0] == "1" or tokens[2] == "1"):
				push_error("ERRO: Multiplicação por 1 detectada em: %s" % eq.text)
				quit(1)
				return
			if eq.answer < 20 or eq.answer > 120:
				push_error("ERRO: Resposta fora da faixa 20 a 120 no Nível 10: %d" % eq.answer)
				quit(1)
				return

	print("\nTODOS OS TESTES (maxAnswer & Não-Negativos) PASSARAM COM SUCESSO!")
	mathService.queue_free()
	quit(0)
