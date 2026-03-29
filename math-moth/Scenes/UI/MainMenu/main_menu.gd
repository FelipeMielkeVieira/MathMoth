extends Control

func _on_config_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn")
