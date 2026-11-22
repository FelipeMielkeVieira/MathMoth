## Class used to save and load the Configuration Save
##
## Public method [method save] saves the current configuration
## Static method [method saveExists] verifies if a Configuration save exists
## Static method [method loadSave] loads an existing Configuration save
extends Resource
class_name SaveConfig

## SavePath used for the configuration file
const savePath = "user://config.tres"

@export var version = 1
## Configuration object
@export var config: Configuration

## Saves the current Configuration object
func save() -> Error:
	var saveError: Error = ResourceSaver.save(self, savePath)
	if saveError != OK:
		push_error("Could not save configuration to '%s' (error %d)." % [savePath, saveError])
	return saveError

## Returns a Boolean value indicating if there is an existent Configuration save
static func saveExists() -> bool:
	return ResourceLoader.exists(savePath)

## Loads and returns a SaveConfig object saved on the SavePath
static func loadSave() -> SaveConfig:
	return ResourceLoader.load(
		savePath,
		"",
		ResourceLoader.CacheMode.CACHE_MODE_IGNORE
	) as SaveConfig
