extends VBoxContainer

# Shared AIM HUB presentation. Caller supplies forecasts and actual callbacks.
const Hub = preload("res://scripts/aim_hub_ui.gd")
const Art = preload("res://scripts/ui_visuals.gd")
const WorkspaceArt = preload("res://scripts/ui_workspace_art.gd")
const Editorial = preload("res://scripts/ui_editorial_art.gd")
const DIM := Color("#a3aec2")
const INK := Color("#f0f1f3")
const HOT := Color("#ff922f")
const VIOLET := Color("#b39aff")
var snapshot: Dictionary
var start_action: Callable
var navigate_action: Callable
var chosen: int = 0
var list: VBoxContainer
var detail: VBoxContainer
var notice: Label
# Fixed catalogue of six illustrations; rasterize each once per process.
static var _banner_cache: Dictionary={}
signal drill_selected(kind: String)

func configure(data: Dictionary, start: Callable, navigate: Callable) -> void:
	snapshot=data
	start_action=start
	navigate_action=navigate
	theme=Hub.platform_theme()
	add_theme_constant_override("separation",10)
	var initial: String=str(data.get("selected_kind",""))
	for i in range(data.get("drills",[]).size()):
		if str(data["drills"][i].get("kind",""))==initial: chosen=i
	_build()

func _text(parent: Control, caption: String, px: int, tint: Color=INK, bold: bool=false, wrap: bool=false) -> Label:
	var label: Label=Hub.strong_label(caption,px,tint,wrap) if bold else Hub.label(caption,px,tint,wrap)
	label.add_theme_font_size_override("font_size",px)
	if not wrap:
		label.clip_text=false
		label.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	parent.add_child(label)
	return label

func _rule(parent: Control) -> void:
	var line:=ColorRect.new()
	line.color=Hub.LINE
	line.custom_minimum_size.y=1
	line.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)

static func text_label(parent: Control, caption: String, px: int, tint: Color=INK, bold: bool=false, wrap: bool=false) -> Label:
	var label: Label=Hub.strong_label(caption,px,tint,wrap) if bold else Hub.label(caption,px,tint,wrap)
	label.add_theme_font_size_override("font_size",px)
	if not wrap:
		label.clip_text=false
		label.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	parent.add_child(label)
	return label

static func build_header(parent: Control,navigate: Callable) -> void:
	var hero:=Hub.panel(parent,"",Color("#4a3c39"),Color("#181e2a"),12)
	var pattern:=Hub.HeroPattern.new()
	var frame:=hero.get_parent() as PanelContainer
	frame.add_child(pattern)
	frame.move_child(pattern,0)
	var bar:=Hub.row(hero,14)
	WorkspaceArt.place(bar,"AIM",Vector2(80,54))
	var brand:=Hub.column(bar,2)
	text_label(brand,"AIM HUB",32,INK,true)
	text_label(brand,"07  /  ТРЕНИРОВКИ И НАВЫКИ",12,HOT,true)
	var nav:=Hub.action(bar,"← На арену",navigate.bind("AIM"),false,false,38)
	nav.custom_minimum_size.x=124
	nav.size_flags_horizontal=Control.SIZE_SHRINK_END
	nav.size_flags_vertical=Control.SIZE_SHRINK_CENTER

static func style_tab(button: Button,selected: bool) -> void:
	var normal:=Hub.surface(Color("#39291e") if selected else Hub.ALT,Hub.ORANGE if selected else Hub.LINE,5)
	if selected:
		normal.border_width_bottom=3
		normal.shadow_color=Color(Hub.ORANGE,0.12)
		normal.shadow_size=3
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("pressed",normal if selected else Hub.surface(Color("#4c3021"),Hub.ORANGE,5))
	button.add_theme_color_override("font_pressed_color",Hub.ORANGE if selected else Hub.WHITE)
	button.add_theme_color_override("font_color",Hub.ORANGE if selected else Hub.WHITE)
	button.add_theme_color_override("font_focus_color",Hub.ORANGE if selected else Hub.WHITE)

