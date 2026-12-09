extends RefCounted

const ContractData = preload("res://scripts/career_contract_data.gd")
const Market = preload("res://scripts/club_market.gd")
const Pro = preload("res://scripts/pro_career.gd")
const World = preload("res://scripts/faceit_world.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Design = preload("res://scripts/cyber_design.gd")

static func competition(ui, parent: Control, tag: String) -> void:
	var c: Dictionary = ui.career
	var data := Market.competition(c,tag)
	ui._career_line(parent,ui._t("ROLE COMPETITION / ")+ui._t(str(data["role"])),true)
	Design.meter(ui,parent,_loc(ui,"Selection","Отбор"),clampf(float(data["score"]),0.0,100.0),Design.CYAN)
	for rival in data["rivals"]:
		var row := HBoxContainer.new()
		parent.add_child(row)
		row.add_child(ui._profile_button(str(rival["id"]),str(rival["name"]),30))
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
	ui._add_page_header("EU / CLUB ECONOMY","Club market","NPC contracts, payroll, sponsors, prize money and transfer activity share a persistent ledger.")
	var workspace := Design.row(ui.page_container,Design.width(ui)>=1100.0)
	var club_col := Design.column(workspace,2.0)
	var rail := Design.column(workspace,1.0)
	var news := Design.accent_card(ui,rail,"TRANSFER NEWS","LATEST MARKET MOVES",Design.PINK)
	news.name = "CyberMarketNews"
	if s["news"].is_empty():
		ui._career_line(news,"No moves yet. Clubs review contracts every seven career days.")
	for i in range(mini(12,s["news"].size())):
		var e: Dictionary = s["news"][i]
		var p := World.profile(c,str(e["id"]))
		ui._career_line(news,ui._t("DAY %d · %s · %s · %s → %s · $%d") % [e["day"],ui._t(str(e["kind"])),p.get("name",e["id"]),e["from"],e["to"],e["fee"]])
	for tag in s["clubs"]:
		var b: Dictionary = s["clubs"][tag]
		var card := Design.accent_card(ui,club_col,str(Pro.team(tag)["name"]),Pro.TIERS[int(b["tier"])],Design.RED if int(b["cash"])<0 else Design.CYAN)
		var heading := HBoxContainer.new()
		card.add_child(heading)
		heading.add_child(Art.view(Art.logo(tag),Vector2(45,45)))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(info)
		var metrics := Design.row(info,true,4)
		Design.metric(ui,metrics,_loc(ui,"CASH","КАССА"),"$%d" % int(b["cash"]),Design.RED if int(b["cash"])<0 else Design.GREEN)
		Design.metric(ui,metrics,_loc(ui,"DAILY WAGES","ЗАРПЛАТЫ / ДЕНЬ"),"$%d" % Market.wage_bill(c,tag),Design.GOLD)
		if int(b["cash"]) < 0:
			ui._career_line(info,"FINANCIAL DEFICIT — new signings blocked.",true)
		var projected: int = int(Market.SPONSOR[int(b["tier"])]) - int(Market.OPERATIONS[int(b["tier"])]) - Market.wage_bill(c, tag)
		ui._career_line(info,ui._t("Projected 7-day operating balance: $%d (excluding transfers and prizes)") % (projected*7))
		ui._career_line(info,ui._t("SPONSORS $%d · PRIZES $%d · WAGES PAID $%d · OPERATIONS $%d") % [b["sponsor"],b["prizes"],b["wages"],b["operations"]])
		ui._career_line(info,ui._t("TRANSFER IN $%d · TRANSFER OUT $%d · BONUSES $%d") % [b["transfer_in"],b["transfer_out"],b["bonuses"]])
		Design.separator(card)
		var starters := {}
		var human: Dictionary = ContractData.state(c)["contract"]
		var include: bool = str(human.get("tag", "")) == tag and int(ContractData.state(c)["bench_since"]) == 0
		for p in Market.lineup(c,tag,include):
			starters[p["id"]] = true
		if include:
			ui._career_line(card,ui._t("YOU · STARTER · ")+ui._t(str(c["preferred_role"])),true)
		for deal in b["roster"]:
			var p := World.profile(c,str(deal["id"]))
			if p.is_empty():
				continue
			var row := HBoxContainer.new()
			card.add_child(row)
			row.add_child(ui._profile_button(str(p["id"]),str(p["name"]),24))
			var label: Label = ui._label(ui._t("%s · %s · %.2f form · $%d/week · until day %d") % [ui._t("STARTER" if starters.has(p["id"]) else "RESERVE"),ui._t(str(deal["role"])),deal["form"],int(deal["daily"])*7,deal["end"]],12,ui.MUTED,false)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(label)
	var free: Array = Market.free_agents(c)
	var agents := Design.accent_card(ui,rail,"FREE AGENTS",ui._t("TOP 20 OF %d AVAILABLE PLAYERS") % free.size(),Design.VIOLET)
	for i in range(mini(20,free.size())):
		var p: Dictionary = free[i]
		var row := HBoxContainer.new()
		agents.add_child(row)
		row.add_child(ui._profile_button(str(p["id"]),str(p["name"]),28))
		row.add_child(ui._label(ui._t("%s · %d ELO · %.0f SKILL") % [ui._t(str(p["preferred_role"])),p["elo"],p["skill"]],12,ui.MUTED,false))

static func _loc(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en
