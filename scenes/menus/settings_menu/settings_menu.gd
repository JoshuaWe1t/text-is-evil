extends Control

# Используйте этот сигнал, если настройки открываются поверх главного меню
signal back_pressed

# Или укажите путь к сцене главного меню, если это отдельная сцена
@export_file("*.tscn") var main_menu_scene: String = ""

@onready var rus_button: Button = %RusButton
@onready var eng_button: Button = %EngButton

@onready var music_slider: HSlider = %MusicSlider
@onready var music_value_label: Label = %MusicValueLabel
@onready var sfx_slider: HSlider = %SFXSlider
@onready var sfx_value_label: Label = %SFXValueLabel

@onready var eraser_prev_button: Button = %EraserPrevButton
@onready var eraser_next_button: Button = %EraserNextButton
@onready var eraser_preview: TextureRect = %EraserPreview
@onready var eraser_name_label: Label = %EraserNameLabel

@onready var pencil_prev_button: Button = %PencilPrevButton
@onready var pencil_next_button: Button = %PencilNextButton
@onready var pencil_preview: TextureRect = %PencilPreview
@onready var pencil_name_label: Label = %PencilNameLabel

@onready var back_button: Button = %BackButton


func _ready() -> void:
	_sync_ui_from_state()
	_connect_signals()


func _connect_signals() -> void:
	rus_button.pressed.connect(_on_language_selected.bind("ru"))
	eng_button.pressed.connect(_on_language_selected.bind("en"))

	music_slider.value_changed.connect(_on_music_volume_changed)
	music_slider.drag_ended.connect(_on_slider_drag_ended)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	sfx_slider.drag_ended.connect(_on_slider_drag_ended)

	eraser_prev_button.pressed.connect(_on_eraser_skin_step.bind(-1))
	eraser_next_button.pressed.connect(_on_eraser_skin_step.bind(1))

	pencil_prev_button.pressed.connect(_on_pencil_skin_step.bind(-1))
	pencil_next_button.pressed.connect(_on_pencil_skin_step.bind(1))

	back_button.pressed.connect(_on_back_pressed)


func _sync_ui_from_state() -> void:
	# Язык
	var lang := TranslationServer.get_locale().left(2)
	rus_button.set_pressed_no_signal(lang == "ru")
	eng_button.set_pressed_no_signal(lang == "en")

	# Громкость
	var music_vol := AudioManager.get_bus_volume("Music")
	music_slider.set_value_no_signal(music_vol)
	music_value_label.text = "%d%%" % roundi(music_vol * 100.0)

	var sfx_vol := AudioManager.get_bus_volume("SFX")
	sfx_slider.set_value_no_signal(sfx_vol)
	sfx_value_label.text = "%d%%" % roundi(sfx_vol * 100.0)

	# Превью скинов
	_update_eraser_preview()
	_update_pencil_preview()


func _on_language_selected(locale: String) -> void:
	LocalizationManager.set_language(locale)
	rus_button.set_pressed_no_signal(locale == "ru")
	eng_button.set_pressed_no_signal(locale == "en")
	# Обновляем подписи скинов под новый язык
	_update_eraser_preview()
	_update_pencil_preview()


func _on_music_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume("Music", value)
	music_value_label.text = "%d%%" % roundi(value * 100.0)


func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume("SFX", value)
	sfx_value_label.text = "%d%%" % roundi(value * 100.0)


func _on_slider_drag_ended(value_changed: bool) -> void:
	if value_changed:
		AudioManager.save_audio_settings()
		# Небольшой звуковой отклик, чтобы игрок сразу услышал новую громкость SFX
		AudioManager.play_sfx("eraser", "UI")


func _on_eraser_skin_step(delta: int) -> void:
	CursorChange.set_eraser_skin(CursorChange.current_eraser_idx + delta)
	_update_eraser_preview()


func _on_pencil_skin_step(delta: int) -> void:
	CursorChange.set_pencil_skin(CursorChange.current_pencil_idx + delta)
	_update_pencil_preview()


func _update_eraser_preview() -> void:
	var skin := CursorChange.get_current_eraser_skin()
	eraser_preview.texture = skin["preview"]
	eraser_name_label.text = tr(skin["name_key"])


func _update_pencil_preview() -> void:
	var skin := CursorChange.get_current_pencil_skin()
	pencil_preview.texture = skin["preview"]
	pencil_name_label.text = tr(skin["name_key"])


func _on_back_pressed() -> void:
	AudioManager.save_audio_settings()
	back_pressed.emit()
	if not main_menu_scene.is_empty():
		get_tree().change_scene_to_file(main_menu_scene)
