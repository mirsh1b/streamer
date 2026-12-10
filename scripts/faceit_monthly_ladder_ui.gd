extends RefCounted
const L = preload("res://scripts/faceit_monthly_ladder.gd")
const Dates = preload("res://scripts/career_dates.gd")
const ORANGE := Color("#ff9251")
const GOLD := Color("#f5ce83")
const TEXT := Color("#edf1f7")
const MUTED := Color("#99a5b5")
const BLUE := Color("#8bc9ec")
const MEDALS := [Color("#f5ce83"),Color("#c7d7e8"),Color("#e9a47e")]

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
	var v:=panel(p,Color("#202833"),Color("#384654"),9)
	label(ui,v,head,11,MUTED,true)
	label(ui,v,value,24,tint,true)

static func crest(p: Control) -> void:
	var svg: String='<svg xmlns="http://www.w3.org/2000/svg" width="156" height="130" viewBox="0 0 156 130"><defs><linearGradient id="g" x2="1" y2="1"><stop stop-color="#ffde95"/><stop offset="1" stop-color="#e66429"/></linearGradient></defs><path d="M78 4 143 37 143 90 78 126 13 90 13 37Z" fill="#211e20" stroke="#7c4c33"/><path d="M78 12 135 41 135 86 78 117 21 86 21 41Z" fill="#141c27" stroke="#ba763e"/><path d="M38 40 58 54 78 25 99 54 118 40 105 85 51 85Z" fill="url(#g)"/><path d="M54 91H102L110 103H46Z" fill="#d5a467"/><path d="M45 37 78 65 112 37M78 65V83" fill="none" stroke="#fff0c5" stroke-opacity=".6" stroke-width="2"/></svg>'
	var img:=Image.new()
	if img.load_svg_from_string(svg)!=OK: return
	var view:=TextureRect.new()
	view.texture=ImageTexture.create_from_image(img)
	view.custom_minimum_size=Vector2(112,100)
	view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(view)

static func cell(ui,p: Control,t: String,width: int,n: int=13,c: Color=TEXT) -> void:
	var l:=label(ui,p,t,n,c,true)
	l.custom_minimum_size.x=width
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

