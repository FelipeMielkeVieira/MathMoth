extends Node

signal recognitionCompleted(number: String)
signal recognitionFailed(error: String)
signal feedbackSent(correct: String)

const API_URL      := "http://127.0.0.1:8000/recognize"
const FEEDBACK_URL := "http://127.0.0.1:8000/feedback"

var httpRequest: HTTPRequest
var _feedbackRequest: HTTPRequest

## Last base64 image and prediction — stored so the player can correct errors
var _lastBase64Image: String = ""
var _lastPredicted:   String = ""

func _ready() -> void:
	httpRequest = HTTPRequest.new()
	add_child(httpRequest)
	httpRequest.request_completed.connect(_onRequestCompleted)

	_feedbackRequest = HTTPRequest.new()
	add_child(_feedbackRequest)
	_feedbackRequest.request_completed.connect(_onFeedbackCompleted)

func recognize(image: Image) -> void:
	var pngData: PackedByteArray = image.save_png_to_buffer()
	var base64Image := Marshalls.raw_to_base64(pngData)

	# Keep a copy for potential feedback
	_lastBase64Image = base64Image
	_lastPredicted   = ""

	var data    := {"image": base64Image}
	var json    := JSON.stringify(data)
	var headers := ["Content-Type: application/json"]

	var error := httpRequest.request(API_URL, headers, HTTPClient.METHOD_POST, json)
	if error != OK:
		recognitionFailed.emit("Não foi possível realizar a requisição: " + str(error))

## Call this after the player confirms the real digit(s).
## [param correct] is the string with the true digit(s), e.g. "9"
func sendFeedback(correct: String) -> void:
	if _lastBase64Image.is_empty():
		return

	var data := {
		"image":     _lastBase64Image,
		"predicted": _lastPredicted,
		"correct":   correct,
	}
	var json    := JSON.stringify(data)
	var headers := ["Content-Type: application/json"]

	var error := _feedbackRequest.request(FEEDBACK_URL, headers, HTTPClient.METHOD_POST, json)
	if error != OK:
		push_warning("ImageRecognitionService: could not send feedback: " + str(error))

func _onRequestCompleted(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		recognitionFailed.emit("Erro de conexão com a API")
		return

	if response_code != 200:
		recognitionFailed.emit("API retornou HTTP " + str(response_code))
		return

	var digits := body.get_string_from_utf8().strip_edges()

	if digits.is_empty():
		recognitionFailed.emit("API retornou uma resposta vazia")
		return

	_lastPredicted = digits
	recognitionCompleted.emit(digits)

func _onFeedbackCompleted(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		push_warning("ImageRecognitionService: feedback endpoint error (HTTP " + str(response_code) + ")")
		return
	feedbackSent.emit(_lastPredicted)
