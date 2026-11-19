class_name EditObject
extends TextureRect


@export var item_id: String
@export var text_blocks: Array[RichTextLabel]
@export var block_char_limits: Array[int]

var _base_pos: Vector2
var _shake_tween: Tween
var original_texts: Array[String] = []
var censor_indices: Array[int] = []

var current_desk_item: Node = null 


func _ready() -> void:
	EventBus.opened_for_editing.connect(_on_opened_for_editing)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


func _on_opened_for_editing(incoming_id: String, node: Node) -> void:
	if incoming_id == item_id:
		current_desk_item = node
		
		if not node.has_meta("is_initialized"):
			_generate_new_content(node)
		else:
			_load_existing_content(node)
			
		show()
		move_to_front()
		
		var screen_size = get_viewport_rect().size
		_base_pos = (screen_size - size) / 2
		global_position = _base_pos


func _generate_new_content(node: Node) -> void:
	original_texts.clear()
	censor_indices.clear()
	
	for i in range(text_blocks.size()):
		var target_length = 100
		if i < block_char_limits.size():
			target_length = block_char_limits[i]
			
		var gen_text = TextGenerator.generate_text(target_length)
		
		text_blocks[i].text = gen_text
		original_texts.append(gen_text)
		censor_indices.append(0)
		
	node.set_meta("is_initialized", true)
	node.set_meta("original_texts", original_texts.duplicate())
	node.set_meta("censor_indices", censor_indices.duplicate())


func _load_existing_content(node: Node) -> void:
	original_texts = node.get_meta("original_texts").duplicate()
	censor_indices = node.get_meta("censor_indices").duplicate()
	
	for i in range(text_blocks.size()):
		var og_text = original_texts[i]
		var c_idx = censor_indices[i]
		
		var erased_part = og_text.substr(0, c_idx)
		var visible_part = og_text.substr(c_idx)
		
		text_blocks[i].text = "[color=transparent]" + erased_part + "[/color]" + visible_part


func _on_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("LBM"):
		censor_next_char()
	elif event.is_action_pressed("RBM"):
		rewrite_next_char()


func censor_next_char() -> void:
	# 1. Считываем уровни улучшений (если их нет в словаре, get вернет 0)
	var chars_to_erase: int = 1 + GameManager.upgrades_levels.get("click_area", 0)
	
	var base_char_cost: int = GameConstant.constants_db.get("erase_char_cost", 1)
	var char_cost: int = base_char_cost + GameManager.upgrades_levels.get("char_weight", 0)
	
	var total_erased_this_click: int = 0
	var total_points_gained: int = 0
	
	for i in range(text_blocks.size()):
		var og_text = original_texts[i]
		var c_idx = censor_indices[i]
		
		var erased_in_current_block: bool = false
		
		# Продолжаем стирать, пока не достигнем лимита клика или конца текущего блока
		while total_erased_this_click < chars_to_erase and c_idx < og_text.length():
			# Пропускаем невидимые символы (они не тратят лимит стирания)
			while c_idx < og_text.length() and og_text[c_idx] in [" ", "\n"]:
				c_idx += 1
				
			# Стираем значащий символ
			if c_idx < og_text.length():
				c_idx += 1
				total_erased_this_click += 1
				total_points_gained += char_cost
				erased_in_current_block = true
				
		# Если в этом блоке произошли изменения, обновляем его UI и метаданные
		if erased_in_current_block:
			censor_indices[i] = c_idx
			
			var erased_part = og_text.substr(0, c_idx)
			var visible_part = og_text.substr(c_idx)
			
			text_blocks[i].text = "[color=transparent]" + erased_part + "[/color]" + visible_part
			
			if current_desk_item != null:
				current_desk_item.set_meta("censor_indices", censor_indices.duplicate())
				
		# Если исчерпали силу клика, прерываем проход по остальным блокам
		if total_erased_this_click >= chars_to_erase:
			break

	# Если хоть один символ был стерт, выдаем награду
	if total_erased_this_click > 0:
		_shake()
		GameManager.add_reputation(total_points_gained)
		_spawn_floating_text(get_global_mouse_position(), total_points_gained)
		return
			
	print("Все блоки текста на документе полностью отцензурированы!")
	
	# 1. Отправляем сигнал о готовности документа ПЕРЕД закрытием
	EventBus.document_fully_censored.emit(item_id)
	
	# 2. Удаляем старый спрайт со стола
	if current_desk_item != null:
		current_desk_item.queue_free()
		current_desk_item = null
		
	# 3. Закрываем текущий объект редактирования
	EventBus.closed_editing.emit()
	hide()


func _spawn_floating_text(spawn_pos: Vector2, points: int) -> void:
	var float_label = Label.new()
	float_label.text = "+" + str(points)
	
	# Отключаем фильтр мыши, чтобы текст не блокировал клики, пока летит вверх
	float_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	float_label.add_theme_color_override("font_color", Color(0.169, 0.636, 0.705, 1.0))
	float_label.add_theme_color_override("font_outline_color", Color.BLACK)
	float_label.add_theme_constant_override("outline_size", 4)
	float_label.add_theme_font_size_override("font_size", 24)
	
	add_child(float_label)
	
	float_label.global_position = spawn_pos - Vector2(10, 10) 
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	tween.tween_property(float_label, "global_position:y", float_label.global_position.y - 40, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(float_label, "modulate:a", 0.0, 0.5)
	
	tween.chain().tween_callback(float_label.queue_free)


func rewrite_next_char() -> void:
	print("Вызвано переписывание символа (ПКМ)")


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("PAUSE"):
		hide()
		EventBus.closed_editing.emit()
		current_desk_item = null


func _shake() -> void:
	# Если игрок кликает очень быстро, отменяем прошлую анимацию тряски
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
		
	_shake_tween = create_tween()
	var intensity: float = 2.5 # Сила тряски в пикселях (можно менять)
	var time_per_step: float = 0.03 # Скорость одного рывка
	
	# Делаем два быстрых рывка в случайные стороны и возвращаем в центр
	_shake_tween.tween_property(self, "global_position", _base_pos + Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), time_per_step)
	_shake_tween.tween_property(self, "global_position", _base_pos + Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), time_per_step)
	_shake_tween.tween_property(self, "global_position", _base_pos, time_per_step)
