extends "res://scripts/career_modal.gd"

signal stay_requested
signal wait_requested
signal emergency_exit_requested

var _activity_value: Label
var _status_title: Label
var _status_body: Label
var _status_panel: PanelContainer
var _status_dot: ColorRect
var _progress: ProgressBar
var _warning: Label
var _stay_button: Button
var _wait_button: Button
var _emergency_button: Button
var _saving := false

func _init() -> void:
	heading_text="Завершение сессии"
	eyebrow_text="КАРЬЕРА / БЕЗОПАСНЫЙ ВЫХОД"
	desired_size=Vector2(960,570)

func _build_content() -> void:
	_status_panel=PanelContainer.new()
	_status_panel.name="ExitStatusCard"
	_body.add_child(_status_panel)
	var margin := MarginContainer.new()
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,18)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,15)
	_status_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	margin.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	column.add_child(row)
	_status_dot=ColorRect.new()
	_status_dot.custom_minimum_size=Vector2(8,8)
	_status_dot.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_status_dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.add_child(_status_dot)
	_status_title=caption("",16,AMBER,true)
	row.add_child(_status_title)
	_activity_value=caption("",26,INK,true)
	column.add_child(_activity_value)
	_status_body=caption("",21,MUTED)
	column.add_child(_status_body)
	_progress=ProgressBar.new()
	_progress.name="ExitSaveProgress"
	_progress.show_percentage=false
	_progress.indeterminate=true
	_progress.custom_minimum_size.y=12
	_progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background",surface(Color("#24374a"),Color("#24374a"),4))
	_progress.add_theme_stylebox_override("fill",surface(BLUE,BLUE,4))
	column.add_child(_progress)
	_warning=caption("Экстренный выход прерывает активность. Может быть потерян прогресс после последней проверенной точки.",19,AMBER)
	_body.add_child(_warning)
	_stay_button=action("Остаться в игре","secondary",_cancel)
	_stay_button.name="ExitStay"
	_safe_button=_stay_button
	_actions.add_child(_stay_button)
	_wait_button=action("Дождаться завершения","primary",_wait)
	_wait_button.name="ExitWait"
	_actions.add_child(_wait_button)
	_emergency_button=action("Экстренный выход","danger",_emergency)
	_emergency_button.name="ExitEmergency"
	_footer.add_child(_emergency_button)
	set_activity_label("Текущая активность")

func _state(title: String,detail: String,body: String,tint: Color) -> void:
	_status_title.text=title
	_status_title.add_theme_color_override("font_color",tint)
	_status_dot.color=tint
	_status_panel.add_theme_stylebox_override("panel",surface(Color("#162536"),tint.darkened(0.58),11))
	_activity_value.text=detail
	_status_body.text=body

func set_activity_label(value: String) -> void:
	_heading.text="Завершение сессии"
	_state("АКТИВНОСТЬ НЕ ЗАВЕРШЕНА",value if not value.is_empty() else "Текущая активность","Обычный выход дождётся безопасного завершения. Можно остаться в игре или воспользоваться экстренным выходом.",AMBER)
	_wait_button.text="Дождаться завершения"
	_wait_button.tooltip_text=_wait_button.text
	_warning.text="Экстренный выход прерывает активность. Может быть потерян прогресс после последней проверенной точки."
	_set_saving(false)

func set_save_failure() -> void:
	_heading.text="Не удалось сохранить карьеру"
	_state("ОШИБКА ЗАПИСИ","Новая контрольная точка не подтверждена","Повтори сохранение или вернись в игру. Экстренный выход попробует записать доступное состояние.",RED)
	_wait_button.text="Повторить сохранение"
	_wait_button.tooltip_text=_wait_button.text
	_warning.text="Не удаляй файлы сохранений. Последняя доступная проверенная копия остаётся основанием для восстановления."
	_set_saving(false)
	_focus_safe.call_deferred()

func set_saving(emergency: bool=true,returning_to_menu: bool=false) -> void:
	_heading.text="Возвращение в главное меню" if returning_to_menu else "Завершение сессии"
	_state("ЭКСТРЕННОЕ СОХРАНЕНИЕ" if emergency else "СОХРАНЕНИЕ КАРЬЕРЫ","Записываем контрольную точку…","Проверяем запись на диске. Резервная копия не удаляется, если новая запись не пройдёт проверку.",BLUE)
	_warning.text="Дождись завершения записи. Сейчас действия заблокированы для защиты карьеры."
	_set_saving(true)

func set_save_result(report: Dictionary) -> void:
	if bool(report.get("saved",false)):
		_state("СОХРАНЕНИЕ ПОДТВЕРЖДЕНО","Карьера сохранена","Свежая контрольная точка проверена. Игра завершает сессию.",GREEN)
		_warning.text="Прогресс записан."
	elif bool(report.get("recoverable",false)):
		_state("ДОСТУПНА ПРОВЕРЕННАЯ КОПИЯ","Новая запись не завершилась","При следующем запуске игра восстановит последнюю целую контрольную точку, если она доступна.",AMBER)
		_warning.text="Прогресс после этой точки может быть потерян."
	else:
		_state("ОШИБКА СОХРАНЕНИЯ","Проверенная копия не найдена","Экстренное закрытие продолжится. Есть риск потери прогресса.",RED)
		_warning.text="Не удаляй оставшиеся файлы карьеры."
	_set_saving(true)
	_progress.hide()

func _set_saving(value: bool) -> void:
	_saving=value
	desired_size=Vector2(960,430 if value else 570)
	close_allowed=not value
	_progress.visible=value
	_actions.visible=not value
	_emergency_button.visible=not value
	for button in _focus_buttons: button.disabled=value
	if value:
		var focus := get_viewport().gui_get_focus_owner()
		if is_instance_valid(focus) and _screen.is_ancestor_of(focus): focus.release_focus()
	_schedule_layout()

func _cancel() -> void:
	if not visible or _saving: return
	hide()
	stay_requested.emit()

func _wait() -> void:
	if not visible or _saving: return
	hide()
	wait_requested.emit()

func _emergency() -> void:
	if not visible or _saving: return
	_emergency_button.disabled=true
	emergency_exit_requested.emit()
