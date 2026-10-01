extends Resource
class_name PlayingLevelInfo

@export var levelInfo: Level
@export var currentWave: int = 0
@export var currentSpawnedEnemies: Array[Dictionary] = []
@export var enemiesToSpawn: Array[PackedScene] = []
