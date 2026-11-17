extends CanvasLayer

signal answerSubmitted

const ENEMY_GROUP: StringName = &"Enemies"
const PANEL_OPACITY_WITH_ENEMY: float = 0.65
const ENEMY_OVERLAP_UPDATE_INTERVAL: float = 0.1

@onready var panel: Panel = $Panel
@onready var answerLineEdit: LineEdit = $Panel/LineEdit

var _panelStyleBox: StyleBoxTexture
var _enemyOverlapUpdateTimer: float = 0.0
var _previewOnly: bool = false

func setupPreview() -> void:
	_previewOnly = true

func _ready() -> void:
	_panelStyleBox = panel.get_theme_stylebox("panel").duplicate() as StyleBoxTexture
	if _panelStyleBox == null:
		push_error("TypingCanvas panel requires a StyleBoxTexture.")
		return
	panel.add_theme_stylebox_override("panel", _panelStyleBox)

	answerLineEdit.focus_mode = Control.FOCUS_ALL
	answerLineEdit.keep_editing_on_text_submit = true
	
	answerLineEdit.text_submitted.connect(_onTextSubmitted)
	answerLineEdit.text_changed.connect(_onTextChanged)
	
	if not _previewOnly:
		call_deferred("focus")

func _process(_delta: float) -> void:
	if _panelStyleBox == null:
		return
	_enemyOverlapUpdateTimer -= _delta
	if _enemyOverlapUpdateTimer > 0.0:
		return
	_enemyOverlapUpdateTimer = ENEMY_OVERLAP_UPDATE_INTERVAL

	var panelRect: Rect2 = panel.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, panel.size)
	var enemyBehindPanel: bool = false
	for enemy in get_tree().get_nodes_in_group(ENEMY_GROUP):
		var sprite := enemy.get_node_or_null("Sprite2D") as AnimatedSprite2D
		if sprite == null or not sprite.is_visible_in_tree():
			continue

		var frameTexture: Texture2D = sprite.sprite_frames.get_frame_texture(
			sprite.animation,
			sprite.frame
		)
		if frameTexture == null:
			continue

		var spriteRect: Rect2 = Rect2(
			sprite.offset - frameTexture.get_size() / 2.0,
			frameTexture.get_size()
		)
		var enemyRect: Rect2 = sprite.get_global_transform_with_canvas() * spriteRect
		if panelRect.intersects(enemyRect):
			enemyBehindPanel = true
			break

	var panelColor: Color = _panelStyleBox.modulate_color
	var targetOpacity: float = PANEL_OPACITY_WITH_ENEMY if enemyBehindPanel else 1.0
	if not is_equal_approx(panelColor.a, targetOpacity):
		panelColor.a = targetOpacity
		_panelStyleBox.modulate_color = panelColor

func _onTextChanged(newText: String) -> void:
	var filteredText := ""

	for character in newText:
		if character in "0123456789":
			filteredText += character

	if filteredText != newText:
		answerLineEdit.text = filteredText
		answerLineEdit.caret_column = filteredText.length()

func _onTextSubmitted(_text: String) -> void:
	if answerLineEdit.text.is_empty():
		return
	
	var answer := int(answerLineEdit.text)
	
	clear()
	answerSubmitted.emit(answer)

func clear() -> void:
	answerLineEdit.clear()

func focus() -> void:
	answerLineEdit.grab_focus()
	answerLineEdit.caret_column = answerLineEdit.text.length()
