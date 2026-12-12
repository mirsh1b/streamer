extends RefCounted

const Meta = preload("res://scripts/cs_meta.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Design = preload("res://scripts/cyber_design.gd")
const Art = preload("res://scripts/visual_assets.gd")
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

static func localized(_ui,ru: String,_en: String) -> String:
	return ru

static func version(serial: int) -> String:
	return "%d.%02d" % [1+floori(float(serial)/100.0),serial%100]

static func title(ui,kind: String) -> String:
	match kind:
		"MAJOR": return "Крупный патч"
		"HOTFIX": return "Хотфикс"
		"BASE": return "Стартовая версия"
		_: return "Баланс"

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
	if key=="FAST": return "Изменена сила ранних контактов."
	if key=="DEFAULT": return "Изменена сила поздних контактов."
	return "Изменена сила сбалансированной тактики."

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
	var compact: bool=ui.get_viewport_rect().size.y<910.0
	var tabs := row(ui.page_container,18)
	label(tabs,"CS2",34,ORANGE)
	label(tabs,"Обновления",31).vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	tab(tabs,"Патчноуты","CSNotes",Callable(ui,"_select_cs_update").bind("NOTES",int(ui.cs_update_serial)),ui.cs_update_tab=="NOTES")
	tab(tabs,"Текущая мета","CSCurrentMeta",Callable(ui,"_select_cs_update").bind("META",int(ui.cs_update_serial)),ui.cs_update_tab=="META")
	var marker := label(tabs,"СИМУЛЯЦИЯ  /  ТЕКУЩАЯ ВЕРСИЯ",13,MUTED,true)
	marker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	marker.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	marker.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var live := label(tabs,version(serial),28,GREEN)
	live.name="CSMetaVersion"
	live.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if ui.cs_update_tab=="META":
		_meta(ui,current,compact)
		return
	var per_page := 4 if compact else 5
	var index := serial-selected
	var page := floori(float(index)/per_page)
	var first := page*per_page
	var last := mini(first+per_page,history.size())
	var columns := row(ui.page_container,18)
	columns.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	var archive := panel(columns,INSET,LINE,14)
	var archive_frame := archive.get_parent() as PanelContainer
	archive_frame.custom_minimum_size.x=238 if ui.get_viewport_rect().size.x<1100.0 else (295 if compact else 350)
	archive_frame.size_flags_horizontal=Control.SIZE_FILL
	archive_frame.size_flags_vertical=Control.SIZE_EXPAND_FILL
	label(archive,"История версий",23)
	label(archive,"Всего версий: %d"%history.size(),15,MUTED,true)
	for i in range(first,last):
		var entry: Dictionary=history[i]
		var n := int(entry["serial"])
		var caption := ("АКТИВНО"+"  /  " if n==serial else "")+version(n)+"\n"+title(ui,str(entry["kind"]))+" · "+Calendar.date_text(int(entry["day"]))
		var choose := button(archive,caption,"CSRelease_%d"%n,Callable(ui,"_select_cs_update").bind("NOTES",-1 if n==serial else n),n==selected)
		choose.alignment=HORIZONTAL_ALIGNMENT_LEFT
		choose.custom_minimum_size.y=60 if compact else 78
		choose.add_theme_font_size_override("font_size",16)
		choose.tooltip_text=caption
		for mode in ["normal","hover","pressed"]:
			var skin := UI.surface(Color("#35291f") if selected==n else (PANEL if mode=="normal" else Color("#29394c")),GOLD_EDGE if selected==n else LINE,7)
			skin.content_margin_left=15
			if selected==n:
				skin.border_width_left=4
				skin.border_color=ORANGE
			choose.add_theme_stylebox_override(mode,skin)
		choose.add_theme_color_override("font_color",ORANGE if selected==n else WHITE)
		choose.clip_text=false
		choose.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	if history.size()==1:
		rule(archive)
		label(archive,"Показатели баланса",18)
		for group in Meta.GROUPS:
			var metric := row(archive)
			var key := label(metric,{"weapon":"Оружие","map_ct":"Карты","tactic":"Тактики"}[group],16,MUTED)
			key.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			label(metric,str(Meta.KEYS[group].size()),17,WHITE)
		rule(archive)
		label(archive,"Здесь появятся новые версии по мере развития карьеры.",15,MUTED,true)
	var spacer := Control.new()
	spacer.size_flags_vertical=Control.SIZE_EXPAND_FILL
	archive.add_child(spacer)
	var nav := row(archive)
	var previous := button(nav,"←","CSArchivePrev",Callable(ui,"_select_cs_update").bind("NOTES",-1 if page<=1 else serial-maxi(0,first-per_page)))
	previous.disabled=page==0
	var count := label(nav,"%d / %d"%[page+1,ceili(float(history.size())/per_page)],11,MUTED)
	count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var next := button(nav,"→","CSArchiveNext",Callable(ui,"_select_cs_update").bind("NOTES",maxi(0,serial-last)))
	next.disabled=last>=history.size()
	nav.visible=history.size()>per_page
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation",12 if compact else 18)
	columns.add_child(detail)
	detail.name="CSReleaseDetail"
	var release: Dictionary=history[index]
	var changes: Array=release["changes"]
	var photo: String = Meta.KEYS.map_ct[selected % Meta.KEYS.map_ct.size()]
	for item in changes:
		if item.group=="map_ct": photo=item.key
	var hero := cover(detail,photo,136 if compact else 265)
	var head := row(hero,16)
	label(head,"ВЕРСИЯ   "+version(selected),16,ORANGE)
	label(head,"ДЕЙСТВУЕТ" if selected==serial else "АРХИВ",15,GREEN if selected==serial else WHITE)
	label(hero,"Стартовый баланс" if changes.is_empty() else title(ui,str(release.kind)),36 if compact else 48)
	label(hero,Calendar.date_text(int(release.day))+"    /    "+("Базовые значения" if changes.is_empty() else "Изменений: %d"%changes.size()),17,WHITE)
	if changes.is_empty():
		label(detail,"Карты в начале карьеры",23)
		var maps := row(detail,10)
		for map in Meta.KEYS.map_ct:
			var tile := cover(maps,map,94 if compact else 182,true)
			label(tile,map.capitalize(),18)
			label(tile,"CT   ±0,0",14,MUTED)
		label(detail,"Все 12 показателей на старте равны нулю. Сравнить их с действующей версией можно на вкладке «Текущая мета».",16,MUTED,true)
	for change in changes:
		var group := str(change["group"])
		var key := str(change["key"])
		var delta := int(change["delta"])
		var card := panel(detail,PANEL,LINE,10 if compact else 16)
		var line := row(card,12)
		var text_box := VBoxContainer.new()
		text_box.add_theme_constant_override("separation",2)
		text_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(text_box)
		label(text_box,key_name(ui,group,key),18)
		label(text_box,description(ui,group,key,delta),14,MUTED,true)
		var values := label(line,"%.1f   →   %.1f" % [float(change.before)*0.5,float(change.after)*0.5],18,MUTED)
		values.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var number := label(line,"%+.1f"%(delta*0.5),20,color_of(delta))
		number.custom_minimum_size.x=72
		number.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		number.name="CSChange_"+group+"_"+key
		number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		number.tooltip_text="Изменение в единицах силы, не в процентах."
	var help := label(detail,"Новые матчи 5×5 используют текущую версию. Начатые матчи сохраняют прежний баланс.",15,MUTED,true)
	help.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var primary: Button
	if selected!=serial:
		primary=button(detail,"К актуальной версии  →","CSLatest",Callable(ui,"_select_cs_update").bind("NOTES",-1),true)
	else:
		primary=button(detail,"СМОТРЕТЬ ТЕКУЩУЮ МЕТУ  →","CSViewMeta",Callable(ui,"_select_cs_update").bind("META",int(ui.cs_update_serial)),true)
	primary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	primary.custom_minimum_size.y=56 if compact else 68
	primary.add_theme_font_size_override("font_size",19 if compact else 22)
	primary.alignment=HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		var fill := ORANGE if state=="normal" else Color("#ffd096") if state=="hover" else Color("#d9913f")
		var skin := UI.surface(fill,fill,12)
		skin.set_corner_radius_all(8)
		primary.add_theme_stylebox_override(state,skin)
	for color_key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		primary.add_theme_color_override(color_key,Color("#151b23"))


static func cover(parent: Control,map: String,height: int,tile := false) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size.y=height
	parent.add_child(frame)
	var shade := GradientTexture2D.new()
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color("#09101aff"),Color("#0b1422dc"),Color("#0b142211")])
	shade.gradient.offsets=PackedFloat32Array([0.0,0.38,1.0])
	if tile:
		shade.fill_from=Vector2(0,1)
		shade.fill_to=Vector2(0,0)
	for tex in [Art.map_art(map),shade]:
		var image := TextureRect.new()
		image.texture=tex
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode=TextureRect.STRETCH_SCALE if tex==shade else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		frame.add_child(image)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+edge,12 if tile else 20)
	frame.add_child(margin)
	var box := VBoxContainer.new()
	box.alignment=BoxContainer.ALIGNMENT_END if tile else BoxContainer.ALIGNMENT_CENTER
	margin.add_child(box)
	return box

