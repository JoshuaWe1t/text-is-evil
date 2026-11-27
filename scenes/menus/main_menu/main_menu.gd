extends Control


const START_GAME_SCENE: PackedScene = preload("res://scenes/levels/demo/demo.tscn")
const SETTINGS_SCENE: PackedScene = preload("res://scenes/menus/settings_menu/settings_menu.tscn")
const CREDITS_SCENE: PackedScene = preload("res://scenes/menus/credits_menu/credits_menu.tscn")

@onready var start_game: Button = $VBoxContainer/StartGame
@onready var settings: Button = $VBoxContainer/Settings
@onready var credits: Button = $VBoxContainer/Credits


func _ready() -> void:
	start_game.pressed.connect(_on_start_game_pressed)
	settings.pressed.connect(_on_settings_pressed)
	credits.pressed.connect(_on_credits_pressed)


func _on_start_game_pressed() -> void:
	get_tree().change_scene_to_packed(START_GAME_SCENE)


func _on_settings_pressed() -> void:
	get_tree().change_scene_to_packed(SETTINGS_SCENE)


func _on_credits_pressed() -> void:
	get_tree().change_scene_to_packed(CREDITS_SCENE)
