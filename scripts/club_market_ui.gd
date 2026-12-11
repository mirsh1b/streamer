extends RefCounted

const AgeUI = preload("res://scripts/player_age_ui.gd")
const ContractData = preload("res://scripts/career_contract_data.gd")
const Market = preload("res://scripts/club_market.gd")
const Pro = preload("res://scripts/pro_career.gd")
const World = preload("res://scripts/faceit_world.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Design = preload("res://scripts/cyber_design.gd")
const Layout = preload("res://scripts/interface_ui.gd")

static func competition(ui, parent: Control, tag: String) -> void:
	var c: Dictionary = ui.career
	var data := Market.competition(c,tag)
	ui._career_line(parent,ui._t("ROLE COMPETITION / ")+ui._t(str(data["role"])),true)
	Design.meter(ui,parent,_loc(ui,"Selection","Отбор"),clampf(float(data["score"]),0.0,100.0),Design.CYAN)
	for rival in data["rivals"]:
		var row := HBoxContainer.new()
		parent.add_child(row)
		row.add_child(ui._profile_button(str(rival["id"]),str(rival["name"]),30))
		AgeUI.chip(row,World.profile(c,str(rival["id"])),int(c.get("day",1)),ui.ui_language,Design.CYAN,11)
		var label: Label = ui._label(ui._t("Score %.1f · Role %.1f · Form %.2f") % [rival["score"],rival["skill"],rival["form"]],12,ui.MUTED,false)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
	ui._career_line(parent,"Selection uses role skill, current form and coach trust. A reserve can overtake you.")
	var b := Market.club(c,tag)
	ui._career_line(parent,ui._t("Club cash $%d · daily payroll $%d") % [b["cash"],Market.wage_bill(c,tag)])

static func build(ui) -> void:
	var c: Dictionary = ui.career
	var s := Market.state(c)
	ui._add_page_header("EU / CLUB ECONOMY","Club market","")
	ui._section_bar("CLUB_MARKET",[["FINANCE","Финансы","Finances"],["ROSTER","Состав","Roster"],["NEWS","Трансферы","Transfer news"],["AGENTS","Свободные агенты","Free agents"]],"FINANCE")
	var finances: VBoxContainer=ui._section_content("FINANCE")
	var squad: VBoxContainer=ui._section_content("ROSTER")
	var headlines: VBoxContainer=ui._section_content("NEWS")
	var agents_page: VBoxContainer=ui._section_content("AGENTS")
	var tags: Array=s["clubs"].keys()
	tags.sort_custom(func(a,b): return int(s["clubs"][a]["tier"])>int(s["clubs"][b]["tier"]) if int(s["clubs"][a]["tier"])!=int(s["clubs"][b]["tier"]) else str(Pro.team(str(a)).get("name",a)).nocasecmp_to(str(Pro.team(str(b)).get("name",b)))<0)
	if tags.is_empty():
		finances.add_child(ui._label(_loc(ui,"No clubs available","Нет доступных клубов"),14,Design.MUTED,false))
		ui._finish_sections("FINANCE")
		return
	var tag := str(ui.get_meta("market_selected_club",str(tags[0])))
	if not tag in tags:
		tag=str(tags[0])
	var b: Dictionary=s["clubs"][tag]
	for parent in [finances,squad]:
		var picker := OptionButton.new()
		picker.name="MarketClubPicker"
		picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		for option in tags:
			picker.add_item("%s · %s"%[Pro.TIERS[int(s["clubs"][option]["tier"])],str(Pro.team(str(option)).get("name",option))])
		picker.select(tags.find(tag))
		picker.item_selected.connect(func(index: int):
			ui.set_meta("market_selected_club",str(tags[index]))
			ui._show_page("MARKET"))
		parent.add_child(picker)
	var card := Design.accent_card(ui,finances,str(Pro.team(tag)["name"]),Pro.TIERS[int(b["tier"])],Design.RED if int(b["cash"])<0 else Design.CYAN)
	var heading := HBoxContainer.new()
	card.add_child(heading)
	heading.add_child(Art.view(Art.logo(tag),Vector2(45,45)))
	var info := VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(info)
	var metrics := Design.row(info,true,4)
	Design.metric(ui,metrics,_loc(ui,"CASH","КАССА"),"$%d"%int(b["cash"]),Design.RED if int(b["cash"])<0 else Design.GREEN)
	Design.metric(ui,metrics,_loc(ui,"DAILY WAGES","ЗАРПЛАТЫ / ДЕНЬ"),"$%d"%Market.wage_bill(c,tag),Design.GOLD)
	if int(b["cash"])<0:
		ui._career_line(info,"FINANCIAL DEFICIT — new signings blocked.",true)
	var projected: int=int(Market.SPONSOR[int(b["tier"])])-int(Market.OPERATIONS[int(b["tier"])])-Market.wage_bill(c,tag)
	Design.metric(ui,metrics,_loc(ui,"7-DAY NET FLOW","ЧИСТЫЙ ПОТОК / 7 ДН."),"$%d"%(projected*7),Design.GREEN if projected>=0 else Design.RED)
	var note: Label=ui._label(_loc(ui,"Estimated sponsorship income minus operating costs and wages for seven days. Transfers, prizes and bonuses are excluded.","Прогноз изменения кассы: спонсорские выплаты минус расходы и зарплаты за 7 дней. Без трансферов, призовых и бонусов."),12,Design.MUTED,false)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	info.add_child(note)
	var ledger := Design.accent_card(ui,finances,_loc(ui,"CLUB LEDGER","ФИНАНСЫ КЛУБА"),"",Design.CYAN)
	ledger.name="MarketFinanceLedger"
	var income := Design.row(ledger,true,5)
	Design.metric(ui,income,_loc(ui,"SPONSORS","СПОНСОРЫ"),"$%d"%int(b["sponsor"]),Design.GREEN)
	Design.metric(ui,income,_loc(ui,"PRIZES","ПРИЗОВЫЕ"),"$%d"%int(b["prizes"]),Design.GREEN)
	Design.metric(ui,income,_loc(ui,"TRANSFER IN","ПРОДАЖИ"),"$%d"%int(b["transfer_in"]),Design.GREEN)
	var expenses := Design.row(ledger,true,5)
	Design.metric(ui,expenses,_loc(ui,"WAGES PAID","ЗАРПЛАТЫ"),"$%d"%int(b["wages"]),Design.GOLD)
	Design.metric(ui,expenses,_loc(ui,"OPERATIONS","РАСХОДЫ КЛУБА"),"$%d"%int(b["operations"]),Design.GOLD)
	Design.metric(ui,expenses,_loc(ui,"TRANSFER OUT","ПОКУПКИ"),"$%d"%int(b["transfer_out"]),Design.GOLD)
	ui._career_line(ledger,ui._t("BONUSES $%d")%int(b["bonuses"]))
	var roster := Design.accent_card(ui,squad,str(Pro.team(tag)["name"]),_loc(ui,"Players and contracts","Игроки и контракты"))
	var roster_rows := Layout.bounded_list(roster,240,"MarketRosterList")
	var starters := {}
	var human: Dictionary=ContractData.state(c)["contract"]
	var include: bool=str(human.get("tag",""))==tag and int(ContractData.state(c)["bench_since"])==0
	for person in Market.lineup(c,tag,include):
		starters[person["id"]]=true
	if include:
		ui._career_line(roster_rows,ui._t("YOU · STARTER · ")+ui._t(str(c["preferred_role"])),true)
	for deal in b["roster"]:
		var person := World.profile(c,str(deal["id"]))
		if person.is_empty():
			continue
		var row := HBoxContainer.new()
		roster_rows.add_child(row)
		row.add_child(ui._profile_button(str(person["id"]),str(person["name"]),24))
		AgeUI.chip(row,person,int(c.get("day",1)),ui.ui_language,Design.CYAN,11)
		var label: Label=ui._label(ui._t("%s · %s · %.2f form · $%d/week · until day %d")%[ui._t("STARTER" if starters.has(person["id"]) else "RESERVE"),ui._t(str(deal["role"])),deal["form"],int(deal["daily"])*7,deal["end"]],12,ui.MUTED,false)
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(label)
	var news := Design.accent_card(ui,headlines,"TRANSFER NEWS","LATEST MARKET MOVES",Design.PINK)
	news.name="CyberMarketNews"
	var news_rows := Layout.bounded_list(news,260,"MarketNewsList")
	if s["news"].is_empty():
		ui._career_line(news_rows,"No moves yet. Clubs review contracts every seven career days.")
	for e in s["news"].slice(0,12):
		var person := World.profile(c,str(e["id"]))
		var transfer := VBoxContainer.new()
		news_rows.add_child(transfer)
		transfer.add_child(ui._nickname_button(str(e["id"]),str(person.get("name",e["id"])),14,Design.WHITE))
		ui._career_line(transfer,ui._t("DAY %d · %s · %s → %s · $%d")%[e["day"],ui._t(str(e["kind"])),e["from"],e["to"],e["fee"]])
	var free: Array=Market.free_agents(c)
	var agents := Design.accent_card(ui,agents_page,"FREE AGENTS",ui._t("TOP 20 OF %d AVAILABLE PLAYERS")%free.size(),Design.VIOLET)
	var agent_rows := Layout.bounded_list(agents,260,"MarketAgentsList")
	for person in free.slice(0,20):
		var row := HBoxContainer.new()
		agent_rows.add_child(row)
		row.add_child(ui._profile_button(str(person["id"]),str(person["name"]),28))
		AgeUI.chip(row,person,int(c.get("day",1)),ui.ui_language,Design.CYAN,11)
		var label: Label=ui._label(ui._t("%s · %d ELO · %.0f SKILL")%[ui._t(str(person["preferred_role"])),person["elo"],person["skill"]],12,ui.MUTED,false)
		label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		row.add_child(label)
	ui._finish_sections("FINANCE")

static func _loc(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en
