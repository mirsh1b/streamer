extends Control
const U = preload("res://updater.gd")
const ORANGE := Color("ff5700")
const WHITE := Color("f6f6f7")
const MUTED := Color("a5a6ad")
const GREEN := Color("55d578")
var local: Dictionary = {}
var remote: Dictionary = {}
var busy := false
var online := false
var auto_update := true
var game_pid := -1
var http: HTTPRequest
var play: Button
var repair: Button
var status: Label
var progress: ProgressBar
var percent: Label
var details: Label
var installed_label: Label
var available_label: Label
var connection: Label
var news_title: Label
var news_body: Label
var overlay: Panel
var nav: Array[Button] = []
var start_ms := 0
var download_done := 0
var download_total := 0
var downloading := false
var settings: Dictionary = {}

func _ready() -> void:
	get_window().min_size = Vector2i(960,540)
	local = U.installed()
	settings = U.read("user://settings.json")
	auto_update = bool(settings.get("auto_check",true))
	http = HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	build()
	refresh()
	if "--preview" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://launcher-preview.png")
		get_tree().quit()
	else:
		var timer := Timer.new()
		timer.wait_time = 60.0
		timer.timeout.connect(func():
			if auto_update and not busy and game_pid <= 0: check_remote())
		add_child(timer)
		timer.start()
		if auto_update: check_remote.call_deferred()

func style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

func panel(r: Rect2, bg: String = "111114", border: String = "29292d", parent: Node = self) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel",style(Color(bg),Color(border)))
	parent.add_child(p)
	return p

