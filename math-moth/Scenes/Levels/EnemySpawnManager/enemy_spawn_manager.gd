extends Node2D

const WAVE_TRANSITION_DELAY: float = 1.5

@onready var spawnPoints: Node2D = $SpawnPoints
@onready var spawnTimer: Timer = $SpawnTimer

## Full current level information
var levelInfo: Level
## Number of the current wave
var currentWave: int = 0
var movementSpeedMultiplier: float = 1.0

## Dictionary containing all the enemyPaths of the current enemies to be used in the level. 
## Key: enemyName, Value: enemyPath
var _enemyPaths: Dictionary[String, String]
## Stores in a Dictionary the loaded Enemies Scenes, with its key being the enemyName
var _enemyObjectDict: Dictionary[String, PackedScene]
## Enemies to spawn in the current wave
var _enemiesToSpawn: Array[PackedScene]
var _existingEnemyStates: Array[Dictionary] = []
var _activeEnemies: Dictionary[int, Enemy] = {}
var _hasExistingLevelState: bool = false
var _isPrepared: bool = false
var _spawningStarted: bool = false
var _startedWaveNumber: int = -1
var _waveSpawnLimit: int = 0
var _waveSpawnedCount: int = 0
var _levelFinished: bool = false
var _waveTransitionPending: bool = false
var _entryBoostUsedThisWave: bool = false
## Last Spawn point number to be used. Used to not repeat the same spawn twice
var _lastSpawnUsed: int = 0

@onready var enemies: Node2D = $Enemies

signal finishLevelSignal
signal waveStarted(number: int)
signal preparationCompleted
signal preparationFailed(errorMessage: String)
signal enemyDefeated(enemy: Enemy)

var _enemyLoadFailureReported: bool = false

func _ready() -> void:
	enemies.process_mode = Node.PROCESS_MODE_DISABLED
	enemies.child_entered_tree.connect(_on_enemy_child_entered_tree)

## Starts the Spawner
func startup() -> void:
	if levelInfo:
		_startLoadEnemies()
		if _enemyLoadFailureReported:
			return
		_finishEnemiesLoading()
	else:
		_isPrepared = true
		preparationCompleted.emit()

func startSpawning() -> void:
	if _spawningStarted or _levelFinished:
		return
	_spawningStarted = true
	enemies.process_mode = Node.PROCESS_MODE_INHERIT
	for enemy: Enemy in enemies.get_children():
		enemy.set_physics_process(true)
	if _isPrepared:
		_startCurrentWave()

func stopLevelActivity() -> void:
	_spawningStarted = false
	_waveTransitionPending = false
	spawnTimer.stop()
	enemies.process_mode = Node.PROCESS_MODE_DISABLED
	for enemy: Enemy in enemies.get_children():
		enemy.set_physics_process(false)
		var hitArea: Area2D = enemy.get_node_or_null("HitArea") as Area2D
		if hitArea:
			hitArea.set_deferred("monitoring", false)
			hitArea.set_deferred("monitorable", false)

## Loads all different enemies found in the current Level asynchronously using the ResourceLoader
## All different enemies' Scenes are loaded before starting the spawner, for better performance
func _startLoadEnemies() -> void:
	_enemyPaths.clear()
	var totalEnemies: Array[String] = []

	for wave in levelInfo.waves:
		for enemyName in wave["enemies"]:
			if not totalEnemies.has(enemyName): totalEnemies.append(enemyName)

	for enemyName in totalEnemies:
		var enemyPath: String = LevelService.returnEnemyPath(enemyName)
		if enemyPath.is_empty():
			_failEnemyLoading("No scene is registered for enemy '%s'." % enemyName)
			return
		_enemyPaths[enemyName] = enemyPath
		
		var requestError: Error = ResourceLoader.load_threaded_request(enemyPath)
		if requestError != OK and requestError != ERR_BUSY:
			_failEnemyLoading(
				"Could not request enemy '%s' at '%s' (error %d)." % [
					enemyName,
					enemyPath,
					requestError
				]
			)
			return