static func build_tabs(parent: Control,navigate: Callable,selected: String="SESSIONS") -> Dictionary:
	var tabs:=HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation",7)
	parent.add_child(tabs)
	var buttons: Dictionary={}
	for tab in [["SESSIONS","01  /  Тренировки"],["CONDITION","02  /  Состояние"],["SKILLS","03  /  Навыки"],["ROLES","04  /  Роли"]]:
		var button:=Hub.action(tabs,tab[1],navigate.bind(tab[0]),false,tab[0]==selected,40)
		button.custom_minimum_size.x=170
		button.name="PageSection_"+str(tab[0])
		buttons[tab[0]]=button
	return buttons

func _build() -> void:
	if not bool(snapshot.get("embedded",false)):
		build_header(self,navigate_action)
		build_tabs(self,navigate_action)
	var status:=Hub.panel(self,"",Hub.LINE,Color("#211d28"),12)
	status.name="TrainingAvailability"
	var metrics:=HFlowContainer.new()
	metrics.add_theme_constant_override("h_separation",22)
	metrics.add_theme_constant_override("v_separation",10)
	status.add_child(metrics)
	var ready:=Hub.column(metrics,3)
	ready.custom_minimum_size.x=210
	var available:=bool(snapshot.get("ready",false))
	_text(ready,"●  ДОСТУПНА" if available else "●  НЕДОСТУПНА",14,Hub.GREEN if available else Hub.RED,true)
	_text(ready,str(snapshot.get("reason","Выбери упражнение")),12,DIM,false,true).name="TrainingAvailabilityReason"
	for metric in [["Нагрузка",str(snapshot.get("load","—")),VIOLET],["Эффективность",str(snapshot.get("efficiency","—")),Hub.GREEN],["Длительность",str(snapshot.get("duration","—")),INK],["Энергия",str(snapshot.get("energy_cost","—")),Hub.GOLD]]:
		var col:=Hub.column(metrics,2)
		col.custom_minimum_size.x=124
		_text(col,metric[0],12,DIM)
		_text(col,metric[1],23,metric[2],true)
	var meter:=ProgressBar.new()
	meter.max_value=1.0
	meter.value=clampf(float(snapshot.get("load_ratio",0.0)),0.0,1.0)
	meter.show_percentage=false
	meter.custom_minimum_size.y=4
	var load_tint:=Hub.RED if meter.value>=0.99999 else (Hub.GOLD if meter.value>=0.75 else VIOLET)
	meter.add_theme_stylebox_override("fill",Hub.surface(load_tint,load_tint,0))
	status.add_child(meter)
	var heading:=Hub.row(self,8)
	_text(heading,"Выбери тренировку",24,INK,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_text(heading,"%02d  /  УПРАЖНЕНИЙ"%snapshot.get("drills",[]).size(),12,DIM,true)
	var body:=HFlowContainer.new()
	body.add_theme_constant_override("h_separation",12)
	body.add_theme_constant_override("v_separation",10)
	add_child(body)
	list=Hub.panel(body,"",Hub.LINE,Color("#221d28"),10)
	var list_panel:=list.get_parent() as PanelContainer
	list_panel.custom_minimum_size.x=365
	list_panel.size_flags_stretch_ratio=0.85
	detail=Hub.panel(body,"",Color("#705040"),Color("#231f2b"),14)
	var detail_panel:=detail.get_parent() as PanelContainer
	detail_panel.custom_minimum_size.x=470
	detail_panel.size_flags_stretch_ratio=1.45
	_render_choice()
	var foot:=Hub.row(self,8)
	notice=_text(foot,"Тренировка занимает игровое время. Прогноз не гарантирует результат.",12,DIM,false,true)
	notice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for tab in [["CYBERSHOKE","CYBERSHOKE ↗"],["CALENDAR","Календарь ↗"]]:
		var link:=Hub.action(foot,tab[1],navigate_action.bind(tab[0]),false,false,32)
		link.custom_minimum_size.x=122
		link.size_flags_horizontal=Control.SIZE_SHRINK_END

func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _select(index: int) -> void:
	if chosen==index: return
	chosen=index
	_render_choice()
	var drills: Array=snapshot.get("drills",[])
	if chosen>=0 and chosen<drills.size(): drill_selected.emit(str(drills[chosen]["kind"]))

func select_kind(kind: String) -> void:
	var drills: Array=snapshot.get("drills",[])
	for index in range(drills.size()):
		if str(drills[index].get("kind",""))==kind:
			if chosen!=index: _select(index)
			return

func _render_choice() -> void:
	_clear(list)
	_clear(detail)
	var drills: Array=snapshot.get("drills",[])
	if drills.is_empty():
		_text(detail,"Нет доступных тренировок",20,INK,true)
		return
	chosen=clampi(chosen,0,drills.size()-1)
	for index in range(drills.size()):
		if index==0 or index==3:
			_text(list,"МЕХАНИКА  /  01–03" if index==0 else "ТАКТИКА  /  04–06",11,VIOLET,true)
		var drill: Dictionary=drills[index]
		var entry:=Hub.row(list,8)
		entry.name="TrainingCard_"+str(drill["kind"]).replace(" ","_")
		var b:=Hub.action(entry,"%02d  ·  %s"%[index+1,drill["title"]],_select.bind(index),false,index==chosen,43)
		b.name="TrainingSelect_"+str(drill["kind"]).replace(" ","_")
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size",15)
		b.icon=Art.texture(str(drill["kind"]),true)
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",32)
		b.add_theme_constant_override("h_separation",10)
		var forecast:=_text(entry,str(drill.get("ovr","—")),15,HOT if index==chosen else DIM,true)
		forecast.custom_minimum_size.x=65
		forecast.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		forecast.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_rule(list)
	_history_panel()
	var active: Dictionary=drills[chosen]
	var kind:=str(active["kind"])
	var head:=Hub.row(detail,10)
	_text(head,"ТРЕНИРОВОЧНЫЙ МОДУЛЬ  /  %02d"%(chosen+1),12,HOT,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_text(head,"90 МИН" if not snapshot.has("duration") else str(snapshot["duration"]).to_upper(),12,DIM,true)
	var art:=Art.banner(detail,kind,74)
	if not _banner_cache.has(kind):
		var pixels:=Image.new()
		if pixels.load_svg_from_string(Editorial.svg(kind,Art.tint(kind).to_html(false)),3.0)==OK:
			if _banner_cache.size()>=6: _banner_cache.clear()
			_banner_cache[kind]=ImageTexture.create_from_image(pixels)
	if _banner_cache.has(kind): art.texture=_banner_cache[kind]
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_text(detail,str(active["title"]),29,INK,true,true)
	_text(detail,str(active["description"]),14,DIM,false,true)
	_skill_forecast(active)
	_rule(detail)
	var values:=HFlowContainer.new()
	values.add_theme_constant_override("h_separation",20)
	values.add_theme_constant_override("v_separation",6)
	detail.add_child(values)
	var ovr:=Hub.column(values,2)
	ovr.custom_minimum_size.x=96
	_text(ovr,"ПРОГНОЗ OVR",11,DIM,true)
	_text(ovr,str(active.get("ovr","—")),27,HOT,true)
	var xp:=Hub.column(values,2)
	xp.custom_minimum_size.x=80
	_text(xp,"ОПЫТ / XP",11,DIM,true)
	_text(xp,str(active.get("xp","—")),27,INK,true)
	var energy:=Hub.column(values,2)
	energy.custom_minimum_size.x=115
	_text(energy,"ЭНЕРГИЯ ПОСЛЕ",11,DIM,true)
	_text(energy,str(active.get("after_energy","—")),24,Hub.GOLD,true)
	var budget:=Hub.column(values,2)
	budget.custom_minimum_size.x=118
	_text(budget,"ОСТАТОК ЛИМИТА",11,DIM,true)
	_text(budget,str(active.get("after_budget","—")),24,VIOLET,true)
	var button:=Hub.action(detail,"НАЧАТЬ ТРЕНИРОВКУ   →",start_action.bind(kind),true,false,48)
	button.name="TrainingStart_"+kind.replace(" ","_")
	button.disabled=not bool(snapshot.get("ready",false)) or not bool(active.get("available",true))
	button.tooltip_text=str(active.get("reason",snapshot.get("reason",""))) if button.disabled else "Начать выбранное упражнение"
	if button.disabled:
		_text(detail,button.tooltip_text,12,Hub.RED,false,true)

# Seven-day counts are recorded sessions, not all XP-producing activities.
func _history_panel() -> void:
	var hist_head:=Hub.row(list,8)
	_text(hist_head,"ПРАКТИКА · ПОСЛЕДНИЕ 7 ДНЕЙ",11,VIOLET,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var week: Array=snapshot.get("week",[])
	var total: String=str(snapshot.get("week_total",0))
	if bool(snapshot.get("week_partial",false)): total="≥ "+total
	_text(hist_head,total+" занятий" if not week.is_empty() else "—",13,INK,true)
	var days:=Hub.row(list,6)
	for item in week:
		var col:=Hub.column(days,3)
		var count:=int(item.get("count",0))
		var known:=bool(item.get("known",true))
		var n:=_text(col,str(count) if known else ("≥%d"%count if count>0 else "—"),14,INK if known else DIM,true)
		n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var graph:=ProgressBar.new()
		graph.max_value=maxf(1.0,float(snapshot.get("week_max",1)))
		graph.value=count
		graph.fill_mode=ProgressBar.FILL_BOTTOM_TO_TOP
		graph.show_percentage=false
		graph.custom_minimum_size.y=34
		graph.add_theme_stylebox_override("background",Hub.surface(Color("#18151e"),Color("#18151e"),0))
		var tint:=HOT if bool(item.get("today",false)) else VIOLET
		graph.add_theme_stylebox_override("fill",Hub.surface(tint,tint,0))
		graph.tooltip_text=str(item.get("date",""))+" · "+("Полная запись" if known else "История неполная")
		col.add_child(graph)
		var date:=_text(col,str(item.get("date","—")),11,DIM)
		date.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var last:=_text(list,str(snapshot.get("last_session","Нет записей о тренировках")),12,DIM,false,true)
	last.tooltip_text=last.text
	if bool(snapshot.get("week_partial",false)):
		_text(list,"Часть журнала недоступна: показаны сохранённые занятия.",11,DIM,false,true)

func _skill_forecast(active: Dictionary) -> void:
	var forecast_head:=Hub.row(detail,6)
	_text(forecast_head,"ПРОГНОЗ ПО НАВЫКАМ",11,VIOLET,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_text(forecast_head,"СЕЙЧАС  /  ПРИРОСТ",11,DIM,true)
	var skill_grid:=HFlowContainer.new()
	skill_grid.add_theme_constant_override("h_separation",10)
	skill_grid.add_theme_constant_override("v_separation",5)
	detail.add_child(skill_grid)
	var skill_rows: Array=active.get("skill_rows",[])
	for skill in skill_rows:
		var tile:=Hub.panel(skill_grid,"",Hub.LINE,Color("#292330"),7)
		var frame:=tile.get_parent() as PanelContainer
		frame.custom_minimum_size.x=205
		var h:=Hub.row(tile,6)
		var name_label:=_text(h,str(skill["name"]),12,INK,true,true)
		name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_text(h,"%.1f"%float(skill["current"]),13,DIM,true)
		var delta: Variant=skill.get("delta")
		var gain_text: String="—" if delta==null else "%+.3f"%float(delta)
		_text(h,gain_text,14,DIM if delta==null else (Hub.GREEN if float(delta)>0.0 else INK),true)
		var meter:=ProgressBar.new()
		meter.max_value=99
		meter.value=float(skill["current"])
		meter.show_percentage=false
		meter.custom_minimum_size.y=4
		meter.add_theme_stylebox_override("fill",Hub.surface(VIOLET,VIOLET,0))
		tile.add_child(meter)
	# Legacy review snapshots lack numeric forecasts: never fabricate them.
	if skill_rows.is_empty():
		for skill in active.get("skills",[]):
			_text(detail,str(skill),12,DIM,false,true)
