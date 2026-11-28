extends "res://Scenes/UI/StoryIntroduction/story_introduction.gd"

const ENDING_PARAGRAPHS: Array[String] = [
	"Depois de enfrentar tantos perigos, Ned finalmente alcançou uma luz diferente das outras. Seu brilho era forte e constante, e os predadores já não podiam se aproximar.",
	"Em segurança, Ned olhou para trás e lembrou de cada desafio que superou. A escuridão já não parecia tão assustadora.",
	"Então ele compreendeu: a luz que buscava não era apenas um destino. Ela sempre esteve dentro dele."
]
const FINAL_FADE_DURATION: float = 1.0
const FINAL_HOLD_DURATION: float = 5.0
const CREDITS_HOLD_DURATION: float = 10.0

@onready var finalContent: Control = $FinalContent
@onready var creditsContent: Control = $CreditsContent

func _getStoryParagraphs() -> Array[String]:
	return ENDING_PARAGRAPHS

func _finishStory() -> void:
	if _isCompleting:
		return

	_isCompleting = true
	_entranceTween.kill()
	if _paragraphTween:
		_paragraphTween.kill()
	var finalTween := create_tween()
	finalTween.tween_property(storyContent, "modulate:a", 0.0, FINAL_FADE_DURATION)
	finalTween.tween_property(finalContent, "modulate:a", 1.0, FINAL_FADE_DURATION)
	finalTween.tween_interval(FINAL_HOLD_DURATION)
	finalTween.tween_property(finalContent, "modulate:a", 0.0, FINAL_FADE_DURATION)
	finalTween.tween_property(creditsContent, "modulate:a", 1.0, FINAL_FADE_DURATION)
	finalTween.tween_interval(CREDITS_HOLD_DURATION)
	finalTween.tween_property(creditsContent, "modulate:a", 0.0, FINAL_FADE_DURATION)
	await finalTween.finished
	storyCompleted.emit()
