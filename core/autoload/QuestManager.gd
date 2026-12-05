extends Node

const QUESTS_PATH := "res://core/data/quests.csv"
const MAX_VISIBLE_QUESTS := 6

var quests_db: Dictionary = {}        # id -> Dictionary с данными из CSV
var quests_order: Array[String] = []  # порядок строк из файла
var active_quests: Array[String] = [] # текущие отображаемые задания
var completed_quests: Dictionary = {} # id -> true
var quest_progress: Dictionary = {}   # id -> текущий прогресс (int)


func _ready() -> void:
	_load_quests()
	_connect_signals()
	call_deferred("_refresh_available_quests")


func _load_quests() -> void:
	quests_db.clear()
	quests_order.clear()
	
	if not FileAccess.file_exists(QUESTS_PATH):
		printerr("QuestManager: файл заданий не найден - ", QUESTS_PATH)
		return
		
	var file := FileAccess.open(QUESTS_PATH, FileAccess.READ)
	var headers := file.get_csv_line()
	
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() < headers.size() or line[0].strip_edges().is_empty():
			continue
			
		var row: Dictionary = {}
		for i in range(headers.size()):
			var key := headers[i].strip_edges()
			var value := line[i].strip_edges()
			if value.is_valid_int():
				row[key] = value.to_int()
			else:
				row[key] = value
				
		var q_id: String = str(row["id"])
		quests_db[q_id] = row
		quests_order.append(q_id)


func _connect_signals() -> void:
	EventBus.upgrade_bought.connect(_on_upgrade_bought)
	EventBus.chars_erased.connect(_on_chars_erased)
	EventBus.chars_rewritten.connect(_on_chars_rewritten)
	EventBus.item_shredded.connect(_on_item_shredded)
	EventBus.document_fully_censored.connect(_on_document_censored)
	EventBus.reputation_changed.connect(_on_reputation_changed)
	EventBus.item_requested.connect(_on_item_requested)
	EventBus.item_placed_in_tray.connect(_on_item_placed_in_tray)
	EventBus.item_typed.connect(_on_item_typed)
	EventBus.item_trashed.connect(_on_item_trashed)


func _refresh_available_quests() -> void:
	var changed := false
	
	for q_id in quests_order:
		if active_quests.size() >= MAX_VISIBLE_QUESTS:
			break
		if completed_quests.has(q_id) or active_quests.has(q_id):
			continue
			
		var prereq: String = str(quests_db[q_id].get("prereq_id", ""))
		if prereq.is_empty() or completed_quests.has(prereq):
			active_quests.append(q_id)
			quest_progress[q_id] = _get_initial_progress(q_id)
			changed = true
			
	if changed:
		_check_all_active_completions()
		EventBus.quests_updated.emit()


func _get_initial_progress(q_id: String) -> int:
	var q: Dictionary = quests_db[q_id]
	match str(q["type"]):
		"buy_upgrade":
			return GameManager.upgrades_levels.get(str(q["target_id"]), 0)
		"reach_reputation":
			return GameManager.reputation
		_:
			return 0


func _add_progress(quest_type: String, target_id: String, amount: int, is_absolute: bool = false) -> void:
	var changed := false
	
	for q_id in active_quests.duplicate():
		var q: Dictionary = quests_db[q_id]
		if str(q["type"]) != quest_type:
			continue
			
		var req_target: String = str(q.get("target_id", "any"))
		if req_target != "any" and req_target != "" and req_target != target_id:
			continue
			
		if is_absolute:
			quest_progress[q_id] = amount
		else:
			quest_progress[q_id] = quest_progress.get(q_id, 0) + amount
			
		changed = true
		
	if changed:
		_check_all_active_completions()
		EventBus.quests_updated.emit()


func _check_all_active_completions() -> void:
	var completed_any := false
	
	for q_id in active_quests.duplicate():
		var q: Dictionary = quests_db[q_id]
		var target_amount: int = int(q["target_amount"])
		if quest_progress.get(q_id, 0) >= target_amount:
			_complete_quest(q_id)
			completed_any = true
			
	if completed_any:
		_refresh_available_quests()


func _complete_quest(q_id: String) -> void:
	active_quests.erase(q_id)
	completed_quests[q_id] = true
	
	var q: Dictionary = quests_db[q_id]
	var reward: int = int(q.get("reward_reputation", 0))
	if reward > 0:
		GameManager.add_reputation(reward)
		
	EventBus.quest_completed.emit(q)


# --- Обработчики событий ---

func _on_upgrade_bought(upgrade_id: String) -> void:
	var current_lvl: int = GameManager.upgrades_levels.get(upgrade_id, 0)
	_add_progress("buy_upgrade", upgrade_id, current_lvl, true)


func _on_chars_erased(amount: int) -> void:
	_add_progress("erase_chars", "any", amount)


func _on_chars_rewritten(amount: int) -> void:
	_add_progress("rewrite_chars", "any", amount)


func _on_item_shredded(item_id: String) -> void:
	_add_progress("shred_item", item_id, 1)


func _on_document_censored(item_id: String) -> void:
	_add_progress("censor_doc", item_id, 1)


func _on_reputation_changed(new_value: int) -> void:
	_add_progress("reach_reputation", "any", new_value, true)


func _on_item_requested(item_id: String) -> void:
	_add_progress("take_item", item_id, 1)


func _on_item_placed_in_tray(item_id: String) -> void:
	_add_progress("tray_item", item_id, 1)


func _on_item_typed(item_id: String) -> void:
	_add_progress("typewriter_item", item_id, 1)


func _on_item_trashed(item_id: String) -> void:
	_add_progress("trash_item", item_id, 1)


# --- Хелпер для UI ---

func get_active_quests_info() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for q_id in active_quests:
		var q: Dictionary = quests_db[q_id].duplicate()
		q["current"] = mini(quest_progress.get(q_id, 0), int(q["target_amount"]))
		result.append(q)
	return result
