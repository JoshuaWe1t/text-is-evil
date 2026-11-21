extends Area2D

@onready var stack_marker: Marker2D = $Marker2D

var stored_items: Array[Node] = []
var is_clearing: bool = false
var _last_item_tween: Tween = null

@export var floating_text_offset: Vector2 = Vector2(35.0, -20.0)

func _ready() -> void:
	add_to_group("censor_tray")
	
	EventBus.upgrade_bought.connect(_on_upgrade_bought)
	EventBus.item_edited.connect(_on_item_edited)
	
	_update_unlock_state()


func _update_unlock_state() -> void:
	var unlocked: bool = is_unlocked()
	visible = unlocked
	set_deferred("monitoring", unlocked)
	set_deferred("monitorable", unlocked)
	
	if unlocked and is_autoload_unlocked():
		call_deferred("_try_autoload_items")


func is_unlocked() -> bool:
	return GameManager.upgrades_levels.get("censor_tray", 0) > 0


func is_autoload_unlocked() -> bool:
	return GameManager.upgrades_levels.get("censor_tray_autoload", 0) > 0


func get_max_capacity() -> int:
	var base_cap: int = int(GameConstant.constants_db.get("censor_tray_base_capacity", 3))
	var lvl: int = GameManager.upgrades_levels.get("censor_tray_value", 0)
	var per_lvl: int = int(GameManager.upgrades_db.get("censor_tray_value", {}).get("effect_value", 3))
	return base_cap + lvl * per_lvl


func get_bonus_multiplier() -> float:
	var lvl: int = GameManager.upgrades_levels.get("censor_tray_bonus", 0)
	var per_lvl: float = float(GameManager.upgrades_db.get("censor_tray_bonus", {}).get("effect_value", 0.15))
	return 1.0 + lvl * per_lvl


func _get_item_base_reward(item: Node) -> float:
	# Если в items.csv задана награда (например, tray_reward или base_reward), берем её; иначе константу
	var item_data: Dictionary = GameManager.objects_db.get(item.item_id, {})
	if item_data.has("tray_reward"):
		return float(item_data["tray_reward"])
	if item_data.has("base_reward"):
		return float(item_data["base_reward"])
	return float(GameConstant.constants_db.get("censor_tray_base_reward", 50))


# Вызывается при ручном сбросе игроком или автосбором
func insert_item(item: Node) -> bool:
	if not is_unlocked() or is_clearing:
		return false
		
	if stored_items.size() >= get_max_capacity():
		return false
		
	if not is_instance_valid(item) or item in stored_items:
		return false
		
	if not item.has_method("is_rewritten") or not item.is_rewritten():
		print("Лоток принимает только отредактированные (переписанные) документы.")
		return false
		
	if item.has_method("put_in_tray"):
		item.put_in_tray()
		
	stored_items.append(item)
	var stack_index: int = stored_items.size() - 1
	
	# Плавно переносим документ в стопку на Marker2D
	item.move_to_front()
	var target_pos: Vector2 = stack_marker.global_position - (item.size / 2.0) + Vector2(randf_range(-3.0, 3.0), -stack_index * 4.0)
	
	var tween := create_tween()
	tween.tween_property(item, "global_position", target_pos, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_last_item_tween = tween
	
	# Если место закончилось — запускаем очистку и выдачу репутации
	if stored_items.size() >= get_max_capacity():
		_process_full_tray()
		
	return true


func _process_full_tray() -> void:
	if is_clearing:
		return
	is_clearing = true
	
	# Ждем завершения анимации последнего прилетевшего документа
	if _last_item_tween and _last_item_tween.is_valid():
		await _last_item_tween.finished
		
	# Короткая пауза, чтобы игрок увидел заполненную стопку
	await get_tree().create_timer(0.15).timeout
	
	var total_base_reward: float = 0.0
	for item in stored_items:
		if is_instance_valid(item):
			total_base_reward += _get_item_base_reward(item)
			item.queue_free()
			
	stored_items.clear()
	
	var final_reward: int = int(round(total_base_reward * get_bonus_multiplier()))
	if final_reward > 0:
		GameManager.add_reputation(final_reward)
		_spawn_floating_text(stack_marker.global_position, final_reward)
		
	is_clearing = false
	
	# Если куплен автосбор — сразу забираем оставшиеся на столе отредактированные предметы
	if is_autoload_unlocked():
		call_deferred("_try_autoload_items")


func _on_upgrade_bought(upgrade_id: String) -> void:
	if upgrade_id == "censor_tray":
		_update_unlock_state()
	elif upgrade_id == "censor_tray_autoload" or upgrade_id == "censor_tray_value":
		if is_unlocked() and is_autoload_unlocked() and not is_clearing:
			_try_autoload_items()


func _on_item_edited(item_node: Node) -> void:
	if not is_unlocked() or not is_autoload_unlocked() or is_clearing:
		return
	if is_instance_valid(item_node) and item_node.has_method("can_be_collected_by_tray") and item_node.can_be_collected_by_tray():
		insert_item(item_node)


func _try_autoload_items() -> void:
	if not is_unlocked() or not is_autoload_unlocked() or is_clearing:
		return
		
	for item in get_tree().get_nodes_in_group("desk_items"):
		if is_clearing or stored_items.size() >= get_max_capacity():
			break
		if is_instance_valid(item) and item.has_method("can_be_collected_by_tray") and item.can_be_collected_by_tray():
			insert_item(item)


func _spawn_floating_text(spawn_pos: Vector2, points: int) -> void:
	var float_label := Label.new()
	float_label.text = "+" + str(points)
	float_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	float_label.top_level = true
	float_label.z_as_relative = false
	float_label.z_index = 100
	
	float_label.add_theme_color_override("font_color", Color(0.169, 0.636, 0.705, 1.0))
	float_label.add_theme_color_override("font_outline_color", Color.BLACK)
	float_label.add_theme_constant_override("outline_size", 4)
	float_label.add_theme_font_size_override("font_size", 24)
	
	# Добавляем в сам лоток — так Label окажется в том же CanvasLayer
	add_child(float_label)
	float_label.global_position = spawn_pos + floating_text_offset
	
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(float_label, "global_position:y", float_label.global_position.y - 45.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(float_label, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(float_label.queue_free)
