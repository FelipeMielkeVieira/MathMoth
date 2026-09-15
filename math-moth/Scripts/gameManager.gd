## Autoload Class used to Manage the main game functions, such as saving and storing all main data
##
## Public method [method hasInitializationFinished] is used to verify if the class has finished loading its save functions
extends Node

## General Game configuration
var _config: Configuration

## Indicates whether the game initialization has been completed (function _loadSave)
var _initializationFinished: bool = false

var backend_pid: int = -1

func _enter_tree() -> void:
	var exe_name = "mathmoth_backend.exe"
	var base_dir = ""
	
	if OS.has_feature("editor"):
		base_dir = ProjectSettings.globalize_path("res://backend/dist/")
	else:
		base_dir = OS.get_executable_path().get_base_dir() + "/"

	var exe_path = base_dir + exe_name
	
	if FileAccess.file_exists(exe_path):
		backend_pid = OS.create_process(exe_path, [])
		print("Backend iniciado. PID: ", backend_pid)
	else:
		print("Backend executável não encontrado em: ", exe_path)

func _exit_tree() -> void:
	if backend_pid > 0:
		print("Encerrando backend PID: ", backend_pid)
		OS.kill(backend_pid)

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

func init() -> void:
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