static func board(ui,p: Control,rows: Array,eligible: int) -> void:
	var v:=panel(p)
	v.name="MonthlyLadderBoard"
	v.add_theme_constant_override("separation",3)
	label(ui,v,"TOP 10  /  "+w(ui,"LEADERBOARD","ЛИДЕРЫ"),20,TEXT,true)
	label(ui,v,w(ui,"%d qualified players","%d участников в зачёте")%eligible,12,MUTED)
	var h:=row(v)
	cell(ui,h,"#",30,11,MUTED)
	var title:=label(ui,h,w(ui,"PLAYER","ИГРОК"),11,MUTED,true)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	cell(ui,h,w(ui,"W / M","П / М"),58,11,MUTED)
	cell(ui,h,w(ui,"PTS","ОЧКИ"),55,11,MUTED)
	cell(ui,h,w(ui,"PRIZE","ПРИЗ"),62,11,MUTED)
	for i in range(L.PRIZES.size()):
		var entry: Dictionary=rows[i] if i<rows.size() else {}
		var tint: Color=MEDALS[i] if i<3 else MUTED
		var own: bool=entry.get("id","")=="you"
		var bg:=Color("#222b36") if i%2==0 else Color("#19222e")
		if i<3: bg=Color("#20252e").lerp(tint,0.12)
		var card:=panel(v,bg,ORANGE if own else tint.darkened(0.55) if i<3 else Color("#303945"),3)
		card.name="MonthlyRank%d"%(i+1)
		h=row(card)
		h.custom_minimum_size.y=27
		cell(ui,h,"%02d"%(i+1),30,16,tint)
		if entry.is_empty() or own:
			var name_label:=label(ui,h,w(ui,"Open position","Свободное место") if entry.is_empty() else str(entry["name"])+w(ui," · YOU"," · ТЫ"),13,MUTED if entry.is_empty() else ORANGE,true)
			name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:
			var b: Button=ui._profile_button(str(entry["id"]),str(entry["name"]),28,100)
			b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			b.add_theme_stylebox_override("hover",style(Color("#394654"),tint))
			b.name="MonthlyProfile"+str(i+1)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			h.add_child(b)
		cell(ui,h,"—" if entry.is_empty() else "%d / %d"%[int(entry["wins"]),int(entry["played"])],58)
		cell(ui,h,"—" if entry.is_empty() else str(L.points(entry)),55,15,ORANGE)
		cell(ui,h,"$%d"%int(L.PRIZES[i]),62,15,tint if i<3 else TEXT)
	label(ui,v,w(ui,"Ties: wins, then earlier achievement. Empty places are unpaid.","При равенстве: победы, затем время достижения. Свободные места не оплачиваются."),11,MUTED)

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
	var width: float=ui.page_scroll.size.x
	if width<100: width=ui.get_viewport_rect().size.x-280
	var hero:=panel(ui.page_container,Color("#211d21"),Color("#a35b36"),12)
	var head:=row(hero,14)
	var intro:=VBoxContainer.new()
	intro.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(intro)
	label(ui,intro,"FACEIT   /   MONTHLY RACE",11,ORANGE,true)
	label(ui,intro,w(ui,"Monthly ladder","Ладдер месяца"),30,TEXT,true)
	label(ui,intro,w(ui,"Every match counts. Race for ten paid places.","Каждый матч имеет значение. Борись за десять призовых мест."),13,MUTED)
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
	metric(ui,tiles,w(ui,"YOUR POINTS","ТВОИ ОЧКИ"),str(L.points(own)),ORANGE)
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
	for k in choices: picker.add_item(L.month_text(int(k))+(w(ui," · LIVE"," · АКТИВНЫЙ") if int(k)==current else ""))
	picker.select(choices.find(key))
	picker.custom_minimum_size.y=34
	picker.item_selected.connect(func(i: int):
		ui.set_meta("monthly_ladder_month",choices[i])
		ui._show_page("FACEIT_MONTHLY"))
	left.add_child(picker)
	board(ui,left,rows,rows.size() if live else int(snapshot.get("eligible",0)))
	var personal:=panel(right)
	personal.name="MonthlyLadderProgress"
	label(ui,personal,w(ui,"YOUR RACE","ТВОЙ ПРОГРЕСС"),20,TEXT,true)
	var stats:=GridContainer.new()
	stats.columns=4 if width>=1250 else 2
	stats.add_theme_constant_override("h_separation",6)
	stats.add_theme_constant_override("v_separation",6)
	personal.add_child(stats)
	var played:=int(own.get("played",0))
	var rank:=int(own.get("rank",0))
	metric(ui,stats,w(ui,"RANK","МЕСТО"),"#%d"%rank if rank>0 else "—",BLUE)
	metric(ui,stats,w(ui,"WINS","ПОБЕДЫ"),str(own.get("wins",0)))
	metric(ui,stats,w(ui,"MATCHES","МАТЧИ"),str(played))
	metric(ui,stats,w(ui,"POINTS","ОЧКИ"),str(L.points(own)),ORANGE)
	if live and not L.human_eligible(c):
		label(ui,personal,w(ui,"Main account and no professional contract required.","Нужен основной аккаунт без профессионального контракта."),12,GOLD)
	elif live and L.Accounts.active_id(c)!="main":
		label(ui,personal,w(ui,"Switch to your main account to score.","Переключись на основной аккаунт для зачёта."),12,GOLD)
	elif live and played<L.MIN_MATCHES:
		label(ui,personal,w(ui,"Qualification: %d / %d matches","Допуск: %d / %d матчей")%[played,L.MIN_MATCHES],13,MUTED,true)
		personal.add_child(ui._progress(100.0*played/L.MIN_MATCHES,ORANGE))
	elif live and rank>10 and rows.size()>=10:
		var target:=L.points(rows[9])+1
		label(ui,personal,w(ui,"%d points to exceed tenth place","До превышения очков 10-го места: %d")%maxi(0,target-L.points(own)),13,MUTED,true)
		personal.add_child(ui._progress(clampf(100.0*L.points(own)/maxi(1,target),0,100),ORANGE))
	elif live and rank>0:
		label(ui,personal,w(ui,"In the prize zone. Keep your position!","Ты в призовой зоне. Удержи позицию!"),13,GOLD,true)
	var prize:=panel(personal,Color("#30251e"),Color("#a76c3d"),10)
	label(ui,prize,w(ui,"CURRENT PROJECTED PRIZE","ТЕКУЩИЙ ПРОГНОЗ ПРИЗА") if live else w(ui,"FINAL PRIZE","ИТОГОВЫЙ ПРИЗ"),11,GOLD,true)
	label(ui,prize,"$%d"%int(own.get("prize",0)),28,GOLD,true)
	var rules:=panel(right)
	label(ui,rules,w(ui,"RULES","ПРАВИЛА"),17,TEXT,true)
	for item in [w(ui,"WIN  +3 points","ПОБЕДА  +3 очка"),w(ui,"LOSS  +1 point","ПОРАЖЕНИЕ  +1 очко"),w(ui,"10 ranked matches to qualify","10 матчей для зачёта"),w(ui,"Main accounts · no pros","Основные аккаунты · без профи"),w(ui,"Reset on the first of each month","Сброс первого числа каждого месяца")]: label(ui,rules,item,12,MUTED)
	var history:=panel(right)
	label(ui,history,w(ui,"MONTHLY ARCHIVE","АРХИВ МЕСЯЦЕВ"),17,TEXT,true)
	var previous: Dictionary=s["archive"].get(str(current-1),{})
	var last: Dictionary=previous.get("own",{})
	label(ui,history,w(ui,"Last month: #%d · $%d","Прошлый месяц: #%d · $%d")%[int(last["rank"]),int(last.get("prize",0))] if last.has("rank") else w(ui,"No personal result last month","Нет личного результата за прошлый месяц"),13,MUTED)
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
