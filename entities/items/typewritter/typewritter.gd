extends Area2D

const TYPEWRITER_ID = "typewriter"
const SPEED_UPGRADE_ID = "typewriter_speed"
const YIELD_UPGRADE_ID = "typewriter_yield"

# Настройки визуала (можно подкрутить в инспекторе под ваш спрайт)
@export var item_offset: Vector2 = Vector2(0, -165) # Смещение листа относительно центра машинки
@export var carriage_shift_x: float = 24.0          # На сколько пикселей лист едет влево
@export var carriage_type_time: float = 1.6         # Время движения справа налево (печать строки)
@export var carriage_return_time: float = 0.25      # Время быстрого возврата каретки обратно

var is_busy: bool = false
var _current_item_id: String = ""
var _current_item: Control = null
var _carriage_tween: Tween = null

var _work_timer: Timer
var _tick_timer: Timer


func _ready() -> void:
	add_to_group("typewriter")
	
	_work_timer = Timer.new()
	_work_timer.one_shot = true
	_work_timer.timeout.connect(_on_work_finished)
	add_child(_work_timer)
	
	_tick_timer = Timer.new()
	_tick_timer.one_shot = false
	_tick_timer.timeout.connect(_on_tick)
	add_child(_tick_timer)


func get_work_duration() -> float:
	var base_time: float = float(GameConstant.constants_db.get("typewriter_base_time", 25.0))
	var speed_lvl: int = GameManager.upgrades_levels.get(SPEED_UPGRADE_ID, 0)
	var speed_step: float = float(GameManager.upgrades_db.get(SPEED_UPGRADE_ID, {}).get("effect_value", 2.0))
	return base_time + speed_lvl * speed_step


func get_tick_interval() -> float:
	return max(0.1, float(GameManager.upgrades_db.get(TYPEWRITER_ID, {}).get("tick_rate_sec", 3.0)))


func get_tick_reward() -> int:
	var fallback_reward: float = float(GameManager.upgrades_db.get(TYPEWRITER_ID, {}).get("effect_value", 75.0))
	var item_data: Dictionary = GameManager.objects_db.get(_current_item_id, {})
	var base_reward: float = float(item_data.get("typewriter_reward", fallback_reward))
	
	var yield_lvl: int = GameManager.upgrades_levels.get(YIELD_UPGRADE_ID, 0)
	var yield_bonus: float = float(GameManager.upgrades_db.get(YIELD_UPGRADE_ID, {}).get("effect_value", 0.30))
	
	return int(round(base_reward * (1.0 + yield_lvl * yield_bonus)))


func insert_item(item: Control) -> bool:
	if is_busy or not visible or not is_instance_valid(item) or item.is_done != 0:
		return false

	is_busy = true
	_current_item_id = item.item_id
	_current_item = item

	if item.has_method("start_typing"):
		item.start_typing()

	# Выставляем документ на машинку и запускаем анимацию каретки
	var start_pos: Vector2 = global_position + item_offset - item.size / 2.0
	var right_pos: Vector2 = start_pos + Vector2(carriage_shift_x * 0.5, 0.0)
	var left_pos: Vector2 = start_pos - Vector2(carriage_shift_x * 0.5, 0.0)
	item.global_position = right_pos

	_start_carriage_animation(item, right_pos, left_pos)
	AudioManager.start_loop(self, "typewriter_work", "Typewriter")

	# Запускаем таймеры с актуальными параметрами из CSV
	_work_timer.wait_time = get_work_duration()
	_work_timer.start()

	_tick_timer.wait_time = get_tick_interval()
	_tick_timer.start()

	return true


func _start_carriage_animation(item: Control, right_pos: Vector2, left_pos: Vector2) -> void:
	if _carriage_tween and _carriage_tween.is_valid():
		_carriage_tween.kill()

	_carriage_tween = create_tween().set_loops()
	# Медленно едет справа налево (печать)
	_carriage_tween.tween_property(item, "global_position:x", left_pos.x, carriage_type_time)\
		.set_trans(Tween.TRANS_LINEAR)
	# Быстро возвращается обратно направо (возврат каретки)
	_carriage_tween.tween_property(item, "global_position:x", right_pos.x, carriage_return_time)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_tick() -> void:
	var reward: int = get_tick_reward()
	GameManager.add_reputation(reward)
	_spawn_floating_text(global_position + item_offset, reward)


func _on_work_finished() -> void:
	AudioManager.stop_loop(self)
	_tick_timer.stop()

	if _carriage_tween and _carriage_tween.is_valid():
		_carriage_tween.kill()
	_carriage_tween = null

	if is_instance_valid(_current_item):
		_current_item.queue_free()
	_current_item = null

	var finished_id: String = _current_item_id
	_current_item_id = ""
	is_busy = false

	EventBus.document_fully_censored.emit(finished_id)
	EventBus.item_typed.emit(finished_id)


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
	tween.tween_property(float_label, "global_position:y", float_label.global_position.y - 40, 0.5)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(float_label, "modulate:a", 0.0, 0.5)
	tween.chain().tween_callback(float_label.queue_free)
