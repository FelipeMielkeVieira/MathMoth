extends CanvasLayer

signal answerSubmitted

@onready var answerLineEdit: LineEdit = $Panel/LineEdit

func _ready() -> void:
	answerLineEdit.focus_mode = Control.FOCUS_ALL
	answerLineEdit.keep_editing_on_text_submit = true
	
	answerLineEdit.text_submitted.connect(_onTextSubmitted)
	answerLineEdit.text_changed.connect(_onTextChanged)
	
	call_deferred("focus")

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
