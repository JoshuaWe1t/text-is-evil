extends TextureRect

@export var desk_item_scene: PackedScene 

@onready var spawn_area = $SpawnArea
@onready var done_area = $DoneArea
@onready var censor_tray: Area2D = $Items/CensorTray
@onready var trash_can: Area2D = $Items/TrashCan
@onready var shredder: Area2D = $Items/Shredder
@onready var typewriters: Array[Area2D] = [
	$Items/Typewritter1,
	$Items/Typewritter2,
	$Items/Typewritter3
]

const TRASH_UPGRADE_ID = "trash_basket" 
const CENSOR_TRAY_UPGRADE_ID = "censor_tray"
const SHREDDER_UPGRADE_ID = "shredder"
const TYPEWRITER_UPGRADE_ID = "typewriter"


func _ready() -> void:
	EventBus.item_requested.connect(spawn_item_on_desk)
	EventBus.document_fully_censored.connect(spawn_edited_item_on_desk)
	
	# Подписываемся на сигнал покупки
	EventBus.upgrade_bought.connect(_on_upgrade_bought)
	
	# Проверяем состояние при загрузке сцены
	update_trash_can_visibility()
	update_censor_tray_visibility()
	update_shredder_visibility()
	update_typewriters_visibility()


func update_trash_can_visibility() -> void:
	# Если уровень улучшения больше 0, значит оно куплено
	if GameManager.upgrades_levels.get(TRASH_UPGRADE_ID, 0) > 0:
		trash_can.show()
		# Включаем отслеживание коллизий
		trash_can.set_deferred("monitoring", true)
	else:
		trash_can.hide()
		# Отключаем коллизии, чтобы невидимое ведро не удаляло предметы
		trash_can.set_deferred("monitoring", false)


func update_censor_tray_visibility() -> void:
	# Если уровень улучшения больше 0, значит оно куплено
	if GameManager.upgrades_levels.get(CENSOR_TRAY_UPGRADE_ID, 0) > 0:
		censor_tray.show()
		# Включаем отслеживание коллизий
		censor_tray.set_deferred("monitoring", true)
	else:
		censor_tray.hide()
		# Отключаем коллизии, чтобы невидимое ведро не удаляло предметы
		censor_tray.set_deferred("monitoring", false)


func _on_upgrade_bought(upgrade_id: String) -> void:
	if upgrade_id == TRASH_UPGRADE_ID:
		update_trash_can_visibility()
	if upgrade_id == CENSOR_TRAY_UPGRADE_ID:
		update_censor_tray_visibility()
	if upgrade_id == SHREDDER_UPGRADE_ID:
		update_shredder_visibility()
	if upgrade_id == TYPEWRITER_UPGRADE_ID:
		update_typewriters_visibility()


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

func update_shredder_visibility() -> void:
	if GameManager.upgrades_levels.get(SHREDDER_UPGRADE_ID, 0) > 0:
		shredder.show()
		shredder.set_deferred("monitoring", true)
		shredder.set_deferred("monitorable", true)
	else:
		shredder.hide()
		shredder.set_deferred("monitoring", false)
		shredder.set_deferred("monitorable", false)


func update_typewriters_visibility() -> void:
	var level: int = GameManager.upgrades_levels.get(TYPEWRITER_UPGRADE_ID, 0)
	
	for i in range(typewriters.size()):
		var tw: Area2D = typewriters[i]
		var is_unlocked: bool = i < level
		
		tw.visible = is_unlocked
		tw.set_deferred("monitoring", is_unlocked)
		tw.set_deferred("monitorable", is_unlocked)
