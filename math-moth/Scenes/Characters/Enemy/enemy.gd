class_name Enemy
extends CharacterBody2D

@export var speed: float = 100.0

@export var horizontalSpeed: float = 40.0
@export var horizontalAcceleration: float = 30.0

@onready var sprite: Sprite2D = $Sprite2D

func _physics_process(delta: float) -> void:
	_move(delta)

func _move(delta: float) -> void:
	var moth := get_tree().get_first_node_in_group("Moth")
	
	if moth == null:
		velocity = Vector2.DOWN * speed
		move_and_slide()
		return
	
	var distance_x = moth.global_position.x - global_position.x
	
	if abs(distance_x) < 10.0:
		distance_x = 0.0
	
	var direction_x = sign(distance_x)
	var target_horizontal_speed = direction_x * horizontalSpeed
	
	velocity.x = move_toward(
		velocity.x,
		target_horizontal_speed,
		horizontalAcceleration * delta
	)
	
	velocity.y = speed
	
	move_and_slide()

func destroy() -> void:
	queue_free()

func _on_hit_area_body_entered(body: Node2D) -> void:
	if body.get_groups().has("Moth"):
		body.takeDamageFunction()
