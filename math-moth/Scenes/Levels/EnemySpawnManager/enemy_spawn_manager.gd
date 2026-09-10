extends Node2D

@onready var spawnPoints: Node2D = $SpawnPoints
@onready var spawnTimer: Timer = $SpawnTimer

var levelInfo: Level
var _currentWave: int = 0

var _enemyPaths: Dictionary[String, String]
var _waitDelayedEnemiesLoading: bool = false

var _enemyObjectDict: Dictionary[String, PackedScene]
var _enemiesToSpawn: Array[PackedScene]
var _currentEnemies: Array[Enemy]

func startup() -> void:
	if levelInfo:
		_startLoadEnemies()
		spawnTimer.start()

func _startLoadEnemies() -> void:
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
	var finished: bool = true
	
	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]
		var currentEnemyProgress: Array = [0]
		ResourceLoader.load_threaded_get_status(path, currentEnemyProgress)
		
		if currentEnemyProgress[0] < 1: finished = false
	
	if finished: _loadEnemies()
	else: _waitDelayedEnemiesLoading = true

func _loadEnemies() -> void:
	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]
		var currentEnemyScene: PackedScene = ResourceLoader.load_threaded_get(path)
		
		_enemyObjectDict[enemyName] = currentEnemyScene
	_startWave(1)

func _startWave(number: int) -> void:
	_currentWave = number
	
	for wave in levelInfo.waves:
		if wave["order"] == number:
			var waveEnemies: Array = wave["enemies"]
			
			for waveEnemyName in waveEnemies:
				if _enemyObjectDict.has(waveEnemyName): _enemiesToSpawn.append(_enemyObjectDict[waveEnemyName])
			
			spawnTimer.wait_time = wave["interval"]
			spawnTimer.start()
			spawnTimer.one_shot = false

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if _waitDelayedEnemiesLoading:
		_finishEnemiesLoading()

func _spawnEnemy() -> void:
	var spawnPoint = spawnPoints.children.pick_random()

	var enemy = _enemiesToSpawn[0].instantiate()
	$"../Enemies".add_child(enemy)

	enemy.global_position = spawnPoint.global_position
	_enemiesToSpawn.remove_at(0)

func _on_spawn_timer_timeout() -> void:
	if _currentWave == 0:
		_finishEnemiesLoading()
	else:
		if len(_enemiesToSpawn) > 0:
			_spawnEnemy()
