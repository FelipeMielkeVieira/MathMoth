extends Resource
class_name StatisticsData

@export var playtimeSeconds: float = 0.0
@export var enemiesDefeated: Dictionary = {}
@export var levelsStarted: int = 0
@export var levelsCompleted: int = 0
@export var levelsLost: int = 0
@export var completionsByLevel: Dictionary = {}
@export var lossesByLevel: Dictionary = {}
@export var livesLostByEnemy: Dictionary = {}
@export var livesLostByContent: Dictionary = {}

func getPlaytimeHours() -> float:
	return playtimeSeconds / 3600.0

func getLevelsWithMostLosses() -> Array[String]:
	return _keysWithHighestCount(lossesByLevel)

func getEnemiesWithMostLivesTaken() -> Array[String]:
	return _keysWithHighestCount(livesLostByEnemy)

func getHardestContents() -> Array[String]:
	return _keysWithHighestCount(livesLostByContent)

func _keysWithHighestCount(counts: Dictionary) -> Array[String]:
	var highest: int = 0
	var result: Array[String] = []
	for key in counts:
		var count: int = int(counts[key])
		if count > highest:
			highest = count
			result.clear()
		if count == highest and count > 0:
			result.append(str(key))
	result.sort()
	return result
