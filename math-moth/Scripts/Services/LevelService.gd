## Service Class used to organize all levels and return its informations to the Scenes
##
## Public method [method returnLevel] returns all the information of a level, based on its number
## Public method [method returnEnemyPath] returns the complete path of an Enemy Scene based on the enemy's name
extends Node

# Array to store all levels' information
static var levels: Array[Level] = []

## Called on Game initialization, setting all the levels
func _init() -> void:
	
	# Configuração anterior do nível 1:
	# var level: Level = Level.new()
	# level.number = 1
	# level.packageNumber = 1
	# level.order = 1
	# level.contentList = [1]
	# level.waves = [
	# 	{
	# 		"order": 1,
	# 		"interval": 2,
	# 		"enemies": ["Spider", "Gecko", "Beetle"],
	# 		"contentDifficultyList": [[1]]
	# 	},
	# 	{
	# 		"order": 2,
	# 		"interval": 6,
	# 		"enemies": ["Gecko", "Beetle", "Spider"],
	# 		"contentDifficultyList": [[1]]
	# 	}
	# ]

	var level: Level = Level.new()
	level.number = 1
	level.packageNumber = 1
	level.order = 1
	level.contentList = [1]
	level.waves = [
		{
			"order": 1,
			"interval": 5,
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
			"interval": 5,
			"enemies": ["Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 3,
			"interval": 4,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 2, 3]]
		},
		{
			"order": 4,
			"interval": 3,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 2,
			"contentDifficultyList": [[3]]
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
			"interval": 5,
			"enemies": ["Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[2]]
		},
		{
			"order": 2,
			"interval": 4,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 3,
			"interval": 3,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 5,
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
			"enemies": ["Beetle"],
			"enemyCount": 3,
			"contentDifficultyList": [[3]]
		},
		{
			"order": 2,
			"interval": 4,
			"enemies": ["Spider", "Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[3]]
		},
		{
			"order": 3,
			"interval": 3,
			"enemies": ["Spider", "Gecko", "Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[3, 4]]
		},
		{
			"order": 4,
			"interval": 2,
			"enemies": ["Spider", "Gecko", "Beetle"],
			"enemyCount": 4,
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
		
	]
	levels.append(sixthLevel)

	var sixthLevel: Level = Level.new()
	sixthLevel.number = 6
	sixthLevel.packageNumber = 1
	sixthLevel.order = 6
	sixthLevel.contentList = [2]
	sixthLevel.waves = [
		{
			"order": 1,
			"interval": 5,
			"enemies": ["Gecko"],
			"enemyCount": 10,
			"contentDifficultyList": [[1]]
		}
	]
	levels.append(sixthLevel)

	var seventhLevel: Level = Level.new()
	seventhLevel.number = 7
	seventhLevel.packageNumber = 1
	seventhLevel.order = 7
	seventhLevel.contentList = [2]
	seventhLevel.waves = [
		{
			"order": 1,
			"interval": 5,
			"enemies": ["Frog"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 1, 1, 2]]
		},
		{
			"order": 2,
			"interval": 5,
			"enemies": ["Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 1, 2]]
		},
		{
			"order": 3,
			"interval": 4,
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
	eighthLevel.packageNumber = 1
	eighthLevel.order = 8
	eighthLevel.contentList = [2]
	eighthLevel.waves = [
		{
			"order": 1,
			"interval": 5,
			"enemies": ["Spider"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 1, 2]]
		},
		{
			"order": 2,
			"interval": 4,
			"enemies": ["Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 2, 3]]
		},
		{
			"order": 3,
			"interval": 3,
			"enemies": ["Spider", "Beetle"],
			"enemyCount": 4,
			"contentDifficultyList": [[2, 2, 3]]
		}
	]
	levels.append(eighthLevel)

	var ninthLevel: Level = Level.new()
	ninthLevel.number = 9
	ninthLevel.packageNumber = 1
	ninthLevel.order = 9
	ninthLevel.contentList = [2]
	ninthLevel.waves = [
		{
			"order": 1,
			"interval": 4,
			"enemies": ["Gecko"],
			"enemyCount": 4,
			"contentDifficultyList": [[1, 2, 2]]
		},
		{
			"order": 2,
			"interval": 3,
			"enemies": ["Frog"],
			"enemyCount": 3,
			"contentDifficultyList": [[1, 2, 2]]
		},
		{
			"order": 3,
			"interval": 3,
			"enemies": ["Spider", "Beetle"],
			"enemyCount": 2,
			"contentDifficultyList": [[2, 3]]
		},
		{
			"order": 4,
			"interval": 2,
			"enemies": ["Frog", "Gecko", "Beetle"],
			"enemyCount": 3,
			"contentDifficultyList": [[2, 2, 3]]
		}
	]
	levels.append(ninthLevel)

	var tenthLevel: Level = Level.new()
	tenthLevel.number = 10
	tenthLevel.packageNumber = 1
	tenthLevel.order = 10
	tenthLevel.contentList = [2]
	tenthLevel.waves = [
		{
			"order": 1,
			"interval": 4,
			"enemies": ["Frog"],
			"enemyCount": 5,
			"contentDifficultyList": [[2, 3, 3]]
		},
		{
			"order": 2,
			"interval": 3,
			"enemies": ["Gecko", "Frog"],
			"enemyCount": 5,
			"contentDifficultyList": [[2, 3, 3]]
		},
		{
			"order": 3,
			"interval": 3,
			"enemies": ["Frog", "Gecko"],
			"enemyCount": 3,
			"contentDifficultyList": [[3, 3, 4]]
		},
		{
			"order": 4,
			"interval": 2,
			"enemies": ["Frog", "Gecko"],
			"enemyCount": 2,
			"contentDifficultyList": [[3, 3, 3, 4]]
		}
	]
	levels.append(tenthLevel)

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

## This method return the complete String Path of a determined enemy Scene, with its name as a parameter
func returnEnemyPath(enemyName: String) -> String:
	if enemyName == "Spider": return "res://Scenes/Characters/Spider/Spider.tscn"
	if enemyName == "Gecko": return "res://Scenes/Characters/Gecko/Gecko.tscn"
	if enemyName == "Beetle": return "res://Scenes/Characters/Beetle/Beetle.tscn"
	if enemyName == "Frog": return "res://Scenes/Characters/Frog/frog.tscn"
	return ""

func createDefaultLevelSave() -> LevelSave:
	var levelSave: LevelSave = LevelSave.new()
	
	levelSave.currentLevelNumber = 1
	return levelSave
