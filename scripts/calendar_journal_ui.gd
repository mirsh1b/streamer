extends VBoxContainer
## Read-only career journal. Dates and results are taken from saved activities.
const UI = preload("res://scripts/interface_ui.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Pager = preload("res://scripts/virtual_history_page.gd")
const Motion = preload("res://scripts/ui_motion.gd")
const INK := Color("#edf4ff")
const MUTED := Color("#a5b8d0")
const BLUE := Color("#85bfff")
const CYAN := Color("#6edce6")
const GREEN := Color("#68d9a9")
const RED := Color("#ff8e99")
const GOLD := Color("#ffc47c")
const VIOLET := Color("#c0aaff")
const EDGE := Color("#344c69")
const PANEL := Color("#182b43")
const DEEP := Color("#142439")
const FILTERS := ["ALL","MATCH","TRAIN","REST","OTHER"]
const TITLES := ["Все","Матчи","Тренировки","Восстановление","Другое"]
var _host: Control
var _entries: Array[Dictionary] = []
var _filters: Array[Button] = []
var _results: VBoxContainer
var _filter := "ALL"

static func surface(fill: Color, edge: Color, inset: int=12, stripe: bool=false) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color=fill
	skin.border_color=edge
	skin.set_border_width_all(1)
	if stripe: skin.border_width_left=3
	skin.set_corner_radius_all(9)
	skin.set_content_margin_all(inset)
	return skin

static func label(value: String, px: int, color: Color, strong: bool=false) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if strong: l.add_theme_font_override("font",UI.strong_font(l.get_theme_font("font")))
	return l

static func flexible(l: Label) -> Label:
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

static func panel(parent: Control, fill: Color, edge: Color, inset: int=12, stripe: bool=false) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel",surface(fill,edge,inset,stripe))
	parent.add_child(p)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",7)
	p.add_child(body)
	return body

# Legacy dates can contain one or two spaces. Missing timestamps remain unknown.
static func stamp(value: String) -> Dictionary:
	var parts := value.strip_edges().split(" ",false)
	if parts.size()!=2: return {}
	var date := parts[0].split(".")
	var clock := parts[1].split(":")
	if date.size()!=3 or clock.size()!=2: return {}
	for part in [date[0],date[1],date[2],clock[0],clock[1]]:
		if not str(part).is_valid_int(): return {}
	var day := int(date[0])
	var month := int(date[1])
	var year := int(date[2])
	var hour := int(clock[0])
	var minute := int(clock[1])
	if year<1 or year>9999 or month<1 or month>12 or day<1 or day>31 or hour<0 or hour>23 or minute<0 or minute>59: return {}
	var days := [31,28,31,30,31,30,31,31,30,31,30,31]
	if year%4==0 and (year%100!=0 or year%400==0): days[1]=29
	if day>int(days[month-1]): return {}
	var seconds := int(Time.get_unix_time_from_datetime_dict({"year":year,"month":month,"day":day,"hour":hour,"minute":minute,"second":0}))
	return {"date":"%02d.%02d.%04d"%[day,month,year],"clock":"%02d:%02d"%[hour,minute],"seconds":seconds}

static func duration(minutes: int) -> String:
	if minutes<0: return "—"
	if minutes<60: return "%d мин"%minutes
	return "%d ч %02d мин"%[floori(float(minutes)/60.0),minutes%60]

static func category(kind: String) -> String:
	if kind in ["FACEIT","AIM_DUEL","AMATEUR CUP","PRO MATCH","CLUB MATCH"]: return "MATCH"
	if kind=="TRAINING" or kind.begins_with("DM") or kind=="CYBERSHOKE": return "TRAIN"
	if kind in ["REST","SLEEP","END DAY / SLEEP"]: return "REST"
	return "OTHER"

static func tint(kind: String) -> Color:
	match category(kind):
		"MATCH": return GOLD
		"TRAIN": return CYAN
		"REST": return GREEN if kind=="REST" else VIOLET
	return BLUE

static func caption(kind: String) -> String:
	return str({"FACEIT":"FACEIT · матч","AIM_DUEL":"Дуэль AIM","AMATEUR CUP":"Любительский кубок","TRAINING":"Тренировка","REST":"Отдых","SLEEP":"Сон","END DAY / SLEEP":"Сон","DM":"Deathmatch","CYBERSHOKE":"CYBERSHOKE"}.get(kind,UI.translate(kind)))

static func entry(raw: Dictionary) -> Dictionary:
	var kind := str(raw.get("activity","")).strip_edges().to_upper()
	var a := stamp(str(raw.get("start","")))
	var b := stamp(str(raw.get("end","")))
	var minutes := -1
	if not a.is_empty() and not b.is_empty() and int(b["seconds"])>=int(a["seconds"]):
		minutes=int((int(b["seconds"])-int(a["seconds"]))/60.0)
	var detail := str(raw.get("detail","")).strip_edges()
	var tokens := detail.split(" ",false)
	var map_name := str(tokens[0]).to_upper() if not tokens.is_empty() and kind=="FACEIT" else ""
	if not map_name in Art.MAPS: map_name=""
	var score := ""
	var result_color := INK
	if kind in ["FACEIT","AIM_DUEL"] and tokens.size()>=2 and not detail.begins_with("MATCH ERROR"):
		var halves := tokens[-1].split(":")
		if halves.size()==2 and halves[0].is_valid_int() and halves[1].is_valid_int() and int(halves[0])>=0 and int(halves[1])>=0:
			score="%d : %d"%[int(halves[0]),int(halves[1])]
			result_color=GREEN if int(halves[0])>int(halves[1]) else (RED if int(halves[0])<int(halves[1]) else MUTED)
			detail=" ".join(tokens.slice(0,tokens.size()-1))
	return {"kind":kind,"category":category(kind),"a":a,"b":b,"minutes":minutes,"detail":detail,"map":map_name,"score":score,"score_color":result_color,"raw_start":str(raw.get("start","")),"raw_end":str(raw.get("end",""))}

func setup(host: Control, history: Array) -> void:
	_host=host
	name="CalendarJournal"
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",10)
	for value in history:
		if value is Dictionary: _entries.append(entry(value))
	_filter=str(host.get_meta("calendar_history_filter","ALL"))
	if not _filter in FILTERS: _filter="ALL"
	var heading := panel(self,PANEL,EDGE,13)
	heading.add_child(label("Журнал занятий",24,INK,true))
	heading.add_child(flexible(label("Последние сохранённые занятия · новые сверху. Длительность вычисляется только по записанным датам.",13,MUTED)))
	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation",7)
	filters.add_theme_constant_override("v_separation",5)
	heading.add_child(filters)
	for i in range(FILTERS.size()):
		var key: String=FILTERS[i]
		var count := 0
		for row in _entries:
			if key=="ALL" or row["category"]==key: count+=1
		var b := Button.new()
		b.text="%s  %d"%[TITLES[i],count]
		b.name="CalendarFilter"+key
		b.custom_minimum_size.y=38
		b.toggle_mode=true
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size",13)
		b.add_theme_stylebox_override("normal",surface(DEEP,EDGE,8))
		b.add_theme_stylebox_override("hover",surface(Color("#294667"),BLUE,8))
		b.add_theme_stylebox_override("pressed",surface(Color("#32567d"),BLUE,8))
		b.add_theme_stylebox_override("hover_pressed",surface(Color("#32567d"),BLUE,8))
		b.pressed.connect(_choose.bind(key))
		filters.add_child(b)
		_filters.append(b)
	_results=VBoxContainer.new()
	_results.add_theme_constant_override("separation",8)
	add_child(_results)
	_rebuild(int(host.get_meta("calendar_history_page",0)),false)

func _choose(key: String) -> void:
	_filter=key
	_host.set_meta("calendar_history_filter",key)
	_host.set_meta("calendar_history_page",0)
	_rebuild(0,true)

func _metric(parent: Control, title: String, value: String, color: Color) -> void:
	var col := panel(parent,PANEL,EDGE.lerp(color,0.2),11,true)
	(col.get_parent() as Control).custom_minimum_size.x=150
	col.add_child(label(title,12,MUTED,true))
	col.add_child(label(value,25,color,true))

func _rebuild(page: int, animate: bool) -> void:
	for i in range(_filters.size()):
		_filters[i].set_pressed_no_signal(FILTERS[i]==_filter)
	for child in _results.get_children():
		_results.remove_child(child)
		child.queue_free()
	var selected: Array[Dictionary]=[]
	var total_minutes := 0
	var known := 0
	var dates: Dictionary={}
	for row in _entries:
		if _filter!="ALL" and row["category"]!=_filter: continue
		selected.append(row)
		if int(row["minutes"])>=0:
			total_minutes+=int(row["minutes"])
			known+=1
		var a: Dictionary=row["a"]
		if not a.is_empty(): dates[a["date"]]=true
	var metrics := HFlowContainer.new()
	metrics.add_theme_constant_override("h_separation",8)
	metrics.add_theme_constant_override("v_separation",8)
	_results.add_child(metrics)
	_metric(metrics,"ЗАНЯТИЙ",str(selected.size()),BLUE)
	_metric(metrics,"СУММА ДЛИТЕЛЬНОСТЕЙ",duration(total_minutes) if known>0 else "—",CYAN)
	_metric(metrics,"ДНЕЙ С ЗАПИСЯМИ",str(dates.size()),GREEN)
	_metric(metrics,"БЕЗ ТОЧНОГО ВРЕМЕНИ",str(selected.size()-known),MUTED)
	if selected.is_empty():
		var empty := panel(_results,PANEL,EDGE)
		empty.add_child(label("Здесь пока нет занятий",19,INK,true))
		empty.add_child(flexible(label("Выбери другой фильтр или вернись после матча, тренировки или отдыха.",13,MUTED)))
		return
	var pager := Pager.new()
	pager.name="CalendarActivityHistory"
	_results.add_child(pager)
	pager.setup(selected.size(),8,_render.bind(selected))
	if page>0: pager.select_page(page)
	_host.set_meta("calendar_history_page",pager.page)
	pager.previous.pressed.connect(func(): _host.set_meta("calendar_history_page",pager.page))
	pager.next.pressed.connect(func(): _host.set_meta("calendar_history_page",pager.page))
	if animate and Motion.enabled(_host): Motion.reveal(_results,0.12,0.9)

# Day groups use a wrapping card strip. A single activity remains readable
# on narrow windows; busy dates can use several columns on a wide monitor.
func _render(rows: VBoxContainer, first: int,last: int, selected: Array[Dictionary]) -> void:
	var current := ""
	var strip: HFlowContainer
	for i in range(first,last):
		var row := selected[i]
		var a: Dictionary=row["a"]
		var date := str(a.get("date","Дата начала неизвестна"))
		if date!=current:
			current=date
			var heading := HBoxContainer.new()
			rows.add_child(heading)
			heading.add_child(label(date,16,BLUE,true))
			var separator := HSeparator.new()
			separator.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			separator.size_flags_vertical=Control.SIZE_SHRINK_CENTER
			heading.add_child(separator)
			strip=HFlowContainer.new()
			strip.add_theme_constant_override("h_separation",8)
			strip.add_theme_constant_override("v_separation",8)
			rows.add_child(strip)
		_activity_card(strip,row)

func _activity_card(parent: Control, row: Dictionary) -> void:
	var a: Dictionary=row["a"]
	var b: Dictionary=row["b"]
	var kind := str(row["kind"])
	var color := tint(kind)
	var body := panel(parent,PANEL,EDGE.lerp(color,0.3),10,true)
	var frame := body.get_parent() as Control
	frame.custom_minimum_size.x=360
	frame.tooltip_text="%s\n%s → %s"%[caption(kind),row["raw_start"],row["raw_end"]]
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",10)
	body.add_child(line)
	if not str(row["map"]).is_empty():
		var art := Art.view(Art.map_art(str(row["map"])),Vector2(112,66))
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.clip_contents=true
		line.add_child(art)
	else:
		var badge := PanelContainer.new()
		badge.custom_minimum_size=Vector2(48,48)
		badge.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel",surface(DEEP.lerp(color,0.09),EDGE.lerp(color,0.4),6))
		line.add_child(badge)
		var glyph := "Zz" if kind in ["SLEEP","END DAY / SLEEP"] else ("Ⅱ" if kind=="REST" else ("DM" if kind.begins_with("DM") or kind=="CYBERSHOKE" else ("1×1" if kind=="AIM_DUEL" else ("ТР" if kind=="TRAINING" else "•"))))
		var icon := label(glyph,18,color,true)
		icon.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		icon.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		badge.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation",4)
	line.add_child(info)
	info.add_child(flexible(label(caption(kind),16,color,true)))
	var detail := str(row["detail"])
	if detail.ends_with(" min"): detail=detail.trim_suffix(" min")+" мин"
	if not detail.is_empty(): info.add_child(flexible(label(detail,13,MUTED)))
	if not str(row["score"]).is_empty():
		var result := VBoxContainer.new()
		result.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		result.add_theme_constant_override("separation",2)
		line.add_child(result)
		var score_color: Color=row["score_color"]
		var score := label(str(row["score"]),23,score_color,true)
		score.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		result.add_child(score)
		var state := label("ПОБЕДА" if score_color==GREEN else ("ПОРАЖЕНИЕ" if score_color==RED else "НИЧЬЯ"),10,score_color,true)
		state.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		result.add_child(state)
	var time_row := HFlowContainer.new()
	time_row.add_theme_constant_override("h_separation",10)
	time_row.add_theme_constant_override("v_separation",3)
	body.add_child(time_row)
	time_row.add_child(label(str(a.get("clock","—"))+"  →  "+str(b.get("clock","—")),14,INK,true))
	var elapsed := label(duration(int(row["minutes"])),13,CYAN,true)
	elapsed.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	elapsed.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	time_row.add_child(elapsed)
	if not b.is_empty() and (a.is_empty() or a["date"]!=b["date"]):
		body.add_child(label("Окончание: "+str(b["date"]),12,MUTED))
	if int(row["minutes"])<0: body.add_child(flexible(label("Точная длительность неизвестна",12,MUTED)))
