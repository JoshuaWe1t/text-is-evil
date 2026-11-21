extends PanelContainer

const ITEM_CATEGORIES: Array[String] = ["tool", "passive"]

@export var upgrade_bg_color: Color = Color(0.32, 0.58, 0.85) # Светло-синий
@export var item_bg_color: Color = Color(0.12, 0.22, 0.38)    # Темно-синий

var upgrade_id: String = ""

@onready var icon: TextureRect = $MarginContainer/HBoxContainer/Icon
@onready var name_label = $MarginContainer/HBoxContainer/VBoxContainer/NameLabel
@onready var desc_label = $MarginContainer/HBoxContainer/VBoxContainer/DescLabel
@onready var level_label = $MarginContainer/HBoxContainer/VBoxContainer2/LevelLabel
@onready var cost_label = $MarginContainer/HBoxContainer/VBoxContainer2/CostLabel
@onready var buy_button: Button = $MarginContainer/HBoxContainer/HBoxContainer/BuyButton


func _ready():
	buy_button.pressed.connect(_on_buy_pressed)


# Метод для инициализации карточки данными из словаря
func setup(id: String) -> void:
	upgrade_id = id
	var data = GameManager.upgrades_db[id]
	
	icon.texture = load(data["icon"])
	name_label.text = data["display_name"]
	desc_label.text = data["description"]
	
	# Настройка переноса текста для описания, чтобы UI не ломался
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	_apply_background(str(data.get("category", "")).strip_edges().to_lower())
	
	update_ui()


func _apply_background(category: String) -> void:
	var base_style := get_theme_stylebox("panel")
	var style: StyleBoxFlat
	
	if base_style is StyleBoxFlat:
		# Дублируем ресурс, чтобы изменение цвета не затронуло все карточки сразу
		style = base_style.duplicate()
	else:
		style = StyleBoxFlat.new()
		style.set_corner_radius_all(6)
	
	if category in ITEM_CATEGORIES:
		style.bg_color = item_bg_color
	else:
		style.bg_color = upgrade_bg_color
		
	add_theme_stylebox_override("panel", style)


func update_ui() -> void:
	if upgrade_id == "": return
	
	var data = GameManager.upgrades_db[upgrade_id]
	var current_level = GameManager.upgrades_levels.get(upgrade_id, 0)
	var max_level = data["max_level"]
	
	# Если улучшение куплено полностью — удаляем карточку из магазина
	if current_level >= max_level:
		queue_free()
		return
	
	# Управляем видимостью карточки по полю visibility и req_expression
	visible = GameManager.is_upgrade_visible(upgrade_id)
	if not visible:
		return
	
	var cost = GameManager.get_upgrade_cost(upgrade_id)
	level_label.text = "Уровень: %d / %d" % [current_level, max_level]
	cost_label.text = "Цена: %s реп." % NumberFormatter.format(cost)
	buy_button.text = "Купить"
	
	buy_button.disabled = GameManager.reputation < cost


func _on_buy_pressed() -> void:
	# Вызываем функцию покупки из вашего глобального скрипта
	if GameManager.buy_upgrade(upgrade_id):
		# Если покупка успешна, обновляем UI карточки
		update_ui()
