extends Control
## Reusable view: consumes ranked rows, never changes career or awards.
signal player_selected(id: String)
signal back_requested
const BG = Color("#101011")
const SURFACE = Color("#19191b")
const EDGE = Color("#2b2b2e")
const INK = Color("#f3f3f3")
const MUTED = Color("#a4a4a4")
const ORANGE = Color("#ff5500")
const GOLD = Color("#e8c477")
const GREEN = Color("#75cc9a")
const RED = Color("#f17d82")
var rows: Array = []
var season: Dictionary = {}
var page := 0
var per_page := 20
var body: VBoxContainer
var pager: HBoxContainer
var counter: Label
var title: Label
var search: LineEdit
var filtered: Array = []
var root: VBoxContainer
var detail: Label
var bold: FontVariation
var ready_layout := false
var rail_scroll: ScrollContainer
var table_scroll: ScrollContainer
var sort_key := "rank"
var descending := false
var sort_picker: OptionButton
var sort_direction: Button
const SORT_KEYS := ["rank","elo","gain","played","wins","winrate","adr","avg_kills","kdr","name","role","level","gap","losses"]
const SORT_NAMES := ["Место","ELO","Прирост ELO","Матчи","Победы","Процент побед","ADR","AVG KILLS","KDR","Игрок","Роль","Уровень","До лидера","Поражения"]
const TOP_LIMITS := [50,100,200]
var top_limit := 200
var limit_picker: OptionButton
var header_buttons: Dictionary = {}
var header_captions: Dictionary = {}
var header_hints: Dictionary = {}
var jump_button: Button
var rail_jump: Button
var search_hint: Label
var expand_search: Button
var reset_button: Button
var outside_count := 0
var inspector: VBoxContainer
var selected_id := ""
var selected_row: Dictionary = {}
var narrow_inspect := false
var table_frame: Control
var close_inspector: Button
const COLUMN_FLEX := {"name":3.0,"role":1.0,"elo":0.9,"gap":0.9,"gain":0.8,"played":0.6,"wins":0.9,"winrate":0.7,"adr":0.7,"avg_kills":0.8,"kdr":0.7}
func skin(bg: Color, edge: Color = EDGE, radius: int = 8, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=pad
	s.content_margin_right=pad
	s.content_margin_top=0
	s.content_margin_bottom=0
	return s
func vbox(parent: Control, gap: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",gap)
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(v)
	return v
func hbox(parent: Control, gap: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	h.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h
func txt(parent: Control, value: String, px: int = 15, color: Color = INK, width: int = 0, heavy: bool = false) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",px)
	if heavy: l.add_theme_font_override("font",bold)
	l.custom_minimum_size.x=width
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l
func flex(parent: Control) -> void:
	var c := Control.new()
	c.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(c)
func btn(parent: Control, caption: String, action: Callable, active: bool = false, width: int = 0) -> Button:
	var b := Button.new()
	b.text=caption
	b.custom_minimum_size=Vector2(width,34)
	b.add_theme_font_size_override("font_size",14)
	b.add_theme_font_override("font",bold)
	b.add_theme_stylebox_override("normal",skin(ORANGE if active else Color("#242424"),ORANGE if active else EDGE,5,12))
	b.add_theme_stylebox_override("hover",skin(Color("#ff7430") if active else Color("#363636"),ORANGE,5,12))
	b.add_theme_stylebox_override("pressed",skin(Color("#b53e00"),ORANGE,5,12))
	b.add_theme_stylebox_override("disabled",skin(SURFACE,EDGE,5,12))
	b.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,5,12))
	b.add_theme_color_override("font_color",BG if active else INK)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_disabled_color",Color("#626262"))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	parent.add_child(b)
	return b
func style_option(option: OptionButton) -> void:
	option.add_theme_stylebox_override("normal",skin(Color("#242427"),EDGE,5,9))
	option.add_theme_stylebox_override("hover",skin(Color("#303034"),ORANGE.darkened(0.35),5,9))
	option.add_theme_stylebox_override("pressed",skin(Color("#30231e"),ORANGE,5,9))
	option.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,5,9))
	option.add_theme_color_override("font_color",INK)
	option.add_theme_color_override("font_hover_color",INK)
	option.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	var popup:=option.get_popup()
	popup.add_theme_stylebox_override("panel",skin(Color("#242427"),EDGE,5,8))
	popup.add_theme_stylebox_override("hover",skin(Color("#38271f"),ORANGE.darkened(0.4),3,5))
	popup.add_theme_color_override("font_color",INK)
	popup.add_theme_color_override("font_hover_color",INK)

