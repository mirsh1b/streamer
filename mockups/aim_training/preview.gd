extends Control
const Board=preload("res://mockups/aim_training/training_board.gd")
const Hub=preload("res://scripts/aim_hub_ui.gd")
var board: VBoxContainer

func _ready() -> void:
	var bg:=ColorRect.new()
	bg.color=Hub.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin:=MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,24)
	add_child(margin)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	board=Board.new()
	board.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(board)
	board.configure({"ready":true,"reason":"Тренировка доступна","load":"0.80 / 5.6","load_ratio":0.8/5.6,"efficiency":"73%","duration":"90 мин","energy_cost":"−28","drills":[
		{"kind":"AIM","title":"Тренировка AIM","description":"Точность первого выстрела, контроль спрея и постановка прицела.","skills":["Стрельба","Реакция","Спрей","Прицел"],"ovr":"+0.035","xp":"1.00"},
		{"kind":"UTILITY","title":"Тренировка гранат","description":"Дымовые и световые гранаты, контроль карты и командные заготовки.","skills":["Гранаты","Коммуникация","Позиционирование"],"ovr":"+0.027","xp":"1.00"},
		{"kind":"MOVEMENT","title":"Тренировка движения","description":"Движение, положение прицела и реакция.","skills":["Движение","Прицел","Реакция"],"ovr":"+0.026","xp":"1.00"},
		{"kind":"GAME SENSE","title":"Разбор демо","description":"Решения, перемещения, размены и игра в клатче.","skills":["Понимание игры","Позиционирование","Клатч","Коммуникация"],"ovr":"+0.036","xp":"1.00"},
		{"kind":"CLUTCH","title":"Тренировка клатчей","description":"Ретейки, дуэли и решения в концовке раунда.","skills":["Клатч","Понимание игры","Стрельба"],"ovr":"+0.028","xp":"1.00"},
		{"kind":"TEAM PLAY","title":"Командная тренировка","description":"Размены, коммуникация, дистанция и совместная раскидка.","skills":["Коммуникация","Позиционирование","Гранаты","Понимание игры"],"ovr":"+0.036","xp":"1.00"}]},_start_preview,_navigate_preview)
	board.notice.text="ПРЕДПРОСМОТР · демонстрационные значения. Карьера не загружена."

func _start_preview(kind: String) -> void:
	board.notice.text="Макет: выбрано %s. Игровое занятие не запускалось."%kind

func _navigate_preview(target: String) -> void:
	board.notice.text="Макет: переход %s будет подключён к существующей навигации."%target
