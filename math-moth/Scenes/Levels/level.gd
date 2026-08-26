extends Node2D

@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage

@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2

var img: Image
var levelNumber: int = 0

func setup(parameters: Dictionary) -> void:
	if parameters.has("levelNumber"): levelNumber = parameters["levelNumber"]

func _ready() -> void:
	print(levelNumber)
	_createImage()

func _createImage() -> void:
	img = Image.create_empty(imgSize.x, imgSize.y, false, Image.FORMAT_RGBA8)
	
	painterImage.texture = ImageTexture.create_from_image(img)

func _paint(pos: Vector2i) -> void:
	img.fill_rect(Rect2i(pos, Vector2i(1, 1)).grow(brushSize), paintColor)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.is_pressed() and event.is_echo() == false and event.button_index == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			var imgPosition = localPosition - painterImage.position + painterImage.get_rect().size / 2.0
		
			_paint(imgPosition)
			painterImage.texture.update(img)
	
	if event is InputEventMouseMotion:
		if event.button_mask == MOUSE_BUTTON_LEFT:
			var localPosition = to_local(event.position)
			var imgPosition = localPosition - painterImage.position + painterImage.get_rect().size / 2.0
		
			if event.relative.length_squared() > 0:
				var num := ceili(event.relative.length())
				var targetPos = imgPosition - (event.relative)
				
				for i in num:
					imgPosition = imgPosition.move_toward(targetPos, 1.0)
					_paint(imgPosition)
					
			painterImage.texture.update(img)
	
	if event.is_action_pressed("Submit"):
		_createImage()
