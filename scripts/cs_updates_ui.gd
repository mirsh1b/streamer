extends RefCounted

const Meta = preload("res://scripts/cs_meta.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Design = preload("res://scripts/cyber_design.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const ORANGE := Color("#f4ae59")
const GREEN := Color("#7cdda8")
const RED := Color("#f88a8e")
const MUTED := Color("#9aabbb")
const WHITE := Color("#e5ebf3")
const LINE := Color("#30404d")
const PANEL := Color("#18212c")
const INSET := Color("#111923")
const GOLD_EDGE := Color("#59472f")

static func localized(ui,ru: String,en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func version(serial: int) -> String:
	return "%d.%02d" % [1+floori(float(serial)/100.0),serial%100]

static func title(ui,kind: String) -> String:
	match kind:
		"MAJOR": return localized(ui,"Крупный патч","Major update")
		"HOTFIX": return localized(ui,"Хотфикс","Hotfix")
		"BASE": return localized(ui,"Стартовая версия","Initial release")
		_: return localized(ui,"Баланс","Balance update")

static func key_name(ui,group: String,key: String) -> String:
	if group=="weapon":
		var names := {"PISTOL":["Пистолеты","Pistols"],"SMG":["Пистолеты-пулемёты","SMGs"],"RIFLE":["Винтовки","Rifles"],"AWP":["AWP","AWP"]}
		var pair: Array=names.get(key,[key,key])
		return localized(ui,str(pair[0]),str(pair[1]))
	if group=="map_ct": return key.capitalize()+" · CT"
	var tactics := {"BALANCED":["Сбалансированная игра","Balanced"],"FAST":["Быстрые выходы","Fast executes"],"DEFAULT":["Позиционная игра","Default"]}
	var pair: Array=tactics.get(key,[key,key])
	return localized(ui,str(pair[0]),str(pair[1]))

static func description(ui,group: String,key: String,delta: int) -> String:
	var up := delta>0
	if group=="weapon":
		return localized(ui,"Повышена эффективность оружия в перестрелках." if up else "Снижена эффективность оружия в перестрелках.","Weapon effectiveness increased." if up else "Weapon effectiveness reduced.")
	if group=="map_ct":
		return localized(ui,"Оборона стала немного сильнее." if up else "Преимущество обороны уменьшено.","Defense is slightly stronger." if up else "The defense advantage is reduced.")
	if key=="FAST": return localized(ui,"Изменена сила ранних контактов.","Early-round strength adjusted.")
	if key=="DEFAULT": return localized(ui,"Изменена сила поздних контактов.","Late-round strength adjusted.")
	return localized(ui,"Изменена сила сбалансированной тактики.","Balanced tactic strength adjusted.")

static func label(parent: Control,content: String,size: int,color: Color=WHITE,wrap: bool=false) -> Label:
	var l := Label.new()
	l.text=content
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func panel(parent: Control,fill: Color=PANEL,border: Color=LINE,pad: int=10) -> VBoxContainer:
	var frame := PanelContainer.new()
	var style := UI.surface(fill,border,8)
	style.content_margin_left=pad
	style.content_margin_right=pad
	style.content_margin_top=pad
	style.content_margin_bottom=pad
	frame.add_theme_stylebox_override("panel",style)
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",9)
	frame.add_child(body)
	return body

static func row(parent: Control,gap: int=8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box

static func button(parent: Control,caption: String,id: String,action: Callable,selected: bool=false) -> Button:
	var b := Button.new()
	b.name=id
	b.text=caption
	b.custom_minimum_size.y=30
	Design.action(b,selected,ORANGE)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

# Editorial navigation is local to this service. Keep the existing action callbacks.
static func tab(parent: Control,caption: String,id: String,action: Callable,selected: bool) -> Button:
	var b := button(parent,caption,id,action,selected)
	b.custom_minimum_size.y=42
	b.add_theme_font_size_override("font_size",16)
	for state in ["normal","hover","pressed"]:
		var style := UI.surface(Color("#202a36") if state!="normal" else Color.TRANSPARENT,Color.TRANSPARENT,2)
		style.set_border_width_all(0)
		if selected:
			style.border_color=ORANGE
			style.border_width_bottom=3
		style.content_margin_left=12
		style.content_margin_right=12
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",ORANGE if selected else MUTED)
	b.add_theme_color_override("font_hover_color",WHITE)
	return b

static func rule(parent: Control) -> void:
	var separator := HSeparator.new()
	var style := StyleBoxLine.new()
	style.color=LINE
	style.thickness=1
	separator.add_theme_stylebox_override("separator",style)
	parent.add_child(separator)

static func color_of(delta: float) -> Color:
	return GREEN if delta>0 else (RED if delta<0 else MUTED)

static func build(ui) -> void:
	var day := int(ui.career.get("day",1))
	var current := Meta.snapshot(day)
	var serial := int(current["serial"])
	ui.set_meta("cs_updates_day",day)
	var history := Meta.timeline(day)
	history.push_front({"serial":0,"day":1,"kind":"BASE","changes":[]})
	history.reverse()
	var selected := serial if int(ui.cs_update_serial)<0 else clampi(int(ui.cs_update_serial),0,serial)
	var compact: bool=ui.get_viewport_rect().size.y<820.0
	var h := row(ui.page_container,18)
	var nameplate := VBoxContainer.new()
	nameplate.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	nameplate.add_theme_constant_override("separation",3)
	h.add_child(nameplate)
	label(nameplate,localized(ui,"NEXT ROUND / ОБНОВЛЕНИЯ ИГРОВОЙ МЕТЫ","NEXT ROUND / GAME META UPDATES"),14,ORANGE)
	label(nameplate,"CS2 Updates",38)
	label(nameplate,localized(ui,"История баланса оружия, карт и тактической игры.","Weapon, map and tactical balance history."),17,MUTED,true)
	var v := panel(h,INSET,LINE,14)
	var version_frame := v.get_parent() as PanelContainer
	version_frame.size_flags_horizontal=Control.SIZE_FILL
	version_frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation",4)
	label(v,localized(ui,"ТЕКУЩАЯ ВЕРСИЯ","CURRENT VERSION"),13,MUTED)
	var live := label(v,version(serial),32,ORANGE)
	live.name="CSMetaVersion"
	label(v,Calendar.date_text(int(current["day"])),12,GREEN)
	var tabs := row(ui.page_container)
	tab(tabs,localized(ui,"Патчноуты","Patch notes"),"CSNotes",Callable(ui,"_select_cs_update").bind("NOTES",int(ui.cs_update_serial)),ui.cs_update_tab=="NOTES")
	tab(tabs,localized(ui,"Текущая мета","Current meta"),"CSCurrentMeta",Callable(ui,"_select_cs_update").bind("META",int(ui.cs_update_serial)),ui.cs_update_tab=="META")
	var marker := label(tabs,localized(ui,"СИМУЛЯЦИЯ · НЕ РЕАЛЬНЫЕ ПАТЧИ VALVE","SIMULATION · NOT REAL VALVE UPDATES"),10,MUTED,true)
	marker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	marker.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	marker.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	rule(ui.page_container)
	if ui.cs_update_tab=="META":
		_meta(ui,current)
		return
	var per_page := 4 if compact else 5
	var index := serial-selected
	var page := floori(float(index)/per_page)
	var first := page*per_page
	var last := mini(first+per_page,history.size())
	var columns := row(ui.page_container,10)
	columns.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var archive := panel(columns,PANEL,LINE,16)
	var archive_frame := archive.get_parent() as PanelContainer
	archive_frame.custom_minimum_size.x=238 if ui.get_viewport_rect().size.x<1100.0 else 300
	archive_frame.size_flags_horizontal=Control.SIZE_FILL
	archive_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	label(archive,localized(ui,"Лента обновлений","Update history"),22)
	label(archive,localized(ui,"Всего версий: %d","Total releases: %d")%history.size(),13,MUTED,true)
	for i in range(first,last):
		var entry: Dictionary=history[i]
		var n := int(entry["serial"])
		var caption := (localized(ui,"АКТИВНО","ACTIVE")+"  /  " if n==serial else "")+version(n)+"\n"+title(ui,str(entry["kind"]))+" · "+Calendar.date_text(int(entry["day"]))
		var choose := button(archive,caption,"CSRelease_%d"%n,Callable(ui,"_select_cs_update").bind("NOTES",-1 if n==serial else n),n==selected)
		choose.alignment=HORIZONTAL_ALIGNMENT_LEFT
		choose.custom_minimum_size.y=64 if compact else 76
		choose.add_theme_font_size_override("font_size",16)
		choose.tooltip_text=caption
		choose.clip_text=false
		choose.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	var nav := row(archive)
	var previous := button(nav,"←","CSArchivePrev",Callable(ui,"_select_cs_update").bind("NOTES",-1 if page<=1 else serial-maxi(0,first-per_page)))
	previous.disabled=page==0
	var count := label(nav,"%d / %d"%[page+1,ceili(float(history.size())/per_page)],11,MUTED)
	count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var next := button(nav,"→","CSArchiveNext",Callable(ui,"_select_cs_update").bind("NOTES",maxi(0,serial-last)))
	next.disabled=last>=history.size()
	var detail := panel(columns,PANEL,LINE,18)
	detail.name="CSReleaseDetail"
	var head := row(detail)
	var heading := label(head,version(selected)+" / "+title(ui,str(history[index]["kind"])),15,ORANGE,true)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label(head,localized(ui,"АКТИВНО","ACTIVE") if selected==serial else localized(ui,"АРХИВ","ARCHIVE"),11,GREEN if selected==serial else MUTED)
	var release: Dictionary=history[index]
	var changes: Array=release["changes"]
	label(detail,localized(ui,"Стартовый баланс","Initial balance") if changes.is_empty() else title(ui,str(release["kind"])),36,WHITE,true)
	label(detail,Calendar.date_text(int(release["day"]))+" · "+localized(ui,"Изменений: ","Changes: ")+str(changes.size()),15,MUTED)
	rule(detail)
	if changes.is_empty():
		label(detail,localized(ui,"Стартовый баланс. Все коэффициенты меты равны нулю.","Initial balance. All meta offsets are zero."),15,WHITE,true)
	for change in changes:
		var group := str(change["group"])
		var key := str(change["key"])
		var delta := int(change["delta"])
		var card := panel(detail,INSET,LINE,12)
		var line := row(card,12)
		var text_box := VBoxContainer.new()
		text_box.add_theme_constant_override("separation",2)
		text_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(text_box)
		label(text_box,key_name(ui,group,key),18)
		label(text_box,description(ui,group,key,delta),14,MUTED,true)
		var number := label(line,"%+.1f"%(delta*0.5),20,color_of(delta))
		number.name="CSChange_"+group+"_"+key
		number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		number.tooltip_text=localized(ui,"Изменение в единицах силы, не в процентах.","Change in power units, not percent.")
	rule(detail)
	var note := detail
	label(note,localized(ui,"Что это значит для тебя","What this means for you"),22,WHITE,true)
	label(note,localized(ui,"Адаптируй оружие и тактику к текущей мете. Навыки и экономика важнее небольших поправок.","Adapt weapons and tactics to the current meta. Skill and economy matter more than small balance adjustments."),16,MUTED,true)
	rule(detail)
	label(detail,localized(ui,"Новые матчи 5×5 используют актуальный баланс. Начатые матчи сохраняют свою версию.","New 5v5 matches use the current balance. Matches in progress retain their version."),14,MUTED,true)

static func _meta(ui,current: Dictionary) -> void:
	label(ui.page_container,localized(ui,"Баланс текущей версии","Current version balance"),26,WHITE,true)
	var columns := HFlowContainer.new()
	columns.add_theme_constant_override("h_separation",12)
	columns.add_theme_constant_override("v_separation",12)
	ui.page_container.add_child(columns)
	var groups := {"weapon":["ОРУЖИЕ","WEAPONS"],"map_ct":["КАРТЫ · CT","MAPS · CT"],"tactic":["ТАКТИКИ","TACTICS"]}
	for group in Meta.GROUPS:
		var card := panel(columns,PANEL,LINE,16)
		(card.get_parent() as PanelContainer).custom_minimum_size.x=300
		label(card,localized(ui,str(groups[group][0]),str(groups[group][1])),18,ORANGE)
		rule(card)
		for key in Meta.KEYS[group]:
			var offset := Meta.offset(current,group,key)
			var line := row(card,6)
			var name_label := label(line,key_name(ui,group,key),15,WHITE,true)
			name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			var value := label(line,"%+.1f"%offset,20,color_of(offset))
			value.name="CSMeta_"+group+"_"+key
			value.custom_minimum_size.x=45
			value.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			var scale := row(card,2)
			for direction in [-1,1]:
				var bar := ProgressBar.new()
				bar.min_value=0.0
				bar.max_value=float(Meta.LIMITS[group])*0.5
				bar.value=maxf(0.0,offset*direction)
				bar.fill_mode=1 if direction<0 else 0
				bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				bar.show_percentage=false
				bar.custom_minimum_size.y=7
				bar.add_theme_stylebox_override("background",UI.surface(Color("#101720"),LINE,2))
				var tint := RED if direction<0 else GREEN
				bar.add_theme_stylebox_override("fill",UI.surface(tint,tint,2))
				scale.add_child(bar)
	var info := panel(ui.page_container,INSET,GOLD_EDGE,14)
	label(info,localized(ui,"Значения — суммарные поправки к базовой силе, не проценты. Карты меняют CT, тактики — соответствующую фазу раунда. Действует в матчах 5×5.","Values are cumulative power offsets, not percentages. Maps affect CT; tactics affect their round phase. Applies to 5v5 matches."),14,MUTED,true)
