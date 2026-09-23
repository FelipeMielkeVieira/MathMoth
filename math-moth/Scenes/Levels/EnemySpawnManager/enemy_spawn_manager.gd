extends Node2D

@onready var spawnPoints: Node2D = $SpawnPoints
@onready var spawnTimer: Timer = $SpawnTimer

## Full current level information
var levelInfo: Level
## Number of the current wave
var _currentWave: int = 0

## Dictionary containing all the enemyPaths of the current enemies to be used in the level. 
## Key: enemyName, Value: enemyPath
var _enemyPaths: Dictionary[String, String]
## Boolean value set to true when the enemies' loading delays for more than 4 seconds (initial timer timeout)
var _waitDelayedEnemiesLoading: bool = false

## Stores in a Dictionary the loaded Enemies Scenes, with its key being the enemyName
var _enemyObjectDict: Dictionary[String, PackedScene]
## Enemies to spawn in the current wave
var _enemiesToSpawn: Array[PackedScene]
## Enemies currently spawned in the level
var _currentEnemies: Array[Enemy]
## Last Spawn point number to be used. Used to not repeat the same spawn twice
var _lastSpawnUsed: int = 0

@onready var enemies: Node2D = $Enemies

signal finishLevelSignal

## Starts the Spawner
func startup() -> void:
	if levelInfo:
		_startLoadEnemies()
		spawnTimer.start()

## Loads all different enemies found in the current Level asynchronously using the ResourceLoader
## All different enemies' Scenes are loaded before starting the spawner, for better performance
## When the first SpawnTimer timeout reaches, the _finishEnemiesLoading method is called to gather these enemy scenes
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

## Verifies if all enemies in the current level were fully loaded
## If not loaded, sets the _waitDelayedEnemiesLoading variable to constantly re-verify the loading
## If loaded, calls the _loadEnemies method to store all Enemy Scenes into the variable Dictionary
func _finishEnemiesLoading() -> void:
	var finished: bool = true
	
	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]
		var currentEnemyProgress: Array = [0]
		ResourceLoader.load_threaded_get_status(path, currentEnemyProgress)
		
		if currentEnemyProgress[0] < 1: finished = false
	
	if finished: _loadEnemies()
	else: _waitDelayedEnemiesLoading = true

## Gets all the loaded enemies in the current level and stores its Scenes in the _enemyObjectDict.
## Then, starts the first wave of the level
func _loadEnemies() -> void:
	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]
		var currentEnemyScene: PackedScene = ResourceLoader.load_threaded_get(path)
		
		_enemyObjectDict[enemyName] = currentEnemyScene
	_startWave(1)

func _startWave(number: int) -> void:
	_currentWave = number
	var waveFound: bool = false
	
	for wave in levelInfo.waves:
		if wave["order"] == number:
			waveFound = true
			var waveEnemies: Array = wave["enemies"]
			
			for waveEnemyName in waveEnemies:
				if _enemyObjectDict.has(waveEnemyName): _enemiesToSpawn.append(_enemyObjectDict[waveEnemyName])
			
			spawnTimer.wait_time = wave["interval"]
			spawnTimer.start()
			spawnTimer.one_shot = false
	
	if not waveFound: _finishLevel()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if _waitDelayedEnemiesLoading:
		_finishEnemiesLoading()

func _spawnEnemy() -> void:
	var spawnPointNumber = randi_range(1, 5)
	while spawnPointNumber == _lastSpawnUsed: spawnPointNumber = randi_range(1, 5)
	
	var spawnPoint = spawnPoints.get_node("Spawn0" + str(spawnPointNumber))
	_lastSpawnUsed = spawnPointNumber

	var enemy = _enemiesToSpawn[0].instantiate()
	var contentIndex: int = randi_range(1, len(levelInfo.contentList))
	var contentNumber: int = levelInfo.contentList[contentIndex - 1]
	var contentDifficulties: Array = [1]
	for wave in levelInfo.waves:
		if wave["order"] == _currentWave:
			contentDifficulties = wave.contentDifficultyList[contentIndex - 1]
	enemy.setup(contentNumber, contentDifficulties)
	enemies.add_child(enemy)

	enemy.global_position = spawnPoint.global_position
	_enemiesToSpawn.remove_at(0)
	_currentEnemies.append(enemy)

func _on_spawn_timer_timeout() -> void:
	if _currentWave == 0:
		_finishEnemiesLoading()
	else:
		if len(_enemiesToSpawn) > 0:
			_spawnEnemy()
		elif enemies.get_child_count() == 0:
			_currentWave += 1
			_startWave(_currentWave)

func returnEnemies() -> Array[Node]:
	return enemies.get_children()

func _finishLevel() -> void:
	finishLevelSignal.emit()
