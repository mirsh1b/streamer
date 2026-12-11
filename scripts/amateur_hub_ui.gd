extends RefCounted
# Hand-built Godot controls, not a raster mockup. All values come from the save.
const Circuit = preload("res://scripts/amateur_circuit.gd")
const TeamLife = preload("res://scripts/team_life.gd")
const Promotion = preload("res://scripts/team_promotion.gd")
const R = preload("res://scripts/amateur_roster.gd")
const P = preload("res://scripts/pro_career.gd")
const A = preload("res://scripts/faceit_accounts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const D = preload("res://scripts/cyber_design.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const INK := Color("#dbe8f5")
const LIME := Color("#b1e675")
const AMBER := Color("#e9b86c")
const SURFACE := Color("#152331")

static func loc(_ui,_en: String,ru: String) -> String:
	return ru

static func label(ui,parent: Control,value: String,size: int=13,tint: Color=INK,strong: bool=false) -> Label:
	var l: Label = ui._label(value,size,tint,strong)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func surface(ui,parent: Control,strong: bool=false) -> VBoxContainer:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxFlat = ui._make_style(SURFACE if strong else Color("#101c28"),LIME.darkened(0.50) if strong else Color("#304353"),8)
	style.border_width_left = 3 if strong else 1
	box.add_theme_stylebox_override("panel",style)
	parent.add_child(box)
	var pad := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: pad.add_theme_constant_override("margin_"+edge,10)
	box.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",6)
	pad.add_child(col)
	return col

static func button(ui,parent: Control,title: String,callback: Callable,disabled: bool=false,primary: bool=false) -> Button:
	var b: Button = ui._button(title,callback,primary)
	D.action(b,primary,LIME)
	b.disabled = disabled
	parent.add_child(b)
	return b

static func text_reason(ui,key: String) -> String:
	var ru := {"ACCEPTED":"Согласен","DECLINED":"Пока отказался","COOLDOWN":"Недавно приглашён","PRO CLUB":"Профессиональный контракт","OTHER TEAM":"Уже в другой команде","OTHER CAREER":"Другая карьера","CONTACT":"Нужен контакт","RELATIONSHIP":"Недостаточно доверия","SUSPENDED":"Дисквалифицирован","RETIRED":"Завершил карьеру","IDENTITY":"Основной профиль","FULL":"Состав заполнен","LOCKED":"Недоступно","INCOMPLETE":"Нужна полная пятёрка","ROSTER CHANGED":"Состав изменился","NO VACANCY":"Нет свободного места","CUP LOCK":"Состав участвует в кубке","RATING GAP":"Слишком большая разница ELO"}
	return str(ru.get(key,key)) if ui.ui_language=="ru" else key.capitalize()

static func refresh(ui,message: String="") -> void:
	ui.set_meta("amateur_notice",message)
	var saves: Node = ui.get_tree().root.get_node_or_null("SaveManager")
	if saves!=null and not bool(saves.stage_career(ui.career)): ui.set_meta("amateur_notice","Не удалось сохранить")
	ui._show_page("CAREER")

static func player(ui,parent: Control,id: String,allow_remove: bool,busy: bool) -> void:
	var p: Dictionary = ui.career if id=="you" else A.owner(ui.career,id)
	var row := surface(ui,parent,id=="you")
	var head := HBoxContainer.new()
	row.add_child(head)
	var name := str(p.get("player_name",p.get("faceit_name",p.get("name",id)))) if id=="you" else str(p.get("faceit_name",p.get("name",id)))
	var profile: Button = ui._profile_button(id,name,38,100)
	profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(profile)
	label(ui,head,str(p.get("preferred_role","—")),12,LIME,true)
	label(ui,row,"%d ELO   ·   OVR %.0f" % [int(A.primary(ui.career,"elo",650)) if id=="you" else int(p.get("elo",0)),float(p.get("skill",0))],12,D.MUTED)
	if id=="you": label(ui,row,"Игрок состава" if not str(P.state(ui.career)["amateur"].get("origin_mix","")).is_empty() else "Основатель / игрок",11,LIME)
	elif allow_remove: button(ui,row,"Освободить слот",func():
		R.remove(ui.career,id)
		refresh(ui),busy)

static func crest(title: String) -> TextureRect:
	# Original vector crest, deterministic for each team name; no external art.
	var hue := Color.from_hsv(float(posmod(title.hash(),360))/360.0,0.44,0.86).to_html(false)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="104" viewBox="0 0 96 104"><path d="M48 4 87 18 82 66 48 98 14 66 9 18Z" fill="#0c1721" stroke="#%s" stroke-width="3"/><path d="M48 13 77 25 73 62 48 86 23 62 19 25Z" fill="#%s" fill-opacity="0.16"/><path d="M24 37 48 26 72 37 48 60Z" fill="#%s"/><path d="M26 51 48 74 70 51 48 62Z" fill="#dbe8f5"/><path d="M48 9 48 20M48 78 48 91" stroke="#dbe8f5" stroke-width="2"/></svg>'%[hue,hue,hue]
	var image := Image.new()
	var view := TextureRect.new()
	if image.load_svg_from_string(svg)==OK: view.texture=ImageTexture.create_from_image(image)
	view.custom_minimum_size=Vector2(70,76)
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return view

static func build(ui,parent: Control) -> void:
	var c: Dictionary = ui.career
	var s := P.state(c)
	var d := R.draft(c)
	var a: Dictionary = s["amateur"]
	var active := R.active(c)
	var roster := R.members(c)
	var busy: bool = ui.match_busy or ui.activity_busy or ui.room_open or ui.clock_running or not R.can_recruit(c)
	var hero := surface(ui,parent,true)
	var headline:=D.row(hero,true,14)
	headline.add_child(crest(str(a["name"]) if active else "NEXT ROUND"))
	var identity:=D.column(headline)
	label(ui,identity,"NEXT ROUND   /   AMATEUR CIRCUIT",11,LIME,true)
	label(ui,identity,str(a["name"]) if active else "Собери свою пятёрку",26,INK,true)
	label(ui,identity,"Любительский состав · тренируйтесь вместе, выступайте в кубках и заслужите профессиональный контракт." if active else "Собери свою пятёрку или подай заявку в существующий состав.",13,D.MUTED)
	var metrics := GridContainer.new()
	metrics.columns = 2 if D.width(ui)<900 else 4
	hero.add_child(metrics)
	D.metric(ui,metrics,"Состав","%d / 5" % (1+roster.size()),LIME)
	D.metric(ui,metrics,"Карты",str(a.get("matches",0)) if active else "0")
	D.metric(ui,metrics,"Победы",str(a.get("wins",0)) if active else "0")
	D.metric(ui,metrics,"Трофеи",str(a.get("titles",0)) if active else "0",AMBER)
	if active and not str(a.get("origin_mix","" )).is_empty():
		label(ui,hero,"Существующий состав · до вступления: %d карт / %d побед / %d трофеев"%[int(a.get("prior_maps",0)),int(a.get("prior_wins",0)),int(a.get("prior_titles",0))],12,D.MUTED)
	var notice := str(ui.get_meta("amateur_notice",""))
	if not notice.is_empty(): label(ui,hero,notice,13,AMBER,true)
	if active:
		var dashboard:=D.row(parent,D.width(ui)>=1100,10)
		var schedule_col:=D.column(dashboard,1.3)
		var promotion_col:=D.column(dashboard,1.0)
		build_team_life(ui,schedule_col,TeamLife.own_key(c),true)
		build_promotion(ui,promotion_col,busy)
	build_circuit(ui,parent,busy)
	var columns := D.row(parent,D.width(ui)>=850,12)
	var left := D.column(columns,1.0)
	var right := D.column(columns,1.2)
	label(ui,left,"01  /  ОСНОВНАЯ ПЯТЁРКА",14,LIME,true)
	player(ui,left,"you",false,busy)
	for raw in roster: player(ui,left,str(raw),not active or str(a.get("origin_mix","")).is_empty(),busy)
	for i in range(4-roster.size()):
		var empty := surface(ui,left)
		label(ui,empty,"СВОБОДНЫЙ СЛОТ %02d" % (roster.size()+i+2),13,D.MUTED,true)
	if not active:
		var title := LineEdit.new()
		title.name = "AmateurTeamName"
		title.placeholder_text = "Название команды"
		title.max_length = 24
		title.text = str(d["name"])
		left.add_child(title)
		var create := button(ui,left,"СОЗДАТЬ КОМАНДУ",func():
			if P.create_amateur(c,title.text): refresh(ui,"Команда создана")
			else: refresh(ui,"Проверь четырёх согласившихся игроков и название"),busy or roster.size()!=4 or title.text.strip_edges().length()<2,true)
		create.name = "CareerCreateAmateur"
		title.text_changed.connect(func(value: String):
			d["name"] = value
			create.disabled = busy or roster.size()!=4 or value.strip_edges().length()<2)
	else:
		var why := R.match_reason(c)
		if not why.is_empty(): label(ui,left,text_reason(ui,why),12,AMBER)
		button(ui,left,"Покинуть состав",func(): refresh(ui,"Команда покинута" if R.leave(c) else "Сейчас выйти нельзя"),busy)
	label(ui,right,"02  /  ЦЕНТР НАБОРА",14,LIME,true)
	if not R.can_recruit(c):
		label(ui,right,"Состав зафиксирован до завершения кубка." if Circuit.Format.human_index(Circuit.current(c))>=0 else "Нужно 10 матчей на основном аккаунте. Нельзя участвовать во время просмотра в клубе или при действующем контракте.",13,AMBER)
	var social := Rules.social(c)
	var day := int(c["day"])
	var shown := 0
	for raw in social["friends"]:
		var id := str(raw)
		if id in roster: continue
		var p := A.owner(c,id)
		if p.is_empty(): continue
		shown += 1
		var item := surface(ui,right)
		var row := HBoxContainer.new()
		item.add_child(row)
		var profile: Button = ui._profile_button(id,str(p.get("faceit_name",p.get("name",id))),34,100)
		profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(profile)
		label(ui,row,str(p.get("preferred_role","—")),12,LIME,true)
		var bond := Dialogue.bond(social,id)
		label(ui,item,"%d ELO  ·  OVR %.0f  ·  %s %d" % [int(p.get("elo",0)),float(p.get("skill",0)),"Доверие",int(bond["trust"])],12,D.MUTED)
		var reason := R.reason(c,id)
		var request: Dictionary = d["requests"].get(id,{})
		var until := int(request.get("day",-7))+R.Cooldown
		if reason.is_empty() and day<until: reason = "COOLDOWN"
		if not reason.is_empty(): label(ui,item,text_reason(ui,reason)+(" · %d %s" % [until-day,"дн."] if reason=="COOLDOWN" else ""),12,AMBER)
		var invite := button(ui,item,"Пригласить в состав",func(): refresh(ui,text_reason(ui,R.invite(c,id))),busy or roster.size()>=4 or not reason.is_empty())
		invite.name = "AmateurInvite_"+id
	if shown==0: label(ui,right,"Знакомься с игроками на FACEIT, чтобы расширить выбор.",13,D.MUTED)
	label(ui,parent,"03  /  ЖИВАЯ ЛЮБИТЕЛЬСКАЯ СЦЕНА",14,LIME,true)
	var mixes: Dictionary = c.get("living_world",{}).get("mixes",{})
	if mixes.is_empty(): label(ui,parent,"Команды NPC формируются во время еженедельной симуляции карьеры.",13,D.MUTED)
	for key in mixes:
		var mix: Dictionary=mixes[key]
		var card := surface(ui,parent)
		label(ui,card,str(mix.get("name","—")),15,INK,true)
		label(ui,card,"%d игроков   /   %d карт   /   %d побед" % [mix.get("roster",[]).size(),int(mix.get("maps",0)),int(mix.get("wins",0))],12,D.MUTED)
		if mix.get("roster",[]).size()==4 and not active:
			var why:=R.join_reason(c,str(key))
			label(ui,card,"ОТКРЫТА ВАКАНСИЯ / ЗАЯВКА",12,LIME,true)
			if not why.is_empty(): label(ui,card,text_reason(ui,why),12,AMBER)
			var apply:=button(ui,card,"Подать заявку",func(): refresh(ui,text_reason(ui,R.apply_to_mix(c,str(key)))),busy or not why.is_empty(),true)
			apply.name="AmateurApply_"+str(key)

static func team_name(e: Dictionary,i: int) -> String:
	return str(e["teams"][i]["name"]) if i>=0 else "—"

static func fixture(ui,parent: Control,e: Dictionary,stage: int,a: int,b: int) -> void:
	var played: Dictionary={}
	for row in e["results"]:
		if int(row["round"])==stage and int(row["a"])==a and int(row["b"])==b: played=row
	var human:=Circuit.Format.human_index(e)
	var card:=surface(ui,parent,human>=0 and human in [a,b])
	label(ui,card,"ПОЛУФИНАЛ  /  BO1" if stage==0 else "ФИНАЛ  /  BO%d"%int(e.get("final_bo",1)),11,LIME,true)
	for index in [a,b]:
		var won: bool=not played.is_empty() and int(played["winner"])==index and index>=0
		label(ui,card,("✓  " if won else "    ")+team_name(e,index),14,LIME if won else INK,won)
	if not played.is_empty():
		if played["kind"]=="PLAYED":
			label(ui,card,"Итог"+"  ·  "+str(played["score"]),16,LIME,true)
			if not played.get("maps",[]).is_empty():
				for map_row in played["maps"]:
					label(ui,card,str(map_row["map"])+"  ·  "+str(map_row["score"])+"  ·  "+team_name(e,int(map_row["winner"])),12,D.MUTED)
			elif not str(played.get("map","")).is_empty(): label(ui,card,str(played["map"]),12,D.MUTED)
		else: label(ui,card,"Технический результат",12,AMBER,true)
	else: label(ui,card,Calendar.date_text(int(e["start"])+7*stage)+"  ·  18:00",12,D.MUTED)

static func build_circuit(ui,parent: Control,busy: bool) -> void:
	var c: Dictionary=ui.career
	var panel:=surface(ui,parent,true)
	label(ui,panel,"OPEN CIRCUIT CUP",19,INK,true)
	label(ui,panel,"4 команды  /  полуфиналы BO1  /  финал BO3  /  $150 каждому победителю",12,D.MUTED)
	var s:=Circuit.state(c)
	var e:=Circuit.current(c)
	if e.is_empty():
		var opponents:=Circuit.candidates(c)
		label(ui,panel,"Регистрация до пятницы. Если не вступишь, кубок разыграют другие команды.",12,D.MUTED)
		if s["archive"].is_empty():
			label(ui,panel,"ПЕРВЫЙ КУБОК: только ROOKIE · каждый игрок ниже 1000 ELO. Полупрофессиональный уровень и выше допускается со второго выпуска.",12,AMBER,true)
		else:
			label(ui,panel,"Со второго выпуска снимается ограничение ROOKIE по ELO. Действующие клубные контракты по-прежнему исключают игрока из любительской сетки.",12,D.MUTED)
		label(ui,panel,"Подходящие соперники: %d / 3"%opponents.size(),13,LIME,true)
		label(ui,panel,"Матчи проходят в 18:00 по расписанию. Оставь время и энергию на игру.",12,D.MUTED)
		var b:=button(ui,panel,"ЗАРЕГИСТРИРОВАТЬСЯ",func(): refresh(ui,"Регистрация подтверждена" if Circuit.register(c) else "Регистрация недоступна"),busy or opponents.size()!=3 or int(c["day"])<int(s["next_registration"]),true)
		b.name="AmateurRegisterCup"
		if not s["archive"].is_empty():
			var last: Dictionary=s["archive"][0]
			label(ui,panel,"Последний чемпион: "+team_name(last,int(last["champion"])),13,AMBER,true)
			e=last
	if e.is_empty(): return
	if not Circuit.current(c).is_empty():
		label(ui,panel,"Следующий раунд: "+Calendar.date_text(int(e["day"]))+" 18:00",14,LIME,true)
		var maps:=Circuit.player_reserve(c,int(e["day"]))
		if maps>0: label(ui,panel,"Резерв: %d карт / %d энергии"%[maps,maps*Calendar.MATCH_ENERGY],12,AMBER,true)
		elif Circuit.Format.human_index(e)<0: label(ui,panel,"Кубок NPC — результаты появятся здесь.",12,D.MUTED)
		button(ui,panel,"ОТКРЫТЬ КАЛЕНДАРЬ",ui._open_career_page.bind("CALENDAR"),ui.activity_busy or ui.match_busy)
	var bracket:=D.row(panel,D.width(ui)>=850,8)
	fixture(ui,bracket,e,0,0,1)
	fixture(ui,bracket,e,0,2,3)
	var finalists: Array=e.get("finalists",[])
	fixture(ui,bracket,e,1,int(finalists[0]) if finalists.size()==2 else -1,int(finalists[1]) if finalists.size()==2 else -1)

static func build_team_life(ui,parent: Control,key: String,own: bool) -> void:
	var c: Dictionary=ui.career
	var panel:=surface(ui,parent,true)
	panel.name="TeamLifePanel"
	label(ui,panel,"ЖИЗНЬ КОМАНДЫ  /  РАСПИСАНИЕ",19,INK,true)
	var week:=D.row(panel,false,6)
	var appointments:=TeamLife.day_sessions(c,key,int(c["day"]))
	if appointments.is_empty(): label(ui,week,"Сегодня нет командных занятий",12,D.MUTED)
	for slot in appointments:
		var tile:=surface(ui,week)
		label(ui,tile,TeamLife.focus_label(slot,ui.ui_language=="ru"),12,LIME,true)
		var at:=int(slot.get("start",TeamLife.TIME))
		var timing:=Calendar.clock_text(at)+" — "+Calendar.clock_text(at+int(slot.get("duration",90)))
		if slot["kind"]=="SCRIM": timing+=" "+"(план)"
		label(ui,tile,timing,15,INK,true)
	label(ui,panel,"Нужна свободная пятёрка; официальные матчи важнее.",12,D.MUTED)
	var stats:=TeamLife.summary(c,key)
	var tiles:=GridContainer.new()
	tiles.columns=3 if D.width(ui)>=700 else 2
	panel.add_child(tiles)
	D.metric(ui,tiles,"Тренировки",str(stats.get("training",0)),LIME)
	D.metric(ui,tiles,"Пракки",str(stats.get("scrims",0)),D.CYAN)
	D.metric(ui,tiles,"Пропуски",str(stats.get("missed",0)),AMBER)
	var session:=TeamLife.appointment(c,key,int(c["day"]))
	if not session.is_empty():
		var scheduled:=str(session["kind"])
		var appointment:=surface(ui,panel,true)
		label(ui,appointment,"СЕГОДНЯ "+Calendar.clock_text(int(session.get("start",TeamLife.TIME)))+" · ЗАПЛАНИРОВАНО",11,LIME,true)
		label(ui,appointment,TeamLife.focus_label(session,ui.ui_language=="ru"),16,INK,true)
		if own: label(ui,appointment,"Оставь %d энергии"%(Calendar.TRAIN_ENERGY if scheduled=="TRAIN" else Calendar.MATCH_ENERGY),12,AMBER)
		for t in session["teams"]:
			if t["key"]==key: continue
			var rival: Dictionary=c.get("living_world",{}).get("mixes",{}).get(str(t["key"]),{})
			label(ui,appointment,"Соперник: "+str(rival.get("name",t["key"])),13,D.CYAN,true)
	elif own and not bool(TeamLife.state(c)["plan"].get("settled",false)) and Calendar.Dates.weekday(int(c["day"])) in [1,2,3,4]:
		label(ui,panel,"На сегодня нет подтверждённого занятия",12,AMBER,true)
	for event in stats.get("history",[]).slice(0,4):
		var kind:=str(event["kind"])
		var name:="Тренировка" if kind=="TRAIN" else "Пракк" if kind=="SCRIM" else "Отмена"
		var history_row:=surface(ui,panel)
		var h:=D.row(history_row,true,8)
		var title:=label(ui,h,name,12,AMBER if kind=="MISSED" else LIME,true)
		title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label(ui,h,Calendar.date_text(int(event["day"])),11,D.MUTED)
		label(ui,history_row,"Состав недоступен" if kind=="MISSED" else str(event["detail"]),14,INK,true)
		var report: Dictionary=event.get("report",{})
		if not report.is_empty():
			var outcome:="ПОБЕДА" if bool(report["won"]) else "ПОРАЖЕНИЕ"
			label(ui,history_row,outcome,12,LIME if bool(report["won"]) else Color("#ed8585"),true)
			var board: Array=report.get("board",[])
			if not board.is_empty():
				var best: Dictionary=board[0]
				label(ui,history_row,"Лучший в команде",11,D.MUTED)
				var player_line:=D.row(history_row,true,5)
				var link: Button=ui._profile_button(str(best["id"]),str(best["name"]),26,74)
				link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				player_line.add_child(link)
				label(ui,player_line,"%.2f  ·  %d–%d"%[float(best["rating"]),int(best["kills"]),int(best["deaths"])],12,D.CYAN,true)

static func build_promotion(ui,parent: Control,busy: bool) -> void:
	var c: Dictionary=ui.career
	var panel:=surface(ui,parent,true)
	panel.name="TeamPromotionPanel"
	label(ui,panel,"ПУТЬ В TIER 3  /  ВСЕЙ ПЯТЁРКОЙ",19,INK,true)
	var proof:=Promotion.evidence(c,"player",["you"]+R.members(c))
	var grid:=GridContainer.new()
	grid.columns=3 if D.width(ui)>=1100 else 2
	panel.add_child(grid)
	D.metric(ui,grid,"Карты кубка","%d / %d"%[int(proof["maps"]),Promotion.MIN_MAPS],LIME)
	D.metric(ui,grid,"Победы","%d / %d"%[int(proof["wins"]),Promotion.MIN_WINS],LIME)
	D.metric(ui,grid,"Трофеи","%d / %d"%[int(proof["titles"]),Promotion.MIN_TITLES],AMBER)
	var wr:=100.0*int(proof["wins"])/maxi(1,int(proof["maps"]))
	label(ui,panel,"Победы %.0f%% / 55%%"%wr,13,LIME if wr>=55 else D.MUTED,true)
	panel.add_child(ui._progress(clampf(100.0*wr/55.0,0.0,100.0),LIME))
	label(ui,panel,"В зачёт идут только реальные карты кубка этой пятёркой.",12,D.MUTED)
	label(ui,panel,"Клубу нужны истекающие контракты и достаточный бюджет.",12,D.MUTED)
	var offer: Dictionary=Promotion.state(c)["offer"]
	var status:=str(offer.get("status",""))
	if status in ["PENDING","ACCEPTED"]:
		label(ui,panel,str(offer["tag"])+"  ·  "+Calendar.date_text(int(offer["day"])),20,AMBER,true)
		for role in offer["team"]["roles"]:
			var id:=str(offer["team"]["roles"][role])
			var p:=A.owner(c,id)
			panel.add_child(ui._profile_button(id,str(p.get("name",id))+" · "+str(role),28,80))
		label(ui,panel,"Твоя зарплата: $%d/день"%int(offer["human"].get("daily",0)),14,LIME,true)
		if status=="ACCEPTED":
			var link_ready := P.profile_link_ready(c)
			if link_ready:
				label(ui,panel,"Принято · ждём трансферного окна",13,AMBER,true)
			else:
				label(ui,panel,"Переход принят, но оформление приостановлено: восстанови привязку FACEIT к LINK. Предложение не будет потеряно.",13,AMBER,true)
				button(ui,panel,"Восстановить привязку FACEIT ↔ LINK",Callable(ui,"_open_pro_link_setup"),busy,true)
		else:
			var link_ready := P.profile_link_ready(c)
			if not link_ready:
				label(ui,panel,"Перед переходом в профессиональную команду нужно привязать аккаунт FACEIT к профилю LINK. Публиковать связь не обязательно.",13,AMBER,true)
				button(ui,panel,"Привязать FACEIT к LINK",Callable(ui,"_open_pro_link_setup"),busy,true)
			var actions:=D.row(panel,true,8)
			button(ui,actions,"Принять предложение",func(): refresh(ui,"Предложение принято" if Promotion.accept(c,true) else "Предложение недоступно"),busy or not link_ready,true)
			button(ui,actions,"Отказаться",func(): Promotion.accept(c,false); refresh(ui),busy)
	elif not status.is_empty(): label(ui,panel,"Предыдущее предложение закрыто",12,D.MUTED)
