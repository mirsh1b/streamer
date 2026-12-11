extends RefCounted
const RoleDisplay = preload("res://scripts/role_choice.gd")
const RoleWorld = preload("res://scripts/faceit_world.gd")
const L = preload("res://scripts/faceit_monthly_ladder.gd")
const Editorial = preload("res://scripts/profile_editorial.gd")
const Dates = preload("res://scripts/career_dates.gd")
const LevelBadge = preload("res://scripts/faceit_level_badge.gd")
const ORANGE := Color("#ff9251")
const GOLD := Color("#f5ce83")
const TEXT := Color("#edf1f7")
const MUTED := Color("#99a5b5")
const BLUE := Color("#8bc9ec")
const MEDALS := [Color("#f5ce83"),Color("#c7d7e8"),Color("#e9a47e")]
static var banner_texture: Texture2D

# Original scalable artwork; all text and controls remain native Godot nodes.
static func banner(p: Control) -> void:
	if banner_texture==null:
		var image:=Image.new()
		var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="1400" height="160" viewBox="0 0 1400 160"><defs><linearGradient id="b" x2="1" y2=".2"><stop stop-color="#302019"/><stop offset=".38" stop-color="#151b25"/><stop offset=".78" stop-color="#151d29"/><stop offset="1" stop-color="#39251d"/></linearGradient><linearGradient id="e"><stop stop-color="#ff9853"/><stop offset=".5" stop-color="#3a4b60"/><stop offset="1" stop-color="#ba6633"/></linearGradient></defs><rect x=".5" y=".5" width="1399" height="159" rx="8" fill="url(#b)" stroke="url(#e)"/><path d="M0 8H5V152H0Z" fill="#ff9251"/><path d="M1150 159 1260 1H1300L1190 159Z M1250 159 1360 1H1395L1285 159Z" fill="#f58c44" opacity=".075"/><path d="M1125 159 1235 1M1215 159 1325 1M1310 159 1399 32" stroke="#e98d47" stroke-opacity=".2"/><path d="M18 146H360M18 151H240" stroke="#ff9955" stroke-opacity=".14"/></svg>'
		if image.load_svg_from_string(svg)==OK: banner_texture=ImageTexture.create_from_image(image)
	if banner_texture!=null:
		var skin:=StyleBoxTexture.new()
		skin.texture=banner_texture
		for edge in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: skin.set_content_margin(edge,0)
		(p.get_parent().get_parent() as PanelContainer).add_theme_stylebox_override("panel",skin)

static func meter(ui,p: Control,value: float,tint: Color=ORANGE) -> void:
	var bar: ProgressBar=ui._progress(clampf(value,0.0,100.0),tint)
	bar.custom_minimum_size.y=7
	p.add_child(bar)

static func month_name(ui,key: int) -> String:
	var names: Array=["Январь","Февраль","Март","Апрель","Май","Июнь","Июль","Август","Сентябрь","Октябрь","Ноябрь","Декабрь"] if ui.ui_language=="ru" else ["January","February","March","April","May","June","July","August","September","October","November","December"]
	return "%s %d"%[names[posmod(key,12)],floori(float(key)/12.0)]

static func rank_chip(ui,p: Control,index: int,tint: Color) -> void:
	var box:=PanelContainer.new()
	box.custom_minimum_size=Vector2(36,26)
	box.add_theme_stylebox_override("panel",style(Color("#171f29").lerp(tint,0.20 if index<3 else 0.04),tint.darkened(0.35) if index<3 else Color("#35404e"),5))
	p.add_child(box)
	var number:=label(ui,box,"%02d"%(index+1),15,tint,true)
	number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment=VERTICAL_ALIGNMENT_CENTER