## Verifies if all enemies in the current Level were fully loaded
## If not loaded, retries the status check periodically
## If loaded, calls the _loadEnemies method to store all Enemy Scenes into the variable Dictionary
func _finishEnemiesLoading() -> void:
	spawnTimer.stop()
	var finished: bool = true

	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]
		var loadProgress: Array = []
		var loadStatus: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(
			path,
			loadProgress
		)
		if loadStatus == ResourceLoader.THREAD_LOAD_FAILED:
			_failEnemyLoading("Loading enemy '%s' from '%s' failed." % [enemyName, path])
			return
		if loadStatus == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_failEnemyLoading("Enemy '%s' has an invalid scene at '%s'." % [enemyName, path])
			return
		if loadStatus != ResourceLoader.THREAD_LOAD_LOADED:
			finished = false

	if finished: _loadEnemies()
	else: get_tree().create_timer(0.1).timeout.connect(_finishEnemiesLoading)

## Gets all the loaded enemies in the current level and stores its Scenes in the _enemyObjectDict.
## Then, starts the first wave of the level
func _loadEnemies() -> void:
	for enemyName in _enemyPaths:
		var path: String = _enemyPaths[enemyName]
		var currentEnemyScene: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene
		if currentEnemyScene == null:
			_failEnemyLoading("Loaded enemy resource '%s' is not a PackedScene." % path)
			return
		_enemyObjectDict[enemyName] = currentEnemyScene

	if _hasExistingLevelState:
		_restoreExistingEnemies()
		_hasExistingLevelState = false
	_isPrepared = true
	if _spawningStarted:
		_startCurrentWave()
	preparationCompleted.emit()

func _failEnemyLoading(errorMessage: String) -> void:
	if _enemyLoadFailureReported:
		return
	_enemyLoadFailureReported = true
	push_error("EnemySpawnManager: " + errorMessage)
	preparationFailed.emit(errorMessage)

func _startCurrentWave() -> void:
	if currentWave == 0:
		_startWave(1)
	elif _enemiesToSpawn.is_empty() and _activeEnemies.is_empty():
		_try_schedule_next_wave()
	else:
		spawnTimer.wait_time = _getWaveInterval(currentWave)
		spawnTimer.one_shot = false
		spawnTimer.start()

func _restoreExistingEnemies() -> void:
	for enemyState in _existingEnemyStates:
		var enemyScene: PackedScene = load(enemyState["scenePath"]) as PackedScene
		if enemyScene == null:
			continue

		var enemy: Enemy = enemyScene.instantiate() as Enemy
		enemy.setup(enemyState["equationContent"], enemyState["equationContentDifficulties"], enemyState["equation"], enemyState.get("movementCurve", {}), enemyState.get("equationOperator", ""))
		enemy.movementSpeedMultiplier = movementSpeedMultiplier
		enemy.set_physics_process(false)
		var spiderWeb: Node = enemy.get_node_or_null("SpiderWeb")
		if spiderWeb != null:
			if enemyState["state"] == Enemy.State.ATTACK:
				spiderWeb.queue_free()
			elif enemyState.has("spiderWebStartPosition") and spiderWeb.has_method("restore_start_position"):
				spiderWeb.call("restore_start_position", enemyState["spiderWebStartPosition"])
		enemies.add_child(enemy)
		enemy.global_position = enemyState["position"]
		enemy.initializeMovementCurve()
		enemy.state = enemyState["state"]
		enemy._hasAttackedMoth = enemyState.get("hasAttackedMoth", false)
		enemy.attackDirection = enemyState["attackDirection"]
		enemy.velocity = enemyState["velocity"]
		enemy.sprite.rotation = enemyState["spriteRotation"]
		if enemyState.has("batState") and enemy.has_method("restoreBatState"):
			enemy.call("restoreBatState", enemyState["batState"])

