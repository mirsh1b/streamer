extends VBoxContainer

# AIM HUB skill analytics. Read-only historical snapshots, real forecast inputs.
const Hub=preload("res://scripts/aim_hub_ui.gd")
const Attr=preload("res://scripts/player_attributes.gd")
const Cal=preload("res://scripts/career_calendar.gd")
const UI=preload("res://scripts/interface_ui.gd")
const Visual=preload("res://scripts/ui_visuals.gd")
const HOT=Color("#ff922f")
const VIOLET=Color("#b39aff")
const DIM=Color("#a3aec2")
const INK=Color("#f0f1f3")
const GREEN=Color("#62d65d")
var dev: Dictionary
var today: int
var period:=7
var metric: String="ovr"
var chart_body: VBoxContainer
var sheet_body: VBoxContainer
var period_buttons: Dictionary={}
var historical: Dictionary={}
var recommend: Callable
var drill_rows: Array=[]
var blocked_reason: String=""
signal view_changed(days: int, key: String)

class Trend extends Control:
	var points: Array=[]
	var start_day: int
	var end_day: int
	func _draw() -> void:
		var f:=get_theme_default_font()
		var plot:=Rect2(44,12,maxf(40,size.x-59),maxf(40,size.y-41))
		if points.is_empty():
			draw_string(f,Vector2(12,40),"Нет сохранённых значений за период",HORIZONTAL_ALIGNMENT_LEFT,-1,13,DIM)
			return
		var low: float=points[0].y
		var high: float=low
		for p in points:
			low=minf(low,p.y)
			high=maxf(high,p.y)
		var step:=maxf(0.1,ceilf((high-low)/3.0*10.0)/10.0)
		low=floorf(low/step)*step
		high=maxf(low+step*4,ceilf(high/step)*step)
		for i in range(5):
			var y:=plot.position.y+plot.size.y*float(i)/4.0
			draw_line(Vector2(plot.position.x,y),Vector2(plot.end.x,y),Color("#45394b"),1.0)
			draw_string(f,Vector2(0,y+4),"%.1f"%lerpf(high,low,float(i)/4.0),HORIZONTAL_ALIGNMENT_LEFT,-1,11,DIM)
		var line:=PackedVector2Array()
		var prev_day: int=-999
		for p in points:
			var pos:=Vector2(plot.position.x+plot.size.x*float(p.x-start_day)/maxf(1,end_day-start_day),plot.position.y+plot.size.y*(high-p.y)/maxf(0.001,high-low))
			if not line.is_empty() and int(p.x)==prev_day+1:
				var prev:=line[line.size()-1]
				draw_colored_polygon(PackedVector2Array([prev,pos,Vector2(pos.x,plot.end.y),Vector2(prev.x,plot.end.y)]),Color(0.70,0.60,1.0,0.12))
				draw_line(prev,pos,VIOLET,2.4,true)
			line.append(pos)
			prev_day=int(p.x)
		for pos in line: draw_circle(pos,3.2,VIOLET,true,-1,true)
		if not line.is_empty(): draw_circle(line[-1],5.0,HOT,true,-1,true)
		for i in range(3):
			var d:=roundi(lerpf(start_day,end_day,float(i)/2.0))
			var x:=plot.position.x+plot.size.x*float(i)/2.0
			var label:=Cal.date_text(d).left(5) if d>=1 else "—"
			draw_string(f,Vector2(x-16,plot.end.y+19),label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,DIM)

func text(p: Control,s: String,n: int=13,tint: Color=INK,strong: bool=false,wrap: bool=false) -> Label:
	var l: Label=Hub.strong_label(s,n,tint,wrap) if strong else Hub.label(s,n,tint,wrap)
	l.add_theme_font_size_override("font_size",n)
	if not wrap: l.clip_text=false; l.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	p.add_child(l)
	return l

func clear(p: Control) -> void:
	for child in p.get_children(): p.remove_child(child);child.queue_free()

func value(key: String) -> float:
	return float(dev["ovr"]) if key=="ovr" else float(dev["attributes"][key])

func name_for(key: String) -> String:
	return "Общий OVR" if key=="ovr" else UI.translate(str(Attr.LABELS[key]))

func past_value(key: String,day: int) -> Variant:
	var h: Dictionary=historical.get(day,{})
	if h.is_empty(): return null
	return float(h["ovr"]) if key=="ovr" else float(h["attributes"][key])

func delta(key: String) -> String:
	var past: Variant=past_value(key,today-period)
	return "—" if past==null else "%+.2f"%(value(key)-float(past))

func delta_color(key: String) -> Color:
	var old: Variant=past_value(key,today-period)
	if old==null: return DIM
	var difference:=value(key)-float(old)
	return GREEN if difference>0.0001 else (Hub.RED if difference< -0.0001 else DIM)

