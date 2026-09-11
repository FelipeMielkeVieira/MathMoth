## Service Class used for sending the images created during a level to the Python API
## The Pyhton API will translate the image to numbers and return its transcription
##
## Public method [method recognize] receives an Image object and sends a request to the API to recognize it
extends Node

## Emits a signal when the recongition is completed successfully
signal recognitionCompleted(number: String)
## Emits a signal if an image recognition attempt has failed
signal recognitionFailed(error: String)

## Fixed API URL
const API_URL := "http://127.0.0.1:8000/recognize"
## HTTP Request object to be used in the recognize method. Instantiated on _ready function
var httpRequest: HTTPRequest

func _ready() -> void:
	# Creating the default HTTP Request to be used in the recognize method
	httpRequest = HTTPRequest.new()
	add_child(httpRequest)

	# Connecting the HTTP Request answer to a function
	httpRequest.request_completed.connect(_onRequestCompleted)

## This method is used to recognize an Image object made during a Level, and transcript the Image to a numeral
## Uses the local Python API to transcript the Image to numbers, sending an HTTP POST Request
func recognize(image: Image) -> void:
	# The Image is sent as a Base64 text
	var pngData: PackedByteArray = image.save_png_to_buffer()
	var base64Image := Marshalls.raw_to_base64(pngData)

	# Data Sent = Stringified JSON (image: String)
	var data := {"image": base64Image}
	var json := JSON.stringify(data)
	var headers := ["Content-Type: application/json"]
	# Sending the request
	var error := httpRequest.request(API_URL, headers, HTTPClient.METHOD_POST, json)

	if error != OK:
		recognitionFailed.emit("Não foi possível realizar a requisição: " + str(error))

## This method is a Callback to the HTTP Request made during the recognize method
## Receives the HTTP response and its possible errors, and emits whether it has been successful or not
func _onRequestCompleted(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	
	# Connection error
	if result != HTTPRequest.RESULT_SUCCESS:
		recognitionFailed.emit("Erro de conexão com a API")
		return
	
	# General error
	if response_code != 200:
		recognitionFailed.emit("API retornou HTTP " + str(response_code))
		return
	
	# Getting the response data
	var digits := body.get_string_from_utf8().strip_edges()
	
	if digits.is_empty():
		recognitionFailed.emit("API retornou uma resposta vazia")
		return
	
	recognitionCompleted.emit("Resposta da API: " + digits)
