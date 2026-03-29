## Autoload class used to manage all save Resources
##
## Public method [method returnConfigAsync] returns a saved configuration when finished loading
## Public method [method saveConfig] saves a Configuration object passed as a parameter
extends Node
class_name SaveGame

## Object used to save the user configuration
var _saveConfig: SaveConfig
## Boolean value defining whether a saved config was loaded and stored in the SaveConfig variable
var _saveConfigLoaded: bool = false
## Signal used to allow the [method returnConfigAsync] method to return the SaveConfig data
signal _saveConfigSignal

## Only calls the _loadSave methods inside the class
func _ready() -> void:
	_loadConfigSave()

## Loads the SaveConfig object, creating a new instance of it or getting a saved file
func _loadConfigSave() -> void:
	# No save file exists
	if not SaveConfig.saveExists():
		_saveConfig = SaveConfig.new()
		_saveConfig.config = ConfigurationService.createDefaultConfig()
		_saveConfig.save()
	else:
		# Loading the existing save
		_saveConfig = SaveConfig.loadSave() as SaveConfig
	
	# Allowing the "returnConfigAsync" method to return
	_saveConfigLoaded = true
	emit_signal("_saveConfigSignal")

## When finished loading, returns the Configuration object saved in the system
func returnConfigAsync() -> Configuration:
	if not _saveConfigLoaded:
		await _saveConfigSignal
	return _saveConfig.config

## Saves a Configuration object passed as a parameter
func saveConfig(config: Configuration) -> void:
	_saveConfig.config = config
	_saveConfig.save()
