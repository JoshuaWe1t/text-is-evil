extends Node2D


func _unhandled_input(event: InputEvent) -> void:
	# Проверяем, что нажата клавиша, это именно одиночное нажатие (не удержание) и это буква K
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_K:
			GameManager.add_reputation(500)