static func w(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func style(bg: Color,edge: Color,radius: int=7) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

static func label(ui,p: Control,t: String,n: int=13,c: Color=TEXT,strong: bool=false) -> Label:
	var l: Label=ui._label(t,n,c,strong)
	l.text=t
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return l

static func panel(p: Control,bg: Color=Color("#141b25"),edge: Color=Color("#303c4b"),pad: int=12) -> VBoxContainer:
	var frame:=PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel",style(bg,edge))
	p.add_child(frame)
	var margin:=MarginContainer.new()
	for k in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+k,pad)
	frame.add_child(margin)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",7)
	margin.add_child(v)
	return v

static func row(p: Control,gap: int=8) -> HBoxContainer:
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	p.add_child(h)
	return h

static func metric(ui,p: Control,head: String,value: String,tint: Color=TEXT) -> void:
	var v:=panel(p,Color("#19232f"),Color("#344354"),8)
	v.add_theme_constant_override("separation",3)
	var edge:=ColorRect.new()
	edge.color=tint.darkened(0.20)
	edge.custom_minimum_size.y=2
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.add_child(edge)
	label(ui,v,head,11,MUTED,true)
	label(ui,v,value,26,tint,true)

static func podium(ui,p: Control,rows: Array,legacy: bool,live: bool) -> void:
	var v:=panel(p,Color("#171f2a"),Color("#4d4840"),10)
	v.name="MonthlyLadderPodium"
	label(ui,v,w(ui,"PODIUM  /  THE FRONT RUNNERS","ПЬЕДЕСТАЛ  /  ЛИДЕРЫ ГОНКИ"),15,GOLD,true)
	var h:=row(v,6)
	h.alignment=BoxContainer.ALIGNMENT_CENTER
	var leader_elo:=int(rows[0].get("elo",0)) if not rows.is_empty() else 0
	for i in [1,0,2]:
		var tint: Color=MEDALS[i]
		var entry: Dictionary=rows[i] if i<rows.size() else {}
		var slot:=panel(h,Color("#161e28").lerp(tint,0.16 if i==0 else 0.08),tint.darkened(0.28 if i==0 else 0.45),5)
		slot.add_theme_constant_override("separation",3)
		slot.name="MonthlyPodium%d"%(i+1)
		var podium_frame := slot.get_parent().get_parent() as PanelContainer
		if podium_frame!=null:
			podium_frame.size_flags_vertical=Control.SIZE_SHRINK_END
			podium_frame.size_flags_stretch_ratio=1.35 if i==0 else 1.0
			podium_frame.custom_minimum_size.y=148 if i==0 else 119 if i==1 else 105
		var rank_label:=label(ui,slot,[w(ui,"01  /  GOLD","01  /  ЗОЛОТО"),w(ui,"02  /  SILVER","02  /  СЕРЕБРО"),w(ui,"03  /  BRONZE","03  /  БРОНЗА")][i],11,tint,true)
		rank_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if entry.is_empty() or entry.get("id","")=="you":
			var name_label:=label(ui,slot,w(ui,"Vacant","Свободно") if entry.is_empty() else str(entry.get("name","")),13,TEXT,true)
			name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		else:
			var b: Button=ui._profile_button(str(entry["id"]),str(entry["name"]),32,82)
			b.name="MonthlyPodiumProfile%d"%(i+1)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			b.add_theme_stylebox_override("hover",style(Color("#394654"),tint))
			slot.add_child(b)
		if not entry.is_empty():
			var preferred := _shown_role(ui,entry,live)
			var role_label := label(ui,slot,preferred,11,RoleDisplay.ink(preferred),true)
			role_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			role_label.tooltip_text=RoleDisplay.hint(preferred,ui.ui_language=="ru",false)
		var rating:=row(slot,3)
		rating.alignment=BoxContainer.ALIGNMENT_CENTER
		if not entry.is_empty(): rating.add_child(LevelBadge.make(int(entry.get("elo",650)),ui.ui_language=="ru",32))
		var elo_label:=label(ui,rating,"—" if entry.is_empty() else str(entry.get("elo","—"))+" ELO",23 if i==0 else 17,tint,true)
		elo_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var amount:=label(ui,slot,"—" if entry.is_empty() and not live else "$%d"%int(entry.get("prize",L.PRIZES[i])),13,tint,true)
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if not legacy and not entry.is_empty():
			var gap:=leader_elo-int(entry.get("elo",0))
			var delta:=label(ui,slot,w(ui,"LEADER","ЛИДЕР") if i==0 else "%+d ELO"%(-gap),11,MUTED,true)
			delta.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

