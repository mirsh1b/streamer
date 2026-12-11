extends RefCounted

const Cups = preload("res://scripts/tournaments.gd")
const Market = preload("res://scripts/club_market.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Contract = preload("res://scripts/career_contract_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Art = preload("res://scripts/visual_assets.gd")
const D = preload("res://scripts/cyber_design.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Studio = preload("res://scripts/studio_art.gd")

static func loc(ui, ru: String, en: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func line(ui, parent: Control, value: String, tint: Color=D.MUTED, size: int=13) -> void:
	var l: Label = ui._label(value,size,tint,false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)

static func choose(ui, tag: String) -> void:
	ui._open_club_page(tag)

static func build(ui) -> void:
	var c: Dictionary = ui.career
	var rankings := Cups.rankings(c)
	var compact: bool = ui.get_viewport_rect().size.y<820.0
	if not compact:
		ui._add_page_header("PRO SCENE / CLUB DIRECTORY",loc(ui,"Центр команд","Club centre"),"")
	if rankings.is_empty():
		line(ui,ui.page_container,loc(ui,"Нет доступных команд","No clubs available"))
		return
	var selected: Dictionary = rankings[0]
	var wanted := str(ui.get_meta("club_focus_tag",""))
	var tags: Array[String] = []
	var toolbar := HFlowContainer.new()
	ui.page_container.add_child(toolbar)
	var picker := OptionButton.new()
	picker.name = "ClubHubPicker"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for club in rankings:
		tags.append(str(club["tag"]))
		picker.add_item("#%d · %s · %s"%[club["rank"],club["name"],club["tier"]])
		if str(club["tag"])==wanted: selected=club
	var tag := str(selected["tag"])
	ui.set_meta("club_focus_tag",tag)
	picker.select(tags.find(tag))
	picker.item_selected.connect(func(i: int): choose(ui,tags[i]))
	toolbar.add_child(picker)
	var i := tags.find(tag)
	toolbar.add_child(ui._button("‹",Callable(ui,"_open_club_page").bind(tags[posmod(i-1,tags.size())]),false))
	toolbar.add_child(ui._button("›",Callable(ui,"_open_club_page").bind(tags[posmod(i+1,tags.size())]),false))
	toolbar.add_child(ui._button(loc(ui,"Турниры","Tournaments"),Callable(ui,"_show_page").bind("TOURNAMENTS"),false))
	var team := Pro.team(tag,c)
	var finance := Market.club(c,tag)
	var contract := Contract.state(c)
	var signed := str(contract["contract"].get("tag",""))==tag
	var active := clampi(int(ui.get_meta("ClubHubView",0)),0,4)
	var starters: Array = Pro.lineup(c,team,signed and int(contract["bench_since"])==0) if active in [0,1] and not team.is_empty() else []
	var accent := D.GOLD if selected["tier"]=="T1" else (D.VIOLET if selected["tier"]=="T2" else D.CYAN)
	var hero := D.accent_card(ui,ui.page_container,"","",accent)
	hero.name = "ClubHubHero"
	var identity := D.row(hero,true,14)
	var logo_size := 56.0 if compact else 88.0
	identity.add_child(Art.view(Art.logo(tag),Vector2(logo_size,logo_size)))
	var title := D.column(identity)
	line(ui,title,"%s  /  %s"%[tag,selected["tier"]],accent,14)
	line(ui,title,str(selected["name"]),D.WHITE,23 if compact else 30)
	line(ui,title,loc(ui,"Рейтинг команды %d · Место #%d","Team rating %d · Rank #%d")%[selected["rating"],selected["rank"]],D.MUTED,15)
	if signed: line(ui,title,loc(ui,"Ваш клуб","Your club"),D.GREEN)
	var metrics := GridContainer.new()
	metrics.columns = 4 if D.width(ui)>=680.0 else 2
	metrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_child(metrics)
	D.metric(ui,metrics,loc(ui,"ОЧКИ","POINTS"),str(selected["points"]),D.CYAN)
	D.metric(ui,metrics,loc(ui,"ТРОФЕИ","TITLES"),str(selected["titles"]),D.GOLD)
	D.metric(ui,metrics,loc(ui,"ПОБЕДЫ / СЕРИИ","WINS / SERIES"),"%d / %d"%[selected["wins"],selected["series"]],D.WHITE)
	D.metric(ui,metrics,loc(ui,"ПРИЗОВЫЕ","PRIZES"),"$%d"%int(selected["prize"]),D.GREEN)
	# Only build the visible tab. Do not construct all club rosters on navigation.
	var tabs := HFlowContainer.new()
	ui.page_container.add_child(tabs)
	var labels := ["Обзор","Состав","Финансы","История","Все команды"] if ui.ui_language=="ru" else ["Overview","Roster","Finance","History","All clubs"]
	for n in range(labels.size()):
		var b: Button = ui._button(labels[n],func(): ui.set_meta("ClubHubView",n); ui._show_page("CLUBS"),active==n)
		b.name="ClubHubTab%d"%n
		tabs.add_child(b)
	match active:
		0:
			var roster := D.accent_card(ui,ui.page_container,loc(ui,"Стартовая пятёрка","Starting five"),"",accent)
			if starters.is_empty():
				line(ui,roster,loc(ui,"Состав недоступен","Lineup unavailable"))
			elif compact:
				# Keep the real lineup visible at 720p without creating extra cards.
				for p in starters:
					var row := D.row(roster,true,5)
					var link: Button = ui._profile_button(str(p["id"]),str(p["name"]),30,105)
					link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
					row.add_child(link)
					line(ui,row,ui._t(str(p.get("role",p.get("preferred_role","")))),accent,12)
					line(ui,row,"%d ELO · %.1f OVR"%[int(p.get("elo",0)),Attributes.overall(Attributes.ensure(p.duplicate(true)))],D.WHITE,12)
					if bool(p.get("medical_standin",false)): line(ui,row,loc(ui,"Замена","Stand-in"),D.GOLD,11)
			else:
				var grid := GridContainer.new()
				grid.columns = 5 if D.width(ui)>=1000 else (3 if D.width(ui)>=650 else 2)
				grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				roster.add_child(grid)
				for p in starters:
					var tile := D.accent_card(ui,grid,"","",accent)
					var frame := tile.get_parent().get_parent() as PanelContainer
					frame.add_theme_stylebox_override("panel",Studio.surface(D.LINE,D.PANEL,false))
					var extent := 96.0 if D.width(ui)>=1150.0 else 84.0
					var picture := Art.view(Art.account_avatar(c,str(p["id"])),Vector2(extent,extent))
					picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					tile.add_child(picture)
					var link: Button = ui._profile_button(str(p["id"]),str(p["name"]),22,100)
					link.alignment=HORIZONTAL_ALIGNMENT_CENTER
					tile.add_child(link)
					line(ui,tile,ui._t(str(p.get("role",p.get("preferred_role","")))),accent)
					var stats := D.row(tile,true,4)
					D.metric(ui,stats,"ELO",str(int(p.get("elo",0))),D.CYAN)
					D.metric(ui,stats,"OVR","%.1f"%Attributes.overall(Attributes.ensure(p.duplicate(true))),D.GOLD)
					if bool(p.get("medical_standin",false)): line(ui,tile,loc(ui,"Замена","Stand-in"),D.GOLD)
			line(ui,roster,loc(ui,"Игроков на контракте: %d · Касса: $%d","Contracted players: %d · Cash: $%d")%[finance.get("roster",[]).size()+int(signed),int(finance.get("cash",0))])
			load("res://scripts/amateur_hub_ui.gd").build_team_life(ui,ui.page_container,tag,signed)
			if not compact:
				var summary := D.accent_card(ui,ui.page_container,loc(ui,"Текущая ситуация","Club status"),"",D.CYAN)
				events(ui,UI.bounded_list(summary,180,"ClubOverviewEvents"),tag,false)
		1:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Контракты и состав","Contracts and roster"),"",accent)
			var rows := UI.bounded_list(card,225 if compact else 360,"ClubRosterRows")
			var ids := {}
			for p in starters: ids[str(p["id"])]=true
			if signed:
				member(ui,rows,World.profile(c,"you"),contract["contract"],ids.has("you"))
			for deal in finance.get("roster",[]):
				var p := World.profile(c,str(deal["id"]))
				if not p.is_empty(): member(ui,rows,p,deal,ids.has(str(deal["id"])))
			for p in starters:
				if bool(p.get("medical_standin",false)):
					rows.add_child(ui._profile_button(str(p["id"]),str(p["name"])+" · "+loc(ui,"Замена","Stand-in"),30,0))
		2:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Экономика клуба","Club economy"),"",D.GREEN)
			var finance_rows := UI.bounded_list(card,150 if compact else 220,"ClubFinanceRows")
			for pair in [[loc(ui,"Касса","Cash"),"cash"],[loc(ui,"Спонсоры","Sponsors"),"sponsor"],[loc(ui,"Призовые","Prizes"),"prizes"],[loc(ui,"Зарплаты","Wages"),"wages"],[loc(ui,"Расходы","Operations"),"operations"],[loc(ui,"Продажи","Transfer income"),"transfer_in"],[loc(ui,"Покупки","Transfer spending"),"transfer_out"]]:
				line(ui,finance_rows,"%s  ·  $%d"%[pair[0],int(finance.get(pair[1],0))],D.WHITE,14)
			line(ui,card,loc(ui,"Зарплаты в день: $%d","Daily payroll: $%d")%Market.wage_bill(c,tag),D.GOLD)
			var feed := D.accent_card(ui,ui.page_container,loc(ui,"Последние трансферы","Recent transfers"),"",D.VIOLET)
			var transfer_rows := UI.bounded_list(feed,105 if compact else 220,"ClubTransferRows")
			var count := 0
			for e in Market.state(c)["news"]:
				if tag not in [str(e.get("from","")),str(e.get("to",""))]: continue
				var p := World.profile(c,str(e.get("id","")))
				var transfer := HBoxContainer.new()
				transfer_rows.add_child(transfer)
				transfer.add_child(ui._nickname_button(str(e.get("id","")),str(p.get("name",e.get("id",""))),14,D.WHITE))
				line(ui,transfer,"%s → %s · $%d"%[e.get("from",""),e.get("to",""),e.get("fee",0)],D.WHITE)
				count+=1
			if count==0: line(ui,transfer_rows,loc(ui,"Трансферов пока нет","No transfers yet"))
		3:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Турнирная история","Tournament history"),"",D.GOLD)
			events(ui,UI.bounded_list(card,230 if compact else 380,"ClubHistoryRows"),tag,true)
		4:
			var card := D.accent_card(ui,ui.page_container,loc(ui,"Рейтинг клубов","Club rankings"),"",D.CYAN)
			var page_size := 4 if compact else 8
			var pages := maxi(1,ceili(float(rankings.size())/page_size))
			var current := clampi(int(ui.get_meta("club_ranking_page",0)),0,pages-1)
			for club in rankings.slice(current*page_size,(current+1)*page_size):
				var row := D.row(card,true,8)
				row.add_child(Art.view(Art.logo(str(club["tag"])),Vector2(34,34)))
				var b: Button = ui._button("#%d  %s · %s"%[club["rank"],club["name"],club["tier"]],Callable(ui,"_open_club_page").bind(str(club["tag"])),false)
				b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				row.add_child(b)
				line(ui,row,str(club["points"]),D.CYAN)
			var nav := D.row(card,true)
			var prev: Button = ui._button("‹",func(): ui.set_meta("club_ranking_page",current-1); ui._show_page("CLUBS"),false)
			prev.disabled=current==0
			nav.add_child(prev)
			line(ui,nav,"%d / %d"%[current+1,pages])
			var next: Button = ui._button("›",func(): ui.set_meta("club_ranking_page",current+1); ui._show_page("CLUBS"),false)
			next.disabled=current>=pages-1
			nav.add_child(next)

static func member(ui,parent: Control,p: Dictionary,deal: Dictionary,starter: bool) -> void:
	if p.is_empty(): return
	var row := D.row(parent,D.width(ui)>=660,8)
	row.add_child(ui._profile_button(str(p["id"]),str(p["name"]),34,130))
	var details := D.column(row)
	line(ui,details,"%s · %s"%[loc(ui,"Основа","Starter") if starter else loc(ui,"Резерв","Reserve"),ui._t(str(deal.get("role",p.get("preferred_role",""))))],D.CYAN if starter else D.VIOLET)
	line(ui,details,"%d ELO · %.1f OVR · $%d / %s · %s %d"%[int(p.get("elo",0)),Attributes.overall(Attributes.ensure(p.duplicate(true))),int(deal.get("daily",0))*7,loc(ui,"нед.","week"),loc(ui,"до дня","until day"),int(deal.get("end",0))],D.WHITE)

static func events(ui,parent: Control,tag: String,archive: bool) -> void:
	var state := Cups.state(ui.career)
	var count := 0
	var today := int(ui.career.get("day",1))
	for offset in range(15):
		var day := today+offset
		if day<=int(state["last_day"]): continue
		var fixture := Cups.Activity.regular_fixture(ui.career,day,tag)
		if fixture.is_empty(): continue
		var weekdays := ["Пн","Вт","Ср","Чт","Пт","Сб","Вс"] if ui.ui_language=="ru" else ["Mon","Tue","Wed","Thu","Fri","Sat","Sun"]
		line(ui,parent,loc(ui,"Ближайший тур: %s · день %d · 18:00 · %s","Next round: %s · day %d · 18:00 · %s")%[weekdays[Cups.Activity.weekday(day)],day,str(fixture["opponent"])],D.CYAN)
		count+=1
		break
	for e in state["events"]:
		if tag not in e.get("teams",[]): continue
		count+=1
		line(ui,parent,"%s #%d · %s %d"%[e["name"],e["edition"],loc(ui,"День","Day"),e["start"]],D.WHITE)
		for m in e.get("matches",[]):
			if tag in [str(m.get("a","")),str(m.get("b",""))]:
				line(ui,parent,"%s %d:%d %s"%[m["a"],m["a_maps"],m["b_maps"],m["b"]],D.GREEN if (str(m["a"])==tag and int(m["a_maps"])>int(m["b_maps"])) or (str(m["b"])==tag and int(m["b_maps"])>int(m["a_maps"])) else D.RED)
	if archive:
		for e in state["archive"]:
			if str(e.get("champion",""))!=tag: continue
			count+=1
			line(ui,parent,loc(ui,"Чемпион · %s #%d","Champion · %s #%d")%[e["name"],e["edition"]],D.GOLD)
	if count==0: line(ui,parent,loc(ui,"Пока нет турнирных записей","No tournament records yet"))
