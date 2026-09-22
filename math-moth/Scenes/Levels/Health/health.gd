extends Node2D

@onready var heart01: AnimatedSprite2D = $Heart01
@onready var heart02: AnimatedSprite2D = $Heart02
@onready var heart03: AnimatedSprite2D = $Heart03

var life: int = 3
signal death

func _ready() -> void:
	heart01.hide()
	heart02.hide()
	heart03.hide()

func _on_start_timer_timeout() -> void:
	heart01.show()
	heart01.play("creation")

func _on_heart_01_animation_finished() -> void:
	if heart01.animation == "creation":
		heart01.play("idle")
		heart02.show()
		heart02.play("creation")
	if heart01.animation == "damage":
		heart01.hide()

func _on_heart_02_animation_finished() -> void:
	if heart02.animation == "creation":
		heart02.play("idle")
		heart03.show()
		heart03.play("creation")
	if heart02.animation == "damage":
		heart02.hide()

func _on_heart_03_animation_finished() -> void:
	if heart03.animation == "creation":
		heart03.play("idle")
	if heart03.animation == "damage":
		heart03.hide()

func takeDamage() -> void:
	if life == 3:
		life -= 1
		heart03.play("damage")
		return
	
	if life == 2:
		life -= 1
		heart02.play("damage")
		return
	
	if life == 1:
		life -= 1
		heart01.play("damage")
		
		death.emit()
		return
