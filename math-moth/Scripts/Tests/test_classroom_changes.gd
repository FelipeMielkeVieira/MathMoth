extends SceneTree

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var font: Font = load("res://Assets/Fonts/PixelPurl.ttf")
	if not font.has_char(0x00e7):
		push_error("The tutorial font does not support lowercase ç.")
		quit(1)
		return

	var background = load("res://Scenes/Levels/BackgroundCanvas/BackgroundCanvas.tscn").instantiate()
	root.add_child(background)
	background.startLevel()
	background.windowSpawningEnabled = false
	background._timeUntilNextWindow = 0.0
	background._physics_process(1.0)
	if not background._activeWindows.is_empty():
		push_error("A window spawned after spawning was disabled.")
		quit(1)
		return
	background.windowSpawningEnabled = true
	background._physics_process(1.0)
	if background._activeWindows.size() != 1:
		push_error("Windows no longer spawn before the last wave.")
		quit(1)
		return
	background.animateLevelCompletion()
	await create_timer(0.4).timeout
	if background.windowLayer.modulate.a > 0.01:
		push_error("Existing windows must fade before the ceiling arrives.")
		quit(1)
		return
	background.queue_free()

	var menu = load("res://Scenes/UI/MainMenu/MainMenu.tscn").instantiate()
	root.add_child(menu)
	menu._createMenuMoth()
	if menu._menuMoth.position.x >= 0.0 or menu._menuMoth.get_index() >= menu.playButton.get_index():
		push_error("The menu moth must enter from offscreen behind the buttons.")
		quit(1)
		return
	var startPosition: Vector2 = menu._menuMoth.position
	for frame in range(60):
		menu._process(1.0 / 60.0)
	if menu._menuMoth.position.x <= startPosition.x:
		push_error("The menu moth did not fly into the screen.")
		quit(1)
		return
	menu.queue_free()

	var info = load("res://Scenes/UI/ConfigurationMenu/setting_info.gd").new()
	var tooltip = info._make_custom_tooltip("Teste")
	if tooltip.get_child(0).get_child(0).text != "Teste":
		push_error("The settings tooltip did not display its description.")
		quit(1)
		return
	tooltip.free()
	info.free()

	var config = load("res://Scripts/Resources/configResource.gd").new()
	root.get_node("GameManager").setConfiguration(config, false)
	var options = load("res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn").instantiate()
	root.add_child(options)
	if options.get_node("MainPanel/WindowBlock/VSyncInfo").tooltip_text.is_empty() or options.get_node("MainPanel/GameplayBlock/TypingModeInfo").tooltip_text.is_empty():
		push_error("The settings explanations are missing.")
		quit(1)
		return
	for pair in [
		["MainPanel/WindowBlock/VSyncInfo", "MainPanel/WindowBlock/VSyncCheckbox"],
		["MainPanel/GameplayBlock/TypingModeInfo", "MainPanel/GameplayBlock/TypingModeCheckbox"]
	]:
		var infoLabel: Label = options.get_node(pair[0])
		var checkbox: CheckBox = options.get_node(pair[1])
		if (
			infoLabel.text != "?"
			or infoLabel.mouse_filter != Control.MOUSE_FILTER_STOP
			or not is_equal_approx(
				infoLabel.get_global_rect().get_center().y,
				checkbox.get_global_rect().get_center().y
			)
		):
			push_error("The settings info label must accept hover and align with its checkbox.")
			quit(1)
			return
	options.queue_free()

	var animation = load("res://Scenes/Levels/RecognizedNumberAnimation/RecognizedNumberAnimation.tscn").instantiate()
	animation.setup("67", 1)
	root.add_child(animation)
	await create_timer(0.56).timeout
	if is_zero_approx(animation.numberLabel.rotation):
		push_error("The successful 67 animation did not rotate.")
		quit(1)
		return
	animation.queue_free()
	var tutorial = load("res://Scenes/Levels/Tutorial/Tutorial.tscn").instantiate()
	root.add_child(tutorial)
	tutorial._introStepIndex = 6
	var equation: Control = tutorial._spider._equationComponent
	for initiallyVisible in [true, false]:
		equation.visible = initiallyVisible
		tutorial._on_book_button_pressed()
		if equation.visible:
			push_error("The tutorial book must hide the enemy equation.")
			quit(1)
			return
		tutorial._closeBookPopup()
		if equation.visible != initiallyVisible:
			push_error("The tutorial book must restore the equation's previous visibility.")
			quit(1)
			return
	tutorial.queue_free()
	await process_frame
	print("Classroom change tests passed.")
	quit(0)
