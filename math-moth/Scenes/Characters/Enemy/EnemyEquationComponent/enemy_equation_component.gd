extends Control

const EQUATION_FONT_SIZE: int = 16
const LABEL_GAP: float = 4.0
const LAYOUT_UPDATE_INTERVAL: float = 0.1
const LAYOUT_GROUP: StringName = &"EnemyEquationComponents"
const LAYOUT_DISTANCES: Array = [1.0, 1.5, 2.0, 2.5, 3.0]
const LAYOUT_DIRECTIONS: Array[Vector2] = [
	Vector2.UP,
	Vector2.DOWN,
	Vector2.LEFT,
	Vector2.RIGHT,
	Vector2(-0.70710678, -0.70710678),
	Vector2(0.70710678, -0.70710678),
	Vector2(-0.70710678, 0.70710678),
	Vector2(0.70710678, 0.70710678)
]

@export var _contentLevel: int = 1
@export var _contentPossibleDifficulties: Array = []
var _equationState: Dictionary = {}
var _excludedEquationTexts: Array[String] = []
var _requiredOperator: String = ""

@onready var equationLabel: Label = $EquationLabel

var equation: Equation
var _layoutUpdateTimer: float = 0.0

func setup(
	contentLevel: int,
	contentPossibleDifficulties,
	equationState: Dictionary = {},
	excludedEquationTexts: Array[String] = [],
	requiredOperator: String = ""
) -> void:
	_contentLevel = contentLevel
	_contentPossibleDifficulties = contentPossibleDifficulties
	_equationState = equationState
	_excludedEquationTexts = excludedEquationTexts.duplicate()
	_requiredOperator = requiredOperator

func _ready() -> void:
	add_to_group(LAYOUT_GROUP)
	_layoutUpdateTimer = randf() * LAYOUT_UPDATE_INTERVAL
	if _equationState.is_empty():
		## Gets a random question in the current content
		for _attempt in range(20):
			var candidate: Equation = MathService.returnRandomQuestion(
				_contentLevel,
				_contentPossibleDifficulties,
				-1,
				_requiredOperator
			)
			if candidate != null and not _excludedEquationTexts.has(candidate.text):
				equation = candidate
				break
	else:
		## Restores an existing Equation (when returning to a saved Level instance)
		equation = Equation.new(
			_equationState["text"],
			_equationState["answer"],
			_equationState["contentLevel"],
			_equationState["difficultyLevel"]
		)
	if equation == null:
		return
	_fit_label_to_equation()

func _fit_label_to_equation() -> void:
	var font: Font = equationLabel.get_theme_font("font")
	if equation.text.contains("√"):
		var rootFont := SystemFont.new()
		rootFont.font_names = ["Segoe UI Symbol", "Noto Sans Symbols", "Arial"]
		equationLabel.add_theme_font_override("font", rootFont)
		font = rootFont
	equationLabel.add_theme_font_size_override("font_size", EQUATION_FONT_SIZE)
	equationLabel.add_theme_color_override("font_outline_color", Color.BLACK)
	equationLabel.add_theme_constant_override("outline_size", 1)
	equationLabel.text = equation.text
	equationLabel.autowrap_mode = TextServer.AUTOWRAP_OFF
	equationLabel.size = Vector2(
		font.get_string_size(equation.text, HORIZONTAL_ALIGNMENT_LEFT, -1, EQUATION_FONT_SIZE).x,
		font.get_height(EQUATION_FONT_SIZE)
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
	var otherRects: Array[Rect2] = []
	for component in get_tree().get_nodes_in_group(LAYOUT_GROUP):
		if component != self and is_instance_valid(component):
			var otherLabel := component.get_node("EquationLabel") as Control
			otherRects.append(otherLabel.get_global_rect().grow(LABEL_GAP / 2.0))

	var parent := get_parent() as Node2D
	var globalLabelSize: Vector2 = labelSize * parent.global_scale.abs()
	var centeredPosition: Vector2 = -labelSize / 2.0
	if _position_is_available(parent, centeredPosition, globalLabelSize, otherRects):
		equationLabel.position = centeredPosition
		return

	var sprite := parent.get_node("Sprite2D") as AnimatedSprite2D
	var spriteSize: Vector2 = sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	).get_size() * sprite.scale.abs()
	var halfSize: Vector2 = spriteSize / 2.0
	for distanceMultiplier in LAYOUT_DISTANCES:
		for direction in LAYOUT_DIRECTIONS:
			var spriteSupport: float = absf(direction.x) * halfSize.x + absf(direction.y) * halfSize.y
			var labelSupport: float = (
				absf(direction.x) * labelSize.x / 2.0
				+ absf(direction.y) * labelSize.y / 2.0
			)
			var candidateCenter: Vector2 = direction * (
				spriteSupport + labelSupport + LABEL_GAP
			) * distanceMultiplier
			var candidatePosition: Vector2 = candidateCenter - labelSize / 2.0
			if _position_is_available(parent, candidatePosition, globalLabelSize, otherRects):
				equationLabel.position = candidatePosition
				return

	equationLabel.position = centeredPosition

func _position_is_available(
	parent: Node2D, candidatePosition: Vector2, globalSize: Vector2, otherRects: Array[Rect2]
) -> bool:
	var candidateRect := Rect2(parent.to_global(candidatePosition), globalSize)
	for otherRect in otherRects:
		if candidateRect.intersects(otherRect):
			return false
	return true
