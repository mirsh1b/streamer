extends Control

# Paint the profile identity once per resize. No shader, timer or game-state writes.
const WHITE := Color("#eef2f6")
const MUTED := Color("#a8b4c3")
const ORANGE := Color("#ff8b45")
const CYAN := Color("#55d8e8")
const GREEN := Color("#78dc9c")
const RED := Color("#f18b91")
const Finish = preload("res://scripts/faceit_profile_finish.gd")
const SurfacePolish = preload("res://scripts/ui_surface_polish.gd")
const Insights = preload("res://scripts/faceit_profile_insights.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const BanCalendar = preload("res://scripts/career_calendar.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Layout = preload("res://scripts/interface_ui.gd")
var crest: Texture2D

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if size.x<1.0 or size.y<1.0: return
	# Low-contrast diagonal texture and warm edge lighting, behind real controls.
	for i in range(32):
		var f:=float(i)/32.0
		draw_rect(Rect2(size.x*f,0,size.x/32.0+1,size.y),Color(0.35,0.12,0.035,0.14*f*f))
	# Fine etched grid at the right edge, kept behind the real header labels.
	if size.x>=700:
		for i in range(12):
			var x:=size.x-28.0*float(i)
			draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.65,0.44,0.30,0.035),1.0)
		for y in range(24,int(size.y),24):
			draw_line(Vector2(size.x*0.68,y),Vector2(size.x,y),Color(0.65,0.44,0.30,0.035),1.0)
	for i in range(5):
		var x:=size.x*(0.43+0.15*float(i))
		var slant:=size.y*0.72
		draw_colored_polygon(PackedVector2Array([Vector2(x,0),Vector2(x+42,0),Vector2(x+42-slant,size.y),Vector2(x-slant,size.y)]),Color(0.86,0.32,0.10,0.035+0.009*i))
		draw_line(Vector2(x,0),Vector2(x-slant,size.y),Color(0.95,0.36,0.12,0.13),1.0,true)
	if crest!=null and size.x>=700.0:
		var extent:=minf(size.y*0.88,166.0)
		var center:=Vector2(size.x*0.76,size.y*0.5)
		for i in range(3):
			draw_arc(center,extent*0.52+float(i)*9.0,0,TAU,64,Color(1.0,0.43,0.15,0.07),1.0,true)
		draw_texture_rect(crest,Rect2(center-Vector2.ONE*extent*0.5,Vector2.ONE*extent),false,Color(1,1,1,0.23))
	# A short bright leading edge, not a fully illuminated outline.
	draw_rect(Rect2(10,0,maxf(0,size.x-20),1),Color("#703a23"))
	draw_rect(Rect2(10,0,minf(maxf(0,size.x-20),124.0),2),ORANGE)

static func words(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func label(ui,parent: Control,value: String,px: int=13,color: Color=WHITE,strong: bool=false) -> Label:
	var l: Label=ui._label("",px,color,strong)
	l.text=value
	l.autowrap_mode=TextServer.AUTOWRAP_OFF
	parent.add_child(l)
	return l

static func shell(ui,body: VBoxContainer,accent: Color=Color("#343b45"),fill: Color=Color("#15191f"),padding: int=10) -> void:
	var margin:=body.get_parent() as MarginContainer
	var box:=margin.get_parent() as PanelContainer
	var surface: StyleBoxFlat=ui._make_style(fill,accent,9)
	box.add_theme_stylebox_override("panel",SurfacePolish.card(surface,accent))
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,padding)
	body.add_theme_constant_override("separation",6)

static func button(ui,b: Button,primary: bool=false) -> void:
	var ink:=Color("#ff711f") if primary else Color("#39434e")
	b.add_theme_stylebox_override("normal",ui._make_style(Color("#b83e0b") if primary else Color("#202731"),ink,6))
	b.add_theme_stylebox_override("hover",ui._make_style(Color("#de5417") if primary else Color("#303944"),ORANGE,6))
	b.add_theme_stylebox_override("pressed",ui._make_style(Color("#8b320c"),ORANGE,6))
	var focus:=Finish.style(Color.TRANSPARENT,Color("#ffb27b"),6)
	focus.set_border_width_all(2)
	focus.draw_center=false
	b.add_theme_stylebox_override("focus",focus)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_color_override("font_color",WHITE)
	b.add_theme_color_override("font_hover_color",WHITE)
	b.add_theme_color_override("font_pressed_color",WHITE)
	b.custom_minimum_size.y=maxf(30.0,b.custom_minimum_size.y)
	Layout.fit_flow_button(b)

