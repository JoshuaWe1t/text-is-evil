extends Control

signal back_pressed

@export_file("*.tscn") var main_menu_scene: String = ""

@onready var back_button: Button = %BackButton


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()


func _on_back_pressed() -> void:
	back_pressed.emit()
	if not main_menu_scene.is_empty():
		get_tree().change_scene_to_file(main_menu_scene)
