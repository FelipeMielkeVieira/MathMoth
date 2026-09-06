extends Node

static var levels: Array[Level] = []

func _init() -> void:
	
	# Level 01
	var level: Level = Level.new()
	level.number = 1
	level.order = 1
	level.waves = [
		{
			"order": 1,
			"interval": 0,
			"enemies": ["Spider"]
		},
		{
			"order": 2,
			"interval": 6,
			"enemies": ["Spider", "Spider"]
		}
	]
	levels.append(level)

func returnLevel(number: int) -> Level:
	for level in levels:
		if level.number == number: return level
	return null

func returnEnemyPath(enemyName: String) -> String:
	if enemyName == "Spider": return "res://Scenes/Characters/Spider/Spider.tscn"
	return ""
