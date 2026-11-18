extends Control

# Путь к сцене элемента списка, которую мы создали в Части 1
const UPGRADE_ITEM_SCENE = preload("res://ui/components/upgrade_item/upgrade_item.tscn")

@onready var items_container = $Panel/VBoxContainer/ScrollContainer/ItemsContainer
@onready var rep_label = $Panel/VBoxContainer/TopBar/RepLabel
@onready var close_button: Button = $Panel/HBoxContainer/MarginContainer/VBoxContainer/CloseButton


func _ready() -> void:
	# Подписываемся на сигнал изменения репутации (вы используете EventBus)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	if close_button:
		close_button.pressed.connect(_on_close_button_pressed)
	# Первичное обновление текста репутации
	_on_reputation_changed(GameManager.reputation)
	
	# Генерируем список улучшений
	generate_shop_items()


func generate_shop_items() -> void:
	# Очищаем контейнер на всякий случай
	for child in items_container.get_children():
		child.queue_free()
		
	# Проходимся по всем ключам в базе данных
	for upgrade_id in GameManager.upgrades_db.keys():
		var data = GameManager.upgrades_db[upgrade_id]
		print(upgrade_id)
		# --- Здесь можно добавить проверку на requirements (req_expression) ---
		# Если вы хотите скрывать предметы, требования для которых не выполнены,
		# логику проверки нужно добавить сюда перед инстанцированием.
		# Временно создаем все элементы.
		
		var item_ui = UPGRADE_ITEM_SCENE.instantiate()
		items_container.add_child(item_ui)
		item_ui.setup(upgrade_id)


func _on_reputation_changed(new_reputation: int) -> void:
	rep_label.text = "Репутация: " + str(new_reputation)
	
	# Пробегаемся по всем созданным карточкам и обновляем доступность кнопок
	for child in items_container.get_children():
		if child.has_method("update_ui"):
			child.update_ui()


func _on_close_button_pressed() -> void:
	# Сообщаем внешнему миру, что магазин хочет закрыться
	EventBus.close_requested.emit()
