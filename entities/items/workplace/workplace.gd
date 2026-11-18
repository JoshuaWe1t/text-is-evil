extends TextureRect

@export var desk_item_scene: PackedScene 
@onready var spawn_area = $SpawnArea
@onready var done_area = $DoneArea # Добавляем ссылку на DoneArea

func _ready() -> void:
	# Подписываемся на запросы
	EventBus.item_requested.connect(spawn_item_on_desk)
	EventBus.document_fully_censored.connect(spawn_edited_item_on_desk)


func spawn_item_on_desk(item_id: String) -> void:
	if not desk_item_scene:
		return
		
	var new_item = desk_item_scene.instantiate()
	add_child(new_item) 
	
	var random_offset = Vector2(randf_range(-30, 30), randf_range(-30, 30))
	new_item.global_position = spawn_area.global_position + random_offset
	
	new_item.setup(item_id)


func spawn_edited_item_on_desk(item_id: String) -> void:
	if not desk_item_scene:
		return
		
	var new_item = desk_item_scene.instantiate()
	add_child(new_item) 
	
	# Спавним в области DoneArea с небольшим случайным смещением
	var random_offset = Vector2(randf_range(-20, 20), randf_range(-20, 20))
	new_item.global_position = done_area.global_position + random_offset
	
	new_item.setup(item_id, 1)
	
	# Помечаем объект как отредактированный, чтобы запретить его повторное открытие
	new_item.set_meta("is_edited", true)
	
	# Опционально: можно изменить цвет спрайта, чтобы игрок визуально отличал готовые документы
	# new_item.modulate = Color(0.8, 1.0, 0.8)
