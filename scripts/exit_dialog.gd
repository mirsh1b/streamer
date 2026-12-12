extends Window

signal stay_requested
signal wait_requested
signal emergency_exit_requested

var _activity_value: Label
var _status_title: Label
var _status_body: Label
var _stay_button: Button
var _wait_button: Button
var _emergency_button: Button
var _saving := false

func _init() -> void:
	title = "ЗАВЕРШЕНИЕ ИГРЫ"
	size = Vector2i(700, 430)
	min_size = Vector2i(620, 400)
	unresizable = true
	transient = true
	exclusive = true
	always_on_top = true
	close_requested.connect(_on_window_close_requested)

func _ready() -> void:
	var surface := PanelContainer.new()
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.add_theme_stylebox_override("panel", _panel_style(Color("#0b1520"), Color("#294457"), 12))
	add_child(surface)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 22)
	surface.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	margin.add_child(content)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 10)
	content.add_child(brand_row)

	var brand := Label.new()
	brand.text = "FROM FACEIT TO LEGEND"
	brand.add_theme_font_size_override("font_size", 11)
	brand.add_theme_color_override("font_color", Color("#ff895b"))
	brand.add_theme_constant_override("outline_size", 0)
	brand_row.add_child(brand)

	var separator := Label.new()
	separator.text = "·  CAREER SESSION"
	separator.add_theme_font_size_override("font_size", 11)
	separator.add_theme_color_override("font_color", Color("#71879a"))
	brand_row.add_child(separator)

	var heading := Label.new()
	heading.text = "Перед выходом"
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color("#f1f5f8"))
	content.add_child(heading)

	var intro := Label.new()
	intro.text = "Игра завершит текущую сессию и сохранит карьеру. Если активность зависла, используй экстренный выход."
	intro.add_theme_font_size_override("font_size", 14)
	intro.add_theme_color_override("font_color", Color("#9aabba"))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(intro)

	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override("panel", _panel_style(Color("#132331"), Color("#355064"), 9))
	content.add_child(status_panel)

	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_left", 16)
	status_margin.add_theme_constant_override("margin_top", 13)
	status_margin.add_theme_constant_override("margin_right", 16)
	status_margin.add_theme_constant_override("margin_bottom", 13)
	status_panel.add_child(status_margin)

	var status_column := VBoxContainer.new()
	status_column.add_theme_constant_override("separation", 7)
	status_margin.add_child(status_column)

	var status_header := HBoxContainer.new()
	status_header.add_theme_constant_override("separation", 10)
	status_column.add_child(status_header)

	var sad_face := Label.new()
	sad_face.text = "😞"
	sad_face.add_theme_font_size_override("font_size", 30)
	sad_face.add_theme_color_override("font_color", Color("#ffb0a7"))
	sad_face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_header.add_child(sad_face)

	var status_heading := VBoxContainer.new()
	status_heading.add_theme_constant_override("separation", 2)
	status_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_header.add_child(status_heading)

	_status_title = Label.new()
	_status_title.text = "АКТИВНОСТЬ НЕ ЗАВЕРШЕНА"
	_status_title.add_theme_font_size_override("font_size", 12)
	_status_title.add_theme_color_override("font_color", Color("#ff9b72"))
	status_heading.add_child(_status_title)

	_activity_value = Label.new()
	_activity_value.text = "Текущая активность"
	_activity_value.add_theme_font_size_override("font_size", 16)
	_activity_value.add_theme_color_override("font_color", Color("#edf3f7"))
	status_column.add_child(_activity_value)

	_status_body = Label.new()
	_status_body.text = "Обычный выход дождётся безопасного завершения. Экстренный выход сохранит доступное состояние и не будет ждать окончания активности."
	_status_body.add_theme_font_size_override("font_size", 13)
	_status_body.add_theme_color_override("font_color", Color("#a4b4c1"))
	_status_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_column.add_child(_status_body)

	var warning := Label.new()
	warning.text = "АВАРИЙНОЕ ЗАКРЫТИЕ ПРЕРЫВАЕТ ТЕКУЩЕЕ ДЕЙСТВИЕ. ПОСЛЕДНЯЯ ПРОВЕРЕННАЯ КОПИЯ СОХРАНЕНИЯ ОСТАНЕТСЯ В РЕЗЕРВЕ."
	warning.add_theme_font_size_override("font_size", 10)
	warning.add_theme_color_override("font_color", Color("#8093a3"))
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(warning)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 9)
	content.add_child(actions)

	_stay_button = _make_button("ОСТАТЬСЯ В ИГРЕ", Color("#172b3a"), Color("#3a586d"), Color("#d9e3eb"))
	_stay_button.pressed.connect(func():
		hide()
		stay_requested.emit()
	)
	actions.add_child(_stay_button)

	_wait_button = _make_button("ПОДОЖДАТЬ", Color("#263544"), Color("#536a7b"), Color("#e1e9ef"))
	_wait_button.pressed.connect(func():
		hide()
		wait_requested.emit()
	)
	actions.add_child(_wait_button)

	_emergency_button = _make_button("😞  ЭКСТРЕННОЕ ЗАКРЫТИЕ", Color("#6b3039"), Color("#b6535e"), Color("#fff0f0"))
	_emergency_button.pressed.connect(func():
		if _saving:
			return
		_emergency_button.disabled = true
		emergency_exit_requested.emit()
	)
	_emergency_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_emergency_button)

