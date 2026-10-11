## Service Class used to organize all levels and return its informations to the Scenes
##
## Public method [method returnLevel] returns all the information of a level, based on its number
## Public method [method returnEnemyPath] returns the complete path of an Enemy Scene based on the enemy's name
extends Node

# Array to store all levels' information
static var levels: Array[Level] = []

## Called on Game initialization, setting all the levels
func _init() -> void:
	
	# Level 01
	var level: Level = Level.new()
	level.number = 1
	level.packageNumber = 1
	level.order = 1
	level.contentList = [1]
	level.waves = [
		{
			"order": 1,
			"interval": 2,
			"enemies": ["Spider", "Gecko", "Beetle"],
			"contentDifficultyList": [
				[1]
			]
		},
		{
			"order": 2,
			"interval": 6,
			"enemies": ["Gecko", "Beetle", "Spider"],
			"contentDifficultyList": [
				[1]
			]
		}
		#{
			#"order": 3,
			#"interval": 4,
			#"enemies": ["Spider", "Spider"],
			#"contentDifficultyList": [
				#[1]
			#]
		#},
		#{
			#"order": 4,
			#"interval": 6,
			#"enemies": ["Spider", "Spider", "Spider", "Spider"],
			#"contentDifficultyList": [
				#[1]
			#]
		#},
		#{
			#"order": 5,
			#"interval": 4,
			#"enemies": ["Spider", "Spider", "Spider"],
			#"contentDifficultyList": [
				#[1]
			#]
		#},
		#{
			#"order": 6,
			#"interval": 3,
			#"enemies": ["Spider", "Spider"],
			#"contentDifficultyList": [
				#[1]
			#]
		#}
	]
	levels.append(level)

## This method returns all the information of a determined level, receiving its number as a parameter
## Returns a Level object
func returnLevel(number: int) -> Level:
	for level in levels:
		if level.number == number: return level
	return null

## This method return the complete String Path of a determined enemy Scene, with its name as a parameter
func returnEnemyPath(enemyName: String) -> String:
	if enemyName == "Spider": return "res://Scenes/Characters/Spider/Spider.tscn"
	if enemyName == "Gecko": return "res://Scenes/Characters/Gecko/Gecko.tscn"
	if enemyName == "Beetle": return "res://Scenes/Characters/Beetle/Beetle.tscn"
	return ""

func createDefaultLevelSave() -> LevelSave:
	var levelSave: LevelSave = LevelSave.new()
	
	levelSave.currentLevelNumber = 1
	return levelSave
