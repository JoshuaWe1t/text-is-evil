extends Node

var hand_cursor = preload("res://assets/textures/ui/cursor/cursor-hand.png")
var eraser_cursor = preload("res://assets/textures/ui/cursor/mouse-1.png")
var pencil_eraser_cursor = preload("res://assets/textures/ui/cursor/pencil-eraser.png")
var pencil_grif_cursor = preload("res://assets/textures/ui/cursor/pencil-grif.png")
var hand_pick = preload("res://assets/textures/ui/cursor/cursors-hand-pick1.png")


func _ready() -> void:
	EventBus.opened_for_editing.connect(_on_opened_for_editing)
	EventBus.closed_editing.connect(set_hand_cursor)
	EventBus.edit_tool_mode_changed.connect(_on_edit_tool_mode_changed)
	
	set_hand_cursor()
	Input.set_custom_mouse_cursor(hand_pick, Input.CURSOR_POINTING_HAND, Vector2.ZERO)


func _has_pencil() -> bool:
	return GameManager.upgrades_levels.get("pencil", 0) > 0


func _on_opened_for_editing(_item_id: String, _node: Node) -> void:
	if _has_pencil():
		# По умолчанию при открытии ставим сторону с ластиком
		_set_cursor(pencil_eraser_cursor)
	else:
		_set_cursor(eraser_cursor)


func _on_edit_tool_mode_changed(mode: String) -> void:
	if not _has_pencil():
		return
		
	if mode == "erase":
		_set_cursor(pencil_eraser_cursor)
	elif mode == "rewrite":
		_set_cursor(pencil_grif_cursor)
	elif mode == "pick":
		_set_cursor(hand_pick)


func set_hand_cursor() -> void:
	_set_cursor(hand_cursor)


func _set_cursor(texture: Texture2D, hotspot: Vector2 = Vector2.ZERO) -> void:
	Input.set_custom_mouse_cursor(texture, Input.CURSOR_ARROW, hotspot)


func reset_cursor() -> void:
	Input.set_custom_mouse_cursor(null)
