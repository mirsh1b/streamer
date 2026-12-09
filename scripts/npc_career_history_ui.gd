extends RefCounted
const Chronicle = preload("res://scripts/npc_career_history.gd")
const Graph = preload("res://scripts/npc_career_history_chart.gd")
const INK := Color("#dbe6f2")
const MUTED := Color("#9aa9bb")
const GREEN := Color("#bcf06a")
const RED := Color("#f27479")

static func words(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func line(ui,parent: Control,text: String,tint: Color=INK) -> void:
	var label: Label = ui._label(text,13,tint,false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func build(ui,parent: Control,p: Dictionary) -> void:
	var report := Chronicle.report(ui.career,p)
	var root: VBoxContainer = ui._card(parent,words(ui,"CAREER CHRONICLE","ХРОНИКА КАРЬЕРЫ"),words(ui,"Recorded history only","Только фактически сохранённые данные"),0)
	root.name = "NPCCareerChronicle"
	var summary := HFlowContainer.new()
	root.add_child(summary)
	ui._add_stat_card(summary,words(ui,"EARNED SALARY","ЗАРАБОТАНО"),"$%d" % int(report["wages"]),words(ui,"Recorded club wages","Начисленная зарплата"))
	ui._add_stat_card(summary,words(ui,"PRIZE PAYOUTS","ПРИЗОВЫЕ"),"$%d" % int(report["prizes"]),words(ui,"Recorded payouts","Учтённые выплаты"))
	ui._add_stat_card(summary,"OVR","%.1f" % float(p.get("skill",0.0)),words(ui,"Current","Текущий"))
	ui._add_stat_card(summary,"ELO",str(int(p.get("elo",0))),words(ui,"Current","Текущий"))
	line(ui,root,words(ui,"Tracking since day %d. Earlier missing OVR, wages and teams are not estimated.","Учёт с игрового дня %d. Недостающие старые OVR, зарплаты и команды не выдумываются.") % int(report["since"]),MUTED)
	var points: Array = report["samples"]
	var charts := HFlowContainer.new()
	charts.add_theme_constant_override("h_separation",8)
	root.add_child(charts)
	for column in [1,2]:
		var card: VBoxContainer = ui._card(charts,"ELO" if column==1 else "OVR",words(ui,"Career progression","Динамика за карьеру"),0)
		var graph := Graph.new()
		(card.get_parent().get_parent() as Control).custom_minimum_size.x = 280
		graph.name = "CareerEloGraph" if column==1 else "CareerOvrGraph"
		graph.setup(points,column,str(ui.ui_language))
		card.add_child(graph)
		var known: Array = points.filter(func(row): return float(row[column])>=0.0)
		if known.size()<2:
			line(ui,card,words(ui,"More recorded days are needed for a trend.","Для графика нужно больше сохранённых дней."),MUTED)
		else:
			var divisor := 1.0 if column==1 else 10.0
			var best := -INF
			var worst := INF
			for row in known:
				best=maxf(best,float(row[column])/divisor)
				worst=minf(worst,float(row[column])/divisor)
			var delta := (float(known[-1][column])-float(known[0][column]))/divisor
			line(ui,card,words(ui,"Recorded peak %.1f · low %.1f · change %+.1f","Пик %.1f · минимум %.1f · изменение %+.1f") % [best,worst,delta],GREEN if delta>=0 else RED)
	var trend: VBoxContainer = ui._card(root,words(ui,"RECENT PROGRESSION","ДИНАМИКА ЗА ПОСЛЕДНИЕ 28 ДНЕЙ"),"",0)
	var current: Array = points[-1]
	var previous: Array = []
	for sample in points:
		if int(sample[0])>=int(current[0])-28 and float(sample[2])>=0.0:
			previous=sample
			break
	if not previous.is_empty() and int(previous[0])<int(current[0]):
		var ovr_delta := (float(current[2])-float(previous[2]))/10.0
		var elo_delta := int(current[1])-int(previous[1])
		line(ui,trend,words(ui,"Over %d recorded days: OVR %+.1f · ELO %+d","За %d записанных дней: OVR %+.1f · ELO %+d") % [int(current[0])-int(previous[0]),ovr_delta,elo_delta],GREEN if ovr_delta>=0 else RED)
	else:
		line(ui,trend,words(ui,"Not enough recorded days yet.","Пока недостаточно данных."),MUTED)
	var teams: VBoxContainer = ui._card(root,words(ui,"TEAM HISTORY","ИСТОРИЯ КОМАНД"),"",0)
	var rows: Array = report["teams"]
	for i in range(rows.size()-1,-1,-1):
		var row: Array = rows[i]
		var until := int(rows[i+1][0]) if i+1<rows.size() else int(report["day"])
		var name := str(row[1])
		if name.is_empty(): name=words(ui,"Free agent","Свободный агент")
		line(ui,teams,"%s · %s %d–%d" % [name,words(ui,"days","дни"),int(row[0]),until])
	var phases: Array = report["phases"]
	if not phases.is_empty():
		var timeline: VBoxContainer = ui._card(root,words(ui,"CAREER FORM CYCLES","ПОДЪЁМЫ И СПАДЫ"),"",0)
		for i in range(phases.size()-1,-1,-1):
			var row = phases[i]
			if not row is Array or row.size()!=2: continue
			var end := int(phases[i+1][0]) if i+1<phases.size() else int(report["day"])
			var value := str(row[1])
			var title := words(ui,"Slump","Кризис мотивации") if value=="SETBACK" else (words(ui,"Focused","Подъём") if value=="FOCUSED" else words(ui,"Stable","Стабильный период"))
			line(ui,timeline,"%s · %s %d–%d" % [title,words(ui,"days","дни"),int(row[0]),end],RED if value=="SETBACK" else (GREEN if value=="FOCUSED" else MUTED))
	var matches: VBoxContainer = ui._card(root,words(ui,"CAREER BEST MATCHES","ЛУЧШИЕ МАТЧИ КАРЬЕРЫ"),words(ui,"Top 10 recorded ratings","Топ-10 по рейтингу"),0)
	if report["best"].is_empty(): line(ui,matches,words(ui,"No recorded maps yet.","Пока нет записанных матчей."),MUTED)
	for row in report["best"]:
		var date := words(ui,"Unknown date","Дата неизвестна") if int(row["day"])==-999999 else words(ui,"Day","День")+" "+str(int(row["day"]))
		line(ui,matches,"%s · %s %s %s · %d/%d/%d · %.2f" % [date,str(row["source"]),str(row["map"]),str(row["score"]),int(row["kills"]),int(row["deaths"]),int(row["assists"]),float(row["rating"])],GREEN)
