## Autoload Class used to Manage the main game functions, such as saving and storing all main data
##
## Public method [method hasInitializationFinished] is used to verify if the class has finished loading its save functions
extends Node

## General Game configuration
var _config: Configuration

## Indicates whether the game initialization has been completed (function _loadSave)
var _initializationFinished: bool = false

## RETIRAR
var spiderOn: bool = true
var lizardOn: bool = false
var batOn: bool = false
var frogOn: bool = false
var beetleOn: bool = false
var chameleonOn: bool = false
var spawnTime: float = 5

var questions01: bool = true
var questions02: bool = false

func _ready() -> void:
	_loadSave()

## This function is used to load a saved Game File when entering the game.
## If there is no save file, creates a new save
func _loadSave() -> void:
	
	# Getting the save configuration
	_config = await SaveGameService.returnConfigAsync()
	
	# Loading saved configuration
	ConfigurationService.loadConfig(_config)
	
	_initializationFinished = true
	SaveGameService.saveConfig(_config)

## This function returns whether the main game initialization has finished loading
func hasInitializationFinished() -> bool:
	return _initializationFinished

## Returns the current player Configuration
func getConfiguration() -> Configuration:
	return _config
	
## Saves a [param config] parameter
func setConfiguration(config: Configuration) -> void:
	_config = config
	SaveGameService.saveConfig(_config)
