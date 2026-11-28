extends Enemy

const minorGecko = preload("res://Scenes/Characters/Gecko/MinorGecko/MinorGecko.tscn")
const MINOR_GECKO_SPAWN_HEIGHT_OFFSET: float = 75.0

func _ready() -> void:
	speed = 9.0
	super._ready()

func destroy() -> void:
	if _isDying:
		return
	_isDying = true
	_disable_hit_area()
	_createChildren()
	defeated.emit(self)
	death_started.emit(self)
	queue_free()

func _createChildren() -> void:
	var spawnPosition: Vector2 = global_position
	var minorGeckoDifficulties: Array = _getMinorGeckoDifficulties()

	var gecko01: Node2D = minorGecko.instantiate()
	gecko01.setup(_equationContent, minorGeckoDifficulties, {}, {}, _equationOperator)
	gecko01.movementSpeedMultiplier = movementSpeedMultiplier
	get_parent().add_child(gecko01)
	gecko01.global_position = spawnPosition
	gecko01.animateSpawn(spawnPosition + Vector2.LEFT * 30 + Vector2.UP * MINOR_GECKO_SPAWN_HEIGHT_OFFSET)
	
	var gecko02: Node2D = minorGecko.instantiate()
	gecko02.setup(_equationContent, minorGeckoDifficulties, {}, {}, _equationOperator)
	gecko02.movementSpeedMultiplier = movementSpeedMultiplier
	get_parent().add_child(gecko02)
	gecko02.global_position = spawnPosition
	gecko02.animateSpawn(spawnPosition + Vector2.RIGHT * 30 + Vector2.UP * MINOR_GECKO_SPAWN_HEIGHT_OFFSET)

func _getMinorGeckoDifficulties() -> Array:
	var parentEquation: Equation = returnEquationObject()
	if parentEquation == null:
		return _equationContentDifficulties.duplicate()

	var lowerDifficulty: int = parentEquation.difficultyLevel - 1
	if (
		lowerDifficulty > 0
		and MathService.hasQuestionForCurrentLevel(_equationContent, [lowerDifficulty])
	):
		return [lowerDifficulty]
	return [parentEquation.difficultyLevel]
