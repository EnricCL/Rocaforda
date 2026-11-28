extends Area2D

@export var next_scene_path: String = "res://escenes/end_screen.tscn"

func _on_body_entered(body: Node2D) -> void:
	if body.name.to_lower() == "player" or body.is_in_group("player"):
		get_tree().call_deferred("change_scene_to_file", next_scene_path)