func label(text: String, r: Rect2, size_px: int = 18, color: Color = WHITE, bold: bool = false, parent: Node = self) -> Label:
	var l := Label.new()
	l.clip_text = true
	l.text = text
	l.position = r.position
	l.size = r.size
	l.add_theme_font_size_override("font_size",size_px)
	l.add_theme_color_override("font_color",color)
	if bold:
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Segoe UI","DejaVu Sans"])
		font.font_weight = 700
		l.add_theme_font_override("font",font)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func button(text: String, r: Rect2, action: Callable, accent: bool = false, parent: Node = self) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.add_theme_font_size_override("font_size",25 if accent else 17)
	b.add_theme_stylebox_override("normal",style(ORANGE if accent else Color("1a1a1e"),ORANGE if accent else Color("303035")))
	b.add_theme_stylebox_override("hover",style(Color("ff7529") if accent else Color("29292e"),ORANGE))
	b.add_theme_stylebox_override("pressed",style(Color("c34400"),ORANGE))
	b.add_theme_stylebox_override("disabled",style(Color("28282d"),Color("353539")))
	b.add_theme_color_override("font_color",WHITE)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func build() -> void:
	panel(Rect2(15,15,1618,888),"0c0c0f","303035")
	panel(Rect2(15,15,1618,100),"0d0d10","26262a")
	var logo := Polygon2D.new()
	logo.polygon = PackedVector2Array([Vector2(42,94),Vector2(58,52),Vector2(79,45),Vector2(88,52),Vector2(111,28),Vector2(99,76),Vector2(79,64)])
	logo.color = ORANGE
	add_child(logo)
	label("NEXT\nROUND",Rect2(117,29,150,71),29,WHITE,true)
	for i in range(4):
		var names := ["⌂  Главная","▤  Новости","▣  Сервисы","▧  Скриншоты"]
		nav.append(button(names[i],Rect2(300+i*185,40,170,50),show_tab.bind(i),i==0))
	label("◉",Rect2(1268,35,55,50),35,ORANGE,true)
	label("Локальная карьера",Rect2(1330,35,250,27),20,WHITE,true)
	label("RU  ·  Windows x64",Rect2(1330,66,250,25),16,MUTED)
	var hero := TextureRect.new()
	hero.position = Vector2(16,118)
	hero.size = Vector2(1091,334)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_SCALE
	hero.texture = load("res://hero.webp")
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero)
	play = button("▶  УСТАНОВИТЬ И ИГРАТЬ",Rect2(40,471,421,74),primary,true)
	repair = button("✓  Проверить файлы",Rect2(502,483,206,49),repair_files)
	button("⚙  Настройки",Rect2(728,483,154,49),show_tab.bind(4))
	button("▤  История патчей",Rect2(902,483,188,49),show_tab.bind(1))
	panel(Rect2(40,562,1065,124),"121216")
	label("Установленная версия",Rect2(64,575,215,30),17,MUTED)
	installed_label = label("Не установлена",Rect2(286,575,190,30),19,WHITE,true)
	label("Доступная сборка",Rect2(64,611,215,30),17,MUTED)
	available_label = label("—",Rect2(286,611,190,30),19,ORANGE,true)
	status = label("Готов к проверке",Rect2(526,574,535,32),19,WHITE,true)
	progress = ProgressBar.new()
	progress.position = Vector2(526,616)
	progress.size = Vector2(488,15)
	progress.show_percentage = false
	progress.add_theme_stylebox_override("background",style(Color("29292d"),Color("29292d"),8))
	progress.add_theme_stylebox_override("fill",style(ORANGE,ORANGE,8))
	add_child(progress)
	percent = label("0%",Rect2(1034,604,70,37),22,WHITE,true)
	details = label("Сборки загружаются из GitHub Releases",Rect2(526,641,550,30),16,MUTED)
	panel(Rect2(40,693,1065,78),"111917","294337")
	label("▣  Сервис обновлений",Rect2(64,702,310,30),20,WHITE,true)
	connection = label("● Не проверен",Rect2(117,732,280,26),17,MUTED,true)
	label("Локальные сохранения",Rect2(420,705,290,27),17,MUTED)
	label("● Отдельно от установки",Rect2(420,733,300,25),17,GREEN)
	label("Канал обновлений",Rect2(815,705,245,27),17,MUTED)
	label("● Stable",Rect2(815,733,200,25),17,GREEN)
	panel(Rect2(40,786,1065,83),"181416","42251b")
	label("♜  ПУТЬ КИБЕРСПОРТСМЕНА",Rect2(64,799,345,54),17,WHITE,true)
	label("♟  Команды     ·     ♜  Турниры     ·     ▦  Календарь     ·     ↗  Карьера",Rect2(408,799,680,54),17,ORANGE,true)
	panel(Rect2(1123,123,501,746),"111114")
	label("НОВОСТИ И ПАТЧИ",Rect2(1140,131,320,43),23,WHITE,true)
	button("Все новости ›",Rect2(1476,135,133,35),show_tab.bind(1))
	for i in range(3):
		panel(Rect2(1140,191+i*150,124,119),"241b18","54301f")
		label(["◆","♜","⚙"][i],Rect2(1173,207+i*150,85,80),53,ORANGE,true)
		label(["ОБНОВЛЕНИЕ","КАРЬЕРА","СТАБИЛЬНОСТЬ"][i],Rect2(1280,190+i*150,320,27),14,ORANGE,true)
	news_title = label("Последняя сборка",Rect2(1280,222,325,45),19,WHITE,true)
	news_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	news_body = label("Проверка релизов покажет доступную версию игры.",Rect2(1280,270,325,57),16,MUTED)
	news_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	news_body.size = Vector2(325,57)
	label("Планируй путь к вершине",Rect2(1280,372,325,35),19,WHITE,true)
	var career_note := label("Тренировки, FACEIT,\nтурниры и контракты.",Rect2(1280,405,320,60),16,MUTED)
	career_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	career_note.size = Vector2(320,60)
	label("Проверка целостности",Rect2(1280,522,325,35),19,WHITE,true)
	var repair_note := label("Контроль SHA-256 перед\nустановкой и запуском.",Rect2(1280,555,320,60),16,MUTED)
	repair_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	repair_note.size = Vector2(320,60)
	panel(Rect2(1140,645,467,206),"17171b","29292d")
	label("КАК РАБОТАЮТ ОБНОВЛЕНИЯ",Rect2(1157,657,430,33),17,WHITE,true)
	label("▪  Только прошедшие тесты сборки\n▪  Проверка файлов перед установкой\n▪  Предыдущая версия сохраняется\n▪  Карьера не удаляется при обновлении",Rect2(1157,696,435,137),17,MUTED)