func set_activity_label(value: String) -> void:
	if is_instance_valid(_activity_value):
		_activity_value.text = value if not value.is_empty() else "Текущая активность"
	if is_instance_valid(_status_title):
		_status_title.text = "АКТИВНОСТЬ НЕ ЗАВЕРШЕНА"
		_status_title.add_theme_color_override("font_color", Color("#ff9b72"))
	if is_instance_valid(_status_body):
		_status_body.text = "Обычный выход дождётся безопасного завершения. Если процесс завис, экстренный выход сохранит доступное состояние и не будет ждать окончания активности."
	_saving = false
	if is_instance_valid(_wait_button): _wait_button.text = "ПОДОЖДАТЬ"
	_set_buttons_enabled(true)

func set_save_failure() -> void:
	if is_instance_valid(_status_title):
		_status_title.text = "НЕ УДАЛОСЬ СОХРАНИТЬ КАРЬЕРУ"
		_status_title.add_theme_color_override("font_color", Color("#ff7b83"))
	if is_instance_valid(_activity_value):
		_activity_value.text = "Последняя запись не прошла проверку"
	if is_instance_valid(_status_body):
		_status_body.text = "Повтори сохранение или вернись в игру. Экстренный выход попробует записать карьеру, не удаляя последнюю рабочую копию."
	_saving = false
	if is_instance_valid(_wait_button): _wait_button.text = "ПОВТОРИТЬ СОХРАНЕНИЕ"
	_set_buttons_enabled(true)

func set_saving(emergency: bool=true, returning_to_menu: bool=false) -> void:
	_saving = true
	if is_instance_valid(_status_title):
		_status_title.text = "СОХРАНЯЕМ ДОСТУПНЫЙ ПРОГРЕСС" if emergency else ("ВОЗВРАЩАЕМСЯ В МЕНЮ" if returning_to_menu else "СОХРАНЯЕМ КАРЬЕРУ")
		_status_title.add_theme_color_override("font_color", Color("#ffb17c"))
	if is_instance_valid(_activity_value):
		_activity_value.text = "Замораживаем активность и создаём контрольную точку…" if emergency else "Записываем последнюю контрольную точку…"
	if is_instance_valid(_status_body):
		_status_body.text = "Проверяем запись на диске. Резервная копия не будет удалена, если новая запись не пройдёт проверку."
	_set_buttons_enabled(false)

func set_save_result(report: Dictionary) -> void:
	_saving = true
	var saved := bool(report.get("saved", false))
	var recoverable := bool(report.get("recoverable", false))
	if saved:
		_status_title.text = "СОХРАНЕНИЕ ПОДТВЕРЖДЕНО"
		_status_title.add_theme_color_override("font_color", Color("#79d7b0"))
		_activity_value.text = "Свежая контрольная точка записана"
		_status_body.text = "Карьера сохранена. Игра завершится через мгновение."
	elif recoverable:
		_status_title.text = "ДОСТУПНА ПРОВЕРЕННАЯ КОПИЯ"
		_status_title.add_theme_color_override("font_color", Color("#ffb17c"))
		_activity_value.text = "Новая запись не завершилась успешно"
		_status_body.text = "Экстренное закрытие продолжится. При следующем запуске будет восстановлена последняя целая точка сохранения, включая завершённый временный файл, если он новее основной копии."
	else:
		_status_title.text = "ОШИБКА СОХРАНЕНИЯ"
		_status_title.add_theme_color_override("font_color", Color("#ff7b83"))
		_activity_value.text = "Не найдена проверенная копия"
		_status_body.text = "Игра всё равно завершится по экстренному запросу. Есть риск потери прогресса после последнего сохранения."
	_set_buttons_enabled(false)

func _set_buttons_enabled(value: bool) -> void:
	if is_instance_valid(_stay_button): _stay_button.disabled = not value
	if is_instance_valid(_wait_button): _wait_button.disabled = not value
	if is_instance_valid(_emergency_button): _emergency_button.disabled = not value

func _on_window_close_requested() -> void:
	if _saving:
		return
	hide()
	stay_requested.emit()

func _make_button(caption: String, background: Color, border: Color, foreground: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", _button_style(background, border))
	button.add_theme_stylebox_override("hover", _button_style(background.lightened(0.10), border.lightened(0.18)))
	button.add_theme_stylebox_override("pressed", _button_style(background.darkened(0.10), border))
	button.add_theme_stylebox_override("disabled", _button_style(Color("#202b34"), Color("#34424e")))
	button.add_theme_stylebox_override("focus", _button_style(background, Color("#ff895b")))
	return button

func _panel_style(background: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(0)
	return style

func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.set_content_margin_all(10)
	return style