static func panel(ui,parent: Control,title: String="",accent: Color=Color("#343b45")) -> VBoxContainer:
	var box:=PanelContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var margin:=MarginContainer.new()
	box.add_child(margin)
	var body:=VBoxContainer.new()
	margin.add_child(body)
	shell(ui,body,accent)
	if not title.is_empty(): label(ui,body,title,12,MUTED,true)
	return body

static func metric(ui,parent: Control,title: String,value: String,tint: Color=WHITE,percentage: float=-1.0) -> void:
	var tile:=panel(ui,parent,"",Color("#3c4a55") if tint==CYAN else Color("#303842"))
	shell(ui,tile,Color("#3c4a55") if tint==CYAN else Color("#303842"),Color("#15191f"),8)
	tile.add_theme_constant_override("separation",4)
	var surface := tile.get_parent().get_parent() as PanelContainer
	surface.custom_minimum_size=Vector2(125,70)
	var style := surface.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_width_left=3
	style.border_color=Color("#39434e").lerp(tint,0.38)
	style.bg_color=Color("#1b222a").lerp(tint,0.055)
	surface.add_theme_stylebox_override("panel",SurfacePolish.metric(style,tint if tint!=WHITE else CYAN))
	label(ui,tile,title,11,MUTED,true)
	var number:=label(ui,tile,value,28,tint,true)
	number.name="ProfileHudMetricValue"
	Finish.percent_meter(tile,percentage,tint if tint!=WHITE else CYAN)

