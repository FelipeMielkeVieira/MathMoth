extends Resource
class_name PlayingLevelInfo

@export var levelInfo: Level
@export var currentWave: int = 0
@export var currentSpawnedEnemies: Array[Dictionary] = []
@export var enemiesToSpawn: Array[PackedScene] = []
@export var currentHealth: int = 3
@export var healthCreationCompleted: bool = false
@export var backgroundFloorPosition: Vector2 = Vector2(0, 197)
@export var backgroundScrollOffset: Vector2 = Vector2.ZERO
@export var backgroundWindowStates: Array[Dictionary] = []
@export var backgroundWindowTimeUntilNext: float = -1.0
@export var mothPosition: Vector2 = Vector2(320, 288)
@export var mothAboveFloor: bool = false
@export var warningLabelShown: bool = false
@export var statisticsAttemptStarted: bool = false
