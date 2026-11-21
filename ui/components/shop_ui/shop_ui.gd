extends Control

enum Tab { UPGRADES, ITEMS }

const UPGRADE_ITEM_SCENE = preload("res://ui/components/upgrade_item/upgrade_item.tscn")
const ITEM_CATEGORIES: Array[String] = ["tool", "passive"]

@onready var upgrades_scroll: ScrollContainer = $Panel/VBoxContainer/UpgradesScroll
@onready var upgrades_container: VBoxContainer = $Panel/VBoxContainer/UpgradesScroll/MarginContainer/UpgradesContainer

@onready var items_scroll: ScrollContainer = $Panel/VBoxContainer/ItemsScroll
@onready var items_container: VBoxContainer = $Panel/VBoxContainer/ItemsScroll/MarginContainer/ItemsContainer

@onready var upgrades_tab_button: Button = $Panel/VBoxContainer/TabBar/UpgradesTabButton
@onready var items_tab_button: Button = $Panel/VBoxContainer/TabBar/ItemsTabButton

@onready var rep_label: Label = $Panel/VBoxContainer/TopBar/RepLabel
@onready var close_button: Button = $Panel/HBoxContainer/MarginContainer/VBoxContainer/CloseButton


func _ready() -> void:
	EventBus.reputation_changed.connect(_on_reputation_changed)
	if close_button:
		close_button.pressed.connect(_on_close_button_pressed)

	_setup_tabs()
	_on_reputation_changed(GameManager.reputation)
	generate_shop_items()


func _setup_tabs() -> void:
	var tab_group := ButtonGroup.new()
	upgrades_tab_button.toggle_mode = true
	items_tab_button.toggle_mode = true
	upgrades_tab_button.button_group = tab_group
	items_tab_button.button_group = tab_group

	upgrades_tab_button.pressed.connect(_show_tab.bind(Tab.UPGRADES))
	items_tab_button.pressed.connect(_show_tab.bind(Tab.ITEMS))

	upgrades_tab_button.button_pressed = true
	_show_tab(Tab.UPGRADES)


func _show_tab(tab: Tab) -> void:
	upgrades_scroll.visible = (tab == Tab.UPGRADES)
	items_scroll.visible = (tab == Tab.ITEMS)


func generate_shop_items() -> void:
	for child in upgrades_container.get_children():
		child.queue_free()
	for child in items_container.get_children():
		child.queue_free()

	for upgrade_id in GameManager.upgrades_db.keys():
		var data = GameManager.upgrades_db[upgrade_id]

		var current_level = GameManager.upgrades_levels.get(upgrade_id, 0)
		var max_level = data["max_level"]
		var vis_mode = str(data.get("visibility", "always")).strip_edges().to_lower()

		if current_level >= max_level or vis_mode == "none":
			continue

		var category: String = str(data.get("category", "")).strip_edges().to_lower()
		var target_container: VBoxContainer = items_container if category in ITEM_CATEGORIES else upgrades_container

		var item_ui = UPGRADE_ITEM_SCENE.instantiate()
		target_container.add_child(item_ui)
		item_ui.setup(upgrade_id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		rep_label.text = tr("SHOP_REPUTATION") % str(GameManager.reputation)


func _on_reputation_changed(new_reputation: int) -> void:
	rep_label.text = tr("SHOP_REPUTATION") % str(new_reputation)

	for container in [upgrades_container, items_container]:
		for child in container.get_children():
			if child.has_method("update_ui"):
				child.update_ui()


func _on_close_button_pressed() -> void:
	EventBus.close_requested.emit()
