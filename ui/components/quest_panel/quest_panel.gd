extends HBoxContainer

const MAX_VISIBLE_CARDS := 2
const SLIDE_DURATION := 0.2

@onready var toggle_button: Button = $ToggleButton
@onready var content_panel: PanelContainer = $ContentPanel
@onready var scroll_container: ScrollContainer = $ContentPanel/MarginContainer/VBoxContainer/ScrollContainer
@onready var quests_container: VBoxContainer = $ContentPanel/MarginContainer/VBoxContainer/ScrollContainer/QuestsContainer

var _card_style: StyleBoxFlat
var _bar_bg_style: StyleBoxFlat
var _bar_fill_style: StyleBoxFlat

var _is_collapsed: bool = false
var _slide_tween: Tween


func _ready() -> void:
	_init_styles()
	toggle_button.pressed.connect(_on_toggle_pressed)
	EventBus.quests_updated.connect(_redraw_quests)
	EventBus.quest_completed.connect(_on_quest_completed)
	_redraw_quests()


func _init_styles() -> void:
	# Фон карточки — как у UpgradeItem
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color(0.22, 0.21, 0.2, 1.0)
	_card_style.border_color = Color(0.07, 0.07, 0.07, 1.0)
	_card_style.set_border_width_all(2)
	_card_style.set_corner_radius_all(2)

	# Фон прогресс-бара — как у IconFrame
	_bar_bg_style = StyleBoxFlat.new()
	_bar_bg_style.bg_color = Color(0.12, 0.11, 0.11, 1.0)
	_bar_bg_style.border_color = Color(0.06, 0.06, 0.06, 1.0)
	_bar_bg_style.set_border_width_all(2)
	_bar_bg_style.set_corner_radius_all(2)

	# Заполнение прогресс-бара — как у BuyButton
	_bar_fill_style = StyleBoxFlat.new()
	_bar_fill_style.bg_color = Color(0.24, 0.4, 0.25, 1.0)
	_bar_fill_style.border_color = Color(0.07, 0.07, 0.07, 1.0)
	_bar_fill_style.set_border_width_all(1)
	_bar_fill_style.set_corner_radius_all(2)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_redraw_quests()


func _on_toggle_pressed() -> void:
	_is_collapsed = not _is_collapsed
	toggle_button.text = "<" if _is_collapsed else ">"

	var panel_width: float = maxf(content_panel.size.x, content_panel.custom_minimum_size.x)
	var btn_width: float = maxf(toggle_button.size.x, toggle_button.custom_minimum_size.x)

	var target_offset_right: float = panel_width if _is_collapsed else 0.0
	var target_offset_left: float = target_offset_right - (panel_width + btn_width)

	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()

	_slide_tween = create_tween()
	_slide_tween.set_parallel(true)
	_slide_tween.set_trans(Tween.TRANS_CUBIC)
	_slide_tween.set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(self, "offset_right", target_offset_right, SLIDE_DURATION)
	_slide_tween.tween_property(self, "offset_left", target_offset_left, SLIDE_DURATION)


func _redraw_quests() -> void:
	for child in quests_container.get_children():
		quests_container.remove_child(child)
		child.queue_free()

	var active_list := QuestManager.get_active_quests_info()
	visible = not active_list.is_empty()

	for q in active_list:
		var card := _create_quest_card(q)
		quests_container.add_child(card)

	_update_scroll_height()


func _update_scroll_height() -> void:
	# Ждем кадр, чтобы Label успели рассчитать перенос строк и реальную высоту карточек
	await get_tree().process_frame
	if not is_inside_tree():
		return

	var cards := quests_container.get_children()
	if cards.is_empty():
		scroll_container.custom_minimum_size.y = 0
		return

	var visible_count := mini(cards.size(), MAX_VISIBLE_CARDS)
	var separation: int = quests_container.get_theme_constant("separation")
	var total_height: float = 0.0

	for i in range(visible_count):
		var card := cards[i] as Control
		if card:
			total_height += card.get_combined_minimum_size().y

	if visible_count > 1:
		total_height += separation * (visible_count - 1)

	scroll_container.custom_minimum_size.y = total_height


func _create_quest_card(q: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _card_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)

	var title := Label.new()
	title.text = tr(str(q["title"]))
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85, 1.0))
	box.add_child(title)

	var desc := Label.new()
	desc.text = tr(str(q["description"]))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color(0.76, 0.74, 0.7, 1.0))
	box.add_child(desc)

	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 6)

	var bar := ProgressBar.new()
	bar.max_value = int(q["target_amount"])
	bar.value = int(q["current"])
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 14
	bar.add_theme_stylebox_override("background", _bar_bg_style)
	bar.add_theme_stylebox_override("fill", _bar_fill_style)
	progress_row.add_child(bar)

	var counter := Label.new()
	counter.text = "%d/%d" % [int(q["current"]), int(q["target_amount"])]
	counter.add_theme_font_size_override("font_size", 12)
	counter.add_theme_color_override("font_color", Color(0.83, 0.77, 0.62, 1.0))
	progress_row.add_child(counter)

	box.add_child(progress_row)

	var reward: int = int(q.get("reward_reputation", 0))
	if reward > 0:
		var reward_lbl := Label.new()
		reward_lbl.text = tr("QUEST_REWARD") % reward
		reward_lbl.add_theme_font_size_override("font_size", 12)
		reward_lbl.add_theme_color_override("font_color", Color(0.55, 0.78, 0.56, 1.0))
		box.add_child(reward_lbl)

	return card


func _on_quest_completed(_quest_data: Dictionary) -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.15, 1.25, 1.05), 0.12)
	tween.tween_property(self, "modulate", Color.WHITE, 0.25)
