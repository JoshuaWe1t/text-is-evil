extends Node

const SETTINGS_PATH := "user://settings.cfg"

# Словарь всех звуков проекта (замените пути на ваши реальные файлы)
const SOUNDS: Dictionary = {
	"shredder_work": preload("res://assets/audio/sfx/shredder/paper_shredder_loop.wav"),
	"shredder_done": preload("res://assets/audio/sfx/shredder/paper_shredder_done.wav"),
	"typewriter_work": preload("res://assets/audio/sfx/typewriter/typewriters_loop.mp3"),
	"typewriter_return": preload("res://assets/audio/sfx/typewriter/typewriter_done.mp3"),
	"eraser": preload("res://assets/audio/sfx/pencil/eraser.wav"),
	"pencil_write": preload("res://assets/audio/sfx/pencil/pencil_marking.wav"),
}

# Список шин, которые игрок сможет настраивать в меню
const CONFIGURABLE_BUSES: Array[String] = [
	"Master",
	"Music",
	"SFX",
	"Shredder",
	"Typewriter",
	"Eraser",
	"Pencil",
	"UI"
]

# Храним активные зацикленные плееры: { instance_id_предмета: AudioStreamPlayer }
var _active_loops: Dictionary = {}


func _ready() -> void:
	load_audio_settings()


func save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "Music", get_bus_volume("Music"))
	cfg.set_value("audio", "SFX", get_bus_volume("SFX"))
	cfg.save(SETTINGS_PATH)


func load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	if cfg.has_section_key("audio", "Music"):
		set_bus_volume("Music", cfg.get_value("audio", "Music"))
	if cfg.has_section_key("audio", "SFX"):
		set_bus_volume("SFX", cfg.get_value("audio", "SFX"))


func play_sfx(sound_key: String, bus_name: String = "SFX", pitch_jitter: float = 0.05) -> void:
	var stream: AudioStream = SOUNDS.get(sound_key)
	if not stream:
		push_warning("AudioManager: звук '%s' не найден." % sound_key)
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = _validate_bus(bus_name)
	if pitch_jitter > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)

	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func start_loop(owner_node: Node, sound_key: String, bus_name: String = "SFX") -> void:
	if not is_instance_valid(owner_node):
		return

	var id: int = owner_node.get_instance_id()
	# Если этот предмет уже издаёт звук, не дублируем плеер
	if _active_loops.has(id):
		return

	var stream: AudioStream = SOUNDS.get(sound_key)
	if not stream:
		push_warning("AudioManager: звук '%s' не найден." % sound_key)
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = _validate_bus(bus_name)
	add_child(player)
	player.play()

	_active_loops[id] = player

	# Страховка: если предмет удалят со сцены во время работы, звук остановится сам
	if not owner_node.tree_exiting.is_connected(_on_owner_exiting):
		owner_node.tree_exiting.connect(_on_owner_exiting.bind(id), CONNECT_ONE_SHOT)


func stop_loop(owner_node: Node) -> void:
	if not is_instance_valid(owner_node):
		return
	_stop_loop_by_id(owner_node.get_instance_id())


func _on_owner_exiting(id: int) -> void:
	_stop_loop_by_id(id)


func _stop_loop_by_id(id: int) -> void:
	if not _active_loops.has(id):
		return
	var player: AudioStreamPlayer = _active_loops[id]
	_active_loops.erase(id)
	if is_instance_valid(player):
		player.stop()
		player.queue_free()


# linear_value: от 0.0 (тишина) до 1.0 (100% громкости)
func set_bus_volume(bus_name: String, linear_value: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return

	var clamped: float = clampf(linear_value, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_idx, clamped <= 0.001)
	if clamped > 0.001:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clamped))


func get_bus_volume(bus_name: String) -> float:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1 or AudioServer.is_bus_mute(bus_idx):
		return 0.0
	return db_to_linear(AudioServer.get_bus_volume_db(bus_idx))


func set_bus_mute(bus_name: String, muted: bool) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx != -1:
		AudioServer.set_bus_mute(bus_idx, muted)


func _validate_bus(bus_name: String) -> String:
	return bus_name if AudioServer.get_bus_index(bus_name) != -1 else "SFX"
