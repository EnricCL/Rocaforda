extends Area2D

var en_pantalla: bool = false

func _ready() -> void:
	en_pantalla = false

func _on_visible_on_screen_notifier_2d_screen_entered() -> void:
	en_pantalla = true


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	en_pantalla = false