func _getWaveInterval(waveNumber: int) -> float:
	for wave in levelInfo.waves:
		if wave["order"] == waveNumber:
			return wave["interval"]
	return spawnTimer.wait_time

func _startWave(number: int) -> void:
	if number == _startedWaveNumber:
		return
	_startedWaveNumber = number
	currentWave = number
	waveStarted.emit(number)
	_entryBoostUsedThisWave = false
	_enemiesToSpawn.clear()
	var waveFound: bool = false

	for wave in levelInfo.waves:
		if wave["order"] == number:
			waveFound = true
			_waveSpawnLimit = int(wave["enemyCount"])
			_waveSpawnedCount = 0
			var waveEnemyPool: Array[PackedScene] = []
			for waveEnemyName in wave["enemies"]:
				if _enemyObjectDict.has(waveEnemyName):
					waveEnemyPool.append(_enemyObjectDict[waveEnemyName])

			for spawnIndex in range(_waveSpawnLimit):
				if waveEnemyPool.is_empty():
					break
				_enemiesToSpawn.append(waveEnemyPool[randi_range(0, waveEnemyPool.size() - 1)])
			
			spawnTimer.wait_time = wave["interval"]
			spawnTimer.one_shot = false
			spawnTimer.start()

	if not waveFound:
		_finishLevel()
	else:
		_try_schedule_next_wave()

func _spawnEnemy() -> void:
	if _enemiesToSpawn.is_empty():
		return
	if _waveSpawnedCount >= _waveSpawnLimit:
		push_warning(
			"EnemySpawnManager: Wave %d exceeded its enemy limit of %d." % [
				currentWave,
				_waveSpawnLimit
			]
		)
		_enemiesToSpawn.clear()
		_try_schedule_next_wave()
		return

	var spawnPointNumber = randi_range(1, 5)
	while spawnPointNumber == _lastSpawnUsed: spawnPointNumber = randi_range(1, 5)

	var spawnPoint = spawnPoints.get_node("Spawn0" + str(spawnPointNumber))
	_lastSpawnUsed = spawnPointNumber

	var enemy = _enemiesToSpawn[0].instantiate()
	var contentIndex: int = randi_range(1, len(levelInfo.contentList))
	var contentNumber: int = levelInfo.contentList[contentIndex - 1]
	var contentDifficulties: Array = [1]
	var requiredOperator: String = ""
	for wave in levelInfo.waves:
		if wave["order"] == currentWave:
			contentDifficulties = wave.contentDifficultyList[contentIndex - 1]
			requiredOperator = wave.get("operator", "")
	enemy.setup(contentNumber, contentDifficulties, {}, {}, requiredOperator)
	enemy.movementSpeedMultiplier = movementSpeedMultiplier
	enemies.add_child(enemy)

	enemy.global_position = spawnPoint.global_position
	enemy.initializeMovementCurve()
	if not _entryBoostUsedThisWave:
		enemy.activateEntrySpeedBoost()
		_entryBoostUsedThisWave = true
	_enemiesToSpawn.remove_at(0)
	_waveSpawnedCount += 1
	_try_schedule_next_wave()

func _on_spawn_timer_timeout() -> void:
	if not _spawningStarted:
		return

	if _waveTransitionPending:
		_waveTransitionPending = false
		if not _enemiesToSpawn.is_empty() or not _activeEnemies.is_empty():
			_startCurrentWave()
			return
		currentWave += 1
		_startWave(currentWave)
		return

	if len(_enemiesToSpawn) > 0:
		_spawnEnemy()
	else:
		_try_schedule_next_wave()

