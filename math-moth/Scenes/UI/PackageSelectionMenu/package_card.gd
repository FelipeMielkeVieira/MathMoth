extends Panel

signal packageSelected(packageNumber: int)

@onready var packageNumberLabel: Label = $VBoxContainer/HeaderPanel/PackageNumberLabel
@onready var packageNameLabel: Label = $VBoxContainer/PackageNameLabel
@onready var symbolLabel: Label = $VBoxContainer/SymbolBadge/SymbolLabel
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
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	var pkgData: Dictionary = LevelService.getPackage(_packageNumber)
	if not pkgData.is_empty():
		_update_ui(pkgData)

func _update_ui(packageData: Dictionary) -> void:
	packageNumberLabel.text = "PACOTE %02d" % _packageNumber
	packageNameLabel.text = packageData.get("name", "")
	symbolLabel.text = packageData.get("symbol", "")
	levelRangeLabel.text = "Fases %d a %d" % [packageData.get("firstLevel", 1), packageData.get("lastLevel", 5)]

	if _isUnlocked:
		modulate = Color(1.0, 1.0, 1.0, 1.0)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		actionButton.disabled = false
		actionButton.text = "Jogar"
		actionButton.icon = null
		actionButton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		statusLabel.text = "Disponível"
		statusLabel.add_theme_color_override("font_color", Color(0.45, 0.92, 0.48, 1.0))
	elif not _hasLevels:
		modulate = Color(0.78, 0.82, 0.80, 0.90)
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		actionButton.disabled = true
		actionButton.text = ""
		actionButton.icon = lockTexture
		actionButton.add_theme_color_override("icon_disabled_color", Color(0.9, 0.9, 0.9, 0.85))
		actionButton.add_theme_constant_override("icon_max_width", 11)
		actionButton.mouse_default_cursor_shape = Control.CURSOR_ARROW
		statusLabel.text = "Em breve"
		statusLabel.add_theme_color_override("font_color", Color(0.72, 0.76, 0.74, 0.85))
	else:
		modulate = Color(0.84, 0.86, 0.85, 0.93)
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		actionButton.disabled = true
		actionButton.text = ""
		actionButton.icon = lockTexture
		actionButton.add_theme_color_override("icon_disabled_color", Color.WHITE)
		actionButton.add_theme_constant_override("icon_max_width", 11)
		actionButton.mouse_default_cursor_shape = Control.CURSOR_ARROW
		statusLabel.text = "Bloqueado"
		statusLabel.add_theme_color_override("font_color", Color(0.92, 0.55, 0.42, 1.0))

func _on_mouse_entered() -> void:
	if _isUnlocked:
		modulate = Color(1.08, 1.06, 1.02, 1.0)

func _on_mouse_exited() -> void:
	if _isUnlocked:
		modulate = Color(1.0, 1.0, 1.0, 1.0)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _isUnlocked:
			packageSelected.emit(_packageNumber)

func _on_action_button_pressed() -> void:
	if _isUnlocked:
		packageSelected.emit(_packageNumber)
