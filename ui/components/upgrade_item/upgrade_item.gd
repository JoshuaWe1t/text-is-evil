extends PanelContainer

var upgrade_id: String = ""

@onready var icon: TextureRect = $MarginContainer/HBoxContainer/Icon
@onready var name_label = $MarginContainer/HBoxContainer/VBoxContainer/NameLabel
@onready var desc_label = $MarginContainer/HBoxContainer/VBoxContainer/DescLabel
@onready var level_label = $MarginContainer/HBoxContainer/VBoxContainer2/LevelLabel
@onready var cost_label = $MarginContainer/HBoxContainer/VBoxContainer2/CostLabel
@onready var buy_button: Button = $MarginContainer/HBoxContainer/HBoxContainer/BuyButton


func _ready():
	buy_button.pressed.connect(_on_buy_pressed)
	setup("click_area")

# Метод для инициализации карточки данными из словаря
func setup(id: String) -> void:
	upgrade_id = id
	var data = GameManager.upgrades_db[id]
	
	icon.texture = load(data["icon"])
	name_label.text = data["display_name"]
	desc_label.text = data["description"]
	
	# Настройка переноса текста для описания, чтобы UI не ломался
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	
	update_ui()


# Обновление состояния (цены, уровня, доступности кнопки)
func update_ui() -> void:
	if upgrade_id == "": return
	
	var data = GameManager.upgrades_db[upgrade_id]
	var current_level = GameManager.upgrades_levels.get(upgrade_id, 0)
	var max_level = data["max_level"]
	var cost = GameManager.get_upgrade_cost(upgrade_id)
	
	level_label.text = "Уровень: %d / %d" % [current_level, max_level]
	
	if current_level >= max_level:
		cost_label.text = "Максимум!"
		buy_button.text = "Куплено"
		buy_button.disabled = true
	else:
		cost_label.text = "Цена: %d реп." % cost
		buy_button.text = "Купить"
		# Кнопка доступна только если хватает репутации
		buy_button.disabled = GameManager.reputation < cost


func _on_buy_pressed() -> void:
	# Вызываем функцию покупки из вашего глобального скрипта
	if GameManager.buy_upgrade(upgrade_id):
		# Если покупка успешна, обновляем UI карточки
		update_ui()
