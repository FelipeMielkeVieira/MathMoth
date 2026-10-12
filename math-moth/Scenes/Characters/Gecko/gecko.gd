extends Enemy

const minorGecko = preload("res://Scenes/Characters/Gecko/MinorGecko/MinorGecko.tscn")
const MINOR_GECKO_SPAWN_HEIGHT_OFFSET: float = 40.0

func _ready() -> void:
	speed = 20.0
	super._ready()

func destroy() -> void:
	
	_createChildren()
	queue_free()

func _createChildren() -> void:
	var spawnPosition: Vector2 = global_position
	var minorGeckoDifficulties: Array = _getMinorGeckoDifficulties()

	var gecko01: Node2D = minorGecko.instantiate()
	gecko01.setup(_equationContent, minorGeckoDifficulties)
	get_parent().add_child(gecko01)
	gecko01.global_position = spawnPosition
	gecko01.animateSpawn(spawnPosition + Vector2.LEFT * 30 + Vector2.UP * MINOR_GECKO_SPAWN_HEIGHT_OFFSET)
	
	var gecko02: Node2D = minorGecko.instantiate()
	gecko02.setup(_equationContent, minorGeckoDifficulties)
	get_parent().add_child(gecko02)
	gecko02.global_position = spawnPosition
	gecko02.animateSpawn(spawnPosition + Vector2.RIGHT * 30 + Vector2.UP * MINOR_GECKO_SPAWN_HEIGHT_OFFSET)

func _getMinorGeckoDifficulties() -> Array:
	if _equationContentDifficulties.size() < 2:
		return _equationContentDifficulties.duplicate()

	var highestDifficulty: int = _equationContentDifficulties[0]
	for difficulty: int in _equationContentDifficulties:
		highestDifficulty = maxi(highestDifficulty, difficulty)

	var lowerDifficulties: Array = _equationContentDifficulties.filter(
		func(difficulty: int) -> bool:
			return difficulty < highestDifficulty
	)
	if lowerDifficulties.is_empty():
		return _equationContentDifficulties.duplicate()
	return lowerDifficulties
