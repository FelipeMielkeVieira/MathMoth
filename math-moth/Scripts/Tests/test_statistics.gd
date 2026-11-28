extends SceneTree

var _failed: bool = false

func _init() -> void:
	call_deferred("_run_tests")

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failed = true

func _run_tests() -> void:
	var testDataDir: String = OS.get_environment("MATHMOTH_TEST_USER_DIR").replace("\\", "/")
	var userDataDir: String = OS.get_user_data_dir().replace("\\", "/")
	if testDataDir.is_empty() or not userDataDir.begins_with(testDataDir + "/"):
		push_error("Statistics tests require an isolated Godot user data directory.")
		quit(1)
		return

	var saves = root.get_node("SaveGameService")
	if OS.get_cmdline_user_args().has("verify-invalid"):
		var before: PackedByteArray = FileAccess.get_file_as_bytes(SaveStatistics.savePath)
		_check(saves.getStatistics() == null, "An unsupported save must not be loaded.")
		saves.recordLevelLost(23)
		saves._process(31.0)
		_check(saves.saveStatistics() == ERR_UNAVAILABLE, "An unsupported save must not be overwritten.")
		_check(FileAccess.get_file_as_bytes(SaveStatistics.savePath) == before, "The unsupported save was modified.")
		quit(1 if _failed else 0)
		return
	if OS.get_cmdline_user_args().has("verify-reload"):
		var loaded: StatisticsData = saves.getStatistics()
		_check(loaded != null, "Statistics were not loaded in a new process.")
		if loaded != null:
			_check(loaded.enemiesDefeated.get("Spider", 0) == 1, "Enemy counts were not persisted.")
			_check(loaded.levelsLost == 1 and loaded.lossesByLevel.get("23", 0) == 1, "Level losses were not persisted.")
			_check(loaded.livesLostByEnemy.get("Chameleon", 0) == 1, "Life losses were not persisted.")
			_check(loaded.playtimeSeconds >= 30.0, "Playtime was not persisted.")
		quit(1 if _failed else 0)
		return

	saves._saveStatistics.statistics = StatisticsData.new()
	saves._saveStatistics.version = SaveStatistics.CURRENT_VERSION
	saves._statisticsDirty = true
	var stats: StatisticsData = saves.getStatistics()
	var gameManager = root.get_node("GameManager")
	var config = load("res://Scripts/Resources/configResource.gd").new()
	config.enableEquationTyping = true
	gameManager.setConfiguration(config, false)
	gameManager._levelInfo = load("res://Scripts/Resources/LevelSaveInfo.gd").new()

	var levelScene: PackedScene = load("res://Scenes/Levels/Level.tscn")
	var level = levelScene.instantiate()
	level.setup({"levelNumber": 23})
	root.add_child(level)
	level._startTimerFinished = true
	level._enemySpawnerPrepared = true
	level._tryStartLevel()
	level.enemySpawnManager.stopLevelActivity()
	_check(stats.levelsStarted == 1, "Starting a level was not counted.")
	level._saveCurrentLevel()
	level.queue_free()
	await process_frame

	level = levelScene.instantiate()
	level.setup({"levelNumber": 23})
	root.add_child(level)
	level._startTimerFinished = true
	level._enemySpawnerPrepared = true
	level._tryStartLevel()
	level.enemySpawnManager.stopLevelActivity()
	_check(stats.levelsStarted == 1, "Returning from options counted a second attempt.")

	var enemies: Node = level.enemySpawnManager.enemies
	var equation := {"text": "x + 1 = 2", "answer": 1, "contentLevel": 5, "difficultyLevel": 1}
	var spider = _spawn(enemies, "Spider", equation)
	spider.destroy()
	spider.destroy()
	_check(stats.enemiesDefeated.get("Spider", 0) == 1, "A Spider defeat must be counted once.")

	var beetle = _spawn(enemies, "Beetle", equation)
	beetle.destroy()
	_check(stats.enemiesDefeated.get("Beetle", 0) == 0, "A Beetle's first hit is not a defeat.")
	beetle.destroy()
	_check(stats.enemiesDefeated.get("Beetle", 0) == 1, "A Beetle's second hit must count as a defeat.")

	var gecko = _spawn(enemies, "Gecko", equation)
	gecko.destroy()
	_check(stats.enemiesDefeated.get("Gecko", 0) == 1, "A Gecko defeat was not counted.")
	var minor: Node
	for child in enemies.get_children():
		if child.scene_file_path.get_file().get_basename() == "MinorGecko":
			minor = child
			break
	_check(minor != null, "The Gecko did not create its children.")
	if minor != null:
		minor.destroy()
		_check(stats.enemiesDefeated.get("MinorGecko", 0) == 1, "A minor Gecko defeat was not counted separately.")

	var chameleon = _spawn(enemies, "Chameleon", equation)
	chameleon._start_tongue_attack(level.moth)
	_check(level.health.life == 2, "The Chameleon did not take a life.")
	_check(stats.livesLostByEnemy.get("Chameleon", 0) == 1, "Chameleon damage was not attributed.")
	_check(stats.livesLostByContent.get("5", 0) == 1, "Damage was not attributed to the equation content.")
	chameleon._finish_tongue_attack()
	_check(stats.enemiesDefeated.get("Chameleon", 0) == 0, "A Chameleon leaving after attacking is not a defeat.")

	var bat = _spawn(enemies, "Bat", equation)
	bat.state = bat.State.ATTACK
	bat._on_hit_area_body_entered(level.moth)
	_check(stats.livesLostByEnemy.get("Bat", 0) == 1 and level.health.life == 1, "Bat damage was not attributed.")

	var attacker = _spawn(enemies, "Gecko", equation)
	attacker._start_attack(level.moth)
	_check(stats.livesLostByEnemy.get("Gecko", 0) == 1 and level.health.life == 0, "Gecko damage was not attributed.")
	level.moth.takeDamageFunction(attacker)
	_check(stats.livesLostByEnemy.get("Gecko", 0) == 1, "Damage after the last life must not be counted.")
	level.health.life = 3
	var frog = _spawn(enemies, "Frog", equation)
	frog.global_position = level.moth.global_position + Vector2(0, -50)
	frog._completedJumps = frog.FIRST_ATTACK_JUMPS_REQUIRED
	frog._try_tongue_attack()
	_check(stats.livesLostByEnemy.get("Frog", 0) == 1 and level.health.life == 2, "Frog damage was not attributed.")
	var spiderAttacker = _spawn(enemies, "Spider", equation)
	spiderAttacker.process_mode = Node.PROCESS_MODE_ALWAYS
	spiderAttacker.global_position = level.moth.global_position
	spiderAttacker._attackTarget = level.moth
	spiderAttacker._attackPhase = spiderAttacker.AttackPhase.APPROACH
	spiderAttacker._attack_move()
	_check(stats.livesLostByEnemy.get("Spider", 0) == 1 and level.health.life == 1, "Spider damage was not attributed.")
	level._levelDefeat()
	level._levelDefeat()
	_check(stats.levelsLost == 1 and stats.lossesByLevel.get("23", 0) == 1, "A level loss must be counted once.")
	_check(stats.getLevelsWithMostLosses() == ["23"], "The level with most losses is incorrect.")
	_check(stats.getHardestContents() == ["5"], "The hardest content is incorrect.")
	_check(stats.getEnemiesWithMostLivesTaken().size() == 5, "Tied enemy damage counts must all be returned.")

	var beforePause: float = stats.playtimeSeconds
	paused = true
	await create_timer(0.1, true).timeout
	_check(is_equal_approx(stats.playtimeSeconds, beforePause), "Playtime increased while the game was paused.")
	paused = false
	saves._process(30.0)
	_check(stats.playtimeSeconds >= 30.0 and stats.getPlaytimeHours() > 0.0, "Playtime was not accumulated.")
	_check(saves.saveStatistics() == OK, "Could not persist statistics.")
	level.queue_free()
	await process_frame

	level = levelScene.instantiate()
	level.setup({"levelNumber": 22})
	root.add_child(level)
	level._saveCurrentLevel()
	level.queue_free()
	await process_frame
	level = levelScene.instantiate()
	level.setup({"levelNumber": 22})
	root.add_child(level)
	level._startTimerFinished = true
	level._enemySpawnerPrepared = true
	level._tryStartLevel()
	level.enemySpawnManager.stopLevelActivity()
	_check(stats.levelsStarted == 2, "Returning to an unstarted attempt must count it when it starts.")
	level._levelCompleted()
	level._levelCompleted()
	_check(stats.levelsCompleted == 1 and stats.completionsByLevel.get("22", 0) == 1, "A completion must be counted once.")
	level.queue_free()
	await process_frame
	print("Statistics tests passed." if not _failed else "Statistics tests failed.")
	quit(1 if _failed else 0)

func _spawn(parent: Node, enemyType: String, equation: Dictionary) -> Node:
	var path: String = root.get_node("LevelService").returnEnemyPath(enemyType)
	var scene: PackedScene = load(path)
	var enemy = scene.instantiate()
	enemy.setup(5, [1], equation.duplicate())
	parent.add_child(enemy)
	return enemy
