extends RefCounted
const HUD = preload("res://scripts/faceit_profile_hud.gd")
const Finish = preload("res://scripts/faceit_profile_finish.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Chronicle = preload("res://scripts/npc_career_history.gd")
const Graph = preload("res://scripts/npc_career_history_chart.gd")
const AwardsUI = preload("res://scripts/awards_ui.gd")
const SeasonUI = preload("res://scripts/faceit_season_ui.gd")
const INK := Color("#dbe6f2")
const MUTED := Color("#9aa9bb")
const GREEN := Color("#bcf06a")
const RED := Color("#f27479")
const PAGE_SIZE := 6

static func words(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func line(ui,parent: Control,text: String,tint: Color=INK, font_size: int=13, strong: bool=false) -> Label:
	var label: Label = ui._label(text,font_size,tint,strong)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

static func _metric(ui, parent: Control, heading: String, value: String, hint: String="") -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 100
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",1)
	parent.add_child(box)
	line(ui,box,heading,MUTED,11)
	var label := line(ui,box,value,INK,20,true)
	label.tooltip_text=hint
	label.mouse_filter=Control.MOUSE_FILTER_PASS

static func build(ui,parent: Control,p: Dictionary) -> Dictionary:
	var report := Chronicle.report(ui.career,p)
	var root := HUD.panel(ui,parent,words(ui,"CAREER CHRONICLE / PLAYER DOSSIER","ХРОНИКА КАРЬЕРЫ / ДОСЬЕ ИГРОКА"),Color("#a34c25"))
	root.name = "NPCCareerChronicle"
	root.add_theme_constant_override("separation",6)
	var summary := HFlowContainer.new()
	summary.add_theme_constant_override("h_separation",12)
	summary.add_theme_constant_override("v_separation",4)
	root.add_child(summary)
	var peak:=int(p.get("elo",0))
	for sample in report["samples"]: peak=maxi(peak,int(sample[1]))
	HUD.metric(ui,summary,words(ui,"RECORDED PEAK ELO","ПИК ELO В АРХИВЕ"),str(peak),HUD.ORANGE)
	HUD.metric(ui,summary,words(ui,"CAREER MATCHES","МАТЧИ ЗА КАРЬЕРУ"),str(int(p.get("matches",0))))
	HUD.metric(ui,summary,words(ui,"RECORDED WAGES","УЧТЁННАЯ ЗАРПЛАТА"),"$%d"%int(report["wages"]),HUD.GREEN)
	HUD.metric(ui,summary,words(ui,"RECORDED PRIZES","УЧТЁННЫЕ ПРИЗОВЫЕ"),"$%d"%int(report["prizes"]),HUD.CYAN)
	var note := line(ui,root,words(ui,"Tracking since day %d · earlier unknown values omitted","Учёт с дня %d · неизвестные старые данные не включены") % int(report["since"]),MUTED,11)
	note.tooltip_text=words(ui,"Earlier missing OVR, wages and teams are not estimated.","Недостающие старые OVR, зарплаты и команды не выдумываются.")
	note.mouse_filter=Control.MOUSE_FILTER_PASS
	root.add_child(HSeparator.new())
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation",4)
	tabs.add_theme_constant_override("v_separation",4)
	root.add_child(tabs)
	var body := VBoxContainer.new()
	body.name="ChronicleBody"
	body.add_theme_constant_override("separation",5)
	root.add_child(body)
	var options := {"OVERVIEW":words(ui,"Progress","Динамика"),"TEAMS":words(ui,"Teams","Команды"),"MATCHES":words(ui,"Best matches","Лучшие матчи"),"PHASES":words(ui,"Form cycles","Подъёмы и спады"),"HONORS":words(ui,"Honors","Награды")}
	var id := str(p["id"])
	for key in options:
		var section := str(key)
		var button: Button = ui._button(str(options[key]),_render.bind(ui,body,report,id,section,0),false)
		button.name="ChronicleTab"+section
		button.toggle_mode=true
		button.custom_minimum_size.y=28
		HUD.button(ui,button,section=="OVERVIEW")
		tabs.add_child(button)
	_render(ui,body,report,id,"OVERVIEW",0)
	return report

static func highlights(ui,parent: Control,report: Dictionary) -> void:
	var card:=HUD.panel(ui,parent,words(ui,"ARCHIVE / BEST MATCH","АРХИВ / ЛУЧШИЙ МАТЧ"),Color("#465c65"))
	card.name="CareerBestMatchHud"
	var best: Array=report.get("best",[])
	if best.is_empty():
		line(ui,card,words(ui,"No rated match recorded yet.","Пока нет записанных матчей с рейтингом."),MUTED,12)
		return
	var entry: Dictionary=best[0]
	var identity:=HBoxContainer.new()
	card.add_child(identity)
	var map_name:=str(entry.get("map",""))
	if map_name in Art.MAPS: identity.add_child(Art.view(Art.map_art(map_name),Vector2(66,42)))
	var title:=VBoxContainer.new()
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	identity.add_child(title)
	line(ui,title,map_name if not map_name.is_empty() else words(ui,"Match","Матч"),INK,16,true)
	line(ui,title,str(entry.get("source",""))+" · "+str(entry.get("score","")),MUTED,12)
	var metrics:=HFlowContainer.new()
	metrics.add_theme_constant_override("h_separation",10)
	card.add_child(metrics)
	_metric(ui,metrics,"RATING","%.2f"%float(entry["rating"]))
	_metric(ui,metrics,"K/D/A","%d/%d/%d"%[int(entry["kills"]),int(entry["deaths"]),int(entry["assists"])])
	if int(entry.get("day",-999999))!=-999999:
		line(ui,card,words(ui,"Recorded day %d","Запись: день %d")%int(entry["day"]),MUTED,11)

static func _render(ui,body: VBoxContainer,report: Dictionary,id: String,section: String,page: int) -> void:
	var tabs: Node=body.get_parent().get_child(body.get_index()-1)
	for tab in tabs.get_children():
		if tab is Button:
			var active: bool=tab.name=="ChronicleTab"+section
			tab.set_pressed_no_signal(active)
			HUD.button(ui,tab,active)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	body.set_meta("section",section)
	body.set_meta("page",page)
	match section:
		"OVERVIEW": _overview(ui,body,report)
		"TEAMS": _list(ui,body,report,id,section,page,report["teams"].duplicate())
		"MATCHES": _list(ui,body,report,id,section,page,report["best"].duplicate())
		"PHASES": _list(ui,body,report,id,section,page,report["phases"].duplicate())
		"HONORS":
			AwardsUI.profile(ui,body,id)
			SeasonUI.profile(ui,body,id)

static func _overview(ui,body: Control,report: Dictionary) -> void:
	var points: Array = report["samples"]
	var charts := HFlowContainer.new()
	charts.add_theme_constant_override("h_separation",12)
	charts.add_theme_constant_override("v_separation",6)
	body.add_child(charts)
	for column in [1,2]:
		var chart_box := HUD.panel(ui,charts)
		(chart_box.get_parent().get_parent() as Control).custom_minimum_size.x=238
		line(ui,chart_box,"ELO" if column==1 else "OVR",INK,14,true)
		var graph := Graph.new()
		graph.name="CareerEloGraph" if column==1 else "CareerOvrGraph"
		graph.setup(points,column,str(ui.ui_language))
		chart_box.add_child(graph)
		var known: Array=points.filter(func(row): return float(row[column])>=0.0)
		if known.size()<2:
			line(ui,chart_box,words(ui,"Not enough recorded days","Мало сохранённых дней"),MUTED,11)
		else:
			var divisor := 1.0 if column==1 else 10.0
			var best := -INF
			var worst := INF
			for row in known:
				best=maxf(best,float(row[column])/divisor)
				worst=minf(worst,float(row[column])/divisor)
			var delta := (float(known[-1][column])-float(known[0][column]))/divisor
			line(ui,chart_box,words(ui,"Peak %.1f · low %.1f · %+.1f","Пик %.1f · мин. %.1f · %+.1f") % [best,worst,delta],GREEN if delta>=0 else RED,11)
	var current: Array=points[-1]
	var previous: Array=[]
	for sample in points:
		if int(sample[0])>=int(current[0])-28 and float(sample[2])>=0.0:
			previous=sample
			break
	if not previous.is_empty() and int(previous[0])<int(current[0]):
		var ovr_delta := (float(current[2])-float(previous[2]))/10.0
		var elo_delta := int(current[1])-int(previous[1])
		line(ui,body,words(ui,"Last %d recorded days: OVR %+.1f · ELO %+d","За %d записанных дней: OVR %+.1f · ELO %+d") % [int(current[0])-int(previous[0]),ovr_delta,elo_delta],GREEN if ovr_delta>=0 else RED,12)
	else:
		line(ui,body,words(ui,"Recent trend: not enough recorded days.","Динамика за 28 дней: пока мало данных."),MUTED,12)

static func _list(ui,body: VBoxContainer,report: Dictionary,id: String,section: String,page: int,rows: Array) -> void:
	if rows.is_empty():
		line(ui,body,words(ui,"No recorded entries yet.","Пока нет записей."),MUTED)
		return
	if section!="MATCHES": rows.reverse()
	var pages := maxi(1,ceili(float(rows.size())/PAGE_SIZE))
	page=clampi(page,0,pages-1)
	var start := page*PAGE_SIZE
	var finish := mini(rows.size(),start+PAGE_SIZE)
	for i in range(start,finish):
		var row = rows[i]
		var entry := HUD.panel(ui,body)
		var item: Label
		if section=="MATCHES":
			if not row is Dictionary: continue
			var date := words(ui,"Unknown date","Дата неизвестна") if int(row["day"])==-999999 else words(ui,"Day","День")+" "+str(int(row["day"]))
			item=line(ui,entry,"%02d  ·  %s  ·  %s %s %s  ·  %d/%d/%d  ·  %.2f" % [i+1,date,str(row["source"]),str(row["map"]),str(row["score"]),int(row["kills"]),int(row["deaths"]),int(row["assists"]),float(row["rating"])],INK)
		else:
			if not row is Array or row.size()!=2: continue
			var until := int(rows[i-1][0]) if i>0 else int(report["day"])
			var value := str(row[1])
			var title := value
			var color := INK
			if section=="TEAMS":
				if value.is_empty(): title=words(ui,"Free agent","Свободный агент")
			else:
				title=words(ui,"Slump","Кризис мотивации") if value=="SETBACK" else (words(ui,"Focused","Подъём") if value=="FOCUSED" else words(ui,"Stable","Стабильный период"))
				color=RED if value=="SETBACK" else (GREEN if value=="FOCUSED" else MUTED)
			var timeline:=HBoxContainer.new()
			entry.add_child(timeline)
			if section=="TEAMS" and not value.is_empty() and not value.begins_with("MIX:"):
				timeline.add_child(Art.view(Art.logo(value),Vector2(34,34)))
			var content:=VBoxContainer.new()
			content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			timeline.add_child(content)
			item=line(ui,content,title,color,15,true)
			line(ui,content,"%s %d–%d"%[words(ui,"Days","Дни"),int(row[0]),until],MUTED,11)
		item.name="ChronicleRecord"+str(i)
		item.custom_minimum_size.y=22
	if pages>1:
		var pager:=HBoxContainer.new()
		body.add_child(pager)
		var prev: Button=ui._button("‹",_render.bind(ui,body,report,id,section,page-1),false)
		prev.name="ChroniclePrev"
		prev.disabled=page==0
		pager.add_child(prev)
		line(ui,pager,"%d / %d · %d %s" % [page+1,pages,rows.size(),words(ui,"entries","записей")],MUTED,12)
		var next: Button=ui._button("›",_render.bind(ui,body,report,id,section,page+1),false)
		next.name="ChronicleNext"
		next.disabled=page>=pages-1
		pager.add_child(next)

static func details(ui,parent: Control) -> VBoxContainer:
	var content:=VBoxContainer.new()
	content.name="ChronicleProfileDetails"
	content.add_theme_constant_override("separation",6)
	var toggle: Button=ui._button(words(ui,"Show profile details","Подробности профиля")+"  ▾",func(): pass,false)
	toggle.name="ChronicleDetailsToggle"
	toggle.toggle_mode=true
	toggle.toggled.connect(func(open: bool):
		content.visible=open
		toggle.text=words(ui,"Hide profile details","Скрыть подробности профиля")+"  ▴" if open else words(ui,"Show profile details","Подробности профиля")+"  ▾"
	)
	parent.add_child(toggle)
	parent.add_child(content)
	content.hide()
	return content
