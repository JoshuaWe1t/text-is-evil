extends Control

@onready var journal_upgrades: TextureButton = $MarginContainer/JournalUpgrades
@export var shop_ui: Control 

var is_open: bool = false
var tween: Tween


func _ready() -> void:
	journal_upgrades.pressed.connect(toggle_shop)
	
	if shop_ui:
		# Подписываемся на сигнал закрытия из магазина
		EventBus.close_requested.connect(close_shop)
		call_deferred("_hide_shop_instantly")


func _hide_shop_instantly() -> void:
	shop_ui.position.x = get_viewport_rect().size.x


func toggle_shop() -> void:
	if is_open:
		close_shop()
	else:
		open_shop()


func open_shop() -> void:
	if not shop_ui:
		return
		
	if tween and tween.is_running():
		tween.kill()
		
	tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var target_x = get_viewport_rect().size.x - shop_ui.size.x
	tween.tween_property(shop_ui, "position:x", target_x, 0.3)
	is_open = true


func close_shop() -> void:
	if not shop_ui:
		return
		
	if tween and tween.is_running():
		tween.kill()
		
	tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(shop_ui, "position:x", get_viewport_rect().size.x, 0.3)
	is_open = false