func configure(development: Dictionary,day: int,drills: Array,reason: String,callback: Callable,days: int=7,key: String="ovr") -> void:
	theme=Hub.platform_theme()
	add_theme_constant_override("separation",7)
	today=maxi(1,day)
	dev=Attr.history_snapshot(development,today)
	if dev.is_empty():
		text(self,"Характеристики пока недоступны.",14,DIM,false,true)
		return
	# Copy only 90 daily summaries. Never keep the mutable career or full ledger.
	for d in range(maxi(1,today-90),today):
		var h:=Attr.history_at(development,d)
		if not h.is_empty(): historical[d]={"ovr":h["ovr"],"attributes":h["attributes"]}
	period=days if days in [7,30,90] else 7
	metric=key if key=="ovr" or key in Attr.MECHANICS+Attr.MENTAL else "ovr"
	drill_rows=drills
	blocked_reason=reason
	recommend=callback
	_build()

func _build() -> void:
	var title:=Hub.row(self,10)
	text(title,"Аналитика развития",27,INK,true,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text(title,"ЛИЧНОЕ ДОСЬЕ  /  "+Cal.date_text(today),12,DIM,true)
	var overview:=Hub.panel(self,"",Hub.LINE,Color("#211d28"),9)
	var stat:=HFlowContainer.new()
	stat.add_theme_constant_override("h_separation",14)
	stat.add_theme_constant_override("v_separation",5)
	overview.add_child(stat)
	for entry in [["ОБЩИЙ OVR","%.1f"%value("ovr"),HOT],["ПОТЕНЦИАЛ","%.0f"%float(dev["potential"]),VIOLET],["СТАБИЛЬНОСТЬ","%.0f"%float(dev["consistency"]),INK],["ТРЕНИРОВОК","%d"%int(dev["training_sessions"]),INK]]:
		var block:=Hub.column(stat,2)
		block.custom_minimum_size.x=125
		text(block,entry[0],11,DIM,true)
		text(block,entry[1],25,entry[2],true)
	var upper:=HFlowContainer.new()
	upper.add_theme_constant_override("h_separation",12)
	upper.add_theme_constant_override("v_separation",8)
	add_child(upper)
	var chart:=Hub.panel(upper,"",Hub.LINE,Color("#241f2b"),11)
	chart.get_parent().custom_minimum_size.x=510
	chart.get_parent().size_flags_stretch_ratio=1.6
	var chart_header:=Hub.row(chart,6)
	text(chart_header,"ДИНАМИКА",13,VIOLET,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for p in [7,30,90]:
		var button:=Hub.action(chart_header,"%d дн."%p,_period.bind(p),false,p==period,29)
		button.custom_minimum_size.x=69
		button.size_flags_horizontal=Control.SIZE_SHRINK_END
		period_buttons[p]=button
	chart_body=Hub.column(chart,5)
	var rec:=Hub.panel(upper,"",Color("#74503b"),Color("#271f28"),11)
	rec.get_parent().custom_minimum_size.x=310
	rec.get_parent().size_flags_stretch_ratio=1.0
	_build_recommendation(rec)
	var heading:=Hub.row(self,8)
	text(heading,"Карта навыков",23,INK,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text(heading,"НАЖМИ НА НАВЫК ДЛЯ ГРАФИКА",11,DIM,true,true)
	sheet_body=Hub.column(self,0)
	_update()

func _build_recommendation(rec: Control) -> void:
	text(rec,"РЕКОМЕНДАЦИЯ  /  ТОЧКА РОСТА",11,HOT,true)
	var weakest: String=Attr.MECHANICS[0]
	for k in Attr.MECHANICS+Attr.MENTAL:
		if value(k)<value(weakest): weakest=k
	text(rec,name_for(weakest)+"  ·  %.1f"%value(weakest),26,INK,true,true)
	text(rec,"Самый низкий из 10 текущих навыков",13,DIM,false,true)
	var selected: Dictionary={}
	var best: float=0.0
	# Reuse the six forecasts already produced for the session catalogue.
	for drill in drill_rows:
		var kind:=str(drill.get("kind",""))
		if not bool(drill.get("available",false)) or weakest not in Attr.FOCUS.get(kind,[]): continue
		var gain:=float(drill.get("attribute_gains",{}).get(weakest,0.0))
		if gain>best:
			best=gain
			selected=drill
	if selected.is_empty():
		text(rec,"Нет доступного упражнения с положительным прогнозом для этого навыка.",13,DIM,false,true)
		if not blocked_reason.is_empty(): text(rec,blocked_reason,12,Hub.RED,false,true)
		return
	var kind:=str(selected["kind"])
	var r:=Hub.row(rec,10)
	var icon:=TextureRect.new()
	icon.texture=Visual.texture(kind,true)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size=Vector2(66,48)
	r.add_child(icon)
	var col:=Hub.column(r,2)
	text(col,str(selected["title"]),18,INK,true,true)
	text(col,"Прогноз навыка: %+.3f"%best,15,GREEN,true)
	text(rec,"Выбрано по прогнозу прироста слабого навыка.",12,DIM,false,true)
	var button:=Hub.action(rec,"К ТРЕНИРОВКЕ   →",recommend.bind(kind),true,false,40)
	button.name="TrainingRecommendation"

func _period(p: int) -> void:
	period=p
	for k in period_buttons:
		var b: Button=period_buttons[k]
		b.add_theme_stylebox_override("normal",Hub.surface(Color("#39291e") if k==period else Hub.ALT,HOT if k==period else Hub.LINE,5))
		b.add_theme_color_override("font_color",HOT if k==period else INK)
	_update()
	view_changed.emit(period,metric)

func _metric(k: String) -> void:
	metric=k
	_update()
	view_changed.emit(period,metric)

func _update() -> void:
	clear(chart_body)
	clear(sheet_body)
	var head:=Hub.row(chart_body,10)
	text(head,name_for(metric),22,INK,true,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	text(head,"%.1f"%value(metric),27,HOT,true)
	text(head,delta(metric),18,delta_color(metric),true)
	var chart:=Trend.new()
	chart.mouse_filter=Control.MOUSE_FILTER_IGNORE
	chart.custom_minimum_size.y=109
	chart.start_day=today-period
	chart.end_day=today
	for d in range(maxi(1,today-period),today+1):
		var v: Variant=past_value(metric,d) if d!=today else value(metric)
		if v!=null: chart.points.append(Vector2(d,float(v)))
	chart_body.add_child(chart)
	var caption:=Hub.row(chart_body,8)
	text(caption,"%d / %d сохранённых срезов"%[chart.points.size(),period+1],11,DIM,false,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var reset:=Hub.action(caption,"Общий OVR",_metric.bind("ovr"),false,metric=="ovr",28)
	reset.custom_minimum_size.x=108
	reset.size_flags_horizontal=Control.SIZE_SHRINK_END
	if past_value(metric,today-period)==null: text(chart_body,"Точный прирост за период пока недоступен.",12,DIM,false,true)
	var flow:=HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",12)
	flow.add_theme_constant_override("v_separation",8)
	sheet_body.add_child(flow)
	for group in [["МЕХАНИКА",Attr.MECHANICS],["ИГРОВОЙ ИНТЕЛЛЕКТ",Attr.MENTAL]]:
		var panel:=Hub.panel(flow,"",Hub.LINE,Color("#221d28"),8)
		panel.get_parent().custom_minimum_size.x=440
		panel.add_theme_constant_override("separation",3)
		var title:=Hub.row(panel,8)
		text(title,group[0],12,VIOLET,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
		text(title,"УРОВЕНЬ",11,DIM,true)
		text(title,"Δ %d ДН."%period,11,DIM,true).custom_minimum_size.x=78
		for key in group[1]:
			var r:=Hub.row(panel,8)
			var b:=Hub.action(r,name_for(key),_metric.bind(key),false,key==metric,27)
			b.alignment=HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.x=146
			b.size_flags_stretch_ratio=1.0
			var meter:=ProgressBar.new()
			meter.max_value=99
			meter.value=value(key)
			meter.show_percentage=false
			meter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			meter.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			meter.custom_minimum_size=Vector2(50,5)
			meter.add_theme_stylebox_override("fill",Hub.surface(HOT if key==metric else VIOLET,HOT if key==metric else VIOLET,0))
			r.add_child(meter)
			var num:=text(r,"%.1f"%value(key),15,INK,true)
			num.custom_minimum_size.x=48
			num.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			num.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			var d:=text(r,delta(key),13,delta_color(key),true)
			d.custom_minimum_size.x=75
			d.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			d.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var map_panel:=Hub.panel(sheet_body,"",Hub.LINE,Color("#211d28"),8)
	var maps:=HFlowContainer.new()
	maps.add_theme_constant_override("h_separation",12)
	maps.add_theme_constant_override("v_separation",5)
	map_panel.add_child(maps)
	var title_col:=Hub.column(maps,2)
	title_col.custom_minimum_size.x=130
	text(title_col,"ЗНАНИЕ КАРТ",12,VIOLET,true)
	text(title_col,"Текущая оценка",11,DIM)
	for k in Attr.MAPS:
		var col:=Hub.column(maps,2)
		col.custom_minimum_size.x=85
		text(col,str(k).capitalize(),12,DIM)
		text(col,"%.1f"%float(dev["maps"][k]),19,INK,true)
