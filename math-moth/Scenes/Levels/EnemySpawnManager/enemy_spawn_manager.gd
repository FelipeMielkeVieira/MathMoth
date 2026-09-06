extends Node2D

@onready var spawnPoints: Node2D = $SpawnPoints

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _spawnEnemy() -> void:
	var spawnPoint = spawnPoints.pick_random()

	#var enemy = enemyScene.instantiate()

	#$"../Enemies".add_child(enemy)

	#enemy.global_position = spawnPoint.global_position
