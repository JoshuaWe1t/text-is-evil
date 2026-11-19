extends TextureRect

var item_id: String = ""
var is_done: int = 0 
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var start_click_pos: Vector2 = Vector2.ZERO

@onready var area_2d: Area2D = $Area2D # Получаем ссылку на дочернюю Area2D

func setup(id: String, done_flag: int = 0) -> void:
	item_id = id
	is_done = done_flag
	
	match is_done:
		0: 
			match item_id:
				"bulletin":
					texture = load("res://entities/items/desk_item/bulletin1.png")
				"decree":
					texture = load("res://entities/items/desk_item/decree1.png")
				"newspaper":
					texture = load("res://entities/items/desk_item/newspaper2.png")
				"book":
					texture = load("res://entities/items/desk_item/book1.png")
		1: 
			match item_id:
				"bulletin":
					texture = load("res://entities/items/desk_item/bulletin2.png") 
				"decree":
					texture = load("res://entities/items/desk_item/decree2.png")
				"newspaper":
					texture = load("res://entities/items/desk_item/newspaper4.png")
				"book":
					texture = load("res://entities/items/desk_item/book4_done.png")


func _gui_input(event: InputEvent) -> void:
	if event.is_action("LBM"):
		if event.pressed:
			is_dragging = true
			start_click_pos = global_position
			drag_offset = get_global_mouse_position() - global_position
			move_to_front()
		else:
			is_dragging = false
			
			if global_position.distance_to(start_click_pos) < 5.0:
				print("Click once")
				
				if is_done == 0:
					EventBus.opened_for_editing.emit(item_id, self)
				else:
					print("Документ уже отцензурирован, открытие заблокировано.")
			else:
				# Если объект был перетащен и отпущен — проверяем, где он находится
				for overlapping_area in area_2d.get_overlapping_areas():
					if overlapping_area.is_in_group("trash_can"):
						queue_free()
						return # Завершаем выполнение, так как узел удален

	elif event is InputEventMouseMotion and is_dragging:
		global_position = get_global_mouse_position() - drag_offset