func show_tab(tab: int) -> void:
	if is_instance_valid(overlay):
		remove_child(overlay)
		overlay.queue_free()
		overlay = null
	if tab == 0: return
	overlay = panel(Rect2(40,118,1568,750),"111115","37373b")
	button("×  Закрыть",Rect2(1400,20,145,45),show_tab.bind(0),false,overlay)
	var titles := ["","ИСТОРИЯ ПАТЧЕЙ","СЕРВИСЫ","СКРИНШОТЫ","НАСТРОЙКИ"]
	label(titles[tab],Rect2(30,20,850,55),30,WHITE,true,overlay)
	match tab:
		1:
			label("Последняя стабильная сборка · " + str(remote.get("commit","нет данных")).left(12),Rect2(35,110,1460,40),24,ORANGE,true,overlay)
			var note := label(str(remote.get("notes","Пока нет опубликованных данных релиза.")),Rect2(35,175,1450,450),20,MUTED,false,overlay)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button("Открыть все релизы",Rect2(35,650,290,50),func(): OS.shell_open(U.BASE),false,overlay)
		2:
			label("GitHub Releases: " + ("доступен" if online else "не проверен / недоступен"),Rect2(35,110,1200,45),24,WHITE,true,overlay)
			label("Игра работает офлайн. Реальных серверов FACEIT лаунчер не использует.",Rect2(35,175,1400,45),20,MUTED,false,overlay)
			button("Проверить обновления",Rect2(35,250,310,52),func(): show_tab(0); check_remote(),true,overlay)
		3:
			label("Локальная папка скриншотов",Rect2(35,110,1400,45),22,WHITE,true,overlay)
			button("Открыть папку",Rect2(35,190,260,52),open_screenshots,false,overlay)
		4:
			var toggle := CheckButton.new()
			toggle.text = "Проверять обновления при запуске"
			toggle.position = Vector2(35,110)
			toggle.button_pressed = auto_update
			toggle.toggled.connect(func(value): auto_update=value; U.write("user://settings.json",{"auto_check":value}))
			overlay.add_child(toggle)
			button("Открыть папку игры",Rect2(35,190,300,52),func(): DirAccess.make_dir_recursive_absolute(U.ROOT); OS.shell_open(ProjectSettings.globalize_path(U.ROOT)),false,overlay)
			button("Вернуть предыдущую версию",Rect2(35,260,360,52),func(): show_tab(0); rollback(),false,overlay)
			label("Сохранения игры не входят в папку установки.",Rect2(35,340,1400,45),20,MUTED,false,overlay)

func open_screenshots() -> void:
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	OS.shell_open(ProjectSettings.globalize_path("user://screenshots"))

func refresh() -> void:
	installed_label.text = str(local.get("commit","Не установлена")).left(14)
	available_label.text = str(remote.get("commit","—")).left(12)
	play.disabled = busy or (game_pid > 0 and OS.is_process_running(game_pid))
	repair.disabled = busy or (game_pid > 0 and OS.is_process_running(game_pid))
	play.text = "▶  УСТАНОВИТЬ И ИГРАТЬ" if local.is_empty() else ("▶  ОБНОВИТЬ И ИГРАТЬ" if not remote.is_empty() and remote.get("commit") != local.get("commit") else "▶  ИГРАТЬ")
	connection.text = "● Доступен" if online else "● Не проверен / офлайн"
	connection.add_theme_color_override("font_color",GREEN if online else MUTED)
	if not remote.is_empty():
		news_title.text = "Сборка " + str(remote["commit"]).left(12)
		news_body.text = str(remote.get("notes","Проверенная сборка Windows.")).left(100)

func check_remote() -> bool:
	if busy: return false
	busy = true
	status.text = "Проверка обновлений…"
	refresh()
	http.download_file = ""
	http.timeout = 20.0
	http.body_size_limit = 1048576
	var err := http.request(U.BASE + "latest/download/manifest.json",PackedStringArray(["Accept: application/json"]))
	var ok := false
	if err == OK:
		var result: Array = await http.request_completed
		if result[0] == HTTPRequest.RESULT_SUCCESS and result[1] == 200:
			var parsed = JSON.parse_string(result[3].get_string_from_utf8())
			if U.valid(parsed):
				remote = parsed
				ok = true
	online = ok
	busy = false
	status.text = "Готово к запуску" if ok and remote.get("commit") == local.get("commit") else ("Доступна проверенная сборка" if ok else ("Релиз недоступен · повтори проверку" if local.is_empty() else "Офлайн · доступна установленная версия"))
	refresh()
	return ok

