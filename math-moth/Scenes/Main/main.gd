extends Node

@onready var loadingScreen: Control = $LoadingScreen
var mainMenuPath: String = "Scenes/UI/MainMenu/MainMenu.tscn"

func _ready() -> void:
	# Initializes the GameManager loading
	GameManager.init()
	
	# Loads the MainMenu scene
	ResourceLoader.load_threaded_request(mainMenuPath)

func _process(_delta: float) -> void:
	
	# When the GameManager finishes loading, closes the loading screen and opens the MainMenu
	if GameManager.hasInitializationFinished() && loadingScreen:
		var mainMenuProgress: Array = [0]
		ResourceLoader.load_threaded_get_status(mainMenuPath, mainMenuProgress)
		
		if mainMenuProgress[0] >= 1:
			var mainMenu: Node = ResourceLoader.load_threaded_get(mainMenuPath).instantiate()
			add_child(mainMenu)
			
			loadingScreen.queue_free()
