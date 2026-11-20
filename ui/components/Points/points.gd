extends Control

@onready var reputation_points: Label = $TextureRect/ReputationPoints
@onready var censor_points: Label = $MarginContainer/HBoxContainer/CensorPoints


func _ready() -> void:
	print("UI_POINTS are initialized")
	
	reputation_points.text = NumberFormatter.format(GameManager.reputation)
	censor_points.text = NumberFormatter.format(GameManager.censor)
	
	EventBus.reputation_changed.connect(_on_reputation_changed)


func _on_reputation_changed(new_value: int) -> void:
	reputation_points.text = NumberFormatter.format(new_value)
