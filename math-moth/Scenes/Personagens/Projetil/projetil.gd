extends CharacterBody2D

var speed: float = 450
var target

func _physics_process(_delta: float) -> void:
	velocity = global_position.direction_to(target.global_position) * speed
	look_at(target.global_position)
	move_and_slide()

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.get_groups().has("Enemy"):
		body.get_parent().get_parent().queue_free()
		queue_free()
