extends Node2D

@onready var spawnPoints: Node2D = $SpawnPoints
@onready var spawnTimer: Timer = $SpawnTimer

var levelInfo: Level
var _currentWave: int = 0

var _enemyPaths: Dictionary[String, String]
var _enemiesFinishedLoading: bool = false
var _enemyObjectDict: Dictionary[String, Enemy]
var _currentEnemies: Array[Enemy]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if levelInfo:
		_loadEnemies()
		spawnTimer.start()

func _loadEnemies() -> void:
	_enemyPaths.clear()
	var totalEnemies: Array[String] = []
	
	for wave in levelInfo.waves:
		for enemyName in wave["enemies"]:
			if not totalEnemies.has(enemyName): totalEnemies.append(enemyName)
	
	for enemyName in totalEnemies:
		var enemyPath: String = LevelService.returnEnemyPath(enemyName)
		_enemyPaths[enemyName] = enemyPath
		
		var error := ResourceLoader.load_threaded_request(enemyPath)
		if error != OK: print("Error during enemy loading: ", enemyName, ", ", enemyPath)

func _finishEnemiesLoading() -> void:
	var finished: bool = false
	
	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]

func _startWave(number: int) -> void:
	_currentWave = 1
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _spawnEnemy() -> void:
	var spawnPoint = spawnPoints.pick_random()

	#var enemy = enemyScene.instantiate()

	#$"../Enemies".add_child(enemy)

	#enemy.global_position = spawnPoint.global_position

func _on_spawn_timer_timeout() -> void:
	if _currentWave == 0:
		_startWave(1)
