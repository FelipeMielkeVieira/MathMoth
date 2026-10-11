extends Node2D

signal exit

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		exit.emit()
		get_viewport().set_input_as_handled()