func weight_column(control: Control,key: String) -> void:
	control.size_flags_horizontal=Control.SIZE_EXPAND_FILL if COLUMN_FLEX.has(key) else Control.SIZE_FILL
	if COLUMN_FLEX.has(key): control.size_flags_stretch_ratio=float(COLUMN_FLEX[key])

func stat_chip(parent: Control,caption: String,value: String,tint: Color=INK) -> void:
	var frame:=PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var st:=skin(Color("#202023"),EDGE,5,9)
	st.content_margin_top=5
	st.content_margin_bottom=5
	frame.add_theme_stylebox_override("panel",st)
	parent.add_child(frame)
	var content:=vbox(frame,1)
	txt(content,caption,10,MUTED,0,true)
	txt(content,value,17,tint,0,true)

func metric_text(p: Dictionary,key: String,format: String) -> String:
	if p.get(key)==null: return "—"
	var covered:=int(p.get("adr_sample",p.get("sample",0))) if key=="adr" else int(p.get("sample",0))
	return (format%float(p[key]))+("*" if covered<int(p.get("played",0)) else "")

func card(parent: Control, gap: int = 8, accent: Color = EDGE) -> VBoxContainer:
	var frame := PanelContainer.new()
	var s := skin(SURFACE,accent,7,13)
	s.content_margin_top=9
	s.content_margin_bottom=9
	frame.add_theme_stylebox_override("panel",s)
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(frame)
	return vbox(frame,gap)
func medal(rank: int) -> Color:
	return GOLD if rank==1 else Color("#c9d0d7") if rank==2 else Color("#d49a74") if rank==3 else MUTED
func level(elo: int) -> int:
	var bounds := [2150,2385,2620,2855,3000,3235,3470,3705,3940,4175]
	for i in range(bounds.size()):
		if elo<=bounds[i]: return i+10
	return 20
func badge(parent: Control, elo: int) -> void:
	var factory: Callable=season.get("badge_factory",Callable())
	if factory.is_valid():
		parent.add_child(factory.call(elo))
		return
	var n := level(elo)
	var col := GOLD if n==20 else Color("#58d4e4") if n>=18 else ORANGE
	var path := "res://assets/faceit/levels/%d.svg"%n
	if ResourceLoader.exists(path,"Texture2D"):
		var icon := TextureRect.new()
		icon.texture=load(path)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size=Vector2(27,27)
		parent.add_child(icon)
		return
	var p := PanelContainer.new()
	p.custom_minimum_size=Vector2(27,27)
	p.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel",skin(BG,col,14,0))
	parent.add_child(p)
	var l := txt(p,str(n),14,col,0,true)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
# Use the same account-specific art in the table and the summary cards.
func portrait(parent: Control, p: Dictionary, extent: int) -> void:
	var factory: Callable=season.get("avatar_factory",Callable())
	if not factory.is_valid(): return
	var texture: Texture2D=factory.call(p)
	if texture==null: return
	var photo:=TextureRect.new()
	photo.texture=texture
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.custom_minimum_size=Vector2(extent,extent)
	photo.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(photo)

# A single sort state drives both the header buttons and the compact selector.
func select_sort(key: String, toggle: bool = true) -> void:
	if not key in SORT_KEYS: return
	if sort_key==key and toggle:
		descending=not descending
	else:
		sort_key=key
		descending=not key in ["rank","name","role","gap"]
	sync_sort_controls()
	filter_rows()

func sync_sort_controls() -> void:
	sort_picker.select(SORT_KEYS.find(sort_key))
	sort_direction.text="↓" if descending else "↑"
	for key in header_buttons:
		var b: Button=header_buttons[key]
		var selected: bool=key==sort_key
		b.text=str(header_captions[key])+(" ↓" if descending else " ↑") if selected else str(header_captions[key])
		b.add_theme_color_override("font_color",ORANGE if selected else MUTED)
		b.add_theme_stylebox_override("normal",skin(Color("#35251e"),ORANGE.darkened(0.55),4,0) if selected else StyleBoxEmpty.new())
		b.tooltip_text=str(header_hints[key])+" · нажми для сортировки"+(" · "+("по убыванию" if descending else "по возрастанию") if selected else "")

func sort_header(parent: Control, caption: String, key: String, width: int, hint: String, expand: bool = false) -> void:
	var b:=Button.new()
	b.text=caption
	b.custom_minimum_size=Vector2(width,28)
	b.clip_text=true
	b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT if expand else HORIZONTAL_ALIGNMENT_CENTER
	weight_column(b,key)
	b.add_theme_font_size_override("font_size",12)
	b.add_theme_font_override("font",bold)
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover",skin(Color("#303030"),EDGE,4,0))
	b.add_theme_stylebox_override("pressed",skin(Color("#35271f"),ORANGE,4,0))
	b.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,4,0))
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",ORANGE)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(func(): select_sort(key))
	parent.add_child(b)
	header_buttons[key]=b
	header_captions[key]=caption
	header_hints[key]=hint

