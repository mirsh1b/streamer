extends RefCounted
const Editorial = preload("res://scripts/profile_editorial.gd")

const Stats = preload("res://scripts/profile_mode_stats.gd")
const Pro = preload("res://scripts/pro_stats.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Layout = preload("res://scripts/interface_ui.gd")
const Graph = preload("res://scripts/profile_charts.gd")
const WHITE := Color("#e8e9ed")
const MUTED := Color("#a3a5ae")
const ORANGE := Color("#ff793c")
const PURPLE := Color("#a17af8")
const CYAN := Color("#50cddd")
const GREEN := Color("#78d7a2")
const RED := Color("#f18181")

static func loc(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func note(ui,parent: Control,message: String,tint: Color = MUTED) -> Label:
	var label: Label = ui._label(message,12,tint,false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

static func card(ui,parent: Control,title: String,tint: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skin: StyleBoxFlat=ui._make_style(Color("#152235").lerp(tint,0.065),Color("#30445c").lerp(tint,0.32),8)
	skin.border_width_left=3
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",4)
	panel.add_child(body)
	body.add_child(ui._label(title,14,tint,true))
	return body

static func metrics(ui,parent: Control,items: Array,tint: Color) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	parent.add_child(grid)
	for item in items:
		var box := card(ui,grid,str(item[0]),tint)
		var value: Label = ui._label(str(item[1]),24,tint,true)
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(value)
		if item.size()>2: note(ui,box,str(item[2]))

static func ratio(k: int,d: int) -> String:
	return "%.2f" % (float(k)/maxf(1.0,float(d)))

static func pct(k: int,n: int) -> String:
	return "%.0f%%" % (100.0*float(k)/float(n)) if n>0 else "—"

static func table(ui,parent: Control,headers: Array,rows: Array,colors: Array = []) -> void:
	var grid := GridContainer.new()
	grid.columns = headers.size()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",5)
	parent.add_child(grid)
	for heading in headers:
		var cell: Label = ui._label(str(heading),11,MUTED,true)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Editorial.cell(cell,MUTED,0,true)
		grid.add_child(cell)
	for index in range(rows.size()):
		var values: Array = rows[index]
		for col in range(headers.size()):
			var tint: Color = colors[index] if col==0 and index<colors.size() else WHITE
			var cell: Label = ui._label(str(values[col]),12,tint,col==0)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			cell.clip_text = true
			cell.tooltip_text = str(values[col])
			Editorial.cell(cell,tint,index,false,col==0)
			grid.add_child(cell)

static func build(ui,parent: Control,p: Dictionary) -> void:
	var root := VBoxContainer.new()
	root.name = "ProfileOtherModes"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation",8)
	parent.add_child(root)
	if not Stats.accessible(p):
		note(ui,root,loc(ui,"Для этого аккаунта нет публичной статистики других режимов.","Other-mode statistics are not public for this account."))
		return
	var title: Label = ui._label(loc(ui,"СТАТИСТИКА ПО РЕЖИМАМ","PERFORMANCE BY MODE"),22,WHITE,true)
	root.add_child(title)
	note(ui,root,loc(ui,"Независимые результаты • только сыгранные матчи и сохранённые тренировки.","Independent records • played matches and recorded training only."))
	var pages := Layout.workspace_tabs(ui,root,"ProfileModes",["PRO / 5v5","CYBERSHOKE / DM","AIM / 1 на 1" if ui.ui_language=="ru" else "AIM / 1v1"])
	_pro(ui,pages[0],str(p["id"]))
	_dm(ui,pages[1],str(p["id"]))
	_aim(ui,pages[2],p)

static func _period(ui,parent: Control,key: String,render_content: Callable) -> void:
	var filter := OptionButton.new()
	filter.name = "Profile"+key+"Period"
	for title in [loc(ui,"За всё время","All time"),loc(ui,"За 30 дней","Last 30 days"),loc(ui,"За 365 дней","Last 365 days")]: filter.add_item(title)
	var meta_key := "profile_"+key.to_lower()+"_period"
	filter.select(clampi(int(ui.get_meta(meta_key,0)),0,2))
	parent.add_child(filter)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",6)
	parent.add_child(body)
	var render := func(index: int):
		ui.set_meta(meta_key,index)
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
		render_content.call(body,int([0,30,365][index]))
	filter.item_selected.connect(render)
	render.call(filter.selected)

static func _pro(ui,parent: Control,id: String) -> void:
	parent.name = "ProfileProStats"
	_period(ui,parent,"Pro",func(body: Control,days: int): _pro_content(ui,body,id,days))

static func _pro_content(ui,parent: Control,id: String,days: int) -> void:
	var report := Stats.professional(ui.career,id,days)
	var s: Dictionary = report["summary"]
	if s.is_empty():
		note(ui,card(ui,parent,loc(ui,"Официальная сцена","Official scene"),ORANGE),loc(ui,"В выбранном периоде нет записанных официальных карт.","No official maps recorded in this period."))
		return
	var count := int(s["maps"])
	metrics(ui,parent,[["RATING","%.2f"%float(s["rating"])],["ADR","%.1f"%float(s["adr"])],["KAST","%.1f%%"%float(s["kast"])],["K/D","%.2f"%float(s["kd"])],[loc(ui,"Карты","Maps"),str(count)],[loc(ui,"Победы","Win rate"),pct(int(s["wins"]),count)]],ORANGE)
	var matches: Array = report["matches"]
	var chart := card(ui,parent,loc(ui,"Форма · последние 20 карт","Form · last 20 maps"),ORANGE)
	var values := []
	for entry in matches.slice(0,20): values.push_front(float(entry["row"][Pro.RATING]))
	var graph := Graph.new()
	graph.name = "ProfileProTrend"
	graph.configure("TREND",values,PackedStringArray(["",loc(ui,"От старых к новым","Oldest to newest")]),ORANGE)
	chart.add_child(graph)
	var body := card(ui,parent,loc(ui,"Последние официальные карты","Recent official maps"),ORANGE)
	var rows := []
	var colors := []
	for entry in matches.slice(0,8):
		var match_data: Dictionary = entry["match"]
		var player: Array = entry["row"]
		var side_a := int(player[Pro.SIDE])==0
		var won := Pro.player_won(entry)
		rows.append([("W" if won else "L")+" "+str(match_data["map"]),str(match_data["b"] if side_a else match_data["a"]),"%d:%d"%([match_data["score_a"],match_data["score_b"]] if side_a else [match_data["score_b"],match_data["score_a"]]),"%d/%d/%d"%[player[Pro.K],player[Pro.D],player[Pro.A]],"%.1f"%(float(player[Pro.DMG])/maxf(1.0,float(match_data["rounds"]))),"%.2f"%float(player[Pro.RATING])])
		colors.append(GREEN if won else RED)
	table(ui,body,[loc(ui,"Карта","Map"),loc(ui,"Против","Opponent"),loc(ui,"Счёт","Score"),"K/D/A","ADR","RTG"],rows,colors)
	note(ui,parent,loc(ui,"Только официальные карты из сохранённого архива; FACEIT и тренировки не учитываются.","Recorded official maps only; FACEIT and practice excluded."))

static func _dm(ui,parent: Control,id: String) -> void:
	parent.name = "ProfileDMStats"
	_period(ui,parent,"DM",func(body: Control,days: int): _dm_content(ui,body,id,days))

static func _dm_content(ui,parent: Control,id: String,days: int) -> void:
	var report := Stats.deathmatch(ui.career,id,days)
	if days>0:
		_period_coverage(ui,parent,days,int(report["since"]))
	var s: Dictionary = report["summary"]
	var minutes := int(s.get("minutes",0))
	var k := int(s.get("k",0))
	var d := int(s.get("d",0))
	var live: Dictionary = report["live"]
	if not live.is_empty():
		var banner := card(ui,parent,loc(ui,"● СЕЙЧАС НА DM","● LIVE ON DM"),GREEN)
		note(ui,banner,"%s · %s · %d K / %d D"%[live["map"],live["weapon"],live["k"],live["d"]],WHITE)
	if minutes>0:
		var sixth := [loc(ui,"Сессии","Sessions"),str(s.get("sessions",0))] if report["personal"] else ([loc(ui,"С игрового дня","Since career day"),str(s.get("since",0))] if report["cumulative"] else [loc(ui,"Отрезки по 15 мин","15-min windows"),str(s.get("windows",0))])
		if days>0: sixth = [loc(ui,"Смерти","Deaths"),str(d)]
		metrics(ui,parent,[["K/D",ratio(k,d)],["HS%",pct(int(s.get("hs",0)),k)],[loc(ui,"Убийств / мин","Kills / min"),"%.2f"%(float(k)/minutes)],[loc(ui,"Убийства","Kills"),str(k)],[loc(ui,"Время, мин","Minutes"),str(minutes)],sixth],PURPLE)
		if days>0:
			note(ui,parent,loc(ui,"Боевые минуты за выбранный период; текущая сессия показана отдельно.","Combat minutes within the selected period; live session shown separately."))
		elif report["cumulative"]:
			note(ui,parent,loc(ui,"Все боевые минуты с начала учёта. Старые 15-минутные отрезки доступны ниже и не суммируются повторно.","All combat minutes since tracking began. Older 15-minute samples below are not double-counted."))
		else:
			note(ui,parent,loc(ui,"Сохранённые завершённые сессии." if report["personal"] else "Выборка последних сохранённых 15-минутных отрезков с достаточным онлайном, не вся карьера.","Recorded completed sessions." if report["personal"] else "Recent recorded 15-minute windows with sufficient population, not lifetime totals."))
	else:
		note(ui,parent,loc(ui,"Пока нет завершённых измерений DM.","No completed DM samples yet."))
	var best: Dictionary = report["best"]
	if not best.is_empty():
		var record := card(ui,parent,loc(ui,"Личный рекорд · 15 минут","Personal best · 15 minutes"),PURPLE)
		note(ui,record,"%s · %s · %d K / %d D · %s K/D"%[best.get("map",""),best.get("weapon",""),int(best.get("k",0)),int(best.get("d",0)),ratio(int(best.get("k",0)),int(best.get("d",0)))],WHITE)
	var rows := []
	for weapon in report["weapons"]:
		var v: Dictionary = report["weapons"][weapon]
		rows.append([weapon,str(v["minutes"]),ratio(int(v["k"]),int(v["d"])),pct(int(v["hs"]),int(v["k"])),"%.2f"%(float(v["k"])/maxf(1.0,float(v["minutes"])))])
	if not rows.is_empty():
		table(ui,card(ui,parent,loc(ui,"Оружие · весь учёт","Weapons · cumulative") if report["cumulative"] else loc(ui,"Оружие · сохранённая выборка","Weapons · recorded sample"),PURPLE),[loc(ui,"Оружие","Weapon"),loc(ui,"Мин","Min"),"K/D","HS%","K/min"],rows)
	rows = []
	for v in report["recent"].slice(0,6):
		rows.append([loc(ui,"День %d","Day %d")%int(v[0]),DM.MAPS[int(v[1])],str(v[2]),"%d/%d"%[v[5],v[6]],pct(int(v[7]),int(v[5]))])
	if not rows.is_empty():
		table(ui,card(ui,parent,loc(ui,"Недавние отрезки","Recent windows"),PURPLE),[loc(ui,"Дата","Date"),loc(ui,"Карта","Map"),loc(ui,"Оружие","Weapon"),"K/D","HS%"],rows)

static func build_aim_platform(ui,parent: Control,p: Dictionary) -> void:
	if not Stats.accessible(p): return
	var body := VBoxContainer.new()
	body.name="AimProfileRecordedStats"
	body.add_theme_constant_override("separation",8)
	parent.add_child(body)
	_period(ui,body,"Aim",func(content: Control,days: int): _aim_content(ui,content,p,days,Color("#c0a3ff")))

static func _aim(ui,parent: Control,p: Dictionary) -> void:
	parent.name = "ProfileDuelStats"
	_period(ui,parent,"Aim",func(body: Control,days: int): _aim_content(ui,body,p,days))

static func _period_coverage(ui,parent: Control,days: int,since: int) -> void:
	if since==0 or since>int(ui.career.get("day",1))-days+1:
		note(ui,parent,loc(ui,"Неполный архив: до начала дневного учёта доступны только сохранённые результаты.","Partial archive: only retained results are available before daily tracking."))

static func _aim_content(ui,parent: Control,p: Dictionary,days: int,tint: Color = CYAN) -> void:
	var s := Stats.duels(ui.career,p,days)
	if days>0: _period_coverage(ui,parent,days,int(s["since"]))
	var played := int(s["played"])
	metrics(ui,parent,[["AIM ELO",str(s["rating"]),loc(ui,"Текущий рейтинг","Current rating")],[loc(ui,"Пик ELO","Peak Elo"),str(s["peak"]) if s["peak"]!=null else "—"],[loc(ui,"Победы","Win rate"),pct(int(s["wins"]),played)],[loc(ui,"Дуэли","Duels"),str(played)],[loc(ui,"П / Пор.","W / L"),"%d / %d"%[s["wins"],s["losses"]]],[loc(ui,"Кубки","Cup titles"),str(s["titles"]) if s["titles"]!=null else "—"]],tint)
	note(ui,parent,loc(ui,"Матчи и кубки — общая статистика персонажа." if s["own"] else "Победы и поражения — только рейтинговые дуэли. Кубки учитываются отдельно.","Matches and cups are character-wide." if s["own"] else "Wins and losses are ranked duels only. Cup titles are separate."))
	if played==0:
		note(ui,parent,loc(ui,"Пока нет записанных дуэлей. Начальный рейтинг рассчитан движком, а не по сыгранным матчам.","No recorded duels yet. Initial rating is the engine's estimate, not match results."))
	var modes: Array = []
	for mode in s["modes"]:
		var row: Dictionary = s["modes"][mode]
		modes.append([ui._t(str(mode)),str(int(row.get("played",0))),pct(int(row.get("wins",0)),int(row.get("played",0)))])
	if not modes.is_empty():
		table(ui,card(ui,parent,loc(ui,"Режимы · записанные дуэли","Modes · recorded duels"),tint),[loc(ui,"Режим","Mode"),loc(ui,"Дуэли","Duels"),"Win%"],modes)
	var rows := []
	var colors := []
	for entry in s["recent"].slice(0,8):
		var opponent := str(entry.get("name",entry["opponent"]))
		if str(entry["opponent"])=="you": opponent = str(ui.career.get("player_name","You"))
		rows.append([("W" if entry["won"] else "L")+" "+opponent,ui._t(str(entry["mode"])),"%d:%d"%[entry["score"],entry["against"]],"%+d"%int(entry["delta"]) if entry.get("delta")!=null else "—",loc(ui,"День %d","Day %d")%int(entry["day"])])
		colors.append(GREEN if entry["won"] else RED)
	if not rows.is_empty():
		table(ui,card(ui,parent,loc(ui,"Последние дуэли","Recent duels"),tint),[loc(ui,"Соперник","Opponent"),loc(ui,"Режим","Mode"),loc(ui,"Счёт","Score"),"ELO",loc(ui,"Дата","Date")],rows,colors)
	else:
		note(ui,parent,loc(ui,"Подробная история пока не сохранена.","No detailed history retained yet."))
