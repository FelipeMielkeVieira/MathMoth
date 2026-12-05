extends SceneTree

var _damageCount: int = 0

func _init() -> void:
	call_deferred("_run_tests")

func _on_moth_damage() -> void:
	_damageCount += 1

func _seed_attack_roll(shouldAttack: bool) -> void:
	for seedValue in range(100):
		seed(seedValue)
		if (randf() < 0.5) == shouldAttack:
			seed(seedValue)
			return
	push_error("Could not find a seed for an attack roll.")

func _run_tests() -> void:
	var mothScene: PackedScene = load("res://Scenes/Characters/Moth/Moth.tscn")
	var batScene: PackedScene = load("res://Scenes/Characters/Bat/Bat.tscn")
	var managerScene: PackedScene = load("res://Scenes/Levels/EnemySpawnManager/EnemySpawnManager.tscn")
	var moth = mothScene.instantiate()
	root.add_child(moth)
	moth.global_position = Vector2(320, 280)
	moth.takeDamage.connect(_on_moth_damage)

	var manager = managerScene.instantiate()
	root.add_child(manager)
	manager.levelInfo = root.get_node("LevelService").returnLevel(22)
	manager.startup()
	for attempt in range(100):
		if manager._isPrepared or manager._enemyLoadFailureReported:
			break
		await create_timer(0.05).timeout
	if not manager._isPrepared or not manager._enemyObjectDict.has("Bat"):
		push_error("Level 22 could not load its Bat scene.")
		quit(1)
		return
	manager._startWave(1)
	manager._spawnEnemy()
	var spawnedBat = manager.enemies.get_child(0)
	if spawnedBat.scene_file_path != "res://Scenes/Characters/Bat/Bat.tscn":
		push_error("Level 22 did not spawn a Bat in its first wave.")
		quit(1)
		return
	spawnedBat.queue_free()
	manager.spawnTimer.stop()
	await process_frame
	var delayProbe = batScene.instantiate()
	delayProbe.setup(5, [1], {"text": "x + 1 = 2", "answer": 1, "contentLevel": 5, "difficultyLevel": 1})
	root.add_child(delayProbe)
	delayProbe.set_physics_process(false)
	var delayBounds: Rect2 = delayProbe._get_roam_bounds()
	var delaysSeen: Array[int] = []
	seed(2501)
	for attempt in range(100):
		delayProbe.global_position = Vector2(delayBounds.get_center().x, delayBounds.position.y)
		delayProbe._enteredScreen = false
		delayProbe._physics_process(1.0 / 60.0)
		var delay: float = delayProbe.attackTimer.wait_time
		if delay < 10.0 or delay > 16.0 or delay != floorf(delay):
			push_error("Bat generated an initial delay outside the inclusive 10–16 second range.")
			quit(1)
			return
		if not delaysSeen.has(int(delay)):
			delaysSeen.append(int(delay))
		delayProbe.attackTimer.stop()
	if not delaysSeen.has(10) or not delaysSeen.has(16) or delaysSeen.size() < 2:
		push_error("Bat initial delays did not vary across the configured range.")
		quit(1)
		return
	delayProbe.queue_free()
	await process_frame
	manager.enemies.process_mode = Node.PROCESS_MODE_INHERIT
	var bat = batScene.instantiate()
	bat.setup(5, [1], {"text": "x + 1 = 2", "answer": 1, "contentLevel": 5, "difficultyLevel": 1})
	manager.enemies.add_child(bat)
	bat.global_position = Vector2(320, -63)
	var initialFrame: int = bat.sprite.frame
	await create_timer(0.25).timeout
	if not bat.sprite.is_playing() or bat.sprite.frame == initialFrame:
		push_error("The Bat's flying animation did not advance.")
		quit(1)
		return
	for frame in range(90):
		await physics_frame
	if not bat._enteredScreen or bat.attackTimer.is_stopped() or bat.state != bat.State.NORMAL:
		push_error("Bat must enter the screen before starting its attack timer.")
		quit(1)
		return
	if bat.attackTimer.wait_time < 10.0 or bat.attackTimer.wait_time > 16.0 or bat._attackRollsStarted:
		push_error("Bat must start with a random delay between 10 and 16 seconds.")
		quit(1)
		return
	var bounds: Rect2 = bat._get_roam_bounds()
	if not bounds.has_point(bat.global_position) or not is_equal_approx(bat.velocity.length(), bat.speed):
		push_error("Bat must roam inside the screen at its configured speed.")
		quit(1)
		return
	if bounds.end.y > moth.global_position.y - bat.MOTH_ROAM_CLEARANCE:
		push_error("Bat roaming bounds must leave space around the Moth.")
		quit(1)
		return
	for attempt in range(100):
		bat._choose_roam_target(bounds)
		if bat._roamTarget.y > moth.global_position.y - bat.MOTH_ROAM_CLEARANCE:
			push_error("Bat chose a roaming target too close to the Moth.")
			quit(1)
			return

	paused = true
	var timeBeforePause: float = bat.attackTimer.time_left
	var frameBeforePause: int = bat.sprite.frame
	await create_timer(0.15, true).timeout
	if not is_equal_approx(timeBeforePause, bat.attackTimer.time_left) or bat.sprite.frame != frameBeforePause:
		push_error("Bat attack timer or flying animation continued while paused.")
		quit(1)
		return
	paused = false

	var savedStates: Array[Dictionary] = manager.returnEnemyStates()
	var savedState: Dictionary = savedStates[0]["batState"]
	manager.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	bat.queue_free()
	await process_frame
	manager._existingEnemyStates = savedStates
	manager._restoreExistingEnemies()
	bat = manager.enemies.get_child(0)
	if (
		not bat._enteredScreen
		or bat._roamTarget != savedState["roamTarget"]
		or bat._attackRollsStarted
		or absf(bat.attackTimer.time_left - float(savedState["attackTimeLeft"])) > 0.05
	):
		push_error("Restored Bat did not retain its roaming target and attack timer.")
		quit(1)
		return
	manager.enemies.process_mode = Node.PROCESS_MODE_INHERIT
	bat.set_physics_process(true)
	var positionBeforeRoaming: Vector2 = bat.global_position
	for frame in range(40):
		await physics_frame
	if bat.global_position.distance_to(positionBeforeRoaming) < 10.0 or not bounds.has_point(bat.global_position):
		push_error("Restored Bat did not continue roaming inside the screen.")
		quit(1)
		return

	bat.set_physics_process(false)
	bat.global_position = Vector2(320, 80)
	for frame in range(3):
		await physics_frame
	seed(2501)
	bat._attackRollsStarted = true
	var attackCount: int = 0
	for attempt in range(10000):
		bat.attackTimer.stop()
		bat._on_attack_timer_timeout()
		if bat.state == bat.State.ATTACK:
			attackCount += 1
			bat.state = bat.State.NORMAL
		elif not is_equal_approx(bat.attackTimer.wait_time, 1.0):
			push_error("A failed attack roll must retry after one second.")
			quit(1)
			return
	if attackCount < 4700 or attackCount > 5300:
		push_error("Attack roll frequency was not approximately 50%%: %d / 10000." % attackCount)
		quit(1)
		return
	bat.attackTimer.stop()

	# Contact during roaming must not cause damage, even if the charge starts while overlapping.
	bat.global_position = moth.global_position
	for frame in range(3):
		await physics_frame
	if _damageCount != 0:
		push_error("A roaming Bat damaged the Moth.")
		quit(1)
		return
	bat._attackRollsStarted = false
	bat.attackTimer.start(0.1)
	await create_timer(0.2).timeout
	if bat.state != bat.State.NORMAL or not bat._attackRollsStarted or _damageCount != 0:
		push_error("Bat must wait one second after its initial delay before its first roll.")
		quit(1)
		return
	if bat.attackTimer.is_stopped() or not is_equal_approx(bat.attackTimer.wait_time, 1.0):
		push_error("Bat did not schedule its first one-second attack roll.")
		quit(1)
		return

	savedStates = manager.returnEnemyStates()
	savedState = savedStates[0]["batState"]
	manager.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	bat.queue_free()
	await process_frame
	manager._existingEnemyStates = savedStates
	manager._restoreExistingEnemies()
	bat = manager.enemies.get_child(0)
	if not bat._attackRollsStarted or absf(bat.attackTimer.time_left - float(savedState["attackTimeLeft"])) > 0.05:
		push_error("Restored Bat lost its attack-roll phase or remaining time.")
		quit(1)
		return
	manager.enemies.process_mode = Node.PROCESS_MODE_INHERIT
	bat.set_physics_process(false)
	for frame in range(3):
		await physics_frame
	_seed_attack_roll(false)
	bat.attackTimer.start(0.1)
	await create_timer(0.2).timeout
	if bat.state != bat.State.NORMAL or _damageCount != 0 or bat.attackTimer.is_stopped():
		push_error("A failed attack roll must keep the Bat roaming and schedule another roll.")
		quit(1)
		return
	_seed_attack_roll(true)
	await create_timer(0.5).timeout
	if bat.state != bat.State.NORMAL or _damageCount != 0:
		push_error("The Bat retried its attack in less than one second.")
		quit(1)
		return
	await create_timer(0.6).timeout
	if bat.state != bat.State.ATTACK or _damageCount != 1:
		push_error("Bat did not damage the overlapping Moth on its next successful roll.")
		quit(1)
		return
	if bat.canReceiveEquationHit():
		push_error("A Bat that has hit the Moth must not be targetable.")
		quit(1)
		return
	bat._on_hit_area_body_entered(moth)
	if _damageCount != 1:
		push_error("Bat damaged the Moth more than once.")
		quit(1)
		return

	savedStates = manager.returnEnemyStates()
	manager.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	bat.queue_free()
	await process_frame
	manager._existingEnemyStates = savedStates
	manager._restoreExistingEnemies()
	bat = manager.enemies.get_child(0)
	if bat.state != bat.State.ATTACK or not bat._hasHitMoth or bat.canReceiveEquationHit() or not bat.attackTimer.is_stopped():
		push_error("Restored Bat lost its post-hit attack state.")
		quit(1)
		return
	bat._on_hit_area_body_entered(moth)
	if _damageCount != 1:
		push_error("Restored Bat damaged the Moth twice.")
		quit(1)
		return
	bat.queue_free()
	await process_frame

	# Charge from a distance using the real physics collision.
	manager.enemies.process_mode = Node.PROCESS_MODE_INHERIT
	bat = batScene.instantiate()
	bat.setup(5, [1], {"text": "x + 1 = 2", "answer": 1, "contentLevel": 5, "difficultyLevel": 1})
	manager.enemies.add_child(bat)
	bat.global_position = Vector2(320, 80)
	bat._enteredScreen = true
	bat._attackRollsStarted = true
	bat.set_physics_process(false)
	_seed_attack_roll(true)
	bat.attackTimer.start(0.1)
	await create_timer(0.2).timeout
	if bat.state != bat.State.ATTACK or bat._hasHitMoth or not bat.canReceiveEquationHit() or _damageCount != 1:
		push_error("Bat must start charging before dealing damage.")
		quit(1)
		return
	savedStates = manager.returnEnemyStates()
	manager.enemies.process_mode = Node.PROCESS_MODE_DISABLED
	bat.queue_free()
	await process_frame
	manager._existingEnemyStates = savedStates
	manager._restoreExistingEnemies()
	bat = manager.enemies.get_child(0)
	manager.enemies.process_mode = Node.PROCESS_MODE_INHERIT
	bat.set_physics_process(true)
	for frame in range(100):
		await physics_frame
	if _damageCount != 2 or not bat._hasHitMoth:
		push_error("Bat charge did not reach and damage the Moth.")
		quit(1)
		return
	bat.destroy()
	if not bat.attackTimer.is_stopped() or not bat._isDying:
		push_error("Destroying a Bat did not stop its attack timer.")
		quit(1)
		return

	var doomedBat = batScene.instantiate()
	doomedBat.setup(5, [1], {"text": "x + 1 = 2", "answer": 1, "contentLevel": 5, "difficultyLevel": 1})
	manager.enemies.add_child(doomedBat)
	doomedBat.attackTimer.start(0.1)
	doomedBat.destroy()
	await create_timer(0.2).timeout
	if not doomedBat.attackTimer.is_stopped() or _damageCount != 2:
		push_error("A destroyed Bat must not attack after its timer expires.")
		quit(1)
		return

	manager.queue_free()
	moth.queue_free()
	await create_timer(0.5).timeout
	print("Bat behavior tests passed.")
	quit(0)
