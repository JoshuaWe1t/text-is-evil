extends Node

const SETTINGS_PATH := "user://settings.cfg"

var hand_cursor: Texture2D = preload("res://assets/textures/ui/cursor/cursor-hand.png")
var hand_pick: Texture2D = preload("res://assets/textures/ui/cursor/cursors-hand-pick1.png")


var eraser_skins: Array[Dictionary] = [
	{
		"id": "default",
		"name_key": "SKIN_ERASER_DEFAULT",
		"cursor": preload("res://assets/textures/ui/cursor/mouse-1.png"),
		"preview": preload("res://assets/textures/ui/cursor/mouse-1.png"),
	},
	{
		"id": "pink",
		"name_key": "SKIN_ERASER_PINK",
		"cursor": preload("res://assets/textures/ui/cursor/cursors2.png"),
		"preview": preload("res://assets/textures/ui/cursor/cursors2.png"),
	},
]


var pencil_skins: Array[Dictionary] = [
	{
		"id": "default",
		"name_key": "SKIN_PENCIL_DEFAULT",
		"eraser_cursor": preload("res://assets/textures/ui/cursor/pencil-eraser.png"),
		"grif_cursor": preload("res://assets/textures/ui/cursor/pencil-grif.png"),
		"preview": preload("res://assets/textures/ui/cursor/pencil-grif.png"),
	},
	{
		"id": "yellow",
		"name_key": "SKIN_PENCIL_YELLOW",
		"eraser_cursor": preload("res://assets/textures/ui/cursor/pencil-eraser2.png"),
		"grif_cursor": preload("res://assets/textures/ui/cursor/pencil-grif2.png"),
		"preview": preload("res://assets/textures/ui/cursor/pencil-grif2.png"),
	},
]

var current_eraser_idx: int = 0
var current_pencil_idx: int = 0


func _ready() -> void:
	_load_skins()
	EventBus.opened_for_editing.connect(_on_opened_for_editing)
	EventBus.closed_editing.connect(set_hand_cursor)
	EventBus.edit_tool_mode_changed.connect(_on_edit_tool_mode_changed)
	
	set_hand_cursor()
	Input.set_custom_mouse_cursor(hand_pick, Input.CURSOR_POINTING_HAND, Vector2.ZERO)


func set_eraser_skin(index: int) -> void:
	if eraser_skins.is_empty():
		return
	current_eraser_idx = posmod(index, eraser_skins.size())
	_save_skins()


func set_pencil_skin(index: int) -> void:
	if pencil_skins.is_empty():
		return
	current_pencil_idx = posmod(index, pencil_skins.size())
	_save_skins()


func get_current_eraser_skin() -> Dictionary:
	return eraser_skins[current_eraser_idx]


func get_current_pencil_skin() -> Dictionary:
	return pencil_skins[current_pencil_idx]


func _has_pencil() -> bool:
	return GameManager.upgrades_levels.get("pencil", 0) > 0


func _on_opened_for_editing(_item_id: String, _node: Node) -> void:
	if _has_pencil():
		_set_cursor(get_current_pencil_skin()["eraser_cursor"])
	else:
		_set_cursor(get_current_eraser_skin()["cursor"])


func _on_edit_tool_mode_changed(mode: String) -> void:
	if not _has_pencil():
		return
		
	if mode == "erase":
		_set_cursor(get_current_pencil_skin()["eraser_cursor"])
	elif mode == "rewrite":
		_set_cursor(get_current_pencil_skin()["grif_cursor"])
	elif mode == "pick":
		_set_cursor(hand_pick)


func set_hand_cursor() -> void:
	_set_cursor(hand_cursor)


func _set_cursor(texture: Texture2D, hotspot: Vector2 = Vector2.ZERO) -> void:
	Input.set_custom_mouse_cursor(texture, Input.CURSOR_ARROW, hotspot)


func reset_cursor() -> void:
	Input.set_custom_mouse_cursor(null)


func _save_skins() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("skins", "eraser_idx", current_eraser_idx)
	cfg.set_value("skins", "pencil_idx", current_pencil_idx)
	cfg.save(SETTINGS_PATH)


func _load_skins() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	current_eraser_idx = clampi(cfg.get_value("skins", "eraser_idx", 0), 0, max(0, eraser_skins.size() - 1))
	current_pencil_idx = clampi(cfg.get_value("skins", "pencil_idx", 0), 0, max(0, pencil_skins.size() - 1))