static func crest(p: Control) -> void:
	var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="224" height="144" viewBox="0 0 224 144"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#fff0c4"/><stop offset=".4" stop-color="#ffb34e"/><stop offset="1" stop-color="#a44320"/></linearGradient><linearGradient id="b" x2="0" y2="1"><stop stop-color="#526174"/><stop offset="1" stop-color="#121821"/></linearGradient></defs><path d="M0 113 68 8H100L15 137H0Z M173 0H224V13L152 144H130Z" fill="#da7438" opacity=".1"/><path d="M16 121 97 0M150 144 224 18M31 144 119 11" stroke="#d47b40" stroke-opacity=".25"/><path d="M112 6 169 34 169 94 112 131 55 94 55 34Z" fill="#131a24" stroke="#875330"/><path d="M112 13 162 38 162 91 112 123 62 91 62 38Z" fill="#20232b" stroke="#d88b48" stroke-opacity=".6"/><path d="M69 35 94 50 112 19 131 50 155 35 142 84 82 84Z" fill="url(#g)" stroke="#ffd68a" stroke-width="1.5"/><path d="M69 35 112 65 82 84Z" fill="#b65a2e"/><path d="M112 19 131 50 112 65 94 50Z" fill="#ffe3a2"/><path d="M155 35 142 84 112 65Z" fill="#8e3f24"/><path d="M112 65 142 84H82Z" fill="#f2a14b"/><path d="M89 89H135L142 100H82Z" fill="url(#b)" stroke="#b7864d"/><path d="M78 104H146L151 115H73Z" fill="url(#b)" stroke="#bb7e47"/><path d="M98 109H126" stroke="#e9b86c" stroke-width="2"/><path d="M44 57H29L35 51M180 57H195L189 51M39 80H20M185 80H204" fill="none" stroke="#dd9b5b" stroke-opacity=".7"/><circle cx="112" cy="6" r="2" fill="#ffe2a3"/></svg>'
	var img:=Image.new()
	if img.load_svg_from_string(svg)!=OK: return
	var view:=TextureRect.new()
	view.texture=ImageTexture.create_from_image(img)
	view.custom_minimum_size=Vector2(150,100)
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(view)

static func cell(ui,p: Control,t: String,width: int,n: int=13,c: Color=TEXT) -> void:
	var l:=label(ui,p,t,n,c,true)
	l.custom_minimum_size.x=width
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

static func wins_cell(ui,p: Control,entry: Dictionary) -> void:
	var h:=row(p,3)
	h.custom_minimum_size.x=82
	h.alignment=BoxContainer.ALIGNMENT_CENTER
	if entry.is_empty():
		label(ui,h,"—",13,MUTED,true)
		return
	label(ui,h,str(int(entry["wins"])),14,TEXT,true)
	label(ui,h,w(ui,"of %d","из %d")%int(entry["played"]),12,MUTED)

