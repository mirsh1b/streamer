extends Control

# Paint the profile identity once per resize. No shader, timer or game-state writes.
const WHITE := Color("#eef2f6")
const MUTED := Color("#9ba6b4")
const ORANGE := Color("#ff8b45")
const CYAN := Color("#55d8e8")
const GREEN := Color("#78dc9c")
const RED := Color("#f18b91")
const Charts = preload("res://scripts/profile_charts.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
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
	draw_rect(Rect2(10,0,maxf(0,size.x-20),2),Color("#ee7131"))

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
	box.add_theme_stylebox_override("panel",ui._make_style(fill,accent,8))
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,padding)
	body.add_theme_constant_override("separation",6)

static func button(ui,b: Button,primary: bool=false) -> void:
	var ink:=Color("#ff711f") if primary else Color("#313944")
	b.add_theme_stylebox_override("normal",ui._make_style(Color("#b83e0b") if primary else Color("#20262e"),ink,6))
	b.add_theme_stylebox_override("hover",ui._make_style(Color("#de5417") if primary else Color("#303944"),ORANGE,6))
	b.add_theme_stylebox_override("pressed",ui._make_style(Color("#8b320c"),ORANGE,6))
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

static func metric(ui,parent: Control,title: String,value: String,tint: Color=WHITE) -> void:
	var tile:=panel(ui,parent,"",Color("#3c4a55") if tint==CYAN else Color("#303842"))
	var surface := tile.get_parent().get_parent() as PanelContainer
	surface.custom_minimum_size.x=125
	var style := surface.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.border_width_left=3
	style.border_color=Color("#36818b") if tint==CYAN else Color("#43535e")
	surface.add_theme_stylebox_override("panel",style)
	label(ui,tile,title,11,MUTED,true)
	var number:=label(ui,tile,value,25,tint,true)
	number.name="ProfileHudMetricValue"

static func summary(ui,parent: Control,stats: Dictionary) -> void:
	var bar:=panel(ui,parent)
	bar.name="ProfileHudSummary"
	label(ui,bar,words(ui,"PERFORMANCE · LAST %d MATCHES","РЕЗУЛЬТАТИВНОСТЬ · ПОСЛЕДНИЕ %d МАТЧЕЙ")%int(stats["count"]),12,MUTED,true)
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",6)
	flow.add_theme_constant_override("v_separation",6)
	bar.add_child(flow)
	var played:=int(stats["count"])>0
	var rating:=float(stats["rating"])
	metric(ui,flow,"RATING","%.2f"%rating if rating>=0 else "—",CYAN)
	metric(ui,flow,"K/D","%.2f"%float(stats["kd"]) if bool(stats.get("kd_available",false)) else "—")
	metric(ui,flow,"ADR","%.1f"%float(stats["adr"]) if float(stats["adr"])>=0 else "—")
	metric(ui,flow,"HS%","%.0f%%"%float(stats["hs"]) if played and int(stats.get("kills",0))>0 else "—")
	metric(ui,flow,words(ui,"WIN RATE","ПОБЕДЫ"),"%.1f%%"%float(stats["winrate"]) if played else "—",GREEN if played and float(stats["winrate"])>=50.0 else WHITE)
	metric(ui,flow,words(ui,"KILLS / MATCH","УБИЙСТВ / МАТЧ"),"%.1f"%float(stats["avg_kills"]) if played else "—")

static func performance(ui,parent: Control,p: Dictionary) -> void:
	var body:=panel(ui,parent,words(ui,"RATING TREND · LAST 20 MATCHES","ДИНАМИКА РЕЙТИНГА · 20 МАТЧЕЙ"))
	body.name="ProfileHudTrend"
	var history: Array=p.get("history",[])
	var values: Array=[]
	for item in history.slice(maxi(0,history.size()-20)):
		var value: Variant=item.get("rating")
		if (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0: values.append(float(value))
	var chart:=Charts.new()
	chart.configure("TREND",values,PackedStringArray([words(ui,"NO DATA","НЕТ ДАННЫХ"),words(ui,"Recent matches","Последние матчи")]),CYAN)
	chart.custom_minimum_size.y=110
	body.add_child(chart)
	var form:=HFlowContainer.new()
	form.add_theme_constant_override("h_separation",4)
	body.add_child(form)
	label(ui,form,words(ui,"FORM","ФОРМА"),11,MUTED,true)
	for item in history.slice(maxi(0,history.size()-10)):
		var won:=bool(item.get("won",false))
		var tile:=label(ui,form,"W" if won else "L",12,GREEN if won else RED,true)
		tile.custom_minimum_size=Vector2(24,22)
		tile.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tile.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		tile.add_theme_stylebox_override("normal",ui._make_style(Color("#18382b") if won else Color("#382027"),Color("#285440") if won else Color("#64333c"),4))
	var account:=panel(ui,parent,words(ui,"ACCOUNT STATUS","СТАТУС АККАУНТА"))
	var info:=HFlowContainer.new()
	info.add_theme_constant_override("h_separation",14)
	account.add_child(info)
	var count:=label(ui,info,words(ui,"%d career matches","%d матчей за карьеру")%int(p["matches"]),15,WHITE,true)
	count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var banned:=Moderation.banned(ui.career,str(p["id"]))
	label(ui,account,words(ui,"● Matchmaking suspended","● Матчмейкинг заблокирован") if banned else words(ui,"● No active restriction","● Нет активной блокировки"),13,RED if banned else GREEN,true)
	if banned: label(ui,account,words(ui,"Until day %d","До дня %d")%Moderation.ban_until(ui.career,str(p["id"])),12,MUTED)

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
