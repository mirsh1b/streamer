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
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,24)
	root=vbox(margin,12)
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
	flex(tools)
	search=LineEdit.new()
	search.placeholder_text="Поиск по нику или месту"
	search.custom_minimum_size=Vector2(270,36)
	search.add_theme_font_size_override("font_size",14)
	search.add_theme_stylebox_override("normal",skin(BG,EDGE,5,10))
	search.text_changed.connect(func(_value: String): filter_rows())
	tools.add_child(search)
	var header := hbox(table,8)
	txt(header,"МЕСТО",12,MUTED,77,true)
	var player := txt(header,"ИГРОК",12,MUTED,0,true)
	player.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for col in [["РОЛЬ",100],["LVL",38],["ELO",82],["ДО ЛИДЕРА",124],["ПРИРОСТ",90],["ИГРЫ",54]]:
		txt(header,col[0],12,MUTED,col[1],true)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical=Control.SIZE_EXPAND_FILL
	table.add_child(sc)
	body=vbox(sc,2)
	counter=txt(table,"",13,MUTED)
	pager=hbox(table,5)
	var rail_scroll := ScrollContainer.new()
	rail_scroll.custom_minimum_size.x=316
	rail_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(rail_scroll)
	var rail := vbox(rail_scroll,10)
	var season_card := card(rail,9)
	txt(season_card,"ТЕКУЩИЙ СЕЗОН",12,ORANGE,0,true)
	txt(season_card,"%d дней"%int(season.get("days_left",0)),32,INK,0,true)
	txt(season_card,"до завершения сезона",14,MUTED)
	var progress := ProgressBar.new()
	progress.max_value=int(season.get("days_total",180))
	progress.value=progress.max_value-int(season.get("days_left",0))
	progress.show_percentage=false
	progress.custom_minimum_size.y=7
	progress.add_theme_stylebox_override("background",skin(Color("#303030"),EDGE,4,0))
	progress.add_theme_stylebox_override("fill",skin(ORANGE,ORANGE,4,0))
	season_card.add_child(progress)
	txt(season_card,"%d участников сезона"%int(season.get("eligible",rows.size())),14,MUTED)
	var podium := card(rail,10)
	txt(podium,"ЛИДЕРЫ СЕЗОНА",13,GOLD,0,true)
	for p in rows.slice(0,3):
		var r := hbox(podium,8)
		txt(r,"#%d"%int(p.rank),20,medal(int(p.rank)),36,true)
		var name := txt(r,str(p.name),18,INK,0,true)
		name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		txt(r,str(p.elo),19,ORANGE,0,true)
	var mine := card(rail,8,ORANGE.darkened(0.5))
	txt(mine,"МОЯ ПОЗИЦИЯ",12,ORANGE,0,true)
	var p: Dictionary=season.get("personal",{})
	txt(mine,"#%s"%str(p.get("rank","—")),36,INK,0,true)
	txt(mine,"%s ELO   ·   %+d"%[str(p.get("elo","—")),int(p.get("gain",0))],16,GREEN,0,true)
	btn(mine,"Показать меня в рейтинге",func(): jump_to_me(),true)
	var info := card(rail,7)
	txt(info,"КАК РАБОТАЕТ РЕЙТИНГ",12,MUTED,0,true)
	var note := txt(info,"Топ-200 — таблица.\nНаграды остаются для топ-20.\nПри равном ELO действуют\nправила текущего сезона.",14,MUTED)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail=txt(info,"Выбери игрока в таблице.",13,MUTED)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	player_selected.connect(func(id: String):
		for row in rows:
			if str(row.id)==id: detail.text="Выбран: %s · #%d"%[row.name,row.rank]; break)
	ready_layout=true
	resized.connect(adapt)
	adapt()
func adapt() -> void:
	if not ready_layout: return
	var next := 20 if size.y>=950 else 10
	var first := page*per_page
	per_page=next
	page=floori(float(first)/per_page)
	filter_rows(false)
func filter_rows(reset: bool = true) -> void:
	if reset: page=0
	var q := search.text.strip_edges().to_lower()
	filtered=rows.filter(func(p): return q.is_empty() or str(p.name).to_lower().contains(q) or str(p.rank)==q.trim_prefix("#"))
	render_page()
