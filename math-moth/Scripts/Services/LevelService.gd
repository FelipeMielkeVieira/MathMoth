## Service Class used to organize all levels and return its informations to the Scenes
##
## Public method [method returnLevel] returns all the information of a level, based on its number
## Public method [method returnEnemyPath] returns the complete path of an Enemy Scene based on the enemy's name
extends Node

# Array to store all levels' information
static var levels: Array[Level] = []

const PACKAGES: Array[Dictionary] = [
	{
		"number": 1,
		"name": "Números Romanos",
		"symbol": "I - V - X",
		"description": "Aprenda e pratique a numeração romana.",
		"firstLevel": 1,
		"lastLevel": 5,
		"bgOff": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-1-luz-apagada.png",
		"bgOn": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-1-luz-acesa.png"
	},
	{
		"number": 2,
		"name": "Mult. e Divisão",
		"symbol": "2 x 3 | 8 / 2",
		"description": "Pratique operações de multiplicação e divisão.",
		"firstLevel": 6,
		"lastLevel": 10,
		"bgOff": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-2-luz-apagada.png",
		"bgOn": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-2-luz-acesa.png"
	},
	{
		"number": 3,
		"name": "Porcentagem",
		"symbol": "50% = 1 / 2",
		"description": "Pratique cálculos de porcentagem.",
		"firstLevel": 11,
		"lastLevel": 15,
		"bgOff": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-3-luz-apagada.png",
		"bgOn": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-3-luz-acesa.png"
	},
	{
		"number": 4,
		"name": "Potência e Raiz",
		"symbol": "3 x 3 = 9",
		"description": "Pratique potenciação e raiz quadrada.",
		"firstLevel": 16,
		"lastLevel": 20,
		"bgOff": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-4-luz-apagada.png",
		"bgOn": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-4-luz-acesa.png"
	},
	{
		"number": 5,
		"name": "Função Afim",
		"symbol": "f(x) = ax + b",
		"description": "Pratique equações de primeiro grau.",
		"firstLevel": 21,
		"lastLevel": 25,
		"bgOff": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-5-luz-apagada.png",
		"bgOn": "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-5-luz-acesa.png"
	}
]