func primary() -> void:
	if busy: return
	if local.is_empty() and remote.is_empty():
		if not await check_remote(): return
	if not remote.is_empty() and (local.is_empty() or local.get("commit") != remote.get("commit")):
		if not await install(remote): return
	if local.is_empty(): return
	if not U.verify(local):
		status.text = "Файлы повреждены. Нажми «Проверить файлы»."
		return
	if OS.get_name() != "Windows":
		status.text = "Windows-сборка запускается только в Windows."
		return
	game_pid = OS.create_process(ProjectSettings.globalize_path(U.directory(local).path_join("NextRound.exe")),PackedStringArray())
	status.text = "Игра запущена" if game_pid > 0 else "Ошибка запуска игры"
	refresh()

func repair_files() -> void:
	if busy: return
	if not local.is_empty() and U.verify(local):
		status.text = "Файлы исправны · SHA-256 совпадает"
		if remote.is_empty(): await check_remote()
		return
	if remote.is_empty() and not await check_remote(): return
	await install(remote)

func install(m: Dictionary) -> bool:
	if busy or not U.valid(m) or (game_pid>0 and OS.is_process_running(game_pid)): return false
	busy = true
	refresh()
	var folder := U.directory(m)
	DirAccess.make_dir_recursive_absolute(folder)
	download_total = 0
	download_done = 0
	for n in U.FILES: download_total += int(m["files"][n]["size"])
	start_ms = Time.get_ticks_msec()
	for n in U.FILES:
		var target := folder.path_join(n)
		var part := target + ".part"
		if FileAccess.file_exists(target) and FileAccess.get_sha256(target) == str(m["files"][n]["sha256"]):
			download_done += int(m["files"][n]["size"])
			continue
		http.download_file = part
		http.timeout = 1800.0
		http.body_size_limit = int(m["files"][n]["size"])
		downloading = true
		status.text = "Загрузка " + n
		var err := http.request(U.source(m,n))
		var good := false
		if err == OK:
			var response: Array = await http.request_completed
			var f := FileAccess.open(part,FileAccess.READ)
			good = response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200 and f != null and f.get_length() == int(m["files"][n]["size"])
			if f != null: f.close()
			good = good and FileAccess.get_sha256(part) == str(m["files"][n]["sha256"])
		downloading = false
		if not good or DirAccess.rename_absolute(part,target) != OK:
			DirAccess.remove_absolute(part)
			busy = false
			status.text = "Загрузка не удалась · старая версия сохранена"
			refresh()
			return false
		download_done += int(m["files"][n]["size"])
	if not U.activate(m):
		busy = false
		status.text = "Не удалось активировать сборку"
		refresh()
		return false
	local = m.duplicate(true)
	busy = false
	progress.value = 100
	percent.text = "100%"
	status.text = "Обновление установлено"
	details.text = "Целостность файлов подтверждена"
	refresh()
	return true

func rollback() -> void:
	if busy or (game_pid>0 and OS.is_process_running(game_pid)): return
	var prev := U.read("user://current.bak")
	if U.activate(prev):
		local = prev
		remote = {}
		status.text = "Восстановлена предыдущая версия"
		refresh()
	else: status.text = "Нет исправной предыдущей версии"

func _process(_delta: float) -> void:
	if downloading:
		var amount := mini(download_total,download_done + http.get_downloaded_bytes())
		var ratio := float(amount)*100.0/maxi(1,download_total)
		progress.value = ratio
		percent.text = "%d%%" % ratio
		var speed := float(amount)/maxf(0.1,float(Time.get_ticks_msec()-start_ms)/1000.0)/1048576.0
		details.text = "%.1f / %.1f МБ  ·  %.1f МБ/с" % [float(amount)/1048576.0,float(download_total)/1048576.0,speed]
	if game_pid>0 and not OS.is_process_running(game_pid):
		game_pid = -1
		refresh()
