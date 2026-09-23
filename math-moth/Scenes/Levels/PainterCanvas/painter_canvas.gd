extends Node2D

@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage

# Variables used for the numeral painting
@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2
var img: Image

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_createImage()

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
			
			_paint(imgPosition)
			painterImage.texture.update(img)
	
	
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
				var num := ceili(event.relative.length())
				var targetPos = imgPosition - event.relative
				
				for i in num:
					imgPosition = imgPosition.move_toward(
						targetPos,
						1.0
					)
					
					_paint(imgPosition)
			
			painterImage.texture.update(img)
	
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
	
	painterImage.texture = ImageTexture.create_from_image(img)

## Clears the painter Image
func _clearImage() -> void:
	img.fill(Color.TRANSPARENT)
	painterImage.texture.update(img)

## Paints a position in the current painter Image
func _paint(pos: Vector2i) -> void:
	img.fill_rect(
		Rect2i(pos, Vector2i(1, 1)).grow(brushSize),
		paintColor
	)

func _sendImageToRecognize() -> void:
	ImageRecognitionService.recognize(
			img.duplicate()
		)
	_clearImage()
