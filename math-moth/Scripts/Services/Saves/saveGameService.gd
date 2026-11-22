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

## Only calls the _loadSave methods inside the class
func _ready() -> void:
	_loadConfigSave()
	_loadLevelSave()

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
