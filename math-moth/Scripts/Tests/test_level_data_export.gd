extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var math = root.get_node("MathService")
	for packageNumber in range(1, 6):
		var path := "res://Data/Levels/package_%02d.json" % packageNumber
		if not FileAccess.file_exists(path) or not math.hasQuestion(packageNumber):
			push_error("Level data is missing or not loaded: " + path)
			quit(1)
			return
	print("Level data export tests passed.")
	quit(0)
