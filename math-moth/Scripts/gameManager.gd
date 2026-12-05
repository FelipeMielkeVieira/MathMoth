## Autoload Class used to Manage the main game functions, such as saving and storing all main data
##
## Public method [method hasInitializationFinished] is used to verify if the class has finished loading its save functions
extends Node

## General Game configuration
var _config: Configuration

var _levelInfo: LevelSave

var _currentPlayingLevelInfo: PlayingLevelInfo
var debugUnlockLevels: bool = false

## Indicates whether the game initialization has been completed (function _loadSave)
signal initializationFinished

var _backend_pid: int = -1

func init() -> void:
	_loadSave()
	_runAPI()

func _runAPI() -> void:

	if _backend_pid > 0 and OS.is_process_running(_backend_pid):
		return

	var exe_name := _backendExecutableName(OS.get_name())
	if exe_name.is_empty():
		push_warning("Backend de reconhecimento nao disponivel para " + OS.get_name())
		return
	var base_dir = ""

	if OS.has_feature("editor"):
		base_dir = ProjectSettings.globalize_path("res://backend/dist/")
	else:
		base_dir = OS.get_executable_path().get_base_dir() + "/"

	var exe_path = base_dir + exe_name

	if not FileAccess.file_exists(exe_path):
		push_warning("Backend de reconhecimento nao encontrado: " + exe_path)
		return

	_backend_pid = OS.create_process(exe_path, [])
	if _backend_pid != -1:
		print("Backend iniciado. PID recebido: ", _backend_pid)
	else:
		print("Erro rodando backend. Iniciando modo de digitação automático")

func _backendExecutableName(platform: String) -> String:
	match platform:
		"Windows":
			return "mathmoth_backend.exe"
		"Linux", "macOS":
			return "mathmoth_backend"
		_:
			return ""

func stopAPI() -> void:
	if _backend_pid <= 0:
		return

	if OS.get_name() == "Windows":
		OS.execute("taskkill", ["/PID", str(_backend_pid), "/T", "/F"])
	elif OS.is_process_running(_backend_pid):
		OS.kill(_backend_pid)

	_backend_pid = -1

func _notification(what: int) -> void:

	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		stopAPI()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, false)

func _exit_tree() -> void:
	stopAPI()

func quitGame() -> void:
	stopAPI()
	get_tree().quit()

## This function is used to load a saved Game File when entering the game.
## If there is no save file, creates a new save
func _loadSave() -> void:
	
	# Getting the save configuration
	_config = await SaveGameService.returnConfigAsync()
	# Loading saved configuration
	ConfigurationService.loadConfig(_config)
	
	_levelInfo = await SaveGameService.returnLevelInfoAsync()
	
	SaveGameService.saveConfig(_config)
	
	initializationFinished.emit()

## Returns the current player Configuration
func getConfiguration() -> Configuration:
	return _config

## Returns the backend API PID. Used to verify if the API is running properly
func getBackendPID() -> int:
	return _backend_pid
	
## Saves a [param config] parameter
func setConfiguration(config: Configuration, saveToUser: bool = true) -> void:
	_config = config
	ConfigurationService.setAudioVolumes(config)
	if saveToUser:
		SaveGameService.saveConfig(_config)

func getLevelInfo() -> LevelSave:
	return _levelInfo

func setLevelInfo(levelSave: LevelSave) -> void:
	_levelInfo = levelSave
	SaveGameService.saveLevel(_levelInfo)

func getCurrentPlayingLevel() -> PlayingLevelInfo:
	return _currentPlayingLevelInfo

func setCurrentPlayingLevel(playingLevel: PlayingLevelInfo) -> void:
	_currentPlayingLevelInfo = playingLevel