static func board(ui,p: Control,rows: Array,eligible: int,picker: OptionButton,legacy: bool,live: bool,wide: bool) -> void:
	var v:=panel(p)
	v.name="MonthlyLadderBoard"
	v.add_theme_constant_override("separation",3)
	var title_row:=row(v)
	var heading:=VBoxContainer.new()
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_theme_constant_override("separation",2)
	title_row.add_child(heading)
	label(ui,heading,"TOP 10  /  "+w(ui,"LEADERBOARD","ЛИДЕРЫ"),20,TEXT,true)
	label(ui,heading,w(ui,"%d qualified players","%d участников в зачёте")%eligible,12,MUTED)
	if not legacy and rows.size()>=10: label(ui,heading,w(ui,"Top 10 cutoff: %d ELO","Граница топ-10: %d ELO")%int(rows[9]["elo"]),12,BLUE,true)
	picker.custom_minimum_size.x=125
	title_row.add_child(picker)
	var h:=row(v)
	cell(ui,h,"#",36,11,MUTED)
	var title:=label(ui,h,w(ui,"PLAYER","ИГРОК"),11,MUTED,true)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	cell(ui,h,w(ui,"ROLE","РОЛЬ"),68,11,MUTED)
	cell(ui,h,"ELO",96,11,ORANGE)
	if wide and not legacy: cell(ui,h,w(ui,"GAP","ДО ЛИДЕРА"),80,11,MUTED)
	cell(ui,h,w(ui,"WINS","ПОБЕДЫ"),82,11,MUTED)
	cell(ui,h,w(ui,"PRIZE","ПРИЗ"),62,11,MUTED)
	for i in range(L.PRIZES.size()):
		var entry: Dictionary=rows[i] if i<rows.size() else {}
		var tint: Color=MEDALS[i] if i<3 else MUTED
		var own: bool=entry.get("id","")=="you"
		var bg:=Color("#222b36") if i%2==0 else Color("#19222e")
		if i<3: bg=Color("#20252e").lerp(tint,0.12)
		var card:=panel(v,bg,ORANGE if own else tint.darkened(0.55) if i<3 else Color("#303945"),3)
		card.name="MonthlyRank%d"%(i+1)
		var card_frame := card.get_parent().get_parent() as PanelContainer
		var row_style := card_frame.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		if own or i<3: row_style.border_width_left=3
		card_frame.add_theme_stylebox_override("panel",row_style)
		h=row(card)
		h.custom_minimum_size.y=27
		rank_chip(ui,h,i,tint)
		if entry.is_empty():
			var name_label:=label(ui,h,w(ui,"Open position","Свободное место"),13,MUTED,true)
			name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:
			var b: Button=ui._profile_button(str(entry["id"]),str(entry["name"])+(w(ui," · YOU"," · ТЫ") if own else ""),28,100)
			b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			b.add_theme_stylebox_override("hover",style(Color("#394654"),tint))
			b.name="MonthlyProfile"+str(i+1)
			if own: b.add_theme_color_override("font_color",ORANGE)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			h.add_child(b)
		var preferred := _shown_role(ui,entry,live)
		cell(ui,h,preferred,68,11,RoleDisplay.ink(preferred))
		var rating:=row(h,4)
		rating.custom_minimum_size.x=96
		rating.alignment=BoxContainer.ALIGNMENT_CENTER
		if not entry.is_empty(): rating.add_child(LevelBadge.make(int(entry.get("elo",650)),ui.ui_language=="ru",32))
		var elo_label:=label(ui,rating,"—" if entry.is_empty() else str(entry.get("elo","—")),16,ORANGE,true)
		elo_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		if wide and not legacy:
			var gap_text: String="—" if entry.is_empty() or i==0 else "%+d"%(int(entry["elo"])-int(rows[0]["elo"]))
			cell(ui,h,gap_text,80,12,MUTED)
		wins_cell(ui,h,entry)
		var prize_text: String="—" if entry.is_empty() and not live else "$%d"%int(entry.get("prize",L.PRIZES[i]))
		cell(ui,h,prize_text,62,15,tint if i<3 else TEXT)
		var prize_label := h.get_child(-1) as Label
		Editorial.cell(prize_label,tint,i,false,i<3 or own)
	if not legacy: label(ui,v,w(ui,"Highest Elo wins. Equal Elo: stable account ID. Empty places are unpaid.","Места по Elo. При равенстве — по ID аккаунта. За незанятые места призы не начисляются."),11,MUTED)

