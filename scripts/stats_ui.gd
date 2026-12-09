extends RefCounted

const Stats = preload("res://scripts/career_stats.gd")
const EloGraph = preload("res://scripts/elo_graph.gd")
const GREEN := Color(0.76, 0.96, 0.28)
const WHITE := Color(0.91, 0.94, 0.97)
const MUTED := Color(0.60, 0.65, 0.71)
const RED := Color(0.96, 0.31, 0.34)

static func _picker(ui, parent: Control, options: Array, current: String, on_change: Callable) -> void:
	var picker := OptionButton.new()
	picker.custom_minimum_size = Vector2(150, 40)
	picker.add_theme_font_size_override("font_size", 14)
	for option in options:
		picker.add_item(str(option))
	picker.select(maxi(0, options.find(current)))
	picker.item_selected.connect(func(index: int): on_change.call(str(options[index])))
	parent.add_child(picker)

static func _row(parent: Control, gap: int = 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

static func _grid(parent: Control, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 13)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	return grid

static func _cells(ui, table: GridContainer, values: Array, color: Color = WHITE, heading: bool = false) -> void:
	for i in range(values.size()):
		var label: Label = ui._label(str(values[i]), 11 if heading else 12, MUTED if heading else color, true)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.custom_minimum_size.y = 25
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		table.add_child(label)

static func _metric(ui, parent: Control, name: String, value: String, note: String) -> void:
	ui._add_stat_card(parent, name, value, note)

static func build_ladder(ui) -> void:
	var career: Dictionary = ui.career
	var rankings: Array = Stats.rankings(career)
	var own_rank := 0
	for entry in rankings:
		if entry["id"] == "you":
			own_rank = int(entry["rank"])
			break
	ui._add_page_header("COMPETITIVE / GLOBAL RANKINGS", "The ladder never stands still.", "Offline fictional ladder. Other players' ratings evolve after each career day. Recent statistics cover up to 20 games.")
	var overview := _grid(ui.page_container, 4)
	_metric(ui, overview, "GLOBAL RANK", "#%d" % own_rank, "of %d players" % rankings.size())
	_metric(ui, overview, "YOUR ELO", str(int(career["elo"])), "Live rating")
	_metric(ui, overview, "TOP %", Stats.percent(own_rank, rankings.size()), "ELO rank percentile")
	_metric(ui, overview, "LEADER ELO", str(int(rankings[0]["elo"])), str(rankings[0]["name"]))
	var card: VBoxContainer = ui._card(ui.page_container, "PLAYER RANKINGS", "GLOBAL ELO POSITION IS RETAINED WHEN FILTERING", 0)
	var controls := _row(card)
	_picker(ui, controls, ["ALL", "ROOKIE", "SEMI-PRO", "T3", "T2", "T1"], ui.ladder_filter, func(value: String):
		ui.ladder_filter = value
		ui.ladder_page = 0
		ui._show_page("LADDER"))
	_picker(ui, controls, ["ELO", "WIN RATE", "MATCHES", "K/D", "HS %", "AVG KILLS"], ui.ladder_sort, func(value: String):
		ui.ladder_sort = value
		ui.ladder_page = 0
		ui._show_page("LADDER"))
	var search := LineEdit.new()
	search.placeholder_text = "Find player or country"
	search.text = ui.ladder_search
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.custom_minimum_size = Vector2(160, 40)
	search.add_theme_font_size_override("font_size", 14)
	controls.add_child(search)
	var apply := func():
		ui.ladder_search = search.text.strip_edges()
		ui.ladder_page = 0
		ui._show_page("LADDER")
	search.text_submitted.connect(func(_value: String): apply.call())
	controls.add_child(ui._button("SEARCH", apply, false))
	controls.add_child(ui._button("RESET", func():
		ui.ladder_search = ""
		ui.ladder_filter = "ALL"
		ui.ladder_sort = "ELO"
		ui.ladder_page = 0
		ui._show_page("LADDER"), false))
	var filtered: Array = []
	for entry in rankings:
		if ui.ladder_filter != "ALL" and entry["tier"] != ui.ladder_filter:
			continue
		var search_term: String = ui.ladder_search.to_lower()
		if not search_term.is_empty() and not (str(entry["name"]) + " " + str(entry["country"])).to_lower().contains(search_term):
			continue
		filtered.append(entry)
	var sort_mode: String = ui.ladder_sort
	filtered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var av := float(a["elo"])
		var bv := float(b["elo"])
		if sort_mode == "WIN RATE":
			av = float(a["winrate"]) if int(a["count"]) > 0 else -1.0
			bv = float(b["winrate"]) if int(b["count"]) > 0 else -1.0
		elif sort_mode == "MATCHES":
			av = float(a["matches"])
			bv = float(b["matches"])
		elif sort_mode in ["K/D", "HS %", "AVG KILLS"]:
			var key: String = {"K/D": "kd", "HS %": "hs", "AVG KILLS": "avg_kills"}[sort_mode]
			av = float(a[key]) if int(a["count"]) > 0 else -1.0
			bv = float(b[key]) if int(b["count"]) > 0 else -1.0
		return av > bv if av != bv else int(a["rank"]) < int(b["rank"]))
	var pages := maxi(1, ceili(float(filtered.size()) / 12.0))
	ui.ladder_page = clampi(int(ui.ladder_page), 0, pages - 1)
	var table := _grid(card, 10)
	_cells(ui, table, ["RANK", "PLAYER", "REGION", "TIER", "ELO", "PLAYED", "WR %", "K/D", "HS %", "AVG K"], MUTED, true)
	var offset := int(ui.ladder_page) * 12
	for i in range(offset, mini(offset + 12, filtered.size())):
		var entry: Dictionary = filtered[i]
		var played := int(entry["matches"])
		var has_stats := int(entry["count"]) > 0
		_cells(ui, table, ["#%d" % int(entry["rank"]), str(entry["name"]) + (" (YOU)" if entry["id"] == "you" else ""), entry["country"], entry["tier"], str(int(entry["elo"])), str(played), "%.0f%%" % float(entry["winrate"]) if has_stats else "—", "%.2f" % float(entry["kd"]) if has_stats else "—", "%.0f%%" % float(entry["hs"]) if has_stats else "—", "%.1f" % float(entry["avg_kills"]) if has_stats else "—"], GREEN if entry["id"] == "you" else WHITE)
	if filtered.is_empty():
		card.add_child(ui._label("No matching players.", 14, MUTED, false))
	var footer := _row(card)
	var previous: Button = ui._button("PREVIOUS", func():
		ui.ladder_page -= 1
		ui._show_page("LADDER"), false)
	previous.disabled = int(ui.ladder_page) == 0
	footer.add_child(previous)
	footer.add_child(ui._label("PAGE %d / %d  ·  %d PLAYERS" % [int(ui.ladder_page)+1, pages, filtered.size()], 12, MUTED, true))
	var next: Button = ui._button("NEXT", func():
		ui.ladder_page += 1
		ui._show_page("LADDER"), false)
	next.disabled = int(ui.ladder_page) >= pages-1
	footer.add_child(next)
	footer.add_child(ui._button("MY POSITION", func():
		ui.ladder_filter = "ALL"
		ui.ladder_search = ""
		ui.ladder_sort = "ELO"
		ui.ladder_page = floori(float(own_rank-1) / 12.0)
		ui._show_page("LADDER"), true))

