extends Control

var spiderOn: bool = true
var lizardOn: bool = false
var batOn: bool = false
var frogOn: bool = false
var beetleOn: bool = false
var chameleonOn: bool = false
@onready var spawnTime: LineEdit = $Panel/Panel/SpawnTime

var questions01: bool = true
var questions02: bool = false

func _on_config_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/UI/ConfigurationMenu/ConfigurationMenu.tscn")

func _on_new_game_button_pressed() -> void:
	GameManager.spiderOn = spiderOn
	GameManager.lizardOn = lizardOn
	GameManager.batOn = batOn
	GameManager.frogOn = frogOn
	GameManager.beetleOn = beetleOn
	GameManager.chameleonOn = chameleonOn
	if spawnTime.text.is_valid_float():
		GameManager.spawnTime = spawnTime.text.to_float()
	
	GameManager.questions01 = questions01
	GameManager.questions02 = questions02
	
	get_tree().change_scene_to_file("res://Scenes/Levels/Level01/Level01.tscn")

func _on_spider_check_toggled(toggled_on: bool) -> void:
	spiderOn = toggled_on

func _on_lizard_check_toggled(toggled_on: bool) -> void:
	lizardOn = toggled_on

func _on_bat_check_toggled(toggled_on: bool) -> void:
	batOn = toggled_on

func _on_frog_check_toggled(toggled_on: bool) -> void:
	frogOn = toggled_on

func _on_beetle_check_toggled(toggled_on: bool) -> void:
	beetleOn = toggled_on

func _on_roman_check_toggled(toggled_on: bool) -> void:
	questions01 = toggled_on

func _on_square_check_toggled(toggled_on: bool) -> void:
	questions02 = toggled_on

func _on_chameleon_check_toggled(toggled_on: bool) -> void:
	chameleonOn = toggled_on