static func build(ui) -> void:
	var c: Dictionary=ui.career
	var s:=L.state(c)
	var day:=int(c["day"])
	var current:=L.month(day)
	var key:=int(ui.get_meta("monthly_ladder_month",current))
	if key!=current and not s["archive"].has(str(key)): key=current
	var live:=key==current
	var snapshot: Dictionary=s["archive"].get(str(key),{})
	var rows: Array=L.standings(c,current,day) if live else snapshot.get("top",[])
	var own: Dictionary=s["months"].get(str(current),{}).get("you",{}).duplicate() if live else snapshot.get("own",{})
	if live:
		for entry in rows:
			if entry["id"]=="you": own=entry; break
	var own_elo:=int(L.Accounts.primary(c,"elo",650)) if live and L.Accounts.state(c)["own"].has("main") else int(own.get("elo",0))
	var width: float=ui.page_scroll.size.x
	if width<100: width=ui.get_viewport_rect().size.x-280
	var hero:=panel(ui.page_container,Color("#211d21"),Color("#a35b36"),12)
	banner(hero)
	var head:=row(hero,14)
	var intro:=VBoxContainer.new()
	intro.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(intro)
	label(ui,intro,"FACEIT   /   MONTHLY RACE",11,ORANGE,true)
	label(ui,intro,w(ui,"Monthly ladder","Ладдер месяца"),30,TEXT,true)
	label(ui,intro,month_name(ui,key)+"  ·  "+(w(ui,"ACTIVE SEASON","ГОНКА ИДЁТ") if live else w(ui,"FINAL RESULTS","ИТОГИ")),13,BLUE,true)
	if live:
		var bounds:=Dates.month_bounds(day)
		meter(ui,intro,100.0*(day-bounds.x+1)/maxi(1,bounds.y-bounds.x+1))
	var tiles:=GridContainer.new()
	tiles.columns=3 if width>=650 else 1
	tiles.add_theme_constant_override("h_separation",8)
	tiles.add_theme_constant_override("v_separation",8)
	if width>=1050:
		tiles.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tiles.size_flags_stretch_ratio=1.5
		head.add_child(tiles)
		crest(head)
	else:
		if width>=650: crest(head)
		hero.add_child(tiles)
	var pool:=0
	for prize in L.PRIZES: pool+=int(prize)
	metric(ui,tiles,w(ui,"PRIZE POOL","ПРИЗОВОЙ ФОНД"),"$%d"%pool,GOLD)
	metric(ui,tiles,w(ui,"DAYS LEFT","ДНЕЙ ДО КОНЦА") if live else w(ui,"PAID OUT","ВЫПЛАЧЕНО"),str(Dates.month_bounds(day).y-day+1) if live else "$%d"%int(snapshot.get("paid",0)),BLUE)
	metric(ui,tiles,w(ui,"YOUR ELO","ТВОЙ ELO"),str(own_elo) if own_elo>0 else "—",ORANGE)
	var body: BoxContainer=HBoxContainer.new() if width>=950 else VBoxContainer.new()
	body.add_theme_constant_override("separation",12)
	ui.page_container.add_child(body)
	var left:=VBoxContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio=1.5
	body.add_child(left)
	var right:=VBoxContainer.new()
	right.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",10)
	body.add_child(right)
	var choices: Array=[current]
	for k in s["archive"]:
		if int(k)!=current: choices.append(int(k))
	choices.sort()
	choices.reverse()
	var picker:=OptionButton.new()
	picker.name="MonthlyLadderMonth"
	for k in choices: picker.add_item(month_name(ui,int(k))+(w(ui," · LIVE"," · АКТИВНЫЙ") if int(k)==current else ""))
	picker.select(choices.find(key))
	picker.custom_minimum_size.y=34
	picker.item_selected.connect(func(i: int):
		ui.set_meta("monthly_ladder_month",choices[i])
		ui._show_page("FACEIT_MONTHLY"))
	var legacy: bool=not live and snapshot.get("ranking","")!="elo"
	if legacy:
		label(ui,left,w(ui,"Historical results: previous scoring rules; payouts unchanged.","Архив по старым правилам зачёта. Места и выплаты сохранены."),12,GOLD)
	board(ui,left,rows,rows.size() if live else int(snapshot.get("eligible",0)),picker,legacy,live,width>=1300)
	var personal:=panel(right)
	personal.name="MonthlyLadderProgress"
	label(ui,personal,w(ui,"YOUR RACE","ТВОЙ ПРОГРЕСС"),20,TEXT,true)
	var stats:=GridContainer.new()
	stats.columns=3 if width>=1250 else 2
	stats.add_theme_constant_override("h_separation",6)
	stats.add_theme_constant_override("v_separation",6)
	personal.add_child(stats)
	var played:=int(own.get("played",0))
	var rank:=int(own.get("rank",0))
	metric(ui,stats,w(ui,"RANK","МЕСТО"),"#%d"%rank if rank>0 else "—",BLUE)
	metric(ui,stats,"ELO",str(own_elo) if own_elo>0 else "—",ORANGE)
	metric(ui,stats,w(ui,"WINS / GAMES","ПОБЕДЫ / ИГРЫ"),w(ui,"%d of %d","%d из %d")%[int(own.get("wins",0)),played])
	if own_elo>0:
		var level_row:=row(personal,5)
		level_row.add_child(LevelBadge.make(own_elo,ui.ui_language=="ru",32))
		var level_label:=label(ui,level_row,w(ui,"FACEIT LEVEL %d","УРОВЕНЬ FACEIT %d")%LevelBadge.level(own_elo),13,ORANGE,true)
		level_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var wins:=int(own.get("wins",0))
	if played>0:
		var form:=row(personal)
		var summary:=label(ui,form,w(ui,"Win rate %d%%  ·  %d losses","Винрейт %d%%  ·  %d поражений")%[roundi(100.0*wins/played),maxi(0,played-wins)],12,MUTED)
		summary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if live and not L.human_eligible(c):
		label(ui,personal,w(ui,"Main account and no professional contract required.","Нужен основной аккаунт без профессионального контракта."),12,GOLD)
	elif live and L.Accounts.active_id(c)!="main":
		label(ui,personal,w(ui,"Switch to your main account to score.","Переключись на основной аккаунт для зачёта."),12,GOLD)
	elif live and played<L.MIN_MATCHES:
		label(ui,personal,w(ui,"Qualification: %d / %d matches","Допуск: %d / %d матчей")%[played,L.MIN_MATCHES],13,MUTED,true)
		personal.add_child(ui._progress(100.0*played/L.MIN_MATCHES,ORANGE))
	elif live and rank>10 and rows.size()>=10:
		var target:=int(rows[9]["elo"])+1
		label(ui,personal,w(ui,"%d ELO to overtake tenth place","До обгона 10-го места: %d ELO")%maxi(0,target-own_elo),13,MUTED,true)
		label(ui,personal,w(ui,"Target: %d ELO","Цель: %d ELO")%target,12,BLUE,true)
	elif live and rank>0:
		label(ui,personal,w(ui,"In the prize zone. Keep your position!","Ты в призовой зоне. Удержи позицию!"),13,GOLD,true)
		if rank>1:
			label(ui,personal,w(ui,"%d ELO to overtake the next position","До обгона следующего места: %d ELO")%maxi(1,int(rows[rank-2]["elo"])+1-own_elo),12,BLUE)
		if rows.size()>10:
			label(ui,personal,w(ui,"%d ELO above 11th place","Запас над 11-м местом: %d ELO")%maxi(0,own_elo-int(rows[10]["elo"])),12,MUTED)
	elif live:
		label(ui,personal,w(ui,"Not currently eligible for the standings.","Сейчас игрок не допущен к зачёту."),12,GOLD)
	elif played>0 and rank==0:
		label(ui,personal,w(ui,"Finished outside the eligible standings.","Месяц завершён без допуска к зачёту."),12,MUTED)
	var prize:=panel(personal,Color("#30251e"),Color("#a76c3d"),8)
	prize.add_theme_constant_override("separation",3)
	label(ui,prize,w(ui,"CURRENT PROJECTED PRIZE","ТЕКУЩИЙ ПРОГНОЗ ПРИЗА") if live else w(ui,"FINAL PRIZE","ИТОГОВЫЙ ПРИЗ"),11,GOLD,true)
	label(ui,prize,"$%d"%int(own.get("prize",0)),24,GOLD,true)
	if live and rank>10:
		label(ui,prize,w(ui,"Finish in the top 10 to earn at least $%d.","Заверши месяц в топ-10, чтобы получить минимум $%d.")%int(L.PRIZES[-1]),11,MUTED)
	elif live and rank>0 and rank<=10:
		label(ui,prize,w(ui,"Based on the current standings, not a guaranteed payout.","Прогноз по текущим местам. Выплата не гарантирована."),11,MUTED)
	podium(ui,right,rows,legacy,live)
	var foot: BoxContainer=HBoxContainer.new() if width>=1250 else VBoxContainer.new()
	foot.add_theme_constant_override("separation",8)
	right.add_child(foot)
	var rules:=panel(foot)
	label(ui,rules,w(ui,"RULES","ПРАВИЛА"),17,TEXT,true)
	for item in [w(ui,"Ranking by current ELO","Места по текущему Elo"),w(ui,"Monthly qualification resets; ELO stays","Месячный зачёт обнуляется, Elo сохраняется"),w(ui,"10 ranked matches to qualify","10 матчей для зачёта"),w(ui,"Main accounts · no pros","Основные аккаунты · без профи"),w(ui,"Reset on the first of each month","Сброс первого числа каждого месяца")]: label(ui,rules,item,12,MUTED)
	var history:=panel(foot)
	label(ui,history,w(ui,"MONTHLY ARCHIVE","АРХИВ МЕСЯЦЕВ"),17,TEXT,true)
	var previous: Dictionary=s["archive"].get(str(current-1),{})
	var last: Dictionary=previous.get("own",{})
	label(ui,history,w(ui,"Last month: #%d · $%d","Прошлый месяц: #%d · $%d")%[int(last["rank"]),int(last.get("prize",0))] if int(last.get("rank",0))>0 else w(ui,"No qualified result last month","В прошлом месяце вне зачёта") if not last.is_empty() else w(ui,"No personal result last month","Нет личного результата за прошлый месяц"),13,MUTED)
	if not previous.is_empty():
		var archive_button: Button=ui._button(w(ui,"View last month","Прошлый месяц"),func():
			ui.set_meta("monthly_ladder_month",current-1)
			ui._show_page("FACEIT_MONTHLY"),false)
		archive_button.disabled=key==current-1
		history.add_child(archive_button)
	if not live:
		var back: Button=ui._button(w(ui,"Back to live ladder","К текущему ладдеру"),func():
			ui.set_meta("monthly_ladder_month",current)
			ui._show_page("FACEIT_MONTHLY"),true)
		history.add_child(back)

# Historical standings do not contain a role snapshot in older saves.
static func _shown_role(ui,entry: Dictionary,live: bool) -> String:
	if entry.is_empty(): return "—"
	if not live: return RoleDisplay.preferred(entry)
	return RoleDisplay.preferred(ui.career if str(entry.get("id",""))=="you" else RoleWorld.profile(ui.career,str(entry.get("id",""))))
