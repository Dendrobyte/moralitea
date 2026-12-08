extends Control

var main_scene: PackedScene = load("res://Main.tscn")
func _on_new_game_pressed() -> void:
	GlobalState.clear_save()
	var main = main_scene.instantiate()
	get_parent().add_child(main)
	queue_free()

@onready var load_button = $CenterContainer/VBoxContainer/LoadGame
func _on_load_game_pressed() -> void:
	var loaded = GlobalState.load_state()
	if loaded:
		var main = main_scene.instantiate()
		get_parent().add_child(main)
		queue_free()
	else:
		load_button.text = "No Save Found"
		load_button.disabled = true
