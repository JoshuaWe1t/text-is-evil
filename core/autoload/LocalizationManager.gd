extends Node

const SETTINGS_PATH := "user://settings.cfg"
const LANGUAGES: Array[String] = ["ru", "en"]


func _ready() -> void:
	load_language()


func set_language(locale: String) -> void:
	if locale not in LANGUAGES:
		return
	TranslationServer.set_locale(locale)
	_save_language(locale)
	print("Язык переключён на: ", TranslationServer.get_locale())


func toggle_language() -> void:
	var current := TranslationServer.get_locale().left(2)
	var next_index := (LANGUAGES.find(current) + 1) % LANGUAGES.size()
	set_language(LANGUAGES[next_index])


func _save_language(locale: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("settings", "language", locale)
	cfg.save(SETTINGS_PATH)


func load_language() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK and cfg.has_section_key("settings", "language"):
		TranslationServer.set_locale(cfg.get_value("settings", "language"))
	else:
		var sys_lang := OS.get_locale_language()
		TranslationServer.set_locale(sys_lang if sys_lang in LANGUAGES else "en")


# Временная клавиша F2, чтобы тестировать смену языка до появления меню
#func _unhandled_input(event: InputEvent) -> void:
	#if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
		#toggle_language()
