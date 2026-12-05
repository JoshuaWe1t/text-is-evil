extends TextureRect

var item_id: String = ""
var is_done: int = 0 
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO
var start_click_pos: Vector2 = Vector2.ZERO
var is_shredding: bool = false 
var is_typing: bool = false
var is_in_tray: bool = false
var is_being_edited: bool = false
var has_rewritten: bool = false

@onready var area_2d: Area2D = $Area2D


func _ready() -> void:
	add_to_group("desk_items")


func setup(id: String, done_flag: int = 0) -> void:
	item_id = id
	is_done = done_flag
	
	# Документы из печатной машинки (is_done == 1) сразу считаются переписанными
	if is_done == 1:
		has_rewritten = true
		call_deferred("_notify_edited")
	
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
					texture = load("res://entities/items/desk_item/book4.png")


func _notify_edited() -> void:
	if is_inside_tree() and can_be_collected_by_tray():
		EventBus.item_edited.emit(self)


func mark_as_rewritten() -> void:
	has_rewritten = true


func is_rewritten() -> bool:
	return has_rewritten or is_done == 1


func can_be_collected_by_tray() -> bool:
	return (
		is_rewritten()
		and not is_in_tray
		and not is_shredding
		and not is_typing
		and not is_dragging
		and not is_being_edited
	)


func _gui_input(event: InputEvent) -> void:
	if is_shredding or is_typing or is_in_tray:
		return

	if event.is_action("LBM"):
		if event.pressed:
			is_dragging = true
			start_click_pos = global_position
			drag_offset = get_global_mouse_position() - global_position
			move_to_front()
		else:
			is_dragging = false
			
			if global_position.distance_to(start_click_pos) < 5.0:
				if is_done == 0:
					EventBus.opened_for_editing.emit(item_id, self)
				else:
					print("Документ уже отцензурирован, открытие заблокировано.")
			else:
				for overlapping_area in area_2d.get_overlapping_areas():
					if overlapping_area.is_in_group("trash_can"):
						EventBus.item_trashed.emit(item_id)
						queue_free()
						return
					elif overlapping_area.is_in_group("shredder"):
						if overlapping_area.has_method("insert_item") and overlapping_area.insert_item(self):
							return
					elif overlapping_area.is_in_group("typewriter"):
						if overlapping_area.has_method("insert_item") and overlapping_area.insert_item(self):
							return
					elif overlapping_area.is_in_group("censor_tray"):
						if overlapping_area.has_method("insert_item") and overlapping_area.insert_item(self):
							return
				
				# Если игрок просто отпустил переписанный предмет на столе — автосбор может его забрать
				if can_be_collected_by_tray():
					EventBus.item_edited.emit(self)

	elif event is InputEventMouseMotion and is_dragging:
		global_position = get_global_mouse_position() - drag_offset


func put_in_tray() -> void:
	is_in_tray = true
	is_dragging = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_2d.set_deferred("monitoring", false)
	area_2d.set_deferred("monitorable", false)


func start_typing() -> void:
	is_typing = true
	is_dragging = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_2d.set_deferred("monitoring", false)
	area_2d.set_deferred("monitorable", false)


func start_shredding() -> void:
	is_shredding = true
	is_dragging = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	area_2d.set_deferred("monitoring", false)
	area_2d.set_deferred("monitorable", false)
