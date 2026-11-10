extends Panel

signal packageSelected(packageNumber: int)

@onready var packageNumberLabel: Label = $VBoxContainer/PackageNumberLabel
@onready var packageNameLabel: Label = $VBoxContainer/PackageNameLabel
@onready var levelRangeLabel: Label = $VBoxContainer/LevelRangeLabel
@onready var statusLabel: Label = $VBoxContainer/StatusLabel
@onready var actionButton: Button = $VBoxContainer/ActionButton

var lockTexture: Texture2D = preload("res://Assets/Sprites/UI/Icons/Lock/Lock.png")
var _packageNumber: int = 1
var _isUnlocked: bool = false
var _hasLevels: bool = false

func setup(packageData: Dictionary, isUnlocked: bool, hasLevels: bool) -> void:
	_packageNumber = packageData.get("number", 1)
	_isUnlocked = isUnlocked
	_hasLevels = hasLevels

	if is_node_ready():
		_update_ui(packageData)

func _ready() -> void:
	if not actionButton.pressed.is_connected(_on_action_button_pressed):
		actionButton.pressed.connect(_on_action_button_pressed)
	var pkgData: Dictionary = LevelService.getPackage(_packageNumber)
	if not pkgData.is_empty():
		_update_ui(pkgData)

func _update_ui(packageData: Dictionary) -> void:
	packageNumberLabel.text = "PACOTE %02d" % _packageNumber
	packageNameLabel.text = packageData.get("name", "")
	levelRangeLabel.text = "Fases %d a %d" % [packageData.get("firstLevel", 1), packageData.get("lastLevel", 5)]

	if _isUnlocked:
		actionButton.disabled = false
		actionButton.text = "Jogar"
		actionButton.icon = null
		actionButton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		statusLabel.text = "Disponivel"
		statusLabel.add_theme_color_override("font_color", Color(0.4, 0.9, 0.4, 1.0))
	elif not _hasLevels:
		actionButton.disabled = true
		actionButton.text = "Em breve"
		actionButton.icon = lockTexture
		actionButton.add_theme_color_override("icon_disabled_color", Color.WHITE)
		actionButton.add_theme_constant_override("icon_max_width", 12)
		actionButton.mouse_default_cursor_shape = Control.CURSOR_ARROW
		statusLabel.text = "Em desenvolvimento"
		statusLabel.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 0.7))
	else:
		actionButton.disabled = true
		actionButton.text = "Bloqueado"
		actionButton.icon = lockTexture
		actionButton.add_theme_color_override("icon_disabled_color", Color.WHITE)
		actionButton.add_theme_constant_override("icon_max_width", 12)
		actionButton.mouse_default_cursor_shape = Control.CURSOR_ARROW
		statusLabel.text = "Complete o anterior"
		statusLabel.add_theme_color_override("font_color", Color(0.9, 0.5, 0.4, 1.0))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _isUnlocked:
			packageSelected.emit(_packageNumber)

func _on_action_button_pressed() -> void:
	if _isUnlocked:
		packageSelected.emit(_packageNumber)
