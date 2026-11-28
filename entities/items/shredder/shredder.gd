extends Area2D

var is_busy: bool = false
var _current_item: Control = null
var _current_item_id: String = ""
var _item_base_pos: Vector2 = Vector2.ZERO
var _shake_timer: float = 0.0

const SHAKE_INTENSITY: float = 2.5
const SHAKE_STEP_TIME: float = 0.03


func _ready() -> void:
	add_to_group("shredder")


func _process(delta: float) -> void:
	if is_busy and is_instance_valid(_current_item):
		_shake_timer += delta
		if _shake_timer >= SHAKE_STEP_TIME:
			_shake_timer = 0.0
			_current_item.global_position = _item_base_pos + Vector2(
				randf_range(-SHAKE_INTENSITY, SHAKE_INTENSITY),
				randf_range(-SHAKE_INTENSITY, SHAKE_INTENSITY)
			)


func get_shred_duration() -> float:
	var base_time: float = float(GameManager.upgrades_db.get("shredder", {}).get("tick_rate_sec", 20.0))
	var speed_lvl: int = GameManager.upgrades_levels.get("shredder_speed", 0)
	var speed_step: float = float(GameManager.upgrades_db.get("shredder_speed", {}).get("effect_value", 1.0))
	return max(1.0, base_time - speed_lvl * speed_step)


func get_reputation_reward(item_id: String) -> int:
	var fallback_reward: float = float(GameManager.upgrades_db.get("shredder", {}).get("effect_value", 75.0))
	var item_data: Dictionary = GameManager.objects_db.get(item_id, {})
	var base_reward: float = float(item_data.get("shredder_reward", fallback_reward))
	
	var yield_lvl: int = GameManager.upgrades_levels.get("shredder_yield", 0)
	var yield_bonus: float = float(GameManager.upgrades_db.get("shredder_yield", {}).get("effect_value", 0.25))
	return int(round(base_reward * (1.0 + yield_lvl * yield_bonus)))


func insert_item(item: Control) -> bool:
	if is_busy or not visible or not is_instance_valid(item):
		return false

	is_busy = true
	_current_item = item
	_current_item_id = item.item_id
	_shake_timer = 0.0

	if item.has_method("start_shredding"):
		item.start_shredding()

	_item_base_pos = global_position - item.size / 2.0
	item.global_position = _item_base_pos
	
	AudioManager.start_loop(self, "shredder_work", "Shredder")
	
	var duration: float = get_shred_duration()
	var tween: Tween = create_tween()
	tween.tween_property(item, "modulate:a", 0.0, duration)
	tween.finished.connect(_on_shred_finished.bind(item))

	return true


func _on_shred_finished(item: Control) -> void:
	AudioManager.stop_loop(self)
	AudioManager.play_sfx("shredder_done", "Shredder")
	
	var finished_item_id: String = _current_item_id
	
	if is_instance_valid(item):
		item.queue_free()

	_current_item = null
	_current_item_id = ""
	is_busy = false

	var reward: int = get_reputation_reward(finished_item_id)
	GameManager.add_reputation(reward)
	EventBus.item_shredded.emit(finished_item_id)
	_spawn_floating_text(global_position, reward)


func _spawn_floating_text(spawn_pos: Vector2, points: int) -> void:
	var float_label := Label.new()
	float_label.text = "+" + str(points)
	float_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	float_label.z_index = 10

	float_label.add_theme_color_override("font_color", Color(0.169, 0.636, 0.705, 1.0))
	float_label.add_theme_color_override("font_outline_color", Color.BLACK)
	float_label.add_theme_constant_override("outline_size", 4)
	float_label.add_theme_font_size_override("font_size", 32)

	add_child(float_label)
	float_label.global_position = spawn_pos - Vector2(10, 10)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(float_label, "global_position:y", float_label.global_position.y - 40, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(float_label, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(float_label.queue_free)