func compact_fact(parent: Control, caption: String, value: String, tint: Color=INK) -> void:
	var frame:=PanelContainer.new()
	frame.add_theme_stylebox_override("panel",skin(Color("#1c1c1f"),EDGE,5,12))
	frame.custom_minimum_size=Vector2(124,48)
	parent.add_child(frame)
	var c:=vbox(frame,1)
	txt(c,caption,10,MUTED,0,true)
	txt(c,value,19,tint,0,true)

func summary(parent: Control) -> void:
	var live:=bool(season.get("live",true))
	compact_fact(parent,"ДО КОНЦА СЕЗОНА" if live else "СЕЗОН","%d дней"%int(season.get("days_left",0)) if live else "Завершён",ORANGE)
	compact_fact(parent,"УЧАСТНИКИ",str(season.get("eligible",rows.size())))
	compact_fact(parent,"ПОРОГ ТОП-20","%d ELO"%int(rows[19].elo) if rows.size()>=20 else "—",GOLD)
	compact_fact(parent,"МОЁ МЕСТО","#%s"%str(season.get("personal",{}).get("rank","—")) if not season.get("personal",{}).is_empty() else "—",INK)

func select_preview(p: Dictionary) -> void:
	selected_row=p
	selected_id=str(p.get("id",""))
	update_inspector()
	if size.x<1450.0:
		narrow_inspect=true
		adapt()
	else:
		render_page()

