extends PanelContainer

const ITEM_CATEGORIES: Array[String] = ["tool", "passive"]

@export var upgrade_bg_color: Color = Color(0.22, 0.21, 0.20, 1.0) # Графитовый (улучшения)
@export var item_bg_color: Color = Color(0.30, 0.23, 0.17, 1.0)    # Тёплый коричневый (предметы)

var upgrade_id: String = ""

@onready var icon: TextureRect = $MarginContainer/HBoxContainer/IconFrame/Icon
@onready var name_label: Label = $MarginContainer/HBoxContainer/InfoBox/NameLabel
@onready var desc_label: Label = $MarginContainer/HBoxContainer/InfoBox/DescLabel
@onready var level_label: Label = $MarginContainer/HBoxContainer/ActionBox/LevelLabel
@onready var buy_button: Button = $MarginContainer/HBoxContainer/ActionBox/BuyButton


func _ready() -> void:
	buy_button.pressed.connect(_on_buy_pressed)


func setup(id: String) -> void:
	upgrade_id = id
	var data = GameManager.upgrades_db[id]
	
	icon.texture = load(data["icon"])
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	_apply_background(str(data.get("category", "")).strip_edges().to_lower())
	_update_texts()
	update_ui()


func _apply_background(category: String) -> void:
	var base_style := get_theme_stylebox("panel")
	var style: StyleBoxFlat
	
	if base_style is StyleBoxFlat:
		style = base_style.duplicate()
	else:
		style = StyleBoxFlat.new()
		style.set_corner_radius_all(2)
		style.set_border_width_all(2)
		style.border_color = Color(0.07, 0.07, 0.07, 1.0)
	
	if category in ITEM_CATEGORIES:
		style.bg_color = item_bg_color
	else:
		style.bg_color = upgrade_bg_color
		
	add_theme_stylebox_override("panel", style)


func update_ui() -> void:
	if upgrade_id == "":
		return
	
	var data = GameManager.upgrades_db[upgrade_id]
	var current_level = GameManager.upgrades_levels.get(upgrade_id, 0)
	var max_level = data["max_level"]
	
	if current_level >= max_level:
		queue_free()
		return
	
	visible = GameManager.is_upgrade_visible(upgrade_id)
	if not visible:
		return
	
	if max_level == 1:
		level_label.visible = false
	elif max_level >= 999:
		level_label.visible = true
		level_label.text = tr("UI_LEVEL") % current_level
	else:
		level_label.visible = true
		level_label.text = tr("UI_LEVEL_MAX") % [current_level, max_level]
	
	var cost = GameManager.get_upgrade_cost(upgrade_id)
	buy_button.text = tr("UI_BUY_BTN") % NumberFormatter.format(cost)
	buy_button.disabled = GameManager.reputation < cost


func _on_buy_pressed() -> void:
	if GameManager.buy_upgrade(upgrade_id):
		update_ui()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and upgrade_id != "":
		_update_texts()
		update_ui()


func _update_texts() -> void:
	var key_prefix := "UPG_%s" % upgrade_id.to_upper()
	name_label.text = tr(key_prefix + "_NAME")
	desc_label.text = tr(key_prefix + "_DESC")
