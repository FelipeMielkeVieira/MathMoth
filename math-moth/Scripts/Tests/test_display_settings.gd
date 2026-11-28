extends SceneTree

var _failed: bool = false

func _init() -> void:
	call_deferred("_run_tests")

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		_failed = true

func _run_tests() -> void:
	var testDataDir: String = OS.get_environment("MATHMOTH_TEST_USER_DIR").replace("\\", "/")
	var userDataDir: String = OS.get_user_data_dir().replace("\\", "/")
	if testDataDir.is_empty() or not userDataDir.begins_with(testDataDir + "/"):
		push_error("Display tests require an isolated Godot user data directory.")
		quit(1)
		return

	var service = load("res://Scripts/Services/configService.gd")
	_check(service.fitWindowResolution(Vector2i(1280, 720), Vector2i(1920, 1000)) == Vector2i(1280, 720), "A fitting resolution must not change.")
	_check(service.fitWindowResolution(Vector2i(1920, 1080), Vector2i(1000, 700)) == Vector2i(1000, 562), "Oversized resolutions must fit without stretching.")
	_check(service.fitWindowResolution(Vector2i.ZERO, Vector2i(800, 560)) == Vector2i(640, 360), "An unset resolution must use the design size.")
	var usable := Rect2i(Vector2i(-1920, 50), Vector2i(1920, 1000))
	var position: Vector2i = service.centeredWindowPosition(usable, Vector2i(1296, 759), Vector2i(8, 31))
	_check(position == Vector2i(-1600, 201), "Window centering must account for the monitor origin and decorations.")
	var oversized := Rect2i(Vector2i(-100, 25), Vector2i(101, 99))
	_check(service.centeredWindowPosition(oversized, Vector2i(102, 104), Vector2i.ZERO) == Vector2i(-100, 23), "Window centering must preserve truncation for negative odd differences.")

	var config = load("res://Scripts/Resources/configResource.gd").new()
	config.enableEquationTyping = true
	root.get_node("GameManager").setConfiguration(config, false)
	var menu = load("res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn").instantiate()
	root.add_child(menu)
	var combo: OptionButton = menu._resolutionComboBox
	combo.clear()
	menu._populateWindowedResolutions(Vector2i(784, 520), Vector2i(1920, 1080))
	_check(combo.item_count > 0, "A small monitor must have a windowed option.")
	_check(menu._hasResolutionOption(Vector2i(640, 360)), "The design size must be offered on a small monitor.")
	var fitted: Vector2i = service.fitWindowResolution(Vector2i(1920, 1080), Vector2i(784, 520))
	_check(menu._hasResolutionOption(fitted), "A fitted custom resolution must be offered.")
	for index in range(combo.item_count):
		var size: Vector2i = combo.get_item_metadata(index)
		_check(size.x <= 784 and size.y <= 520, "A windowed option exceeds the available screen.")
	menu._selectResolutionComboBox(fitted)
	_check(combo.get_item_metadata(combo.selected) == fitted, "A custom resolution must remain selected.")
	combo.clear()
	menu._addResolutionOption(Vector2i(2560, 1600))
	_check(combo.get_item_text(0) == "2560x1600", "Unlisted fullscreen resolutions must have a visible label.")
	combo.clear()
	menu._addResolutionOption(Vector2i(100000, 100000))
	config.windowMode = Constants.WindowMode.WINDOWED
	menu._changeResolution(0)
	_check(combo.get_item_metadata(combo.selected) == config.resolution, "A newly fitted resolution must be selected when the available screen changes.")
	menu.queue_free()
	await process_frame
	print("Display settings tests passed." if not _failed else "Display settings tests failed.")
	quit(1 if _failed else 0)
