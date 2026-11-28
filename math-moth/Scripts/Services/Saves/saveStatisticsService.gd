extends Resource
class_name SaveStatistics

const savePath: String = "user://statistics.tres"
const CURRENT_VERSION: int = 1

@export var version: int = 0
@export var statistics: StatisticsData

func save() -> Error:
	var saveError: Error = ResourceSaver.save(self, savePath)
	if saveError != OK:
		push_error("Could not save statistics to '%s' (error %d)." % [savePath, saveError])
	return saveError

static func saveExists() -> bool:
	return FileAccess.file_exists(savePath)

static func loadSave() -> SaveStatistics:
	return ResourceLoader.load(
		savePath,
		"",
		ResourceLoader.CacheMode.CACHE_MODE_IGNORE
	) as SaveStatistics
