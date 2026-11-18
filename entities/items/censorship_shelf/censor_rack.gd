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


func _on_bulletin_shelf_pressed() -> void:
	print("bulletin")
	EventBus.item_requested.emit("bulletin")


func _on_decree_shelf_pressed() -> void:
	print("decree")
	if false:
		EventBus.item_requested.emit("decree")


func _on_newspaper_shelf_pressed() -> void:
	print("newspaper")
	if false:
		EventBus.item_requested.emit("newspaper")


func _on_book_shelf_pressed() -> void:
	print("book")
	if false:
		EventBus.item_requested.emit("book")
