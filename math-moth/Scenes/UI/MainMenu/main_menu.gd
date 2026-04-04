extends Control

func _on_config_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn")

func _on_new_game_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Levels/Level01/Level01.tscn")
