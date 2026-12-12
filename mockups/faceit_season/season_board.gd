extends Control
## Reusable view: consumes ranked rows, never changes career or awards.
signal player_selected(id: String)
signal back_requested
const BG = Color("#121212")
const SURFACE = Color("#1b1b1b")
const EDGE = Color("#303030")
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
const SORT_KEYS := ["rank","elo","gain","played","wins","winrate","adr","avg_kills","kdr"]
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
func card(parent: Control, gap: int = 8, accent: Color = EDGE) -> VBoxContainer:
	var frame := PanelContainer.new()
	var s := skin(SURFACE,accent,8,16)
	s.content_margin_top=12
	s.content_margin_bottom=12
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
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,0 if bool(season.get("embedded",false)) else 24)
	root=vbox(margin,12)
	if not bool(season.get("embedded",false)):
		var nav := hbox(root,10)
		btn(nav,"‹  FACEIT",func(): back_requested.emit())
		txt(nav,"/   СЕЗОННЫЙ РЕЙТИНГ",14,MUTED,0,true)
		flex(nav)
		txt(nav,"МАКЕТ  /  ДЕМО-ДАННЫЕ",12,MUTED,0,true)
		var heading := hbox(root,16)
		var copy := vbox(heading,2)
		txt(copy,"СЕЗОН %02d   /   ТЕКУЩАЯ ГОНКА"%int(season.get("number",1)),13,ORANGE,0,true)
		txt(copy,"Топ-200 FACEIT",36,INK,0,true)
		txt(copy,"Рейтинг по итоговому ELO · от 10 матчей за сезон",14,MUTED)
		var tabs := hbox(heading,6)
		tabs.size_flags_horizontal=Control.SIZE_SHRINK_END
		tabs.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		btn(tabs,"Рейтинг",func(): search.text=""; filter_rows(),true)
		btn(tabs,"Мой результат",func(): jump_to_me())
		var archive := btn(tabs,"Архив",func(): pass)
		archive.disabled=true
		archive.tooltip_text="Архив подключается к игровым данным после согласования"
	var split := hbox(root,14)
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	var table := card(split,7)
	table.get_parent().size_flags_stretch_ratio=4.0
	var tools := hbox(table,10)
	title=txt(tools,"РЕЙТИНГ ИГРОКОВ",17,INK,0,true)
	search=LineEdit.new()
	search.placeholder_text="Поиск по нику или месту"
	search.custom_minimum_size=Vector2(180,36)
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search.add_theme_font_size_override("font_size",14)
	search.add_theme_stylebox_override("normal",skin(BG,EDGE,5,10))
	search.text=str(season.get("view_state",{}).get("query",""))
	search.text_changed.connect(func(_value: String): filter_rows())
	tools.add_child(search)
	var jump:=btn(tools,"Моё место",func(): jump_to_me())
	jump.disabled=int(season.get("personal",{}).get("rank",0))<1 or int(season.get("personal",{}).get("rank",0))>rows.size()
	var sorting:=hbox(table,6)
	txt(sorting,"Сортировка",12,MUTED,0,true)
	sort_picker=OptionButton.new()
	sort_picker.custom_minimum_size=Vector2(156,30)
	sort_picker.add_theme_font_size_override("font_size",13)
	for caption in ["Место","ELO","Прирост ELO","Матчи","Победы","Процент побед","ADR","AVG KILLS","KDR"]: sort_picker.add_item(caption)
	var saved: Dictionary=season.get("view_state",{})
	sort_key=str(saved.get("sort","rank"))
	if not sort_key in SORT_KEYS: sort_key="rank"
	descending=bool(saved.get("descending",sort_key!="rank"))
	sort_picker.select(SORT_KEYS.find(sort_key))
	sorting.add_child(sort_picker)
	sort_direction=btn(sorting,"↓" if descending else "↑",func():
		descending=not descending
		sort_direction.text="↓" if descending else "↑"
		filter_rows(),false,38)
	sort_direction.custom_minimum_size.y=30
	sort_direction.tooltip_text="Изменить направление сортировки"
	sort_picker.item_selected.connect(func(index: int):
		sort_key=SORT_KEYS[index]
		descending=sort_key!="rank"
		sort_direction.text="↓" if descending else "↑"
		filter_rows())
	flex(sorting)
	txt(sorting,"Места по ELO не меняются",12,MUTED)
	var status:=txt(table,str(season.get("status","Статистика за доступные матчи сезона · * неполные данные")),12,MUTED)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	table_scroll=ScrollContainer.new()
	table_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	table.add_child(table_scroll)
	var grid:=vbox(table_scroll,4)
	grid.custom_minimum_size.x=925
	var header := hbox(grid,6)
	txt(header,"#",12,MUTED,46,true)
	var player := txt(header,"ИГРОК",12,MUTED,145,true)
	player.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	player.size_flags_stretch_ratio=2.2
	for col in [["РОЛЬ",74],["LVL",34],["ELO",66],["ДО ЛИД.",74],["± ELO",56],["ИГРЫ",44],["W/L",72],["ADR",56],["AVG K",60],["KDR",54]]:
		var heading:=txt(header,col[0],12,MUTED,col[1],true)
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if str(col[0])!="LVL":
			heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			heading.size_flags_stretch_ratio=0.8
	body=vbox(grid,1)
	counter=txt(table,"",13,MUTED)
	pager=hbox(table,5)
	rail_scroll = ScrollContainer.new()
	rail_scroll.custom_minimum_size.x=278
	rail_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(rail_scroll)
	var rail := vbox(rail_scroll,10)
	var season_card := card(rail,9)
	var live:=bool(season.get("live",true))
	txt(season_card,"ТЕКУЩИЙ СЕЗОН" if live else "ИТОГИ СЕЗОНА",12,ORANGE,0,true)
	txt(season_card,"%d дней"%int(season.get("days_left",0)) if live else "Завершён",30,INK,0,true)
	txt(season_card,"до завершения сезона" if live else "Результаты до сброса ELO",14,MUTED)
	var progress := ProgressBar.new()
	progress.max_value=int(season.get("days_total",180))
	progress.value=progress.max_value-int(season.get("days_left",0))
	progress.show_percentage=false
	progress.custom_minimum_size.y=7
	progress.add_theme_stylebox_override("background",skin(Color("#303030"),EDGE,4,0))
	progress.add_theme_stylebox_override("fill",skin(ORANGE,ORANGE,4,0))
	season_card.add_child(progress)
	progress.visible=live
	txt(season_card,"%d участников сезона"%int(season.get("eligible",rows.size())),14,MUTED)
	var podium := card(rail,10)
	txt(podium,"ЛИДЕРЫ СЕЗОНА",13,GOLD,0,true)
	for p in rows.slice(0,3):
		var r := hbox(podium,8)
		txt(r,"#%d"%int(p.rank),17,medal(int(p.rank)),28,true)
		portrait(r,p,30)
		var name := txt(r,str(p.name),14,INK,0,true)
		name.clip_text=true
		name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		txt(r,str(p.elo),16,ORANGE,0,true)
	var mine := card(rail,8,ORANGE.darkened(0.5))
	txt(mine,"МОЯ ПОЗИЦИЯ",12,ORANGE,0,true)
	var p: Dictionary=season.get("personal",{})
	var identity:=hbox(mine,10)
	portrait(identity,p,44)
	var identity_copy:=vbox(identity,1)
	var personal_name:=txt(identity_copy,str(p.get("name","Нет позиции")),14,MUTED,0,true)
	personal_name.clip_text=true
	personal_name.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	txt(identity_copy,"#%s"%str(p.get("rank","—")),30,INK,0,true)
	txt(mine,"%s ELO   ·   %+d"%[str(p.get("elo","—")),int(p.get("gain",0))],16,GREEN,0,true)
	var show_me:=btn(mine,"Показать меня в рейтинге",func(): jump_to_me(),true)
	show_me.disabled=int(p.get("rank",0))<1 or int(p.get("rank",0))>rows.size()
	if show_me.disabled: txt(mine,"Нет места в этой таблице",12,MUTED)
	var info := card(rail,7)
	txt(info,"КАК РАБОТАЕТ РЕЙТИНГ",12,MUTED,0,true)
	var note := txt(info,"Топ-200 — таблица.\nНаграды остаются для топ-20.\nПри равном ELO действуют\nправила текущего сезона.",13,MUTED)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail=txt(info,"Выбери игрока в таблице.",13,MUTED)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	player_selected.connect(func(id: String):
		for row in rows:
			if str(row.id)==id: detail.text="Выбран: %s · #%d"%[row.name,row.rank]; break)
	ready_layout=true
	per_page=10
	if get_viewport_rect().size.y>=1000: per_page=20
	page=floori(float(maxi(0,int(saved.get("offset",0))))/per_page)
	resized.connect(adapt)
	adapt()
