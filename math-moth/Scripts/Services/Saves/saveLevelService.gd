## Class used to save and load the LevelSave Save
##
## Public method [method save] saves the current level information
## Static method [method saveExists] verifies if a LevelSave save exists
## Static method [method loadSave] loads an existing LevelSave save
extends Resource
class_name SaveLevel

## SavePath used for the configuration file
const savePath = "user://level.tres"

@export var version = 1
## LevelSave object
@export var levelSave: LevelSave

## Saves the current LevelSave object
func save() -> Error:
	var saveError: Error = ResourceSaver.save(self, savePath)
	if saveError != OK:
		push_error("Could not save level progress to '%s' (error %d)." % [savePath, saveError])
	return saveError

## Returns a Boolean value indicating if there is an existent LevelSave save
static func saveExists() -> bool:
	return ResourceLoader.exists(savePath)

## Loads and returns a SaveLevel object saved on the SavePath
static func loadSave() -> SaveLevel:
	return ResourceLoader.load(
		savePath,
		"",
		ResourceLoader.CacheMode.CACHE_MODE_IGNORE
	) as SaveLevel
