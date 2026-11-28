extends Control

@export var first_level_path: String = "res://escenes/nivell_01_inici.tscn"

@onready var start_button: Button = $VBoxContainer/StartButton
@onready var quit_button: Button = $VBoxContainer/QuitButton

func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	start_button.grab_focus()

func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(first_level_path)

func _on_quit_pressed() -> void:
	get_tree().quit()
