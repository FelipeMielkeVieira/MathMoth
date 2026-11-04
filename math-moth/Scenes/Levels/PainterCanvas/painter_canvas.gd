extends Node2D

@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage

# Variables used for the numeral painting
@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2
var img: Image
var _imageTexture: ImageTexture
var _textureNeedsUpdate: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_createImage()

func _process(_delta: float) -> void:
	if not _textureNeedsUpdate:
		return
	_imageTexture.update(img)
	_textureNeedsUpdate = false

## Called on any keyboard or mouse input
func _input(event: InputEvent) -> void:
	## When clicking on MouseLeft, paints the position clicked
	if event is InputEventMouseButton:
		if (
			event.is_pressed()
			and not event.is_echo()
			and event.button_index == MOUSE_BUTTON_LEFT
		):
			var localPosition = to_local(event.position)
			
			var imgPosition = (
				localPosition
				- painterImage.position
				+ painterImage.get_rect().size / 2.0
			)
			_paint(Vector2i(imgPosition))
	
	
	## When dragging the MouseLeft, also paints
	## the whole area dragged
	if event is InputEventMouseMotion:
		if event.button_mask == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			
			var imgPosition = (
				localPosition
				- painterImage.position
				+ painterImage.get_rect().size / 2.0
			)
			
			if event.relative.length_squared() > 0:
				var previousPosition: Vector2i = Vector2i(imgPosition - event.relative)
				_paint_segment(previousPosition, Vector2i(imgPosition))
	
	## When pressing enter, submits the Image to recognition
	if event.is_action_pressed("Submit"):
		_sendImageToRecognize()

## Creates the painter Image Canvas
func _createImage() -> void:
	img = Image.create_empty(
		imgSize.x,
		imgSize.y,
		false,
		Image.FORMAT_RGBA8
	)
	
	_imageTexture = ImageTexture.create_from_image(img)
	painterImage.texture = _imageTexture

## Clears the painter Image
func _clearImage() -> void:
	img.fill(Color.TRANSPARENT)
	_textureNeedsUpdate = true

## Paints a position in the current painter Image
func _paint(pos: Vector2i) -> void:
	img.fill_rect(
		Rect2i(pos, Vector2i(1, 1)).grow(brushSize),
		paintColor
	)
	_textureNeedsUpdate = true

func _paint_segment(start: Vector2i, end: Vector2i) -> void:
	var x: int = start.x
	var y: int = start.y
	var deltaX: int = absi(end.x - start.x)
	var stepX: int = 1 if start.x < end.x else -1
	var deltaY: int = -absi(end.y - start.y)
	var stepY: int = 1 if start.y < end.y else -1
	var error: int = deltaX + deltaY

	while true:
		img.fill_rect(
			Rect2i(Vector2i(x, y), Vector2i.ONE).grow(brushSize),
			paintColor
		)
		if x == end.x and y == end.y:
			break

		var doubledError: int = 2 * error
		if doubledError >= deltaY:
			error += deltaY
			x += stepX
		if doubledError <= deltaX:
			error += deltaX
			y += stepY
	_textureNeedsUpdate = true

func _sendImageToRecognize() -> void:
	ImageRecognitionService.recognize(
			img.duplicate()
		)
	_clearImage()
