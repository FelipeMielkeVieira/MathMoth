extends Node

signal recognitionCompleted(number: String)
signal recognitionFailed(error: String)

const API_URL := "http://127.0.0.1:8000/recognize"
var httpRequest: HTTPRequest

func _ready() -> void:
	httpRequest = HTTPRequest.new()
	add_child(httpRequest)

	httpRequest.request_completed.connect(_onRequestCompleted)

func recognize(image: Image) -> void:
	var pngData: PackedByteArray = image.save_png_to_buffer()
	var base64Image := Marshalls.raw_to_base64(pngData)

	var data := {"image": base64Image}
	var json := JSON.stringify(data)
	var headers := ["Content-Type: application/json"]
	# recognitionFailed.emit("Enviando requisição para a API... " + json)
	var error := httpRequest.request(API_URL, headers, HTTPClient.METHOD_POST, json)

	if error != OK:
		recognitionFailed.emit("Não foi possível realizar a requisição: " + str(error))

func _onRequestCompleted(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	
	if result != HTTPRequest.RESULT_SUCCESS:
		recognitionFailed.emit("Erro de conexão com a API")
		return
	
	if response_code != 200:
		recognitionFailed.emit("API retornou HTTP " + str(response_code))
		# recognitionFailed.emit("Resposta da API: " + body.get_string_from_utf8())
		return
	
	var digits := body.get_string_from_utf8().strip_edges()
	
	if digits.is_empty():
		recognitionFailed.emit("API retornou uma resposta vazia")
		return
	
	recognitionCompleted.emit("Resposta da API: " + digits)
