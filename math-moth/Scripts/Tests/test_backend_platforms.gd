extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var manager = root.get_node("GameManager")
	for platform in ["Windows", "Linux", "macOS"]:
		var expected := "mathmoth_backend.exe" if platform == "Windows" else "mathmoth_backend"
		if manager._backendExecutableName(platform) != expected:
			push_error("Incorrect backend executable name for " + platform)
			quit(1)
			return
	if not manager._backendExecutableName("Unknown").is_empty():
		push_error("Unsupported platforms must not select a backend executable.")
		quit(1)
		return
	print("Backend platform tests passed.")
	quit(0)
