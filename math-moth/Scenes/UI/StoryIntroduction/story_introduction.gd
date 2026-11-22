extends Control

signal storyCompleted

const STORY_PARAGRAPHS: Array[String] = [
	"Ned Moth nunca se sentiu em casa entre os animais que temiam a luz. Desde pequeno, observava os pequenos brilhos que atravessavam as frestas da velha casa. Aquele brilho distante despertava uma curiosidade que ele não conseguia explicar.",
	"Guiado pela esperança, Ned deixa o lar onde sempre viveu e atravessa casas silenciosas. Cada corredor escuro o aproxima da luz que parece chamá-lo, embora ninguém mais ouse segui-lo.",
	"Mas as sombras escondem predadores: aranhas descem pelas paredes, lagartixas espreitam do alto e morcegos cruzam a escuridão. Todos parecem determinados a impedir que Ned alcance a luz.",
	"Para sobreviver, Ned resolve desafios matemáticos e lança cerdas urticantes contra os predadores. Cada resposta correta abre caminho e o aproxima um pouco mais do brilho que o guia.",
	"Apesar dos perigos, Ned segue em frente. No fim, compreenderá que a luz que procurava não era apenas um destino: ela sempre esteve dentro dele."
]

const FADE_DURATION: float = 1.0
const QUICK_FADE_DURATION: float = 0.2
const PARAGRAPH_DURATION: float = 10.0
const INTRO_FADE_IN_DURATION: float = 1.0
const INTRO_FADE_OUT_DURATION: float = 2.0

@onready var storyContent: Control = $StoryContent
@onready var paragraphLabel: Label = $StoryContent/ParagraphLabel

var _isCompleting: bool = false
var _isParagraphTransitioning: bool = false
var _isFadingInParagraph: bool = false
var _paragraphIndex: int = -1
var _paragraphTimeRemaining: float = 0.0
var _paragraphTween: Tween
var _entranceTween: Tween

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	storyContent.modulate.a = 0.0
	_entranceTween = create_tween()
	_entranceTween.tween_property(
		storyContent,
		"modulate:a",
		1.0,
		INTRO_FADE_IN_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_showParagraph(0)

func _process(delta: float) -> void:
	if _isCompleting or _isParagraphTransitioning:
		return

	_paragraphTimeRemaining -= delta
	if _paragraphTimeRemaining <= 0.0:
		_advanceParagraph(false)

func _showParagraph(index: int, useQuickFade: bool = false) -> void:
	if index >= _getStoryParagraphs().size():
		_finishStory()
		return

	_paragraphIndex = index
	_paragraphTimeRemaining = 0.0
	paragraphLabel.text = _getStoryParagraphs()[index]
	paragraphLabel.modulate.a = 0.0
	_isParagraphTransitioning = true
	_isFadingInParagraph = true

	_paragraphTween = create_tween()
	_paragraphTween.tween_property(
		paragraphLabel,
		"modulate:a",
		1.0,
		QUICK_FADE_DURATION if useQuickFade else FADE_DURATION
	)
	_paragraphTween.finished.connect(_onParagraphFadeInFinished)

func _onParagraphFadeInFinished() -> void:
	if _isCompleting:
		return

	_isParagraphTransitioning = false
	_isFadingInParagraph = false
	_paragraphTimeRemaining = PARAGRAPH_DURATION

func _getStoryParagraphs() -> Array[String]:
	return STORY_PARAGRAPHS

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_advanceParagraph(true)
	elif event.is_action_pressed("ui_accept"):
		_advanceParagraph(true)

func _advanceParagraph(useQuickFade: bool) -> void:
	if _isCompleting:
		return

	if _paragraphIndex == _getStoryParagraphs().size() - 1:
		_finishStory()
		return

	if _isParagraphTransitioning:
		if not _isFadingInParagraph:
			return
		_paragraphTween.kill()
		_isParagraphTransitioning = false
		_isFadingInParagraph = false

	_transitionToNextParagraph(useQuickFade)

func _transitionToNextParagraph(useQuickFade: bool) -> void:
	_isParagraphTransitioning = true
	_paragraphTween = create_tween()
	_paragraphTween.tween_property(
		paragraphLabel,
		"modulate:a",
		0.0,
		QUICK_FADE_DURATION if useQuickFade else FADE_DURATION
	)
	await _paragraphTween.finished
	if _isCompleting:
		return

	_isParagraphTransitioning = false
	_showParagraph(_paragraphIndex + 1, useQuickFade)

func _finishStory() -> void:
	if _isCompleting:
		return

	_isCompleting = true
	_entranceTween.kill()
	if _paragraphTween:
		_paragraphTween.kill()
	var fadeOutTween := create_tween()
	fadeOutTween.tween_property(
		storyContent,
		"modulate:a",
		0.0,
		INTRO_FADE_OUT_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await fadeOutTween.finished
	storyCompleted.emit()
