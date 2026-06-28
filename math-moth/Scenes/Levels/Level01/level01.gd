extends Node2D

@onready var painterImage: Sprite2D = $CanvasLayer/PainterImage

@export var paintColor: Color = Color.RED
@export var imgSize: Vector2i = Vector2i(600, 360)
@export var brushSize: int = 2

@onready var spawn01: Marker2D = $Spawn01
@onready var spawn02: Marker2D = $Spawn02
@onready var spawn03: Marker2D = $Spawn03
@onready var spawn04: Marker2D = $Spawn04
@onready var spawn05: Marker2D = $Spawn05
@onready var spawnTimer: Timer = $SpawnTimer
@onready var moth: CharacterBody2D = $Moth
@onready var projectiles: Node = $Moth/Projectiles

@onready var enemies: Node = $Enemies
const SPIDER_PATH = preload("uid://b1cqwg2a30wjo")
const LIZARD_PATH = preload("uid://5ijhneudwqny")
const BAT_PATH = preload("uid://cc3e70r5805ir")
const FROG_PATH = preload("uid://bamijsuxp4uut")
const BEETLE_PATH = preload("uid://hgproo4cyj3r")
const CHAMELEON_PATH = preload("uid://5jm7su4avyh1")
const projetil = preload("uid://ctciq4gdgb328")

var img: Image
var lastLine: int = 0

var enemiesToSpawn: Array = []

func _ready() -> void:
	_createImage()
	spawnTimer.wait_time = GameManager.spawnTime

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
		_destroyEnemy()
	

func _on_spawn_timer_timeout() -> void:
	
	var enemiesOn: Array[String] = []
	if GameManager.spiderOn: enemiesOn.append("Spider")
	if GameManager.lizardOn: enemiesOn.append("Lizard")
	if GameManager.batOn: enemiesOn.append("Bat")
	if GameManager.frogOn: enemiesOn.append("Frog")
	if GameManager.beetleOn: enemiesOn.append("Beetle")
	if GameManager.chameleonOn: enemiesOn.append("Chameleon")
	
	var enemyToSpawn: int = randi_range(0, len(enemiesOn) - 1)
	
	var enemyName: String = enemiesOn[enemyToSpawn]
	var enemy
	if enemyName == "Spider":
		enemy = SPIDER_PATH.instantiate()
	if enemyName == "Lizard":
		enemy = LIZARD_PATH.instantiate()
	if enemyName == "Bat":
		enemy = BAT_PATH.instantiate()
	if enemyName == "Frog":
		enemy = FROG_PATH.instantiate()
	if enemyName == "Beetle":
		enemy = BEETLE_PATH.instantiate()
	if enemyName == "Chameleon":
		enemy = CHAMELEON_PATH.instantiate()
	
	if enemy == null: return
	
	var line: int = randi_range(1, 5)
	while line == lastLine: line = randi_range(1, 5)
	lastLine = line
	if line == 1:
		enemy.global_position = spawn01.global_position
	if line == 2:
		enemy.global_position = spawn02.global_position
	if line == 3:
		enemy.global_position = spawn03.global_position
	if line == 4:
		enemy.global_position = spawn04.global_position
	if line == 5:
		enemy.global_position = spawn05.global_position
	
	enemies.add_child(enemy)

func _destroyEnemy() -> void:
	if enemies.get_child_count() == 0: return
	
	var newProjectile = projetil.instantiate()
	newProjectile.global_position = moth.global_position
	newProjectile.target = enemies.get_child(0).get_child(0).get_child(0)
	projectiles.add_child(newProjectile)