func comparison_line(parent: Control, p: Dictionary, own: Dictionary, key: String, caption: String, fmt: String) -> void:
	var r:=hbox(parent,4)
	var l:=txt(r,caption,12,MUTED,0,true)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var val:=txt(r,metric_text(p,key,fmt),14,INK,53,true)
	val.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var diff: String="—"
	var tint:=MUTED
	if p.get(key)!=null and own.get(key)!=null:
		var d:=float(p[key])-float(own[key])
		diff=("%+.2f" if key=="kdr" else "%+.1f")%d
		if metric_text(p,key,fmt).ends_with("*") or metric_text(own,key,fmt).ends_with("*"): diff+="*"
		tint=GREEN if d>0.0 else RED if d<0.0 else MUTED
	var change:=txt(r,diff,12,tint,58,true)
	change.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func update_inspector() -> void:
	if not is_instance_valid(inspector): return
	for child in inspector.get_children():
		inspector.remove_child(child)
		child.queue_free()
	var p:=selected_row
	if p.is_empty():
		txt(inspector,"Выбери игрока в таблице",14,MUTED)
		return
	var head:=hbox(inspector,8)
	portrait(head,p,44)
	var identity:=vbox(head,1)
	var n:=txt(identity,str(p.get("name","—")),23,INK,0,true)
	n.clip_text=true
	n.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	txt(identity,"#%03d  ·  %s"%[int(p.get("rank",0)),str(p.get("role","—"))],12,MUTED)
	var elo_row:=hbox(inspector,6)
	badge(elo_row,int(p.get("elo",0)))
	txt(elo_row,"%d ELO"%int(p.get("elo",0)),22,ORANGE,0,true)
	flex(elo_row)
	txt(elo_row,"%+d"%int(p.get("gain",0)),15,GREEN if int(p.get("gain",0))>=0 else RED,0,true)
	var outcomes:=int(p.get("wins",0))+int(p.get("losses",0))
	if outcomes>0:
		var w:=hbox(inspector,4)
		txt(w,"%d W"%int(p.get("wins",0)),12,GREEN,0,true)
		flex(w)
		var wl_partial:=not bool(p.get("wl_full",false)) and int(p.get("sample",0))<int(p.get("played",0))
		txt(w,"%.1f%%%s"%[100.0*int(p.get("wins",0))/outcomes,"*" if wl_partial else ""],13,INK,0,true)
		flex(w)
		txt(w,"%d L"%int(p.get("losses",0)),12,RED,0,true)
		var bar:=ProgressBar.new()
		bar.show_percentage=false
		bar.max_value=outcomes
		bar.value=int(p.get("wins",0))
		bar.custom_minimum_size.y=5
		bar.add_theme_stylebox_override("background",skin(Color("#5a292d"),Color("#5a292d"),2,0))
		bar.add_theme_stylebox_override("fill",skin(GREEN,GREEN,2,0))
		inspector.add_child(bar)
	var compare:=hbox(inspector,4)
	var label:=txt(compare,"СРАВНЕНИЕ С ТОБОЙ",11,MUTED,0,true)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	txt(compare,"Δ",11,MUTED,58,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var own: Dictionary=season.get("personal",{})
	comparison_line(inspector,p,own,"adr","ADR","%.1f")
	comparison_line(inspector,p,own,"avg_kills","AVG KILLS","%.1f")
	comparison_line(inspector,p,own,"kdr","KDR","%.2f")
	txt(inspector,"Доступно матчей: %d / %d"%[int(p.get("sample",0)),int(p.get("played",0))],11,MUTED)
	var coverage:=txt(inspector,"* — сравнение по неполным данным",11,MUTED)
	coverage.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var factory: Callable=season.get("profile_factory",Callable())
	if factory.is_valid():
		var open_button: Button=factory.call(p)
		open_button.text="Открыть профиль  →"
		open_button.custom_minimum_size.y=34
		open_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		inspector.add_child(open_button)
	else:
		var open_button:=btn(inspector,"Открыть профиль  →",func(): pass,true)
		open_button.disabled=true
		open_button.tooltip_text="В макете только просмотр; полный профиль подключается в игре"

func configure(data: Array, context: Dictionary) -> void:
	rows=data.slice(0,200)
	season=context
	bold=FontVariation.new()
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=0.55
	var bg := ColorRect.new()
	bg.color=BG
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,0 if bool(season.get("embedded",false)) else 18)
	root=vbox(margin,6)
	if not bool(season.get("embedded",false)):
		var nav:=hbox(root,8)
		btn(nav,"‹ FACEIT",func(): back_requested.emit())
		txt(nav,"/  СЕЗОННЫЙ РЕЙТИНГ",12,MUTED,0,true)
		flex(nav)
		txt(nav,"КОНЦЕПТ / ДЕМО-ДАННЫЕ",11,MUTED,0,true)
		var heading:=hbox(root,10)
		var copy:=vbox(heading,1)
		txt(copy,"СЕЗОН %02d   ·   FACEIT"%int(season.get("number",1)),12,ORANGE,0,true)
		txt(copy,"Сезонный рейтинг",29,INK,0,true)
		txt(copy,"Минимум 10 матчей  ·  Награды за топ-20",12,MUTED)
		if get_viewport_rect().size.x>=1050:
			summary(heading)
	if bool(season.get("embedded",false)) or get_viewport_rect().size.x<1050:
		var facts:=HFlowContainer.new()
		facts.add_theme_constant_override("h_separation",6)
		facts.add_theme_constant_override("v_separation",4)
		root.add_child(facts)
		summary(facts)
	var split := hbox(root,14)
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var table := card(split,4)
	table_frame=table.get_parent() as Control
	table_frame.size_flags_stretch_ratio=4.0
	var tools := hbox(table,10)
	title=txt(tools,"РЕЙТИНГ ИГРОКОВ",17,INK,0,true)
	search=LineEdit.new()
	search.placeholder_text="Ник или #место"
	search.clear_button_enabled=true
	search.tooltip_text="Например, #87 — точное место в рейтинге"
	search.custom_minimum_size=Vector2(180,36)
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.add_theme_font_size_override("font_size",14)
	search.add_theme_stylebox_override("normal",skin(Color("#121214"),EDGE,5,10))
	search.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,5,10))
	search.text=str(season.get("view_state",{}).get("query",""))
	search.text_changed.connect(func(_value: String): filter_rows())
	tools.add_child(search)
	jump_button=btn(tools,"Моё место",func(): jump_to_me())
	jump_button.disabled=int(season.get("personal",{}).get("rank",0))<1 or int(season.get("personal",{}).get("rank",0))>rows.size()
	var sorting:=hbox(table,6)
	txt(sorting,"Сортировка",12,MUTED,0,true)
	sort_picker=OptionButton.new()
	sort_picker.custom_minimum_size=Vector2(156,30)
	sort_picker.add_theme_font_size_override("font_size",13)
	style_option(sort_picker)
	for caption in SORT_NAMES: sort_picker.add_item(caption)
	var saved: Dictionary=season.get("view_state",{})
	top_limit=int(saved.get("top_limit",200))
	if not top_limit in TOP_LIMITS: top_limit=200
	sort_key=str(saved.get("sort","rank"))
	if not sort_key in SORT_KEYS: sort_key="rank"
	descending=bool(saved.get("descending",sort_key!="rank"))
	sort_picker.select(SORT_KEYS.find(sort_key))
	sorting.add_child(sort_picker)
	sort_direction=btn(sorting,"↓" if descending else "↑",func():
		select_sort(sort_key),false,38)
	sort_direction.custom_minimum_size.y=30
	sort_direction.tooltip_text="Изменить направление сортировки"
	sort_picker.item_selected.connect(func(index: int): select_sort(SORT_KEYS[index],false))
	flex(sorting)
	txt(sorting,"Показать",12,MUTED,0,true)
	limit_picker=OptionButton.new()
	limit_picker.custom_minimum_size=Vector2(116,30)
	limit_picker.add_theme_font_size_override("font_size",13)
	style_option(limit_picker)
	for limit in TOP_LIMITS: limit_picker.add_item("Топ-%d"%limit,limit)
	limit_picker.select(TOP_LIMITS.find(top_limit))
	limit_picker.tooltip_text="Ограничить рейтинг первыми местами по ELO, затем сортировать выбранных игроков"
	limit_picker.item_selected.connect(func(index: int):
		top_limit=TOP_LIMITS[index]
		filter_rows())
	sorting.add_child(limit_picker)
	reset_button=btn(sorting,"Сброс",func(): reset_filters())
	reset_button.custom_minimum_size.y=30
	reset_button.tooltip_text="Очистить поиск, вернуть сортировку по месту и топ-200"
	var search_status:=hbox(table,6)
	search_hint=txt(search_status,"",12,MUTED)
	search_hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search_hint.clip_text=true
	expand_search=btn(search_status,"Искать в топ-200",func():
		top_limit=200
		limit_picker.select(TOP_LIMITS.find(top_limit))
		filter_rows())
	expand_search.custom_minimum_size.y=28
	expand_search.visible=false
	search_status.visible=false
	var status:=txt(table,str(season.get("status","Статистика за доступные матчи сезона · * неполные данные")),12,MUTED)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	table_scroll=ScrollContainer.new()
	table_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	table.add_child(table_scroll)
	var grid:=vbox(table_scroll,3)
	grid.custom_minimum_size.x=1060
	var header_panel:=PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel",skin(Color("#242427"),EDGE,5,0))
	grid.add_child(header_panel)
	var header := hbox(header_panel,6)
	sort_header(header,"#","rank",46,"Место в официальном рейтинге")
	sort_header(header,"ИГРОК","name",145,"Никнейм",true)
	for col in [["РОЛЬ","role",80,"Игровая роль"],["LVL","level",46,"Уровень FACEIT"],["ELO","elo",66,"Рейтинг ELO"],["ДО ЛИД.","gap",78,"Отставание от лидера"],["± ELO","gain",64,"Прирост ELO"],["ИГРЫ","played",54,"Матчи сезона"],["W/L","wins",72,"Количество побед; поражения в меню"],["WIN%","winrate",62,"Процент побед"],["ADR","adr",58,"Урон за раунд"],["AVG K","avg_kills",70,"Убийств за матч"],["KDR","kdr",58,"Убийства / смерти"]]:
		sort_header(header,str(col[0]),str(col[1]),int(col[2]),str(col[3]))
	txt(header,"ОБЗОР",10,MUTED,48,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	sync_sort_controls()
	body=vbox(grid,1)
	counter=txt(table,"",13,MUTED)
	pager=hbox(table,5)
	rail_scroll = ScrollContainer.new()
	rail_scroll.custom_minimum_size.x=316
	rail_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(rail_scroll)
	var rail := vbox(rail_scroll,10)
	var focus_card:=card(rail,7,Color("#663c29"))
	var focus_head:=hbox(focus_card,4)
	txt(focus_head,"ОБЗОР ИГРОКА",12,ORANGE,0,true)
	flex(focus_head)
	close_inspector=btn(focus_head,"‹ К таблице",func():
		narrow_inspect=false
		adapt())
	close_inspector.visible=false
	inspector=vbox(focus_card,7)
	if not rows.is_empty():
		selected_row=rows[0]
		var previous_id:=str(saved.get("selected_id",""))
		for entry in rows:
			if str(entry.id)==previous_id:
				selected_row=entry
				break
		selected_id=str(selected_row.id)
	update_inspector()
	var mine:=card(rail,6,Color("#503323"))
	txt(mine,"МОЯ ПОЗИЦИЯ",12,ORANGE,0,true)
	var p: Dictionary=season.get("personal",{})
	var my_head:=hbox(mine,7)
	portrait(my_head,p,38)
	var my_copy:=vbox(my_head,1)
	var my_name:=txt(my_copy,str(p.get("name","Нет позиции")),13,MUTED,0,true)
	my_name.clip_text=true
	my_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	txt(my_copy,"#%s"%str(p.get("rank","—")),25,INK,0,true)
	if not p.is_empty():
		var my_elo:=hbox(mine,6)
		badge(my_elo,int(p.get("elo",0)))
		txt(my_elo,"%d ELO"%int(p.get("elo",0)),18,ORANGE,0,true)
		flex(my_elo)
		txt(my_elo,"%+d"%int(p.get("gain",0)),14,GREEN if int(p.get("gain",0))>=0 else RED,0,true)
		if rows.size()>=20:
			var need:=maxi(0,int(rows[19].elo)-int(p.get("elo",0)))
			var gap_caption: String="До ELO 20-го места: +%d"%need if bool(season.get("live",true)) else "Отставание от 20-го: %d ELO"%need
			txt(mine,gap_caption if need>0 else "Порог ELO топ-20 достигнут",12,GOLD)
	rail_jump=btn(mine,"Показать меня  →",func(): jump_to_me(),true)
	rail_jump.disabled=int(p.get("rank",0))<1 or int(p.get("rank",0))>rows.size()
	var podium:=card(rail,5)
	txt(podium,"ЛИДЕРЫ СЕЗОНА",12,GOLD,0,true)
	for leader in rows.slice(0,3):
		var row:=hbox(podium,6)
		txt(row,"#%d"%int(leader.rank),15,medal(int(leader.rank)),25,true)
		portrait(row,leader,24)
		var who:=btn(row,str(leader.name),func(): select_preview(leader))
		who.alignment=HORIZONTAL_ALIGNMENT_LEFT
		who.clip_text=true
		who.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		who.custom_minimum_size.y=28
		who.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		txt(row,str(leader.elo),16,medal(int(leader.rank)),0,true)
	player_selected.connect(func(id: String):
		for entry in rows:
			if str(entry.id)==id:
				select_preview(entry)
				break)
	ready_layout=true
	per_page=10
	if get_viewport_rect().size.y>=1000: per_page=20
	page=floori(float(maxi(0,int(saved.get("offset",0))))/per_page)
	resized.connect(adapt)
	adapt()
func adapt() -> void:
	if not ready_layout: return
	var wide:=size.x>=1450.0
	if wide: narrow_inspect=false
	rail_scroll.visible=wide or narrow_inspect
	table_frame.visible=wide or not narrow_inspect
	rail_scroll.size_flags_horizontal=Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	close_inspector.visible=not wide and narrow_inspect
	var next := 20 if (get_viewport_rect().size.y if bool(season.get("embedded",false)) else size.y)>=1000.0 else 10
	var first := page*per_page
	per_page=next
	page=floori(float(first)/per_page)
	filter_rows(false)
func sort_value(p: Dictionary) -> Variant:
	if sort_key=="name": return str(p.get("name","")).to_lower()
	if sort_key=="role": return str(p.get("role","—")) if str(p.get("role","—"))!="—" else null
	if sort_key=="gap": return int(rows[0].elo)-int(p.elo) if not rows.is_empty() else null
	if sort_key=="level":
		var factory: Callable=season.get("level_factory",Callable())
		return factory.call(int(p.elo)) if factory.is_valid() else level(int(p.elo))
	if sort_key=="winrate":
		if not p.has("wins") or not p.has("losses"): return null
		var games:=int(p["wins"])+int(p["losses"])
		return float(p["wins"])/games if games>0 else null
	return p.get(sort_key)
func filter_rows(reset: bool = true) -> void:
	if reset:
		page=0
		table_scroll.scroll_vertical=0
	var q := search.text.strip_edges().to_lower()
	var scope:=rows.slice(0,top_limit)
	filtered=scope.filter(func(p): return matches_query(p,q))
	outside_count=0
	if not q.is_empty() and top_limit<rows.size():
		for p in rows.slice(top_limit):
			if matches_query(p,q): outside_count+=1
	expand_search.visible=outside_count>0
	search_hint.text="Ещё %d за пределами топ-%d"%[outside_count,top_limit] if outside_count>0 else ""
	(search_hint.get_parent() as Control).visible=outside_count>0
	reset_button.disabled=q.is_empty() and top_limit==200 and sort_key=="rank" and not descending
	filtered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var av: Variant=sort_value(a)
		var bv: Variant=sort_value(b)
		if av==null: return bv==null and int(a.rank)<int(b.rank)
		if bv==null: return true
		if av==bv: return int(a.rank)<int(b.rank)
		if av is String and bv is String:
			var cmp: int=av.naturalnocasecmp_to(bv)
			if cmp==0: return int(a.rank)<int(b.rank)
			return cmp>0 if descending else cmp<0
		return av>bv if descending else av<bv)
	render_page()
