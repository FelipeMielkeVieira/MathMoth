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
		push_error("Audio tests require an isolated Godot user data directory.")
		quit(1)
		return

	var manager = root.get_node("GameManager")
	var saves = root.get_node("SaveGameService")
	var config := Configuration.new()
	_check(is_equal_approx(config.masterVolume, 0.5) and is_equal_approx(config.musicVolume, 0.5) and is_equal_approx(config.soundEffectsVolume, 0.5), "Default volumes must be centered.")
	config.masterVolume = 0.4
	config.musicVolume = 0.5
	config.soundEffectsVolume = 0.7
	config.enableEquationTyping = true
	manager.setConfiguration(config)
	for pair in [["Master", 0.4], ["Music", 0.5], ["SoundEffects", 0.7]]:
		var index: int = AudioServer.get_bus_index(pair[0])
		_check(index >= 0 and is_equal_approx(AudioServer.get_bus_volume_linear(index), pair[1]), "Audio level was not applied to %s." % pair[0])
	var saved: SaveConfig = SaveConfig.loadSave()
	_check(saved != null and is_equal_approx(saved.config.masterVolume, 0.4) and is_equal_approx(saved.config.musicVolume, 0.5) and is_equal_approx(saved.config.soundEffectsVolume, 0.7), "Audio settings were not saved.")
	var legacyFile := FileAccess.open("user://legacy_audio_config.tres", FileAccess.WRITE)
	legacyFile.store_string("[gd_resource type=\"Resource\" script_class=\"Configuration\" load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"res://Scripts/Resources/configResource.gd\" id=\"1\"]\n\n[resource]\nscript = ExtResource(\"1\")\nvsyncOn = false\n")
	legacyFile.close()
	var legacy: Configuration = load("user://legacy_audio_config.tres")
	_check(legacy != null and is_equal_approx(legacy.masterVolume, 0.5) and is_equal_approx(legacy.musicVolume, 0.5) and is_equal_approx(legacy.soundEffectsVolume, 0.5), "Old settings must receive the audio defaults.")
	ConfigurationService.loadConfig(saved.config)
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")), 0.5), "Loading settings must apply audio levels.")
	manager._levelInfo = await saves.returnLevelInfoAsync()

	var main = load("res://Scenes/Main/main.gd").new()
	main._setupMusic()
	main._sceneContainer = root
	main.remove_child(main._musicPlayer)
	root.add_child(main._musicPlayer)
	var player: AudioStreamPlayer = main._musicPlayer
	main._onGameInitializationFinished()
	_check(player.stream == main.MENU_MUSIC and player.playing and player.volume_linear < 0.001, "Startup music must begin silently before the main menu.")
	await create_timer(0.3, true).timeout
	var fadeVolume: float = player.volume_linear
	_check(fadeVolume > 0.0 and fadeVolume < 1.0, "Startup music must fade in gradually.")
	config.musicVolume = 0.2
	manager.setConfiguration(config, false)
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")), 0.2), "Changing music settings during the fade must update the music bus.")
	var beforeMenu: float = player.get_playback_position()
	main._onInitialLoadingFinished(true)
	_check(player.stream == main.MENU_MUSIC and player.playing and player.get_playback_position() >= beforeMenu and is_equal_approx(player.volume_linear, fadeVolume), "Skipping the startup animation must not restart or reset the music.")
	paused = true
	await create_timer(0.3, true).timeout
	_check(player.volume_linear > fadeVolume, "The startup fade must continue while the game is paused.")
	paused = false
	await create_timer(main.INITIAL_MUSIC_FADE_DURATION, true).timeout
	_check(is_equal_approx(player.volume_linear, 1.0) and is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")), 0.2), "The completed fade must respect the current music setting.")
	config.musicVolume = 0.5
	manager.setConfiguration(config, false)
	main._startInitialMusic()
	await create_timer(0.2, true).timeout
	main.changeMainScene(main._levelPath, false, {"levelNumber": 2})
	var level = main._currentScene
	_check(player.bus == &"Music" and player.stream == main.LEVEL_MUSIC and player.playing, "Level music was not started on the music bus.")
	_check(is_equal_approx(player.volume_linear, 1.0), "Switching tracks during the startup fade must restore full player gain.")
	_check(main.LEVEL_MUSIC.loop_mode != AudioStreamWAV.LOOP_DISABLED, "Level music must loop.")
	for effect in [level._correctAnswerPlayer, level._wrongAnswerPlayer, level._victoryPlayer, level._defeatPlayer, level._damagePlayer]:
		_check(effect.bus == &"SoundEffects", "A level effect is not on the effects bus.")
	for popupName in ["Book", "Pause"]:
		var beforePause: float = player.get_playback_position()
		if popupName == "Book":
			level._openBookPopup()
		else:
			level._togglePopup("Pause")
		await create_timer(0.4, true).timeout
		_check(paused and player.playing and not player.stream_paused and player.get_playback_position() > beforePause, "%s must not pause the music." % popupName)
		if popupName == "Book":
			level._closeBookPopup()
		else:
			level._togglePopup("Pause")

	level._togglePopup("Pause")
	var beforeOptions: float = player.get_playback_position()
	level._goToOptions()
	_check(main._currentScene.scene_file_path == main._optionsMenuPath and player.stream == main.LEVEL_MUSIC and player.playing, "Options opened from a level must keep level music.")
	_check(player.get_playback_position() >= beforeOptions, "Opening options restarted level music.")
	main._mainMenuScene()
	main.remove_child(main._loadingScreen)
	root.add_child(main._loadingScreen)
	for attempt in range(100):
		if main._currentLoadingScene.is_empty():
			break
		await create_timer(0.05, true).timeout
		main._process(0.05)
	_check(main._currentLoadingScene.is_empty() and player.stream == main.LEVEL_MUSIC and player.playing, "Returning to the level must keep its music.")
	_check(player.get_playback_position() >= beforeOptions, "Returning to the level restarted music.")
	manager.setCurrentPlayingLevel(null)
	main.changeMainScene(main._mainMenuPath)
	main._optionsMenuScene()
	_check(player.stream == main.MENU_MUSIC and player.playing, "Options opened from the main menu must keep menu music.")
	var optionsMenu: Node = main._currentScene
	var slider: HSlider = optionsMenu.get_node("MainPanel/SoundBlock/MasterVolumeSlider")
	var sliderBall: Texture2D = load("res://Assets/Sprites/UI/Botoes/Slider/SliderBall.png")
	for iconName in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_check(slider.get_theme_icon(iconName) == sliderBall, "The slider must use its ball sprite for %s." % iconName)
	var sliderTrack: StyleBox = slider.get_theme_stylebox("slider")
	_check(sliderTrack is StyleBoxTexture and sliderTrack.get_minimum_size().y > 0.0, "The slider track must use a visible texture.")
	for styleName in ["grabber_area", "grabber_area_highlight"]:
		_check(slider.get_theme_stylebox(styleName) is StyleBoxEmpty, "The slider track must not be obscured by %s." % styleName)
	var sliderBuses: Dictionary = {"MasterVolumeSlider": "Master", "MusicVolumeSlider": "Music", "SFXVolumeSlider": "SoundEffects"}
	for sliderName in sliderBuses:
		var volumeSlider: HSlider = optionsMenu.get_node("MainPanel/SoundBlock/" + sliderName)
		var busIndex: int = AudioServer.get_bus_index(sliderBuses[sliderName])
		_check(is_equal_approx(volumeSlider.value, AudioServer.get_bus_volume_linear(busIndex)), "%s must show the saved volume." % sliderName)
		volumeSlider.value = 0.3
		_check(is_equal_approx(AudioServer.get_bus_volume_linear(busIndex), 0.3), "%s must change its bus volume." % sliderName)
	var changedConfig: Configuration = manager.getConfiguration()
	_check(is_equal_approx(changedConfig.masterVolume, 0.3) and is_equal_approx(changedConfig.musicVolume, 0.3) and is_equal_approx(changedConfig.soundEffectsVolume, 0.3), "Sliders must update each configuration volume.")
	optionsMenu._saveConfiguration()
	var persisted: SaveConfig = SaveConfig.loadSave()
	_check(is_equal_approx(persisted.config.musicVolume, 0.3), "Closing the options must save slider volumes.")
	slider.value = 0.5
	var ball: Vector2 = slider._getBallRect().get_center()
	slider._updateCursor(ball)
	_check(slider.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "Hovering the ball must show the pointer.")
	slider._updateCursor(Vector2(0, 0))
	_check(slider.mouse_default_cursor_shape == Control.CURSOR_ARROW, "Leaving the ball must restore the arrow.")
	config.masterVolume = 0.4
	config.musicVolume = 0.5
	config.soundEffectsVolume = 0.7
	manager.setConfiguration(config, false)
	manager.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(AudioServer.is_bus_mute(0), "Losing focus must mute all audio.")
	manager.setConfiguration(config, false)
	_check(AudioServer.is_bus_mute(0), "Changing audio settings while unfocused must not unmute audio.")
	manager.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_check(not AudioServer.is_bus_mute(0) and is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.4), "Regaining focus must restore audio at the configured volume.")
	main._currentScene.queue_free()
	player.stop()
	player.stream = null
	player.queue_free()
	main.free()
	await create_timer(0.5, true).timeout
	print("Audio tests passed." if not _failed else "Audio tests failed.")
	quit((1 if _failed else 0))
