class_name Enemy
extends CharacterBody2D

@export var speed: float = 100.0
@export var health: int = 10

@onready var sprite: Sprite2D = $Sprite2D

func _physics_process(delta: float) -> void:
	_move(delta)

func _move(_delta: float) -> void:
	velocity = Vector2.DOWN * speed
	move_and_slide()