static func summary(ui,parent: Control,stats: Dictionary) -> void:
	var bar:=panel(ui,parent)
	bar.name="ProfileHudSummary"
	var section:=HBoxContainer.new()
	bar.add_child(section)
	label(ui,section,words(ui,"PERFORMANCE","РЕЗУЛЬТАТИВНОСТЬ"),13,WHITE,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label(ui,section,words(ui,"LAST %d MATCHES","ПОСЛЕДНИЕ %d МАТЧЕЙ")%int(stats["count"]),11,MUTED)
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",6)
	flow.add_theme_constant_override("v_separation",6)
	bar.add_child(flow)
	var played:=int(stats["count"])>0
	var rating:=float(stats["rating"])
	metric(ui,flow,"RATING","%.2f"%rating if rating>=0 else "—",CYAN)
	metric(ui,flow,"K/D","%.2f"%float(stats["kd"]) if bool(stats.get("kd_available",false)) else "—")
	metric(ui,flow,"ADR","%.1f"%float(stats["adr"]) if float(stats["adr"])>=0 else "—")
	metric(ui,flow,"HS%","%.0f%%"%float(stats["hs"]) if played and int(stats.get("kills",0))>0 else "—",WHITE,float(stats["hs"]) if played and int(stats.get("kills",0))>0 else -1.0)
	metric(ui,flow,words(ui,"WIN RATE","ПОБЕДЫ"),"%.1f%%"%float(stats["winrate"]) if played else "—",GREEN if played and float(stats["winrate"])>=50.0 else WHITE,float(stats["winrate"]) if played else -1.0)
	metric(ui,flow,words(ui,"KILLS / MATCH","УБИЙСТВ / МАТЧ"),"%.1f"%float(stats["avg_kills"]) if played else "—")

static func performance(ui,parent: Control,p: Dictionary) -> void:
	var body:=panel(ui,parent)
	var heading:=HBoxContainer.new()
	body.add_child(heading)
	label(ui,heading,words(ui,"RATING TREND","ДИНАМИКА РЕЙТИНГА"),13,WHITE,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label(ui,heading,words(ui,"LAST 20 MATCHES","20 МАТЧЕЙ"),11,MUTED)
	body.name="ProfileHudTrend"
	var history:=Insights.sample_history(p)
	var values: Array=[]
	for item in history:
		var value:=Insights.rating_of(item)
		if value>=0.0: values.append(value)
	var chart:=Insights.new()
	chart.name="ProfileHudRatingChart"
	# Capture the exact archived row for each chart point, even when another
	# match is added while the profile is open. Never resolve by rating alone.
	var match_details=load("res://scripts/profile_match_details_ui.gd")
	var entries: Array=[]
	var offset:=maxi(0,p.get("history",[]).size()-history.size())
	for i in range(history.size()):
		entries.append(match_details.history_entry(ui,p,offset+i))
	chart.configure(p,ui.ui_language=="ru",func(index: int):
		if index>=0 and index<entries.size() and not entries[index].is_empty():
			match_details.open(ui,p,entries[index]))
	body.add_child(chart)
	if not history.is_empty():
		var hint:=label(ui,body,words(ui,"Click a match point · green: win, red: loss","Нажмите на точку матча · зелёная: победа, красная: поражение"),11,MUTED)
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not values.is_empty():
		var insight:=HFlowContainer.new()
		insight.add_theme_constant_override("h_separation",12)
		body.add_child(insight)
		label(ui,insight,words(ui,"Best %.2f","Лучший %.2f")%float(values.max()),12,CYAN,true)
		var last:=Insights.rating_of(history.back())
		label(ui,insight,words(ui,"Latest ","Последний ")+("%.2f"%last if last>=0.0 else "—"),12,MUTED)
	var form:=HFlowContainer.new()
	form.add_theme_constant_override("h_separation",4)
	body.add_child(form)
	label(ui,form,words(ui,"FORM","ФОРМА"),11,MUTED,true)
	for item in history.slice(maxi(0,history.size()-10)):
		if not item is Dictionary or not item.get("won") is bool:
			label(ui,form,"—",12,MUTED)
			continue
		var won:=bool(item["won"])
		var tile:=label(ui,form,"W" if won else "L",12,GREEN if won else RED,true)
		Finish.result_badge(tile,won)
	var map_panel:=panel(ui,parent,words(ui,"MAP POOL · LAST 20 MATCHES","КАРТЫ · ПОСЛЕДНИЕ 20 МАТЧЕЙ"))
	map_panel.name="ProfileHudMapPool"
	Insights.map_cards(map_panel,p,ui.ui_language=="ru")
	account_status(ui,parent,p)

# Restriction card is a real responsive Godot layout, not a screenshot.
static func account_status(ui,parent: Control,p: Dictionary) -> void:
	var sanction := Moderation.ban_details(ui.career,str(p["id"]))
	var active := not sanction.is_empty()
	var account := panel(ui,parent)
	account.name="ProfileHudAccountStatus"
	shell(ui,account,Color("#63323e") if active else Color("#29463d"),Color("#21191f") if active else Color("#14221f"),14)
	account.add_theme_constant_override("separation",10)
	var surface := account.get_parent().get_parent() as PanelContainer
	var skin := surface.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	skin.border_width_left=4
	skin.border_color=Color("#b45465") if active else Color("#47836a")
	surface.add_theme_stylebox_override("panel",skin)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation",10)
	account.add_child(top)
	var symbol := label(ui,top,"!" if active else "✓",24,RED if active else GREEN,true)
	symbol.custom_minimum_size=Vector2(42,42)
	symbol.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	symbol.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	symbol.add_theme_stylebox_override("normal",Finish.style(Color("#492630") if active else Color("#224537"),Color("#824252") if active else Color("#42785d"),8))
	var heading := VBoxContainer.new()
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(heading)
	label(ui,heading,words(ui,"FACEIT  /  ACCOUNT SECURITY","FACEIT  /  БЕЗОПАСНОСТЬ АККАУНТА"),11,MUTED,true)
	var headline := label(ui,heading,words(ui,"Matchmaking suspended","Матчмейкинг заблокирован") if active else words(ui,"Account in good standing","Нет активных ограничений"),18,RED if active else GREEN,true)
	headline.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not active: return
	var expiry := int(sanction["until"])
	var today := int(ui.career["day"])
	var remaining := maxi(0,expiry-today)
	var started := int(sanction.get("started",0))
	var reason := str(sanction.get("reason",""))
	var reasons := {"CHEATING":words(ui,"Cheating","Использование читов"),"SMURFING":words(ui,"Smurfing","Смурфинг"),"ACCOUNT BUYING":words(ui,"Account buying","Покупка аккаунта"),"TOXICITY":words(ui,"Toxicity","Токсичное поведение"),"GRIEFING":words(ui,"Griefing","Саботаж матча")}
	var reason_box := panel(ui,account)
	shell(ui,reason_box,Color("#51343f"),Color("#2b2028"),9)
	label(ui,reason_box,words(ui,"REASON FOR RESTRICTION","ПРИЧИНА БЛОКИРОВКИ"),10,MUTED,true)
	var reason_label := label(ui,reason_box,str(reasons.get(reason,words(ui,"Unavailable in history","Нет данных в истории"))),16,WHITE,true)
	reason_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var grid := HFlowContainer.new()
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	account.add_child(grid)
	var date_tile := panel(ui,grid)
	shell(ui,date_tile,Color("#51343f"),Color("#18171e"),10)
	date_tile.get_parent().get_parent().custom_minimum_size.x=190
	label(ui,date_tile,words(ui,"ACCESS RESTORED","РАЗБЛОКИРОВКА"),10,MUTED,true)
	label(ui,date_tile,BanCalendar.date_text(expiry),25,WHITE,true).name="ProfileBanExpiry"
	label(ui,date_tile,"00:00  ·  "+words(ui,"Game time","Игровое время"),11,MUTED)
	var remaining_tile := panel(ui,grid)
	shell(ui,remaining_tile,Color("#51343f"),Color("#18171e"),10)
	remaining_tile.get_parent().get_parent().custom_minimum_size.x=140
	label(ui,remaining_tile,words(ui,"TIME REMAINING","ОСТАЛОСЬ ДНЕЙ"),10,MUTED,true)
	label(ui,remaining_tile,str(remaining),28,RED,true).name="ProfileBanRemaining"
	label(ui,remaining_tile,words(ui,"Calendar days","Календарные дни"),11,MUTED)
	if started>0 and expiry>started and today>=started:
		var total := expiry-started
		var elapsed := clampi(today-started,0,total)
		var progress := HFlowContainer.new()
		account.add_child(progress)
		label(ui,progress,words(ui,"SUSPENSION PROGRESS","СРОК НАКАЗАНИЯ"),10,MUTED,true)
		var progress_text := label(ui,progress,"%d / %d"%[elapsed,total],12,WHITE,true)
		progress_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		progress_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var meter := Finish.meter(account,float(elapsed)/float(total),RED)
		meter.custom_minimum_size.y=8
		meter.name="ProfileBanProgress"
		var dates := HFlowContainer.new()
		account.add_child(dates)
		label(ui,dates,words(ui,"Started: ","Начало: ")+BanCalendar.date_text(started),11,MUTED)
		var end_label := label(ui,dates,words(ui,"Ends: ","Конец: ")+BanCalendar.date_text(expiry),11,MUTED)
		end_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		end_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var foot := label(ui,account,words(ui,"Ranked matchmaking is unavailable until the restriction expires.","Рейтинговые матчи недоступны до окончания блокировки."),12,MUTED)
	foot.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

static func tabs(ui,t: TabContainer) -> void:
	for spec in [["tab_selected",Color("#30231d"),ORANGE],["tab_hovered",Color("#252c35"),Color("#685443")],["tab_unselected",Color("#1b2027"),Color("#343b45")]]:
		var style: StyleBoxFlat=ui._make_style(spec[1],spec[2],5)
		style.content_margin_left=12
		style.content_margin_right=12
		style.content_margin_top=7
		style.content_margin_bottom=7
		t.add_theme_stylebox_override(spec[0],style)
	t.add_theme_color_override("font_selected_color",WHITE)
	t.add_theme_color_override("font_unselected_color",MUTED)
	t.add_theme_constant_override("h_separation",4)