static func build_stats(ui) -> void:
	var career: Dictionary = ui.career
	var totals: Dictionary = career.get("stats_totals", {})
	if totals.is_empty():
		totals = Stats.empty_stats()
	var n := int(totals["matches"])
	var rounds := int(totals["rounds"])
	var kills := int(totals["kills"])
	var deaths := int(totals["deaths"])
	var assists := int(totals["assists"])
	var played := int(career["matches"])
	var wins := int(career["wins"])
	ui._add_page_header("CAREER / PERFORMANCE LAB", "Know your game.", "Personal performance comes from simulated round events. Detailed data covers %d of %d career matches; legacy results are not invented." % [n, played])
	var trend: VBoxContainer = ui._card(ui.page_container, "ELO HISTORY", "LAST 50 TRACKED MATCHES", 0)
	var graph := EloGraph.new()
	trend.add_child(graph)
	graph.set_values(career.get("match_archive", []))
	var cards := _grid(ui.page_container, 4)
	_metric(ui, cards, "ELO", str(int(career["elo"])), "Current ladder rating")
	_metric(ui, cards, "PEAK ELO", str(maxi(int(career["elo"]), int(career.get("peak_elo", 650)))), "Highest recorded")
	_metric(ui, cards, "MATCHES", str(played), "%dW / %dL" % [wins, int(career["losses"])])
	_metric(ui, cards, "WIN RATE", Stats.percent(wins, played), "All career matches")
	_metric(ui, cards, "RATING", Stats.ratio(float(totals["rating_sum"]), n), "NEXT ROUND rating")
	_metric(ui, cards, "K/D", Stats.ratio(kills, deaths), "Kills per death")
	_metric(ui, cards, "ADR", Stats.ratio(float(totals["damage"]), rounds), "Simulated damage / round")
	_metric(ui, cards, "HEADSHOTS", Stats.percent(float(totals["headshots"]), kills), "Share of kills")
	_metric(ui, cards, "KILLS", str(kills), "Personal eliminations")
	_metric(ui, cards, "DEATHS", str(deaths), "Personal deaths")
	_metric(ui, cards, "ASSISTS", str(assists), "Team support")
	_metric(ui, cards, "KAS", Stats.percent(float(totals["kas"]), rounds), "Kill, assist or survival")
	_metric(ui, cards, "KPR", Stats.ratio(kills, rounds), "Kills per round")
	_metric(ui, cards, "DPR", Stats.ratio(deaths, rounds), "Deaths per round")
	_metric(ui, cards, "APR", Stats.ratio(assists, rounds), "Assists per round")
	_metric(ui, cards, "MULTI-KILLS", str(int(totals["multi"])), "2+ kills in a round")
	_metric(ui, cards, "CT WIN RATE", Stats.percent(float(totals["ct_wins"]), float(totals["ct_rounds"])), "Round wins on CT")
	_metric(ui, cards, "T WIN RATE", Stats.percent(float(totals["t_wins"]), float(totals["t_rounds"])), "Round wins on T")
	_metric(ui, cards, "ROUND WIN RATE", Stats.percent(float(totals["round_wins"]), rounds), "%d rounds tracked" % rounds)
	_metric(ui, cards, "MVP AWARDS", str(int(totals["mvps"])), "Top match rating")
	_metric(ui, cards, "BEST KILLS", str(int(totals["best_kills"])), "Single match record")
	_metric(ui, cards, "BEST RATING", "%.2f" % float(totals["best_rating"]) if n > 0 else "—", "Single match record")
	_metric(ui, cards, "OVERTIMES", str(int(totals["overtimes"])), "Matches beyond MR12")
	_metric(ui, cards, "CURRENT STREAK", "%+d" % int(career["streak"]), "Consecutive wins / losses")
	var map_card: VBoxContainer = ui._card(ui.page_container, "MAP PERFORMANCE", "TRACKED MATCHES BY MAP", 0)
	var map_table := _grid(map_card, 9)
	_cells(ui, map_table, ["MAP", "PLAYED", "W", "WIN %", "K/D", "ADR", "RATING", "CT %", "T %"], MUTED, true)
	var maps: Dictionary = career.get("map_stats", {})
	for map_name in Stats.MAPS:
		var d: Dictionary = maps.get(map_name, Stats.empty_stats())
		_cells(ui, map_table, [map_name, str(int(d["matches"])), str(int(d["wins"])), Stats.percent(d["wins"], d["matches"]), Stats.ratio(d["kills"], d["deaths"]), Stats.ratio(d["damage"], d["rounds"]), Stats.ratio(d["rating_sum"], d["matches"]), Stats.percent(d["ct_wins"], d["ct_rounds"]), Stats.percent(d["t_wins"], d["t_rounds"])])
	var archive: Array = career.get("match_archive", [])
	var history_card: VBoxContainer = ui._card(ui.page_container, "MATCH ARCHIVE", "LAST 200 DETAILED MATCHES / NEWEST FIRST", 0)
	var history_table := _grid(history_card, 10)
	_cells(ui, history_table, ["MATCH", "MAP", "OPPONENT", "RESULT", "SCORE", "K / D / A", "ADR", "RATING", "ELO", "CHANGE"], MUTED, true)
	var pages := maxi(1, ceili(float(archive.size()) / 12.0))
	ui.stats_page = clampi(int(ui.stats_page), 0, pages-1)
	var first := archive.size() - 1 - int(ui.stats_page) * 12
	for i in range(first, maxi(-1, first-12), -1):
		var item: Dictionary = archive[i]
		_cells(ui, history_table, ["#%d" % int(item["number"]), item["map"], item["opponent"], "WIN" if item["won"] else "LOSS", item["score"], "%d / %d / %d" % [int(item["kills"]), int(item["deaths"]), int(item["assists"])], "%.1f" % float(item["adr"]), "%.2f" % float(item["rating"]), str(int(item["elo"])), "%+d" % int(item["delta"])], GREEN if item["won"] else RED)
	if archive.is_empty():
		history_card.add_child(ui._label("Play a match to unlock detailed statistics.", 14, MUTED, false))
	var nav := _row(history_card)
	var prev: Button = ui._button("PREVIOUS", func():
		ui.stats_page -= 1
		ui._show_page("STATS"), false)
	prev.disabled = int(ui.stats_page) == 0
	nav.add_child(prev)
	nav.add_child(ui._label("PAGE %d / %d" % [int(ui.stats_page)+1, pages], 12, MUTED, true))
	var next: Button = ui._button("NEXT", func():
		ui.stats_page += 1
		ui._show_page("STATS"), false)
	next.disabled = int(ui.stats_page) >= pages-1
	nav.add_child(next)
	build_scoreboard(ui, ui.page_container, career.get("last_match", {}))