func matches_query(p: Dictionary,q: String) -> bool:
	if q.is_empty(): return true
	if q.begins_with("#"):
		var number:=q.trim_prefix("#").strip_edges()
		return number.is_valid_int() and int(number)==int(p.rank)
	return str(p.name).to_lower().contains(q) or (q.is_valid_int() and int(q)==int(p.rank))

func reset_filters() -> void:
	search.text=""
	top_limit=200
	limit_picker.select(TOP_LIMITS.find(top_limit))
	sort_key="rank"
	descending=false
	sync_sort_controls()
	filter_rows()

func jump_to_me() -> void:
	if narrow_inspect:
		narrow_inspect=false
		adapt()
	var own_rank:=int(season.get("personal",{}).get("rank",0))
	if own_rank<1 or own_rank>rows.size(): return
	# Expand only when necessary so a top-50 filter cannot hide the player's jump.
	if own_rank>top_limit:
		for limit in TOP_LIMITS:
			if own_rank<=limit:
				top_limit=limit
				break
		limit_picker.select(TOP_LIMITS.find(top_limit))
	search.text=""
	sort_key="rank"
	descending=false
	sync_sort_controls()
	filter_rows()
	for i in range(filtered.size()):
		if bool(filtered[i].get("active",filtered[i].get("own",false))):
			page=floori(float(i)/per_page)
			render_page()
			return
