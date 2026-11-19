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
	bulletin_shelf.visible = true 
	
	decree_shelf.visible = GameManager.upgrades_levels.get("decree_shelf", 0) > 0
	newspaper_shelf.visible = GameManager.upgrades_levels.get("newspaper_shelf", 0) > 0
	book_shelf.visible = GameManager.upgrades_levels.get("book_newspaper_shelf", 0) > 0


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
