extends Area2D

func _ready() -> void:
	# Помечаем эту Area2D как зону удаления
	add_to_group("trash_can")
