extends TextureRect

@onready var bulletin_shelf: TextureButton = $BulletinShelf
@onready var decree_shelf: TextureButton = $DecreeShelf
@onready var newspaper_shelf: TextureButton = $NewspaperShelf
@onready var book_shelf: TextureButton = $BookShelf


func _ready() -> void:
	bulletin_shelf.pressed.connect(_on_bulletin_shelf_pressed)
	decree_shelf.pressed.connect(_on_decree_shelf_pressed)
	newspaper_shelf.pressed.connect(_on_newspaper_shelf_pressed)
	book_shelf.pressed.connect(_on_book_shelf_pressed)
	
	EventBus.reputation_changed.connect(_on_reputation_changed)
	
	update_shelves_state()
	update_shelves_sprite()


func update_shelves_state() -> void:
	# Базовая полка всегда открыта
	_configure_shelf(bulletin_shelf, true, "bulletin_cost")
	
	# Остальные полки открываются после покупки улучшений
	var has_decree = GameManager.upgrades_levels.get("decree_shelf", 0) > 0
	var has_newspaper = GameManager.upgrades_levels.get("newspaper_shelf", 0) > 0
	var has_book = GameManager.upgrades_levels.get("book_newspaper_shelf", 0) > 0
	
	_configure_shelf(decree_shelf, has_decree, "decree_cost")
	_configure_shelf(newspaper_shelf, has_newspaper, "newspaper_cost")
	_configure_shelf(book_shelf, has_book, "book_cost")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		update_shelves_state()


func _configure_shelf(shelf: TextureButton, is_unlocked: bool, cost_key: String) -> void:
	shelf.visible = true
	shelf.disabled = not is_unlocked
	
	if is_unlocked:
		var cost: int = GameConstant.constants_db.get(cost_key, 0)
		shelf.tooltip_text = tr("RACK_PRICE") % cost
		shelf.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		shelf.tooltip_text = tr("RACK_UNAVAILABLE")
		shelf.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN


func update_shelves_sprite() -> void:	
	if GameManager.upgrades_levels.get("decree_shelf", 0) > 0:
		self.texture = load("res://entities/items/censorship_shelf/sprites/shelves_decree.png")
	if GameManager.upgrades_levels.get("newspaper_shelf", 0) > 0:
		self.texture = load("res://entities/items/censorship_shelf/sprites/shelves_newspaper.png")
	if GameManager.upgrades_levels.get("book_newspaper_shelf", 0) > 0:
		self.texture = load("res://entities/items/censorship_shelf/sprites/shelves_book.png")


func _on_reputation_changed(_new_reputation: int) -> void:
	update_shelves_state()
	update_shelves_sprite()


func _try_take_item(item_name: String, cost_key: String) -> void:
	var cost: int = GameConstant.constants_db.get(cost_key, 0)
	
	if GameManager.reputation >= cost:
		GameManager.reputation -= cost
		EventBus.reputation_changed.emit(GameManager.reputation)
		print("Взят объект: ", item_name, ". Списано: ", cost)
		EventBus.item_requested.emit(item_name)
	else:
		print("Недостаточно средств для взятия: ", item_name)


func _on_bulletin_shelf_pressed() -> void:
	_try_take_item("bulletin", "bulletin_cost")


func _on_decree_shelf_pressed() -> void:
	_try_take_item("decree", "decree_cost")


func _on_newspaper_shelf_pressed() -> void:
	_try_take_item("newspaper", "newspaper_cost")


func _on_book_shelf_pressed() -> void:
	_try_take_item("book", "book_cost")
