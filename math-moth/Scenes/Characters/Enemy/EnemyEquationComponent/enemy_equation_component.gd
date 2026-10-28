extends Control

const EQUATION_FONT_SIZE: int = 16
const MIN_EQUATION_FONT_SIZE: int = 6
const LABEL_GAP: float = 4.0
const LAYOUT_UPDATE_INTERVAL: float = 0.1
const LAYOUT_GROUP: StringName = &"EnemyEquationComponents"

@export var _contentLevel: int = 1
@export var _contentPossibleDifficulties: Array = []
var _equationState: Dictionary = {}

@onready var equationLabel: Label = $EquationLabel

var equation: Equation
var _layoutUpdateTimer: float = 0.0

func setup(contentLevel: int, contentPossibleDifficulties, equationState: Dictionary = {}) -> void:
	_contentLevel = contentLevel
	_contentPossibleDifficulties = contentPossibleDifficulties
	_equationState = equationState

func _ready() -> void:
	add_to_group(LAYOUT_GROUP)
	if _equationState.is_empty():
		## Gets a random question in the current content
		equation = MathService.returnRandomQuestion(_contentLevel, _contentPossibleDifficulties)
	else:
		## Restores an existing Equation (when returning to a saved Level instance)
		equation = Equation.new(
			_equationState["text"],
			_equationState["answer"],
			_equationState["contentLevel"],
			_equationState["difficultyLevel"]
		)
	_fit_label_to_equation()

func _fit_label_to_equation() -> void:
	var enemySprite := get_parent().get_node("Sprite2D") as AnimatedSprite2D
	var spriteTexture: Texture2D = enemySprite.sprite_frames.get_frame_texture(
		enemySprite.animation,
		enemySprite.frame
	)
	var maxContentSize: Vector2 = spriteTexture.get_size() * enemySprite.scale.abs()
	maxContentSize = maxContentSize.max(Vector2.ONE)
	var font: Font = equationLabel.get_theme_font("font")
	var fontSize: int = EQUATION_FONT_SIZE
	var lines := _wrap_equation_text(equation.text, font, fontSize, maxContentSize.x)
	var lineHeight: float = font.get_height(fontSize)

	while lineHeight * lines.size() > maxContentSize.y and fontSize > MIN_EQUATION_FONT_SIZE:
		fontSize -= 1
		lines = _wrap_equation_text(equation.text, font, fontSize, maxContentSize.x)
		lineHeight = font.get_height(fontSize)

	equationLabel.add_theme_font_size_override("font_size", fontSize)
	equationLabel.add_theme_color_override("font_outline_color", Color.BLACK)
	equationLabel.add_theme_constant_override("outline_size", 1)
	equationLabel.text = "\n".join(lines)
	equationLabel.autowrap_mode = TextServer.AUTOWRAP_OFF
	equationLabel.size = Vector2(
		_get_wrapped_text_width(lines, font, fontSize),
		lineHeight * lines.size()
	)
	equationLabel.position = -equationLabel.size / 2.0

func _process(delta: float) -> void:
	_layoutUpdateTimer -= delta
	if _layoutUpdateTimer > 0.0:
		return
	_layoutUpdateTimer = LAYOUT_UPDATE_INTERVAL
	_position_label_without_overlap()

func _position_label_without_overlap() -> void:
	var labelSize: Vector2 = equationLabel.size
	var sprite := get_parent().get_node("Sprite2D") as AnimatedSprite2D
	var spriteSize: Vector2 = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	).get_size() * sprite.scale.abs()
	var halfSize: Vector2 = spriteSize / 2.0
	var distances: Array[float] = [1.0, 1.5, 2.0, 2.5, 3.0]
	var directions: Array[Vector2] = [
		Vector2.UP,
		Vector2.DOWN,
		Vector2.LEFT,
		Vector2.RIGHT,
		Vector2(-1, -1).normalized(),
		Vector2(1, -1).normalized(),
		Vector2(-1, 1).normalized(),
		Vector2(1, 1).normalized()
	]
	var otherLabels: Array[Control] = []
	for component in get_tree().get_nodes_in_group(LAYOUT_GROUP):
		if component != self and is_instance_valid(component):
			otherLabels.append(component.get_node("EquationLabel") as Control)

	var candidatePositions: Array[Vector2] = [-labelSize / 2.0]
	for distanceMultiplier in distances:
		for direction in directions:
			var spriteSupport: float = absf(direction.x) * halfSize.x + absf(direction.y) * halfSize.y
			var labelSupport: float = (
				absf(direction.x) * labelSize.x / 2.0
				+ absf(direction.y) * labelSize.y / 2.0
			)
			var candidateCenter: Vector2 = direction * (
				spriteSupport + labelSupport + LABEL_GAP
			) * distanceMultiplier
			candidatePositions.append(candidateCenter - labelSize / 2.0)

	for candidatePosition in candidatePositions:
		var candidateRect := Rect2(
			get_parent().to_global(candidatePosition),
			labelSize * get_parent().global_scale.abs()
		)
		var overlapsAnotherLabel: bool = false
		for otherLabel in otherLabels:
			var otherRect: Rect2 = otherLabel.get_global_rect().grow(LABEL_GAP / 2.0)
			if candidateRect.intersects(otherRect):
				overlapsAnotherLabel = true
				break
		if not overlapsAnotherLabel:
			equationLabel.position = candidatePosition
			return

	equationLabel.position = candidatePositions[0]

func _wrap_equation_text(text: String, font: Font, fontSize: int, maxWidth: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var currentLine: String = ""

	for character in text:
		var candidateLine: String = currentLine + character
		if not currentLine.is_empty() and font.get_string_size(candidateLine, fontSize).x > maxWidth:
			lines.append(currentLine.strip_edges())
			currentLine = character.strip_edges()
		else:
			currentLine = candidateLine

	if not currentLine.is_empty():
		lines.append(currentLine.strip_edges())
	if lines.is_empty():
		lines.append("")
	return lines

func _get_wrapped_text_width(lines: PackedStringArray, font: Font, fontSize: int) -> float:
	var textWidth: float = 0.0
	for line in lines:
		textWidth = maxf(textWidth, font.get_string_size(line, fontSize).x)
	return textWidth
