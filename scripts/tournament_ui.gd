extends RefCounted

const ContractData = preload("res://scripts/career_contract_data.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Art = preload("res://scripts/visual_assets.gd")

static func _line(ui, parent: Control, value: String, color: Color) -> void:
	var label: Label = ui._label(value, 13, color, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func build(ui) -> void:
	var c: Dictionary = ui.career
	var s := Cups.state(c)
	ui._add_page_header("COMPETITION / EU CIRCUIT", "Tournament centre", "One circuit. Three tiers. Group matches are BO1; the top two clubs reach a BO3 final.")
	var overview: VBoxContainer = ui._card(ui.page_container, "YOUR TOURNAMENT CAREER", "", 0)
	_line(ui, overview, "%s   ·   TITLES %d   ·   PERSONAL PRIZE $%d" % [ContractData.status(c), s["player_titles"], s["player_prize"]], ui.ACCENT)
	_line(ui, overview, "Next competition day: %d  ·  Cups run automatically at 18:00 on scheduled career days." % Cups.upcoming(c), ui.MUTED)
	_line(ui, overview, "Signed starters play their club's scheduled maps. Free agents and benched players can follow the results.", ui.MUTED)
	var advance: Button = ui._button("END DAY / SLEEP", Callable(ui, "_tournament_day"), true)
	advance.disabled = ui.match_busy or ui.activity_busy
	overview.add_child(advance)
	overview.add_child(ui._button("AWARDS", Callable(ui, "_show_page").bind("AWARDS"), false))
	if s["events"].is_empty():
		for i in range(Cups.TITLES.size()):
			var card: VBoxContainer = ui._card(ui.page_container, Cups.TITLES[i].to_upper(), ui._t("T%d  /  START DAY %d") % [3-i, s["next_start"]], 0)
			_line(ui, card, "$%d total prize  ·  Three clubs  ·  BO3 final" % Cups.PURSES[i], ui.TEXT)
	for e in s["events"]:
		var card: VBoxContainer = ui._card(ui.page_container, "%s  #%d" % [str(e["name"]).to_upper(), e["edition"]], "%s  /  DAY %d–%d  /  $%d PRIZE" % [e["tier"], e["start"], int(e["start"])+3, e["prize"]], 0)
		for tag in Cups.standings(e):
			var team := Pro.team(tag)
			var row := HBoxContainer.new()
			card.add_child(row)
			row.add_child(Art.view(Art.logo(tag), Vector2(32,32)))
			var label: Label = ui._label(str(team["name"]), 14, ui.TEXT, true)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(label)
			var stats: Dictionary = e["table"][tag]
			row.add_child(ui._label(ui._t("%dW / %dL   ·   %+d RD") % [stats["wins"], stats["losses"], stats["round_diff"]], 12, ui.MUTED, true))
		for m in e["matches"]:
			var details := PackedStringArray()
			for map in m["maps"]:
				details.append("%s %d:%d" % [map["map"], map["a"], map["b"]])
			_line(ui, card, "%s  ·  %s %d:%d %s  |  %s%s" % ["FINAL BO3" if m["final"] else "GROUP BO1", m["a"], m["a_maps"], m["b_maps"], m["b"], ", ".join(details), "  ·  YOU PLAYED" if not str(m["player_tag"]).is_empty() else ""], ui.ACCENT if not str(m["player_tag"]).is_empty() else ui.TEXT)
		if bool(e["finished"]):
			_line(ui, card, "CHAMPION: " + str(Pro.team(e["champion"])["name"]), ui.ACCENT)
			if e.has("mvp"):
				var mvp: Dictionary = e["mvp"]
				card.add_child(ui._profile_button(str(mvp["id"]), ui._t("MVP: %s · %.2f RTG") % [mvp["name"], mvp["rating"]], 30, 0))
		else:
			for i in range(Cups.PAIRS.size()):
				if i >= e["matches"].size():
					var pair: Array = Cups.PAIRS[i]
					_line(ui, card, "DAY %d  ·  %s vs %s  ·  BO1" % [int(e["start"])+i, e["teams"][pair[0]], e["teams"][pair[1]]], ui.MUTED)
			_line(ui, card, "Final on day %d · BO3" % (int(e["start"])+3), ui.MUTED)
	var history: VBoxContainer = ui._card(ui.page_container, "PAST CHAMPIONS", "LAST 30 COMPLETED CUPS", 0)
	for e in s["archive"]:
		_line(ui, history, "%s #%d  ·  %s  ·  $%d club prize" % [e["name"], e["edition"], Pro.team(e["champion"])["name"], roundi(float(e["prize"])*0.6)], ui.TEXT)
	if s["archive"].is_empty():
		_line(ui, history, "No completed events yet.", ui.MUTED)

static func clubs(ui) -> void:
	ui._add_page_header("PRO SCENE / EU CLUBS", "Club rankings", "One combined club table. Cup placements award points; higher-tier events are worth more.")
	for team in Cups.rankings(ui.career):
		var card: VBoxContainer = ui._card(ui.page_container, "", "", 0)
		var row := HBoxContainer.new()
		card.add_child(row)
		row.add_child(Art.view(Art.logo(team["tag"]), Vector2(50,50)))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
		column.add_child(ui._label("#%d  %s  /  %s" % [team["rank"], team["name"], team["tier"]], 17, ui.TEXT, true))
		column.add_child(ui._label(ui._t("%d POINTS  ·  %d TITLES  ·  %d/%d SERIES WON  ·  $%d PRIZE") % [team["points"], team["titles"], team["wins"], team["series"], team["prize"]], 12, ui.MUTED, false))
		var roster := HFlowContainer.new()
		card.add_child(roster)
		var active: Dictionary = ContractData.state(ui.career)["contract"]
		for p in Pro.lineup(ui.career, Pro.team(team["tag"]), str(active.get("tag", "")) == str(team["tag"]) and int(ContractData.state(ui.career)["bench_since"]) == 0):
			roster.add_child(ui._profile_button(str(p["id"]), str(p["name"]), 26, 0))
	ui.page_container.add_child(ui._button("VIEW TOURNAMENTS", Callable(ui, "_show_page").bind("TOURNAMENTS"), true))