func set_page(n: int) -> void:
	page=n
	table_scroll.scroll_vertical=0
	render_page()
func render_page() -> void:
	for node in body.get_children(): body.remove_child(node); node.queue_free()
	for node in pager.get_children(): pager.remove_child(node); node.queue_free()
	var pages := maxi(1,ceili(float(filtered.size())/per_page))
	page=clampi(page,0,pages-1)
	var first := page*per_page
	var last := mini(first+per_page,filtered.size())
	var save_view: Callable=season.get("save_view",Callable())
	if save_view.is_valid(): save_view.call({"offset":first,"query":search.text,"sort":sort_key,"descending":descending,"top_limit":top_limit,"selected_id":selected_id})
	title.text="ТОП-%d FACEIT"%top_limit
	counter.text="Показано %d–%d из %d · топ-%d · %d на странице"%[first+1 if last>0 else 0,last,filtered.size(),top_limit,per_page]
	for i in range(first,last):
		var p: Dictionary=filtered[i]
		var frame := PanelContainer.new()
		var own := bool(p.get("active",p.get("own",false)))
		var rank := int(p.rank)
		var row_fill:=Color("#30231d") if own else Color("#202023") if i%2==0 else Color("#1c1c1e")
		if rank<=3 and not own: row_fill=Color("#202023").lerp(medal(rank),0.11)
		var skin_box := skin(row_fill,ORANGE if own or str(p.id)==selected_id else Color("#29292c"),4,0)
		if rank<=3 and not own and str(p.id)!=selected_id: skin_box.border_color=medal(rank).darkened(0.47)
		frame.add_theme_stylebox_override("panel",skin_box)
		frame.custom_minimum_size.y=32
		body.add_child(frame)
		var r := hbox(frame,6)
		var rank_label:=txt(r,"#%03d"%rank,14,medal(rank),46,true)
		rank_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var factory: Callable=season.get("profile_factory",Callable())
		var name: Button
		if factory.is_valid():
			name=factory.call(p)
		else:
			name=Button.new()
			name.text=str(p.name)
			var avatar_factory: Callable=season.get("avatar_factory",Callable())
			if avatar_factory.is_valid():
				name.icon=avatar_factory.call(p)
				name.expand_icon=true
				name.add_theme_constant_override("icon_max_width",26)
			name.pressed.connect(func(): player_selected.emit(str(p.id)))
		if own: name.text+=" · ВЫ"
		name.alignment=HORIZONTAL_ALIGNMENT_LEFT
		name.clip_text=true
		name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		name.custom_minimum_size.x=145
		name.add_theme_constant_override("h_separation",7)
		name.add_theme_color_override("icon_disabled_color",Color.WHITE)
		weight_column(name,"name")
		name.add_theme_font_size_override("font_size",14)
		name.add_theme_font_override("font",bold)
		name.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		name.add_theme_stylebox_override("hover",skin(Color("#333034"),ORANGE.darkened(0.35),4,0))
		name.add_theme_stylebox_override("pressed",skin(Color("#38271f"),ORANGE,4,0))
		name.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,ORANGE,4,0))
		name.add_theme_color_override("font_color",ORANGE if own else INK)
		r.add_child(name)
		var role := str(p.get("role","—"))
		txt(r,role,11,p.get("role_color",Color("#af9be8")),80,true)
		var rank_box := hbox(r,0)
		rank_box.custom_minimum_size.x=46
		rank_box.size_flags_horizontal=Control.SIZE_FILL
		rank_box.alignment=BoxContainer.ALIGNMENT_CENTER
		badge(rank_box,int(p.elo))
		txt(r,str(p.elo),16,ORANGE,66,true)
		var delta := int(rows[0].elo)-int(p.elo) if not rows.is_empty() else 0
		txt(r,"Лидер" if delta==0 else "−%d"%delta,12,GOLD if delta==0 else MUTED,78)
		txt(r,"%+d"%int(p.gain),13,GREEN if int(p.gain)>=0 else RED,64,true)
		txt(r,str(p.played),13,MUTED,54)
		var sample:=int(p.get("sample",0))
		var partial:=sample<int(p.played)
		var suffix: String="*" if partial else ""
		var wl_suffix: String="" if bool(p.get("wl_full",false)) else suffix
		var adr_suffix: String="*" if int(p.get("adr_sample",sample))<int(p.played) else ""
		var wl:=txt(r,"%d/%d%s"%[int(p.get("wins",0)),int(p.get("losses",0)),wl_suffix] if p.has("wins") else "—",12,INK,72)
		var total_wl:=int(p.get("wins",0))+int(p.get("losses",0))
		var win_percent:=txt(r,"%.1f%%%s"%[100.0*int(p.get("wins",0))/total_wl,wl_suffix] if total_wl>0 else "—",12,GREEN if total_wl>0 and int(p.get("wins",0))*2>=total_wl else RED if total_wl>0 else MUTED,62,true)
		var adr:=txt(r,"%.1f%s"%[float(p["adr"]),adr_suffix] if p.get("adr")!=null else "—",13,INK,58)
		var avg:=txt(r,"%.1f%s"%[float(p["avg_kills"]),suffix] if p.get("avg_kills")!=null else "—",13,INK,70)
		var kd:=txt(r,"%.2f%s"%[float(p["kdr"]),suffix] if p.get("kdr")!=null else "—",13,INK,58)
		var outcomes:=int(p.get("wins",0))+int(p.get("losses",0))
		var wl_note: String=" · %.1f%% побед"%(100.0*int(p.get("wins",0))/outcomes) if outcomes>0 else ""
		wl.tooltip_text="Победы / поражения. Доступно: %d / %d матчей."%[int(p.played) if bool(p.get("wl_full",false)) else sample,int(p.played)]+wl_note
		if outcomes>0:
			wl.add_theme_color_override("font_color",GREEN if int(p.get("wins",0))>int(p.get("losses",0)) else RED if int(p.get("wins",0))<int(p.get("losses",0)) else MUTED)
		adr.tooltip_text="Средний урон за раунд. Матчей с уроном: %d / %d."%[int(p.get("adr_sample",sample)),int(p.played)]
		avg.tooltip_text="Убийств за матч. Доступно: %d / %d."%[sample,int(p.played)]
		kd.tooltip_text="Убийства / смерти. Доступно: %d / %d."%[sample,int(p.played)]
		var inspect_button:=btn(r,"›",func(): select_preview(p),str(p.id)==selected_id,48)
		inspect_button.custom_minimum_size=Vector2(48,28)
		inspect_button.tooltip_text="Сравнить статистику игрока со своей"
		win_percent.tooltip_text=wl.tooltip_text
		var keys:= ["rank","name","role","level","elo","gap","gain","played","wins","winrate","adr","avg_kills","kdr","inspect"]
		for column in range(r.get_child_count()):
			var cell:=r.get_child(column) as Control
			var key: String=keys[column]
			weight_column(cell,key)
			if cell is Label:
				cell.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				cell.clip_text=true
				if sort_key==key and key in ["adr","avg_kills","kdr","played","gap"]:
					cell.add_theme_color_override("font_color",Color("#ffd1b9"))
	if filtered.is_empty():
		var empty:=txt(body,"Пока нет участников" if rows.is_empty() else ("Нет совпадений в выбранном топе" if outside_count>0 else "По запросу ничего не найдено"),17,MUTED)
		empty.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size.y=70
	flex(pager)
	btn(pager,"‹",func(): set_page(page-1),false,42).disabled=page==0
	var previous_visible:=-1
	for n in range(pages):
		if pages>10 and n!=0 and n!=pages-1 and absi(n-page)>2: continue
		if previous_visible>=0 and n>previous_visible+1: txt(pager,"…",14,MUTED)
		btn(pager,str(n+1),func(): set_page(n),n==page,34)
		previous_visible=n
	btn(pager,"›",func(): set_page(page+1),false,42).disabled=page==pages-1
	flex(pager)
