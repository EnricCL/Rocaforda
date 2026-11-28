extends Control

@export var title_screen_path: String = "res://escenes/title_screen.tscn"

@onready var title_button: Button = $VBoxContainer/TitleButton

func _ready() -> void:
	title_button.pressed.connect(_on_title_pressed)
	title_button.grab_focus()

func _on_title_pressed() -> void:
	get_tree().change_scene_to_file(title_screen_path)