func _on_enemy_child_entered_tree(child: Node) -> void:
	var enemy: Enemy = child as Enemy
	if enemy == null:
		return

	var enemyInstanceId: int = enemy.get_instance_id()
	_activeEnemies[enemyInstanceId] = enemy
	enemy.defeated.connect(_on_enemy_defeated)
	enemy.death_started.connect(_on_enemy_death_started)
	enemy.tree_exited.connect(_on_enemy_tree_exited.bind(enemyInstanceId))

func _on_enemy_defeated(enemy: Enemy) -> void:
	enemyDefeated.emit(enemy)

func _on_enemy_death_started(enemy: Enemy) -> void:
	_activeEnemies.erase(enemy.get_instance_id())
	_try_schedule_next_wave()

func _on_enemy_tree_exited(enemyInstanceId: int) -> void:
	_activeEnemies.erase(enemyInstanceId)
	_try_schedule_next_wave()

func _try_schedule_next_wave() -> void:
	if (
		not is_inside_tree()
		or not is_instance_valid(spawnTimer)
		or not spawnTimer.is_inside_tree()
		or not _spawningStarted
		or _levelFinished
		or _waveTransitionPending
		or not _enemiesToSpawn.is_empty()
		or not _activeEnemies.is_empty()
	):
		return

	_waveTransitionPending = true
	spawnTimer.stop()
	spawnTimer.wait_time = WAVE_TRANSITION_DELAY
	spawnTimer.one_shot = true
	spawnTimer.start()

func returnEnemies() -> Array[Node]:
	return enemies.get_children()

func returnEnemiesToSpawn() -> Array[PackedScene]:
	return _enemiesToSpawn

func returnEnemyStates() -> Array[Dictionary]:
	var enemyStates: Array[Dictionary] = []
	for enemy: Enemy in enemies.get_children():
		var equation: Equation = enemy.returnEquationObject()
		if equation == null:
			continue

		var enemyState: Dictionary = {
			"scenePath": enemy.scene_file_path,
			"position": enemy.global_position,
			"equationContent": enemy._equationContent,
			"equationContentDifficulties": enemy._equationContentDifficulties,
			"equationOperator": enemy._equationOperator,
			"equation": {
				"text": equation.text,
				"answer": equation.answer,
				"contentLevel": equation.contentLevel,
				"difficultyLevel": equation.difficultyLevel
			},
			"state": enemy.state,
			"hasAttackedMoth": enemy._hasAttackedMoth,
			"attackDirection": enemy.attackDirection,
			"velocity": enemy.velocity,
			"spriteRotation": enemy.sprite.rotation,
			"movementCurve": enemy.getMovementCurveState()
		}
		var spiderWeb: Node = enemy.get_node_or_null("SpiderWeb")
		if spiderWeb != null and spiderWeb.has_method("get_start_position"):
			enemyState["spiderWebStartPosition"] = spiderWeb.call("get_start_position")
		if enemy.has_method("getBatState"):
			enemyState["batState"] = enemy.call("getBatState")
		enemyStates.append(enemyState)
	return enemyStates

func setExistingLevelVariables(_currentWave: int, enemyStates: Array[Dictionary], enemiesToSpawn: Array[PackedScene]) -> void:
	currentWave = _currentWave
	_startedWaveNumber = _currentWave
	_enemiesToSpawn = enemiesToSpawn
	for wave in levelInfo.waves:
		if wave["order"] == _currentWave:
			_waveSpawnLimit = int(wave["enemyCount"])
			break
	_waveSpawnedCount = maxi(0, _waveSpawnLimit - enemiesToSpawn.size())
	_existingEnemyStates = enemyStates
	_hasExistingLevelState = true
	_entryBoostUsedThisWave = false
	for wave in levelInfo.waves:
		if wave["order"] == currentWave:
			_entryBoostUsedThisWave = _enemiesToSpawn.size() < int(wave["enemyCount"])
			break

func _finishLevel() -> void:
	if _levelFinished:
		return
	_levelFinished = true
	stopLevelActivity()
	finishLevelSignal.emit()
