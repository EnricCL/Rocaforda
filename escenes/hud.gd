extends Label

func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		if player.has_signal("salut_canviada") and not player.salut_canviada.is_connected(_actualitzar_salut):
			player.salut_canviada.connect(_actualitzar_salut)
		_actualitzar_salut(player.salut_actual, player.salut_maxima)

func _actualitzar_salut(actual: int, maxima: int) -> void:
	text = "Salut: %d/%d" % [actual, maxima]
