## Autoload class used to manage all save Resources
##
## Public method [method returnConfigAsync] returns a saved configuration when finished loading
## Public method [method saveConfig] saves a Configuration object passed as a parameter
extends Node
class_name SaveGame

## Object used to save the user configuration
var _saveConfig: SaveConfig
## Object used to save the current user's level information
var _saveLevel: SaveLevel
## Boolean value defining whether a saved config was loaded and stored in the SaveConfig variable
var _saveConfigLoaded: bool = false
## Signal used to allow the [method returnConfigAsync] method to return the SaveConfig data
signal _saveConfigSignal

var _saveLevelLoaded: bool = false
signal _saveLevelSignal

const STATISTICS_SAVE_INTERVAL: float = 30.0
var _saveStatistics: SaveStatistics
var _statisticsDirty: bool = false
var _statisticsSaveElapsed: float = 0.0

## Only calls the _loadSave methods inside the class
func _ready() -> void:
	_loadConfigSave()
	_loadLevelSave()
	_loadStatisticsSave()

func _process(delta: float) -> void:
	if _saveStatistics == null:
		return
	_saveStatistics.statistics.playtimeSeconds += delta
	_statisticsDirty = true
	_statisticsSaveElapsed += delta
	if _statisticsSaveElapsed >= STATISTICS_SAVE_INTERVAL:
		saveStatistics()

func _exit_tree() -> void:
	saveStatistics()

func _loadStatisticsSave() -> void:
	if not SaveStatistics.saveExists():
		_saveStatistics = SaveStatistics.new()
		_saveStatistics.version = SaveStatistics.CURRENT_VERSION
		_saveStatistics.statistics = StatisticsData.new()
		_statisticsDirty = true
		saveStatistics()
		return

	_saveStatistics = SaveStatistics.loadSave()
	if (
		_saveStatistics == null
		or _saveStatistics.statistics == null
		or _saveStatistics.version != SaveStatistics.CURRENT_VERSION
	):
		push_error("Statistics save is invalid or has an unsupported version; it will not be overwritten.")
		_saveStatistics = null

func getStatistics() -> StatisticsData:
	if _saveStatistics == null:
		return null
	return _saveStatistics.statistics

func saveStatistics() -> Error:
	_statisticsSaveElapsed = 0.0
	if _saveStatistics == null:
		return ERR_UNAVAILABLE
	if not _statisticsDirty:
		return OK
	var saveError: Error = _saveStatistics.save()
	if saveError == OK:
		_statisticsDirty = false
	return saveError

func recordLevelStarted() -> void:
	if _saveStatistics == null:
		return
	_saveStatistics.statistics.levelsStarted += 1
	_statisticsDirty = true

func recordLevelCompleted(levelNumber: int) -> void:
	if _saveStatistics == null:
		return
	_saveStatistics.statistics.levelsCompleted += 1
	_incrementStatistic(_saveStatistics.statistics.completionsByLevel, str(levelNumber))

func recordLevelLost(levelNumber: int) -> void:
	if _saveStatistics == null:
		return
	_saveStatistics.statistics.levelsLost += 1
	_incrementStatistic(_saveStatistics.statistics.lossesByLevel, str(levelNumber))

func recordEnemyDefeated(enemyType: String) -> void:
	if _saveStatistics == null:
		return
	_incrementStatistic(_saveStatistics.statistics.enemiesDefeated, enemyType)

func recordLifeLost(enemyType: String, contentNumber: int) -> void:
	if _saveStatistics == null:
		return
	_incrementStatistic(_saveStatistics.statistics.livesLostByEnemy, enemyType)
	_incrementStatistic(_saveStatistics.statistics.livesLostByContent, str(contentNumber))

func _incrementStatistic(counts: Dictionary, key: String) -> void:
	counts[key] = int(counts.get(key, 0)) + 1
	_statisticsDirty = true

## Loads the SaveConfig object, creating a new instance of it or getting a saved file
func _loadConfigSave() -> void:
	# No save file exists
	if not SaveConfig.saveExists():
		_saveConfig = SaveConfig.new()
		_saveConfig.config = ConfigurationService.createDefaultConfig()
		_saveConfig.save()
	else:
		# Loading the existing save
		_saveConfig = SaveConfig.loadSave()
		if _saveConfig == null or _saveConfig.config == null:
			push_warning("Configuration save is invalid; using default configuration.")
			_saveConfig = SaveConfig.new()
			_saveConfig.config = ConfigurationService.createDefaultConfig()

	# Allowing the "returnConfigAsync" method to return
	_saveConfigLoaded = true
	emit_signal("_saveConfigSignal")

func _loadLevelSave() -> void:
	# No save file exists
	if not SaveLevel.saveExists():
		_saveLevel = SaveLevel.new()
		_saveLevel.levelSave = LevelService.createDefaultLevelSave()
		_saveLevel.save()
	else:
		# Loading the existing save
		_saveLevel = SaveLevel.loadSave()
		if _saveLevel == null or _saveLevel.levelSave == null:
			push_warning("Level save is invalid; using default level progress.")
			_saveLevel = SaveLevel.new()
			_saveLevel.levelSave = LevelService.createDefaultLevelSave()
	
	_saveLevelLoaded = true
	emit_signal("_saveLevelSignal")

## When finished loading, returns the Configuration object saved in the system
func returnConfigAsync() -> Configuration:
	if not _saveConfigLoaded:
		await _saveConfigSignal
	return _saveConfig.config

## Saves a Configuration object passed as a parameter
func saveConfig(config: Configuration) -> void:
	_saveConfig.config = config
	_saveConfig.save()

func returnLevelInfoAsync() -> LevelSave:
	if not _saveLevelLoaded:
		await _saveLevelSignal
	return _saveLevel.levelSave

func saveLevel(levelSave: LevelSave) -> void:
	_saveLevel.levelSave = levelSave
	_saveLevel.save()