## Called on Game initialization, setting all the levels
func _init() -> void:

	var level: Level = Level.new()
	level.number = 1
	level.packageNumber = 1
	level.order = 1
	level.contentList = [1]
	level.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Spider"],
			"enemyCount": 10,
			"contentDifficultyList": [[1]]
		}
	]
	levels.append(level)

	var secondLevel: Level = Level.new()
	secondLevel.number = 2
	secondLevel.packageNumber = 1
	secondLevel.order = 2
	secondLevel.contentList = [1]
	secondLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		}
	]
	levels.append(secondLevel)

	var thirdLevel: Level = Level.new()
	thirdLevel.number = 3
	thirdLevel.packageNumber = 1
	thirdLevel.order = 3
	thirdLevel.contentList = [1]
	thirdLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Gecko"],
			"enemyCount": 1,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 3,
			"interval": 7,
			"enemies": ["Gecko"],
			"enemyCount": 2,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 4,
			"interval": 5,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 2,
			"contentDifficultyList": [[1, 2, 3]]
		},
		{
			"order": 5,
			"interval": 5,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		}
	]
	levels.append(thirdLevel)

	var fourthLevel: Level = Level.new()
	fourthLevel.number = 4
	fourthLevel.packageNumber = 1
	fourthLevel.order = 4
	fourthLevel.contentList = [1]
	fourthLevel.waves = [
		{
			"order": 1,
			"interval": 8,
			"enemies": ["Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 2,
			"interval": 8,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 3,
			"interval": 7,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[3]]
		}
	]
	levels.append(fourthLevel)

	var fifthLevel: Level = Level.new()
	fifthLevel.number = 5
	fifthLevel.packageNumber = 1
	fifthLevel.order = 5
	fifthLevel.contentList = [1]
	fifthLevel.waves = [
		{
			"order": 1,
			"interval": 5,
			"enemies": ["Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[3]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[3]]
		},
		{
			"order": 3,
			"interval": 7,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[3, 4]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[4]]
		}
	]
	levels.append(fifthLevel)

	var sixthLevel: Level = Level.new()
	sixthLevel.number = 6
	sixthLevel.packageNumber = 2
	sixthLevel.order = 6
	sixthLevel.contentList = [2]
	sixthLevel.waves = [
		{
			"order": 1,
			"interval": 10,
			"enemies": ["Gecko"],
			"enemyCount": 10,
			"contentDifficultyList": [[1]]
		}
	]
	levels.append(sixthLevel)

	var seventhLevel: Level = Level.new()
	seventhLevel.number = 7
	seventhLevel.packageNumber = 2
	seventhLevel.order = 7
	seventhLevel.contentList = [2]
	seventhLevel.waves = [
		{
			"order": 1,
			"interval": 7,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 1, 1, 2]]
		},
		{
			"order": 2,
			"interval": 6,
			"enemies": ["Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 1, 2]]
		},
		{
			"order": 3,
			"interval": 5,
			"enemies": ["Frog"],
			"enemyCount": 1,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Frog"],
			"enemyCount": 2,
			"contentDifficultyList": [[1, 1, 2]]
		}
	]
	levels.append(seventhLevel)

	var eighthLevel: Level = Level.new()
	eighthLevel.number = 8
	eighthLevel.packageNumber = 2
	eighthLevel.order = 8
	eighthLevel.contentList = [2]
	eighthLevel.waves = [
		{
			"order": 1,
			"interval": 5,
			"enemies": ["Spider"],
			"enemyCount": 2,
			"contentDifficultyList": [[1]],
			"operator": "/"
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 1, 2]],
			"operator": "/"
		},
		{
			"order": 3,
			"interval": 5,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 2, 3]],
			"operator": "/"
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Spider", "Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 2, 3]]
		}
	]
	levels.append(eighthLevel)

	var ninthLevel: Level = Level.new()
	ninthLevel.number = 9
	ninthLevel.packageNumber = 2
	ninthLevel.order = 9
	ninthLevel.contentList = [2]
	ninthLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Frog", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 2]]
		},
		{
			"order": 2,
			"interval": 4,
			"enemies": ["Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 2, 2]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Spider", "Frog"],
			"enemyCount": 2,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Frog", "Gecko", "Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[2, 2, 3]]
		}
	]
	levels.append(ninthLevel)

	var tenthLevel: Level = Level.new()
	tenthLevel.number = 10
	tenthLevel.packageNumber = 2
	tenthLevel.order = 10
	tenthLevel.contentList = [2]
	tenthLevel.waves = [
		{
			"order": 1,
			"interval": 7,
			"enemies": ["Frog"],
			"enemyCount": 5,
			"contentDifficultyList": [[2, 3, 3]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Gecko", "Frog"],
			"enemyCount": 5,
			"contentDifficultyList": [[2, 3, 3]]
		},
		{
			"order": 3,
			"interval": 6,
			"enemies": ["Frog", "Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[3, 3, 4]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[3, 3, 3, 4]]
		},
		{
			"order": 5,
			"interval": 6,
			"enemies": ["Frog", "Gecko", "Spider"],
			"enemyCount": 6,
			"contentDifficultyList": [[3, 4]]
		}
	]
	levels.append(tenthLevel)
	
	var eleventhLevel: Level = Level.new()
	eleventhLevel.number = 11
	eleventhLevel.packageNumber = 3
	eleventhLevel.order = 11
	eleventhLevel.contentList = [3]
	eleventhLevel.waves = [
		{
			"order": 1,
			"interval": 8,
			"enemies": ["Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 3,
			"interval": 7,
			"enemies": ["Beetle"],
			"enemyCount": 3,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Beetle"],
			"enemyCount": 2,
			"contentDifficultyList": [[1]]
		}
	]
	levels.append(eleventhLevel)
	
	var twelvethLevel: Level = Level.new()
	twelvethLevel.number = 12
	twelvethLevel.packageNumber = 3
	twelvethLevel.order = 12
	twelvethLevel.contentList = [3]
	twelvethLevel.waves = [
		{
			"order": 1,
			"interval": 4,
			"enemies": ["Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 2,
			"interval": 6,
			"enemies": ["Spider", "Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 3,
			"interval": 5,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[2]]
		}
	]
	levels.append(twelvethLevel)
	
	var thirteenthLevel: Level = Level.new()
	thirteenthLevel.number = 13
	thirteenthLevel.packageNumber = 3
	thirteenthLevel.order = 13
	thirteenthLevel.contentList = [3]
	thirteenthLevel.waves = [
		{
			"order": 1,
			"interval": 7,
			"enemies": ["Frog"],
			"enemyCount": 7,
			"contentDifficultyList": [[3]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 8,
			"contentDifficultyList": [[3]]
		},
		{
			"order": 3,
			"interval": 9,
			"enemies": ["Beetle"],
			"enemyCount": 7,
			"contentDifficultyList": [[3]]
		}
	]
	levels.append(thirteenthLevel)
	
	var fourteenthLevel: Level = Level.new()
	fourteenthLevel.number = 14
	fourteenthLevel.packageNumber = 3
	fourteenthLevel.order = 14
	fourteenthLevel.contentList = [3]
	fourteenthLevel.waves = [
		{
			"order": 1,
			"interval": 9,
			"enemies": ["Spider", "Gecko", "Frog"],
			"enemyCount": 8,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Spider", "Beetle", "Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 3,
			"interval": 7,
			"enemies": ["Beetle", "Frog"],
			"enemyCount": 5,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Beetle"],
			"enemyCount": 2,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 5,
			"interval": 5,
			"enemies": ["Gecko", "Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[4]]
		}
	]
	levels.append(fourteenthLevel)
	
	var fifteenthLevel: Level = Level.new()
	fifteenthLevel.number = 15
	fifteenthLevel.packageNumber = 3
	fifteenthLevel.order = 15
	fifteenthLevel.contentList = [3]
	fifteenthLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Beetle"],
			"enemyCount": 3,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 2,
			"interval": 2,
			"enemies": ["Spider"],
			"enemyCount": 2,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 3,
			"interval": 5,
			"enemies": ["Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 5,
			"interval": 8,
			"enemies": ["Beetle", "Spider", "Frog", "Gecko"],
			"enemyCount": 8,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 6,
			"interval": 9,
			"enemies": ["Beetle"],
			"enemyCount": 10,
			"contentDifficultyList": [[4]]
		}
	]
	levels.append(fifteenthLevel)

	var sixteenthLevel: Level = Level.new()
	sixteenthLevel.number = 16
	sixteenthLevel.packageNumber = 4
	sixteenthLevel.order = 16
	sixteenthLevel.contentList = [4]
	sixteenthLevel.waves = [
		{
			"order": 1,
			"interval": 4,
			"enemies": ["Beetle", "Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Gecko", "Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 3,
			"interval": 5,
			"enemies": ["Beetle", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Beetle", "Frog", "Gecko"],
			"enemyCount": 5,
			"contentDifficultyList": [[1]]
		}
	]
	levels.append(sixteenthLevel)

	var seventeenthLevel: Level = Level.new()
	seventeenthLevel.number = 17
	seventeenthLevel.packageNumber = 4
	seventeenthLevel.order = 17
	seventeenthLevel.contentList = [4]
	seventeenthLevel.waves = [
		{
			"order": 1,
			"interval": 7,
			"enemies": ["Chameleon"],
			"enemyCount": 3,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Spider", "Chameleon"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Beetle", "Chameleon"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Chameleon"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		}
	]
	levels.append(seventeenthLevel)

	var eighteenthLevel: Level = Level.new()
	eighteenthLevel.number = 18
	eighteenthLevel.packageNumber = 4
	eighteenthLevel.order = 18
	eighteenthLevel.contentList = [4]
	eighteenthLevel.waves = [
		{
			"order": 1,
			"interval": 4,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 5,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 2,
			"interval": 4,
			"enemies": ["Chameleon", "Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Chameleon", "Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Gecko", "Beetle"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 5,
			"interval": 4,
			"enemies": ["Chameleon", "Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[3]]
		}
	]
	levels.append(eighteenthLevel)

	var nineteenthLevel: Level = Level.new()
	nineteenthLevel.number = 19
	nineteenthLevel.packageNumber = 4
	nineteenthLevel.order = 19
	nineteenthLevel.contentList = [4]
	nineteenthLevel.waves = [
		{
			"order": 1,
			"interval": 4,
			"enemies": ["Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 3,
			"interval": 6,
			"enemies": ["Beetle"],
			"enemyCount": 5,
			"contentDifficultyList": [[2, 3, 4]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[3, 4]]
		},
		{
			"order": 5,
			"interval": 5,
			"enemies": ["Spider", "Gecko", "Frog", "Beetle"],
			"enemyCount": 6,
			"contentDifficultyList": [[2, 3, 4]]
		}
	]
	levels.append(nineteenthLevel)

	var twentiethLevel: Level = Level.new()
	twentiethLevel.number = 20
	twentiethLevel.packageNumber = 4
	twentiethLevel.order = 20
	twentiethLevel.contentList = [4]
	twentiethLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Chameleon"],
			"enemyCount": 6,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Chameleon"],
			"enemyCount": 6,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Chameleon"],
			"enemyCount": 6,
			"contentDifficultyList": [[2, 3, 4]]
		},
		{
			"order": 4,
			"interval": 3,
			"enemies": ["Chameleon"],
			"enemyCount": 6,
			"contentDifficultyList": [[3, 4]]
		},
		{
			"order": 5,
			"interval": 2,
			"enemies": ["Chameleon"],
			"enemyCount": 6,
			"contentDifficultyList": [[3, 4]]
		},
		{
			"order": 6,
			"interval": 1,
			"enemies": ["Chameleon"],
			"enemyCount": 6,
			"contentDifficultyList": [[4]]
		}
	]
	levels.append(twentiethLevel)

	var twentyFirstLevel: Level = Level.new()
	twentyFirstLevel.number = 21
	twentyFirstLevel.packageNumber = 5
	twentyFirstLevel.order = 21
	twentyFirstLevel.contentList = [5]
	twentyFirstLevel.waves = [
		{
			"order": 1,
			"interval": 8,
			"enemies": ["Spider"],
			"enemyCount": 2,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 3,
			"interval": 6,
			"enemies": ["Frog", "Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 4,
			"interval": 4,
			"enemies": ["Chameleon"],
			"enemyCount": 3,
			"contentDifficultyList": [[1]]
		}
	]
	levels.append(twentyFirstLevel)

	var twentySecondLevel: Level = Level.new()
	twentySecondLevel.number = 22
	twentySecondLevel.packageNumber = 5
	twentySecondLevel.order = 22
	twentySecondLevel.contentList = [5]
	twentySecondLevel.waves = [
		{
			"order": 1,
			"interval": 8,
			"enemies": ["Bat"],
			"enemyCount": 4,
			"contentDifficultyList": [[1]]
		},
		{
			"order": 2,
			"interval": 7,
			"enemies": ["Frog", "Chameleon"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 3,
			"interval": 5,
			"enemies": ["Spider", "Frog", "Bat"],
			"enemyCount": 5,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Bat", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[2]]
		}
	]
	levels.append(twentySecondLevel)

	var twentyThirdLevel: Level = Level.new()
	twentyThirdLevel.number = 23
	twentyThirdLevel.packageNumber = 5
	twentyThirdLevel.order = 23
	twentyThirdLevel.contentList = [5]
	twentyThirdLevel.waves = [
		{
			"order": 1,
			"interval": 8,
			"enemies": ["Beetle", "Bat"],
			"enemyCount": 6,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 2,
			"interval": 4,
			"enemies": ["Gecko", "Frog", "Chameleon"],
			"enemyCount": 5,
			"contentDifficultyList": [[1, 2]]
		},
		{
			"order": 3,
			"interval": 6,
			"enemies": ["Bat"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 3]]
		},
		{
			"order": 4,
			"interval": 3,
			"enemies": ["Frog", "Spider"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 5,
			"interval": 4,
			"enemies": ["Bat", "Chameleon", "Gecko"],
			"enemyCount": 6,
			"contentDifficultyList": [[2, 3]]
		}
	]
	levels.append(twentyThirdLevel)

	var twentyFourthLevel: Level = Level.new()
	twentyFourthLevel.number = 24
	twentyFourthLevel.packageNumber = 5
	twentyFourthLevel.order = 24
	twentyFourthLevel.contentList = [5]
	twentyFourthLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Bat"],
			"enemyCount": 4,
			"contentDifficultyList": [[3, 4]]
		},
		{
			"order": 2,
			"interval": 6,
			"enemies": ["Spider", "Gecko", "Beetle", "Chameleon", "Frog"],
			"enemyCount": 8,
			"contentDifficultyList": [[2, 3, 4]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Chameleon", "Bat"],
			"enemyCount": 5,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 4,
			"interval": 5,
			"enemies": ["Frog", "Gecko", "Chameleon"],
			"enemyCount": 4,
			"contentDifficultyList": [[4]]
		},
		{
			"order": 5,
			"interval": 3,
			"enemies": ["Bat"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 3, 4]]
		},
		{
			"order": 6,
			"interval": 5,
			"enemies": ["Bat", "Spider"],
			"enemyCount": 8,
			"contentDifficultyList": [[3, 4]]
		}
	]
	levels.append(twentyFourthLevel)

	var twentyFifthLevel: Level = Level.new()
	twentyFifthLevel.number = 25
	twentyFifthLevel.packageNumber = 5
	twentyFifthLevel.order = 25
	twentyFifthLevel.contentList = [1, 2, 3, 4, 5]
	twentyFifthLevel.waves = [
		{
			"order": 1,
			"interval": 6,
			"enemies": ["Spider"],
			"enemyCount": 6,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 2,
			"interval": 6,
			"enemies": ["Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 3,
			"interval": 6,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 4,
			"interval": 6,
			"enemies": ["Beetle"],
			"enemyCount": 5,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 5,
			"interval": 6,
			"enemies": ["Chameleon"],
			"enemyCount": 5,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 6,
			"interval": 6,
			"enemies": ["Bat"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 7,
			"interval": 5,
			"enemies": ["Spider", "Gecko", "Frog"],
			"enemyCount": 6,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 8,
			"interval": 5,
			"enemies": ["Beetle", "Chameleon", "Bat"],
			"enemyCount": 6,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 9,
			"interval": 6,
			"enemies": ["Spider"],
			"enemyCount": 5,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 10,
			"interval": 6,
			"enemies": ["Spider", "Gecko", "Frog", "Beetle", "Chameleon", "Bat"],
			"enemyCount": 6,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
		{
			"order": 11,
			"interval": 5,
			"enemies": ["Spider", "Gecko", "Frog", "Beetle", "Chameleon", "Bat"],
			"enemyCount": 10,
			"contentDifficultyList": [[1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]]
		},
	]
	levels.append(twentyFifthLevel)

## This method returns all the information of a determined level, receiving its number as a parameter
## Returns a Level object
func returnLevel(number: int) -> Level:
	for level in levels:
		if level.number == number: return level
	return null

func isLastLevelInPackage(number: int) -> bool:
	var currentLevel: Level = returnLevel(number)
	if currentLevel == null:
		return false

	for level in levels:
		if level.packageNumber == currentLevel.packageNumber and level.order > currentLevel.order:
			return false
	return true

func isFirstLevelInPackage(number: int) -> bool:
	var currentLevel: Level = returnLevel(number)
	if currentLevel == null:
		return false

	for level in levels:
		if level.packageNumber == currentLevel.packageNumber and level.order < currentLevel.order:
			return false
	return true

## This method return the complete String Path of a determined enemy Scene, with its name as a parameter
func returnEnemyPath(enemyName: String) -> String:
	if enemyName == "Spider": return "res://Scenes/Characters/Spider/Spider.tscn"
	if enemyName == "Gecko": return "res://Scenes/Characters/Gecko/Gecko.tscn"
	if enemyName == "Beetle": return "res://Scenes/Characters/Beetle/Beetle.tscn"
	if enemyName == "Frog": return "res://Scenes/Characters/Frog/frog.tscn"
	if enemyName == "Chameleon": return "res://Scenes/Characters/Chameleon/Chameleon.tscn"
	if enemyName == "Bat": return "res://Scenes/Characters/Bat/Bat.tscn"
	return ""

func createDefaultLevelSave() -> LevelSave:
	var levelSave: LevelSave = LevelSave.new()
	
	levelSave.currentLevelNumber = 1
	levelSave.tutorialCompleted = false
	return levelSave

func getPackages() -> Array[Dictionary]:
	return PACKAGES

func getPackage(packageNumber: int) -> Dictionary:
	for pkg in PACKAGES:
		if pkg["number"] == packageNumber:
			return pkg
	return {}

func getLevelsForPackage(packageNumber: int) -> Array[Level]:
	var result: Array[Level] = []
	for lvl in levels:
		if lvl.packageNumber == packageNumber:
			result.append(lvl)
	return result

func getPackageForLevel(levelNumber: int) -> int:
	var lvl: Level = returnLevel(levelNumber)
	if lvl != null:
		return lvl.packageNumber
	for pkg in PACKAGES:
		if levelNumber >= pkg["firstLevel"] and levelNumber <= pkg["lastLevel"]:
			return pkg["number"]
	return 1

func isPackageUnlocked(packageNumber: int, currentLevelNumber: int) -> bool:
	if packageNumber == 1:
		return true
	var pkg: Dictionary = getPackage(packageNumber)
	if pkg.is_empty():
		return false
	return currentLevelNumber >= pkg["firstLevel"] and returnLevel(pkg["firstLevel"]) != null

func isPackageCompleted(packageNumber: int, currentLevelNumber: int) -> bool:
	var pkg: Dictionary = getPackage(packageNumber)
	if pkg.is_empty():
		return false
	var lastLevel: int = pkg.get("lastLevel", 5)
	if returnLevel(lastLevel) == null:
		return false
	return currentLevelNumber > lastLevel

func getTotalLevelsCountInPackage(packageNumber: int) -> int:
	var pkg: Dictionary = getPackage(packageNumber)
	if pkg.is_empty():
		return 5
	var firstLevel: int = pkg.get("firstLevel", 1)
	var lastLevel: int = pkg.get("lastLevel", 5)
	return maxi(0, lastLevel - firstLevel + 1)

func getCompletedLevelsCountInPackage(packageNumber: int, currentLevelNumber: int) -> int:
	var pkg: Dictionary = getPackage(packageNumber)
	if pkg.is_empty():
		return 0
	var firstLevel: int = pkg.get("firstLevel", 1)
	if returnLevel(firstLevel) == null:
		return 0
	var total: int = getTotalLevelsCountInPackage(packageNumber)
	return clampi(currentLevelNumber - firstLevel, 0, total)

func getPackageBackgroundPath(packageNumber: int, currentLevelNumber: int) -> String:
	var pkg: Dictionary = getPackage(packageNumber)
	if pkg.is_empty():
		return "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-1-luz-apagada.png"
	var completed: bool = isPackageCompleted(packageNumber, currentLevelNumber)
	return pkg.get("bgOn" if completed else "bgOff", "res://Assets/Sprites/UI/FundoSelecaoNiveis/fundo-niveis-1-luz-apagada.png")