static func build_scoreboard(ui, parent: Control, result: Dictionary) -> void:
	var players: Array = result.get("scoreboard", [])
	if players.size() != 10:
		return
	var rounds: Array = result.get("rounds", [])
	var card: VBoxContainer = ui._card(parent, "MATCH SCOREBOARD", "10 PLAYERS / SIMULATED ROUND EVENTS", 0)
	for team_id in range(2):
		card.add_child(ui._label("YOUR TEAM" if team_id == 0 else str(result.get("opponent", "OPPONENT")), 14, GREEN if team_id == 0 else RED, true))
		var table := _grid(card, 10)
		_cells(ui, table, ["PLAYER", "ROLE", "K", "D", "A", "K/D", "ADR", "HS %", "KAS %", "RATING"], MUTED, true)
		for i in range(team_id * 5, team_id * 5 + 5):
			var p: Dictionary = players[i]
			var display_name := str(p["name"]) + (" ★" if i == int(result.get("mvp_index", -1)) else "")
			_cells(ui, table, [display_name, p["role"], str(int(p["kills"])), str(int(p["deaths"])), str(int(p["assists"])), Stats.ratio(p["kills"], p["deaths"]), Stats.ratio(p["damage"], rounds.size()), Stats.percent(p["headshots"], p["kills"]), Stats.percent(p["kas"], rounds.size()), "%.2f" % float(p["rating"])], GREEN if i == 0 else WHITE)