func jump_to_me() -> void:
	search.text=""
	filter_rows()
	for i in range(filtered.size()):
		if bool(filtered[i].get("own",false)):
			page=floori(float(i)/per_page)
			render_page()
			return
func set_page(n: int) -> void:
	page=n
	render_page()
func render_page() -> void:
	for node in body.get_children(): body.remove_child(node); node.queue_free()
	for node in pager.get_children(): pager.remove_child(node); node.queue_free()
	var pages := maxi(1,ceili(float(filtered.size())/per_page))
	page=clampi(page,0,pages-1)
	var first := page*per_page
	var last := mini(first+per_page,filtered.size())
	counter.text="Показано %d–%d из %d  ·  %d на странице"%[first+1 if last>0 else 0,last,filtered.size(),per_page]
	for i in range(first,last):
		var p: Dictionary=filtered[i]
		var frame := PanelContainer.new()
		var own := bool(p.get("own",false))
		var rank := int(p.rank)
		var s := skin(Color("#29221d") if rank<=3 else Color("#201b18") if own else Color("#222222") if i%2==0 else SURFACE,ORANGE if own else Color("#292929"),4,0)
		if rank<=3: s.border_width_left=3; s.border_color=medal(rank).darkened(0.35)
		frame.add_theme_stylebox_override("panel",s)
		frame.custom_minimum_size.y=34 if per_page==20 else 30
		body.add_child(frame)
		var r := hbox(frame,8)
		txt(r,"  %03d"%rank,15,medal(rank),76,true)
		var avatar := PanelContainer.new()
		avatar.custom_minimum_size=Vector2(25,25)
		avatar.size_flags_vertical=Control.SIZE_SHRINK_CENTER
		avatar.add_theme_stylebox_override("panel",skin(Color("#34302d") if rank<=3 else Color("#303136"),EDGE,5,0))
		r.add_child(avatar)
		var initials := txt(avatar,str(p.name).left(2).to_upper(),11,medal(rank),0,true)
		initials.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var name := Button.new()
		name.text=str(p.name)+("  ·  ВЫ" if own else "")
		name.alignment=HORIZONTAL_ALIGNMENT_LEFT
		name.clip_text=true
		name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		name.add_theme_font_size_override("font_size",15)
		name.add_theme_font_override("font",bold)
		name.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		name.add_theme_stylebox_override("hover",skin(Color("#333333"),ORANGE,4,0))
		name.add_theme_color_override("font_color",ORANGE if own else INK)
		name.pressed.connect(func(): player_selected.emit(str(p.id)))
		r.add_child(name)
		var role := str(p.get("role","—"))
		txt(r,role,12,Color("#69c6df") if role=="СНАЙПЕР" else Color("#d6a177") if role=="ЭНТРИ" else Color("#af9be8"),100,true)
		var rank_box := hbox(r,0)
		rank_box.custom_minimum_size.x=38
		rank_box.size_flags_horizontal=Control.SIZE_FILL
		badge(rank_box,int(p.elo))
		txt(r,str(p.elo),17,ORANGE,82,true)
		var delta := int(rows[0].elo)-int(p.elo) if not rows.is_empty() else 0
		txt(r,"Лидер" if delta==0 else "−%d"%delta,14,GOLD if delta==0 else MUTED,124)
		txt(r,"%+d"%int(p.gain),15,GREEN if int(p.gain)>=0 else RED,90,true)
		txt(r,str(p.played),15,MUTED,54)
	if filtered.is_empty(): txt(body,"Игроки не найдены",17,MUTED)
	flex(pager)
	btn(pager,"‹",func(): set_page(page-1),false,42).disabled=page==0
	for n in range(pages):
		if pages>10 and n!=0 and n!=pages-1 and absi(n-page)>2:
			if n==1 or n==pages-2: txt(pager,"…",14,MUTED)
			continue
		btn(pager,str(n+1),func(): set_page(n),n==page,40)
	btn(pager,"›",func(): set_page(page+1),false,42).disabled=page==pages-1
	flex(pager)
