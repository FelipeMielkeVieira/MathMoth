extends Node2D

@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage

# Variables used for the numeral painting
@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2
var img: Image
var _imageTexture: ImageTexture
var _textureNeedsUpdate: bool = false
var _wasOverPainterInputBlocker: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_createImage()

func _process(_delta: float) -> void:
	if not _textureNeedsUpdate:
		return
	_imageTexture.update(img)
	_textureNeedsUpdate = false

## Process canvas input while leaving the level's UI buttons clear for painting.
func _input(event: InputEvent) -> void:
	## When clicking on MouseLeft, paints the position clicked
	if event is InputEventMouseButton:
		if (
			event.is_pressed()
			and not event.is_echo()
			and event.button_index == MOUSE_BUTTON_LEFT
		):
			if _isOverPainterInputBlocker(event.position):
				_wasOverPainterInputBlocker = true
				return

			_wasOverPainterInputBlocker = false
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
		if _isOverPainterInputBlocker(event.position):
			_wasOverPainterInputBlocker = true
			return

		if event.button_mask == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			
			var imgPosition = (
				localPosition
				- painterImage.position
				+ painterImage.get_rect().size / 2.0
			)
			
			if _wasOverPainterInputBlocker:
				_wasOverPainterInputBlocker = false
				_paint(Vector2i(imgPosition))
			elif event.relative.length_squared() > 0:
				var previousPosition: Vector2i = Vector2i(imgPosition - event.relative)
				_paint_segment(previousPosition, Vector2i(imgPosition))
	
	## When pressing enter, submits the Image to recognition
	if event.is_action_pressed("Submit"):
		_sendImageToRecognize()

func _isOverPainterInputBlocker(screenPosition: Vector2) -> bool:
	for blocker in get_tree().get_nodes_in_group(&"PainterInputBlockers"):
		if blocker is Control and blocker.get_global_rect().has_point(screenPosition):
			return true
	return false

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
	var recognitionImage: Image = _createRecognitionImage()
	if recognitionImage == null:
		push_warning("No drawing to recognize.")
		return

	ImageRecognitionService.recognize(
		recognitionImage
	)
	_clearImage()

func _createRecognitionImage() -> Image:
	var usedRect: Rect2i = img.get_used_rect()
	if not usedRect.has_area():
		return null

	var recognitionImage: Image = Image.create_empty(
		imgSize.x,
		imgSize.y,
		false,
		Image.FORMAT_RGB8
	)
	recognitionImage.fill(Color.WHITE)
	var blackImage: Image = Image.create_empty(
		imgSize.x,
		imgSize.y,
		false,
		Image.FORMAT_RGB8
	)
	blackImage.fill(Color.BLACK)
	recognitionImage.blit_rect_mask(blackImage, img, usedRect, usedRect.position)
	return recognitionImage
