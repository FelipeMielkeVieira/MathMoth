extends CanvasLayer

var _panel: PanelContainer
var _status: Label
var _speedButton: Button
var _speedIndex: int = 0
const SPEEDS: Array[float] = [1.0, 2.0, 4.0]
const PANEL_THEME: Theme = preload("res://Assets/Themes/BackModalTheme.tres")
const BUTTON_THEME: Theme = preload("res://Assets/Themes/MainMenuButtons.tres")
const CHECKBOX_THEME: Theme = preload("res://Assets/Themes/CheckboxTheme.tres")
const LABEL_THEME: Theme = preload("res://Assets/Themes/SingleText.tres")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_panel = PanelContainer.new()
	_panel.position = Vector2(8, 8)
	_panel.visible = false
	_panel.add_theme_stylebox_override("panel", PANEL_THEME.get_stylebox("panel", "Panel"))
	add_child(_panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	_panel.add_child(margin)
	var controls := VBoxContainer.new()
	margin.add_child(controls)
	var heading := Label.new()
	heading.theme = LABEL_THEME
	heading.add_theme_font_size_override("font_size", 16)
	heading.text = "DEBUG (F1 para fechar)"
	controls.add_child(heading)

	var unlock := CheckBox.new()
	unlock.theme = CHECKBOX_THEME
	unlock.add_theme_font_override("font", LABEL_THEME.get_font("font", "Label"))
	unlock.add_theme_font_size_override("font_size", 14)
	unlock.text = "Desbloquear fases nesta sessão"
	unlock.button_pressed = GameManager.debugUnlockLevels
	unlock.toggled.connect(_setUnlock)
	controls.add_child(unlock)
	_speedButton = _addButton(controls, "Velocidade: 1x", _cycleSpeed)
	_addButton(controls, "Pular onda", _skipCurrentWave)
	_addButton(controls, "Concluir fase", _finishCurrentLevel)

	_status = Label.new()
	_status.theme = LABEL_THEME
	_status.add_theme_font_size_override("font_size", 12)
	_status.text = "Concluir salva progresso, inclusive fases anteriores."
	controls.add_child(_status)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	GameManager.debugUnlockLevels = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()

func _addButton(container: VBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.theme = BUTTON_THEME
	button.text = text
	button.pressed.connect(action)
	container.add_child(button)
	return button

func _setUnlock(enabled: bool) -> void:
	GameManager.debugUnlockLevels = enabled
	var scene: Node = get_parent().get("_currentScene")
	if is_instance_valid(scene):
		if scene.has_method("_refresh_levels"):
			scene.call("_refresh_levels")
		elif scene.has_method("_load_packages"):
			scene.call("_load_packages")

func _cycleSpeed() -> void:
	_speedIndex = (_speedIndex + 1) % SPEEDS.size()
	Engine.time_scale = SPEEDS[_speedIndex]
	_speedButton.text = "Velocidade: %dx" % int(Engine.time_scale)

func _getActiveSpawner() -> Node:
	var scene: Node = get_parent().get("_currentScene")
	if (
		get_tree().paused
		or not is_instance_valid(scene)
		or scene.scene_file_path != "res://Scenes/Levels/Level.tscn"
		or not scene.get("levelStarted")
	):
		_status.text = "Retome uma fase em andamento primeiro."
		return null
	return scene.get("enemySpawnManager")

func _skipCurrentWave() -> void:
	var spawner: Node = _getActiveSpawner()
	if spawner == null:
		return
	_clearWave(spawner)
	spawner._startWave(spawner.currentWave + 1)
	_status.text = "Onda pulada."

func _finishCurrentLevel() -> void:
	var spawner: Node = _getActiveSpawner()
	if spawner == null:
		return
	_clearWave(spawner)
	spawner._finishLevel()
	_status.text = "Fase concluída (progresso salvo)."

func _clearWave(spawner: Node) -> void:
	spawner.spawnTimer.stop()
	spawner._spawningStarted = false
	spawner._waveTransitionPending = false
	spawner._enemiesToSpawn.clear()
	spawner._activeEnemies.clear()
	for enemy in spawner.enemies.get_children():
		spawner.enemies.remove_child(enemy)
		enemy.queue_free()
	spawner._spawningStarted = true
