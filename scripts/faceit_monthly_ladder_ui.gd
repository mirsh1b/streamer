extends RefCounted
const L = preload("res://scripts/faceit_monthly_ladder.gd")
const Dates = preload("res://scripts/career_dates.gd")
const ACCENT := Color("#ff8a45")
const GOLD := Color("#f3c66e")
const TEXT := Color("#f2f4f8")
const MUTED := Color("#a5a9b3")

static func words(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func label(ui,parent: Control,value: String,size: int=13,tint: Color=TEXT,strong: bool=false) -> Label:
	var l: Label=ui._label(value,size,tint,strong)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func tile(ui,parent: Control,heading: String,value: String,sub: String,tint: Color=TEXT) -> void:
	var p:=PanelContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#202126")
	style.border_color=Color("#393a40")
	style.set_border_width_all(1)
	style.border_width_top=2
	style.set_corner_radius_all(7)
	p.add_theme_stylebox_override("panel",style)
	parent.add_child(p)
	var m:=MarginContainer.new()
	for edge in ["left","right","top","bottom"]: m.add_theme_constant_override("margin_"+edge,12)
	p.add_child(m)
	var v:=VBoxContainer.new()
	m.add_child(v)
	label(ui,v,heading,11,MUTED,true)
	label(ui,v,value,24,tint,true)
	label(ui,v,sub,11,MUTED)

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
		for row in rows:
			if row["id"]=="you": own=row; break
	ui._add_page_header("FACEIT  /  MONTHLY RACE",words(ui,"Monthly ladder","Ежемесячный ладдер"),words(ui,"Play ranked matches, earn points and compete for real prizes.","Играй рейтинговые матчи, зарабатывай очки и соревнуйся за денежные призы."))
	var hero: VBoxContainer=ui._card(ui.page_container,"MONTHLY RACE  /  "+L.month_text(key),"",0)
	var choices: Array=[current]
	for k in s["archive"]:
		if int(k)!=current: choices.append(int(k))
	choices.sort()
	choices.reverse()
	var picker:=OptionButton.new()
	picker.name="MonthlyLadderMonth"
	for k in choices: picker.add_item(L.month_text(int(k)) + (words(ui," · LIVE"," · АКТИВНЫЙ") if int(k)==current else ""))
	picker.select(choices.find(key))
	picker.item_selected.connect(func(i: int):
		ui.set_meta("monthly_ladder_month",choices[i])
		ui._show_page("FACEIT_MONTHLY"))
	hero.add_child(picker)
	var tiles: BoxContainer=HBoxContainer.new() if ui.page_scroll.size.x>=680 else VBoxContainer.new()
	tiles.add_theme_constant_override("separation",8)
	hero.add_child(tiles)
	tile(ui,tiles,words(ui,"PRIZE POOL","ПРИЗОВОЙ ФОНД"),"$900",words(ui,"10 paid positions","10 призовых мест"),GOLD)
	var days_left:=Dates.month_bounds(day).y-day+1
	tile(ui,tiles,words(ui,"TIME LEFT","ДО КОНЦА МЕСЯЦА") if live else words(ui,"PAID OUT","ВЫПЛАЧЕНО"),str(days_left)+words(ui," d"," дн.") if live else "$%d"%int(snapshot.get("paid",0)),words(ui,"Reset at midnight on day 1","Сброс в 00:00 первого числа") if live else words(ui,"Final results","Итоговые результаты"),ACCENT)
	tile(ui,tiles,words(ui,"YOUR POINTS","ТВОИ ОЧКИ"),str(L.points(own)),words(ui,"Rank #%d","Место #%d")%int(own["rank"]) if own.has("rank") else words(ui,"10 matches to qualify","10 матчей для зачёта"),TEXT)
	var info: VBoxContainer=ui._card(ui.page_container,words(ui,"YOUR RACE","ТВОЙ ПРОГРЕСС"),"",0)
	var played:=int(own.get("played",0))
	label(ui,info,words(ui,"%d matches  ·  %d wins  ·  %d points","%d матчей  ·  %d побед  ·  %d очков")%[played,int(own.get("wins",0)),L.points(own)],16,ACCENT,true)
	if live and played<L.MIN_MATCHES:
		info.add_child(ui._progress(100.0*float(played)/float(L.MIN_MATCHES),ACCENT))
		label(ui,info,words(ui,"%d more matches to enter the ranking","Ещё %d матчей до попадания в зачёт")%(L.MIN_MATCHES-played),12,MUTED)
	if live and not L.human_eligible(c):
		label(ui,info,words(ui,"Main account and no professional contract required.","Нужен основной аккаунт и отсутствие профессионального контракта."),12,GOLD)
	elif live and L.Accounts.active_id(c)!="main":
		label(ui,info,words(ui,"Switch to the main account to earn points.","Переключись на основной аккаунт, чтобы получать очки."),12,GOLD)
	elif own.has("rank"):
		label(ui,info,words(ui,"Position #%d  ·  Prize $%d","Место #%d  ·  Приз $%d")%[int(own["rank"]),int(own.get("prize",0))],13,GOLD,true)
	label(ui,info,words(ui,"WIN +3  /  LOSS +1  ·  Main accounts only  ·  No pros  ·  Minimum 10 matches","ПОБЕДА +3  /  ПОРАЖЕНИЕ +1  ·  Основной аккаунт  ·  Без профессионалов  ·  Минимум 10 матчей"),12,MUTED)
	var table: VBoxContainer=ui._card(ui.page_container,words(ui,"TOP 10  /  LEADERBOARD","ТОП-10  /  РЕЙТИНГ"),words(ui,"%d eligible players","%d участников в зачёте")%(rows.size() if live else int(snapshot.get("eligible",0))),0)
	var grid:=GridContainer.new()
	grid.columns=5
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",6)
	table.add_child(grid)
	for title in ["#",words(ui,"PLAYER","ИГРОК"),words(ui,"W / M","П / М"),words(ui,"PTS","ОЧКИ"),words(ui,"PRIZE","ПРИЗ")]:
		label(ui,grid,title,11,MUTED,true)
	for i in range(10):
		var row: Dictionary=rows[i] if i<rows.size() else {}
		var rank:=label(ui,grid,"%02d"%(i+1),16,GOLD if i<3 else MUTED,true)
		rank.custom_minimum_size.x=32
		if row.is_empty() or row.get("id","")=="you":
			var name:=label(ui,grid,words(ui,"Open position","Свободное место") if row.is_empty() else str(row["name"])+words(ui," · YOU"," · ТЫ"),13,MUTED if row.is_empty() else ACCENT,true)
			name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		else:
			var b: Button=ui._profile_button(str(row["id"]),str(row["name"]),30,100)
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			grid.add_child(b)
		label(ui,grid,"—" if row.is_empty() else "%d / %d"%[int(row["wins"]),int(row["played"])],13)
		label(ui,grid,"—" if row.is_empty() else str(row["points"]),16,ACCENT,true)
		label(ui,grid,"$%d"%int(L.PRIZES[i]),16,GOLD,true)
	label(ui,table,words(ui,"Ties: wins, then earlier achievement. Unfilled places are not paid.","При равенстве очков решают победы, затем кто раньше достиг результата. Свободные места не оплачиваются."),12,MUTED)