func adapt() -> void:
	if not ready_layout: return
	rail_scroll.visible=size.x>=1360.0
	var next := 20 if (get_viewport_rect().size.y if bool(season.get("embedded",false)) else size.y)>=1000.0 else 10
	var first := page*per_page
	per_page=next
	page=floori(float(first)/per_page)
	filter_rows(false)
func sort_value(p: Dictionary) -> Variant:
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
	filtered=rows.filter(func(p): return q.is_empty() or str(p.name).to_lower().contains(q) or str(p.rank)==q.trim_prefix("#"))
	filtered.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var av: Variant=sort_value(a)
		var bv: Variant=sort_value(b)
		if av==null: return bv==null and int(a.rank)<int(b.rank)
		if bv==null: return true
		if av==bv: return int(a.rank)<int(b.rank)
		return av>bv if descending else av<bv)
	render_page()
func jump_to_me() -> void:
	search.text=""
	sort_key="rank"
	descending=false
	sort_picker.select(0)
	sort_direction.text="↑"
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
	if save_view.is_valid(): save_view.call({"offset":first,"query":search.text,"sort":sort_key,"descending":descending})
	counter.text="Показано %d–%d из %d  ·  %d на странице"%[first+1 if last>0 else 0,last,filtered.size(),per_page]
	for i in range(first,last):
		var p: Dictionary=filtered[i]
		var frame := PanelContainer.new()
		var own := bool(p.get("active",p.get("own",false)))
		var rank := int(p.rank)
		var skin_box := skin(Color("#29221d") if rank<=3 else Color("#201b18") if own else Color("#222222") if i%2==0 else SURFACE,ORANGE if own else Color("#292929"),4,0)
		if rank<=3 and not own: skin_box.border_color=medal(rank).darkened(0.35)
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
		name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		name.size_flags_stretch_ratio=2.2
		name.add_theme_font_size_override("font_size",14)
		name.add_theme_font_override("font",bold)
		name.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		name.add_theme_stylebox_override("hover",skin(Color("#333333"),ORANGE,4,0))
		name.add_theme_color_override("font_color",ORANGE if own else INK)
		r.add_child(name)
		var role := str(p.get("role","—"))
		txt(r,role,11,p.get("role_color",Color("#af9be8")),74,true)
		var rank_box := hbox(r,0)
		rank_box.custom_minimum_size.x=34
		rank_box.size_flags_horizontal=Control.SIZE_FILL
		rank_box.alignment=BoxContainer.ALIGNMENT_CENTER
		badge(rank_box,int(p.elo))
		txt(r,str(p.elo),16,ORANGE,66,true)
		var delta := int(rows[0].elo)-int(p.elo) if not rows.is_empty() else 0
		txt(r,"Лидер" if delta==0 else "−%d"%delta,12,GOLD if delta==0 else MUTED,74)
		txt(r,"%+d"%int(p.gain),13,GREEN if int(p.gain)>=0 else RED,56,true)
		txt(r,str(p.played),13,MUTED,44)
		var sample:=int(p.get("sample",0))
		var partial:=sample<int(p.played)
		var suffix: String="*" if partial else ""
		var wl_suffix: String="" if bool(p.get("wl_full",false)) else suffix
		var adr_suffix: String="*" if int(p.get("adr_sample",sample))<int(p.played) else ""
		var wl:=txt(r,"%d/%d%s"%[int(p.get("wins",0)),int(p.get("losses",0)),wl_suffix] if p.has("wins") else "—",12,INK,72)
		var adr:=txt(r,"%.1f%s"%[float(p["adr"]),adr_suffix] if p.get("adr")!=null else "—",13,INK,56)
		var avg:=txt(r,"%.1f%s"%[float(p["avg_kills"]),suffix] if p.get("avg_kills")!=null else "—",13,INK,60)
		var kd:=txt(r,"%.2f%s"%[float(p["kdr"]),suffix] if p.get("kdr")!=null else "—",13,INK,54)
		wl.tooltip_text="Победы / поражения. Доступно: %d / %d матчей."%[int(p.played) if bool(p.get("wl_full",false)) else sample,int(p.played)]
		adr.tooltip_text="Средний урон за раунд. Матчей с уроном: %d / %d."%[int(p.get("adr_sample",sample)),int(p.played)]
		avg.tooltip_text="Убийств за матч. Доступно: %d / %d."%[sample,int(p.played)]
		kd.tooltip_text="Убийства / смерти. Доступно: %d / %d."%[sample,int(p.played)]
		for cell in r.get_children():
			if cell is Label and cell!=rank_label:
				cell.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				cell.clip_text=true
				cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				cell.size_flags_stretch_ratio=0.8
	if filtered.is_empty():
		var empty:=txt(body,"Пока нет участников" if rows.is_empty() else "По запросу ничего не найдено",17,MUTED)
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
