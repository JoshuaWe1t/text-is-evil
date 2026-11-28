class_name EditObject
extends TextureRect


@export var item_id: String
@export var text_blocks: Array[RichTextLabel]
@export var block_char_limits: Array[int]

var _base_pos: Vector2
var _shake_tween: Tween
var original_texts: Array[String] = []
var replacement_texts: Array[String] = []
var processed_bbcode: Array[String] = []
var censor_indices: Array[int] = []

var current_desk_item: Node = null 


func _ready() -> void:
	EventBus.opened_for_editing.connect(_on_opened_for_editing)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


func _on_opened_for_editing(incoming_id: String, node: Node) -> void:
	if incoming_id == item_id:
		current_desk_item = node
		if "is_being_edited" in current_desk_item:
			current_desk_item.is_being_edited = true
		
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
	replacement_texts.clear()
	processed_bbcode.clear()
	censor_indices.clear()
	
	for i in range(text_blocks.size()):
		var target_length = 100
		if i < block_char_limits.size():
			target_length = block_char_limits[i]
			
		var gen_text = TextGenerator.generate_text(target_length)
		
		var repl_text = TextGenerator.generate_text(target_length)
		while repl_text.length() < gen_text.length():
			repl_text += " " + TextGenerator.generate_text(target_length)
		
		text_blocks[i].text = gen_text
		original_texts.append(gen_text)
		replacement_texts.append(repl_text)
		processed_bbcode.append("")
		censor_indices.append(0)
		
	node.set_meta("is_initialized", true)
	node.set_meta("original_texts", original_texts.duplicate())
	node.set_meta("replacement_texts", replacement_texts.duplicate())
	node.set_meta("processed_bbcode", processed_bbcode.duplicate())
	node.set_meta("censor_indices", censor_indices.duplicate())


func _load_existing_content(node: Node) -> void:
	original_texts = node.get_meta("original_texts").duplicate()
	replacement_texts = node.get_meta("replacement_texts").duplicate()
	processed_bbcode = node.get_meta("processed_bbcode").duplicate()
	censor_indices = node.get_meta("censor_indices").duplicate()
	
	for i in range(text_blocks.size()):
		var visible_part = original_texts[i].substr(censor_indices[i])
		text_blocks[i].text = processed_bbcode[i] + visible_part


func _on_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("LBM"):
		EventBus.edit_tool_mode_changed.emit("erase")
		censor_next_char()
	elif event.is_action_pressed("RBM"):
		if GameManager.upgrades_levels.get("pencil", 0) > 0:
			EventBus.edit_tool_mode_changed.emit("rewrite")
			rewrite_next_char()


func censor_next_char() -> void:
	_process_next_chars(false)


func rewrite_next_char() -> void:
	_process_next_chars(true)


func _process_next_chars(is_rewrite: bool) -> void:
	var chars_per_click: int = 1 + GameManager.upgrades_levels.get("click_area", 0)
	
	var cost_key = "rewrite_char_cost" if is_rewrite else "erase_char_cost"
	var base_char_cost: int = GameConstant.constants_db.get(cost_key, GameConstant.constants_db.get("erase_char_cost", 1))
	var char_cost: int = base_char_cost + GameManager.upgrades_levels.get("char_weight", 0)
	
	var total_processed_this_click: int = 0
	var total_points_gained: int = 0
	
	for i in range(text_blocks.size()):
		var og_text = original_texts[i]
		var repl_text = replacement_texts[i]
		var c_idx = censor_indices[i]
		var start_idx = c_idx
		
		var changed_in_current_block: bool = false
		
		while total_processed_this_click < chars_per_click and c_idx < og_text.length():
			while c_idx < og_text.length() and og_text[c_idx] in [" ", "\n"]:
				c_idx += 1
				
			if c_idx < og_text.length():
				c_idx += 1
				total_processed_this_click += 1
				total_points_gained += char_cost
				changed_in_current_block = true
				
		if changed_in_current_block:
			var chunk_len = c_idx - start_idx
			
			if is_rewrite:
				AudioManager.play_sfx("pencil_write", "Pencil", 0.12)
				var new_chunk = repl_text.substr(start_idx, chunk_len)
				processed_bbcode[i] += "[color=#3a4a5e]" + new_chunk + "[/color]"
			else:
				AudioManager.play_sfx("eraser", "Eraser", 0.12)
				var erased_chunk = og_text.substr(start_idx, chunk_len)
				processed_bbcode[i] += "[color=transparent]" + erased_chunk + "[/color]"
				
			censor_indices[i] = c_idx
			var visible_part = og_text.substr(c_idx)
			text_blocks[i].text = processed_bbcode[i] + visible_part
			
			if current_desk_item != null:
				current_desk_item.set_meta("censor_indices", censor_indices.duplicate())
				current_desk_item.set_meta("processed_bbcode", processed_bbcode.duplicate())
				
		if total_processed_this_click >= chars_per_click:
			break

	if total_processed_this_click > 0:
		if is_rewrite and current_desk_item != null and current_desk_item.has_method("mark_as_rewritten"):
			current_desk_item.mark_as_rewritten()
			
		_shake()
		GameManager.add_reputation(total_points_gained)
		_spawn_floating_text(get_global_mouse_position(), total_points_gained)
		
		if is_rewrite:
			EventBus.chars_rewritten.emit(total_processed_this_click)
		else:
			EventBus.chars_erased.emit(total_processed_this_click)
			
		return
		
	print("Все блоки текста на документе полностью отцензурированы!")
	
	EventBus.document_fully_censored.emit(item_id)
	
	if current_desk_item != null:
		current_desk_item.queue_free()
		current_desk_item = null
		
	EventBus.closed_editing.emit()
	hide()


func _spawn_floating_text(spawn_pos: Vector2, points: int) -> void:
	var float_label = Label.new()
	float_label.text = "+" + str(points)
	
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


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("PAUSE"):
		get_viewport().set_input_as_handled()
		hide()
		EventBus.closed_editing.emit()
		if current_desk_item != null:
			if "is_being_edited" in current_desk_item:
				current_desk_item.is_being_edited = false
			if current_desk_item.has_method("can_be_collected_by_tray") and current_desk_item.can_be_collected_by_tray():
				EventBus.item_edited.emit(current_desk_item)
			current_desk_item = null


func _shake() -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
		
	_shake_tween = create_tween()
	var intensity: float = 2.5
	var time_per_step: float = 0.03
	
	_shake_tween.tween_property(self, "global_position", _base_pos + Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), time_per_step)
	_shake_tween.tween_property(self, "global_position", _base_pos + Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity)), time_per_step)
	_shake_tween.tween_property(self, "global_position", _base_pos, time_per_step)
