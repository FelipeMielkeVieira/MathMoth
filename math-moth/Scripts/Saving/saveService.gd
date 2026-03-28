extends Resource
class_name SaveGame

# Classe usada para funções de salvamento e carregamento de saves do jogo

const savePath = "user://save.tres"

@export var version = 1

@export var config: Config

func saveGame() -> void:
	ResourceSaver.save(self, savePath)

static func saveExists() -> bool:
	return ResourceLoader.exists(savePath)

static func loadSave() -> Resource:
	return ResourceLoader.load(savePath, "", ResourceLoader.CacheMode.CACHE_MODE_IGNORE)