static func _meta(ui,current: Dictionary,compact: bool) -> void:
	var hero := cover(ui.page_container,"ANCIENT",125 if compact else 225)
	label(hero,"БАЛАНС  /  5 × 5     •     "+Calendar.date_text(int(current.day)),15,ORANGE)
	label(hero,"Текущая мета",36 if compact else 46)
	var changed := 0
	for group in Meta.GROUPS:
		for key in Meta.KEYS[group]:
			if Meta.offset(current,group,key)!=0: changed+=1
	label(hero,"Отклонений от стартового баланса: %d из 12"%changed,16)
	var columns := row(ui.page_container,16)
	var groups := {"weapon":"Оружие","map_ct":"Карты · оборона","tactic":"Тактики"}
	for group in Meta.GROUPS:
		var card := panel(columns,INSET,LINE,14)
		card.add_theme_constant_override("separation",5 if compact else 11)
		label(card,groups[group],22,ORANGE)
		rule(card)
		for key in Meta.KEYS[group]:
			var offset := Meta.offset(current,group,key)
			var line := row(card,6)
			var name_label := label(line,key_name(ui,group,key),17,WHITE,true)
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
	var info := panel(ui.page_container,INSET,LINE,10)
	label(info,"Значения — суммарные поправки к базовой силе, не проценты. Карты меняют CT, тактики — соответствующую фазу раунда. Действует в матчах 5×5.",14,MUTED,true)
