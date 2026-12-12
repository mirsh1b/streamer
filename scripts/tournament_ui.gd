extends RefCounted

const ClubNames = preload("res://scripts/game_data.gd")

const ContractData = preload("res://scripts/career_contract_data.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Hub = preload("res://scripts/club_hub_ui.gd")
const Art = preload("res://scripts/visual_assets.gd")
const TeamBackdrops = preload("res://scripts/team_backdrops.gd")
const Design = preload("res://scripts/cyber_design.gd")
const UIStrings = preload("res://scripts/interface_ui.gd")
const ResultUI = preload("res://scripts/tournament_result_ui.gd")
const Snapshot = preload("res://scripts/news_event_snapshot.gd")

static func _results(ui,event: Dictionary) -> void:
	var mvp: Dictionary=event.get("mvp",{})
	var summary := {"name":event.get("name",""),"tier":event.get("tier",""),"edition":event.get("edition",0),"champion":event.get("champion",""),"runner_up":event.get("runner_up",""),"mvp":mvp.get("name",""),"mvp_id":mvp.get("id","")}
	if mvp.has("rating"): summary["rating"]=mvp["rating"]
	ResultUI.open_event(ui,summary,Snapshot.cup_card(event),int(event.get("start",0))+3)

static func _line(ui, parent: Control, value: String, color: Color) -> void:
	var label: Label = ui._label(value, 13, color, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func build(ui) -> void:
	var c: Dictionary = ui.career
	var s := Cups.state(c)
	ui._add_page_header("HLTV / COUNTER-STRIKE 2", "Турниры", "Расписание, текущие соревнования и архив завершённых турниров")
	var pages := UIStrings.workspace_tabs(ui,ui.page_container,"TournamentWorkspace",["Обзор","Турниры","Результаты"] if ui.ui_language=="ru" else ["Overview","Events","Archive"])
	var overview := Design.accent_card(ui, pages[0], "YOUR TOURNAMENT CAREER", UIStrings.career_status(ContractData.status(c),ui.ui_language), Design.CYAN)
	overview.name = "CyberTournamentSummary"
	var metrics := Design.row(overview, Design.width(ui)>=620.0, 5)
	Design.metric(ui,metrics,"TITLES",str(s["player_titles"]),Design.GOLD)
	Design.metric(ui,metrics,"ЛИЧНЫЕ ПРИЗОВЫЕ","$%d" % int(s["player_prize"]),Design.GREEN)
	Design.metric(ui,metrics,"ДЕНЬ СЛЕД. ТУРНИРА",str(Cups.upcoming(c)),Design.CYAN)
	_line(ui, overview, "Кубки и официальные встречи клуба проходят в 18:00. Регулярные туры — в среду, субботу и воскресенье вне кубковых дней; новые кубки завершаются в воскресенье.", Design.MUTED)
	var day := int(c["day"])
	for offset in range(15):
		var fixture := Cups.Activity.regular_fixture(c,day+offset)
		if not fixture.is_empty() and day+offset>int(s["last_day"]):
			var next_match:=HFlowContainer.new()
			next_match.add_theme_constant_override("h_separation",7)
			next_match.add_theme_constant_override("v_separation",4)
			overview.add_child(next_match)
			next_match.add_child(ui._label("Ближайший матч · день %d ·"%[day+offset],12,Design.MUTED,true))
			var home_tag:=str(fixture["tag"])
			var home_link: Button=ui._button(ClubNames.club_display_name(home_tag)+"  ↗",Callable(ui,"_open_club_page").bind(home_tag),false)
			home_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
			home_link.tooltip_text="Открыть страницу "+ClubNames.club_display_name(home_tag)
			TeamBackdrops.button(home_link,home_tag)
			next_match.add_child(home_link)
			next_match.add_child(ui._label("VS",11,Design.MUTED,true))
			var opponent_tag:=str(fixture["opponent"])
			var opponent_link: Button=ui._button(ClubNames.club_display_name(opponent_tag)+"  ↗",Callable(ui,"_open_club_page").bind(opponent_tag),false)
			opponent_link.disabled=home_link.disabled
			opponent_link.tooltip_text="Открыть страницу "+ClubNames.club_display_name(opponent_tag)
			TeamBackdrops.button(opponent_link,opponent_tag)
			next_match.add_child(opponent_link)
			break
	_line(ui, overview, "Signed starters play their club's scheduled maps. Free agents and benched players can follow the results.", ui.MUTED)
	var advance: Button = ui._button("END DAY / SLEEP", Callable(ui, "_tournament_day"), true)
	advance.disabled = ui.match_busy or ui.activity_busy
	var actions := HFlowContainer.new()
	overview.add_child(actions)
	actions.add_child(advance)
	actions.add_child(ui._button("AWARDS", Callable(ui, "_show_page").bind("AWARDS"), false))
	actions.add_child(ui._button("CLUB RANKINGS", Callable(ui, "_show_page").bind("CLUBS"), false))
	var events_col := UIStrings.bounded_list(pages[1],clampf(ui.page_scroll.size.y*0.72,280.0,800.0),"TournamentEventPages")
	var rail := pages[2]
	if s["events"].is_empty():
		for i in range(Cups.TITLES.size()):
			var card := Design.accent_card(ui,events_col,Cups.TITLES[i].to_upper(),ui._t("T%d  /  START DAY %d") % [3-i,s["next_start"]],_tier_color("T%d" % (3-i)))
			_line(ui, card, "$%d призовых · три клуба · финал BO3" % Cups.PURSES[i], Design.WHITE)
	for e in s["events"]:
		var card := Design.accent_card(ui,events_col,"%s  #%d" % [str(e["name"]).to_upper(),e["edition"]],ui._t("%s  /  DAY %d–%d  /  $%d PRIZE") % [e["tier"],e["start"],int(e["start"])+3,e["prize"]],_tier_color(str(e["tier"])))
		card.add_child(ui._badge("ЗАВЕРШЁН" if bool(e["finished"]) else "ИДЁТ ТУРНИР",Design.ALT,Design.GREEN if bool(e["finished"]) else Design.CYAN))
		var event_details: Button=ui._button("ОТКРЫТЬ ТУРНИР И РЕЗУЛЬТАТЫ  ↗",_results.bind(ui,e.duplicate(true)),false)
		event_details.name="TournamentEventDetails_"+str(e.get("tier",""))+"_"+str(e.get("edition",0))
		event_details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		event_details.alignment=HORIZONTAL_ALIGNMENT_LEFT
		event_details.custom_minimum_size.y=36
		event_details.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
		event_details.tooltip_text="Открыть сохранённую сетку, матчи и составы"
		var event_brand:=str(e.get("champion",""))
		var event_teams: Array=e.get("teams",[])
		if event_brand.is_empty() and not event_teams.is_empty(): event_brand=str(event_teams[0])
		if not event_brand.is_empty(): TeamBackdrops.button(event_details,event_brand)
		card.add_child(event_details)
		for tag in Cups.standings(e):
			var team := Pro.team(tag,c)
			var row := HBoxContainer.new()
			card.add_child(row)
			row.add_child(Art.view(Art.logo(tag), Vector2(32,32)))
			var team_link: Button=ui._button(str(team["name"])+"  ↗",Callable(ui,"_open_club_page").bind(tag),false)
			team_link.name="TournamentTeam_"+tag
			team_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
			team_link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			team_link.alignment=HORIZONTAL_ALIGNMENT_LEFT
			team_link.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			team_link.tooltip_text=str(team["name"])+" · Открыть страницу команды"
			TeamBackdrops.button(team_link,tag)
			row.add_child(team_link)
			var stats: Dictionary = e["table"][tag]
			row.add_child(ui._label(ui._t("%dW / %dL   ·   %+d RD") % [stats["wins"], stats["losses"], stats["round_diff"]], 12, Design.MUTED, true))
		Design.separator(card)
		for match_index in range(e["matches"].size()):
			var m: Dictionary=e["matches"][match_index]
			var details:=PackedStringArray()
			for map in m.get("maps",[]):
				details.append("%s %d:%d"%[map.get("map","—"),int(map.get("a",0)),int(map.get("b",0))])
			var match_text: String="%s  ·  %s %d:%d %s  |  %s%s  ↗"%["ФИНАЛ BO3" if bool(m.get("final",false)) else "ГРУППА BO1",ClubNames.club_display_name(str(m.get("a","—"))),int(m.get("a_maps",0)),int(m.get("b_maps",0)),ClubNames.club_display_name(str(m.get("b","—"))),", ".join(details)," · ТЫ ИГРАЛ" if not str(m.get("player_tag","")).is_empty() else ""]
			var match_link: Button=ui._button(match_text,_results.bind(ui,e.duplicate(true)),false)
			match_link.name="TournamentMatch_%s_%d_%d"%[str(e.get("tier","")),int(e.get("edition",0)),match_index]
			match_link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			match_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
			match_link.custom_minimum_size.y=46
			match_link.alignment=HORIZONTAL_ALIGNMENT_LEFT
			match_link.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			match_link.tooltip_text="Открыть сетку, соперников и сохранённые результаты турнира"
			match_link.add_theme_stylebox_override("normal",ui._make_style(Color("#202b37"),Color("#3a4b5c"),5))
			match_link.add_theme_stylebox_override("hover",ui._make_style(Color("#2b4052"),Design.CYAN,5))
			match_link.add_theme_stylebox_override("pressed",ui._make_style(Color("#1a2a38"),Design.CYAN,5))
			card.add_child(match_link)
		if bool(e["finished"]):
			var champion_tag:=str(e.get("champion",""))
			if not champion_tag.is_empty():
				var champion_link: Button=ui._button("ЧЕМПИОН: "+ClubNames.club_display_name(champion_tag)+"  ↗",Callable(ui,"_open_club_page").bind(champion_tag),false)
				champion_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
				champion_link.tooltip_text="Открыть страницу чемпиона"
				TeamBackdrops.button(champion_link,champion_tag)
				card.add_child(champion_link)
			if e.has("mvp"):
				var mvp: Dictionary = e["mvp"]
				card.add_child(ui._profile_button(str(mvp["id"]), ui._t("MVP: %s · %.2f RTG") % [mvp["name"], mvp["rating"]], 30, 0))
		else:
			for i in range(Cups.PAIRS.size()):
				if i >= e["matches"].size():
					var pair: Array=Cups.PAIRS[i]
					var fixture_row:=HFlowContainer.new()
					fixture_row.add_theme_constant_override("h_separation",6)
					card.add_child(fixture_row)
					fixture_row.add_child(ui._label("ДЕНЬ %d ·"%[int(e["start"])+i],12,ui.MUTED,true))
					for side in pair:
						var opponent_tag:=str(e["teams"][side])
						var team_link: Button=ui._button(ClubNames.club_display_name(opponent_tag),Callable(ui,"_open_club_page").bind(opponent_tag),false)
						team_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
						team_link.tooltip_text="Открыть страницу "+ClubNames.club_display_name(opponent_tag)
						TeamBackdrops.button(team_link,opponent_tag)
						fixture_row.add_child(team_link)
					fixture_row.add_child(ui._label("· BO1",12,ui.MUTED,true))
			_line(ui, card, "Финал в день %d · BO3" % (int(e["start"])+3), ui.MUTED)
	var history := Design.accent_card(ui,rail,"PAST CHAMPIONS","LAST 30 COMPLETED CUPS",Design.PINK)
	history.name = "CyberCupArchive"
	var archive_rows := UIStrings.bounded_list(history,clampf(ui.page_scroll.size.y*0.65,220.0,720.0),"TournamentArchiveRows")
	for e in s["archive"]:
		var archive_card := ResultUI.surface(archive_rows,Design.GOLD.darkened(0.45),Color("#1c2733"),8)
		var archive_head := ResultUI.horizontal(archive_card)
		var champion := str(e.get("champion",""))
		if not champion.is_empty(): archive_head.add_child(Art.view(Art.logo(champion),Vector2(38,38)))
		var archive_title: Button=ui._button("%s #%d  ↗"%[e.get("name",""),e.get("edition",0)],_results.bind(ui,e.duplicate(true)),false)
		archive_title.name="TournamentArchiveTitle_"+str(e.get("tier",""))+"_"+str(e.get("edition",0))
		archive_title.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
		archive_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		archive_title.alignment=HORIZONTAL_ALIGNMENT_LEFT
		archive_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		archive_title.add_theme_font_size_override("font_size",15)
		archive_title.tooltip_text="Открыть архивный турнир"
		archive_title.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		archive_title.add_theme_color_override("font_color",Design.WHITE)
		archive_head.add_child(archive_title)
		if not champion.is_empty():
			var champion_link: Button=ui._button(ClubNames.club_display_name(champion)+"  ↗",Callable(ui,"_open_club_page").bind(champion),false)
			champion_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
			champion_link.tooltip_text="Открыть страницу чемпиона"
			TeamBackdrops.button(champion_link,champion)
			archive_head.add_child(champion_link)
		_line(ui,archive_card,"Призовые клуба: $%d"%roundi(float(e.get("prize",0))*0.6),Design.GOLD)
		var archive_button: Button=ui._button("СЕТКА ТУРНИРА →",_results.bind(ui,e),false)
		archive_button.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
		archive_card.add_child(archive_button)
	if s["archive"].is_empty():
		_line(ui, history, "No completed events yet.", ui.MUTED)

static func clubs(ui) -> void:
	Hub.build(ui)

static func legacy_rankings(ui) -> void:
	ui._add_page_header("PRO SCENE / EU CLUBS", "Club rankings", "One combined club table. Cup placements award points; higher-tier events are worth more.")
	var grid := GridContainer.new()
	grid.columns = 2 if Design.width(ui)>=1000.0 else 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.page_container.add_child(grid)
	var rankings := Cups.rankings(ui.career)
	var page_size := grid.columns*2
	var pages := maxi(1,ceili(float(rankings.size())/float(page_size)))
	var current := clampi(int(ui.get_meta("club_ranking_page",0)),0,pages-1)
	for team in rankings.slice(current*page_size,(current+1)*page_size):
		var card := TeamBackdrops.banner(grid,str(team["tag"]),8)
		var row := HBoxContainer.new()
		card.add_child(row)
		row.add_child(Art.view(Art.logo(team["tag"]), Vector2(50,50)))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
		var team_link: Button=ui._button("#%d  %s  /  %s  ↗"%[team["rank"],team["name"],team["tier"]],Callable(ui,"_open_club_page").bind(str(team["tag"])),false)
		team_link.name="LegacyClubRank_"+str(team["tag"])
		team_link.disabled=ui.match_busy or ui.activity_busy or ui.planner_running or ui.role_selecting or ui.room_open or ui.dm_waiting
		team_link.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		team_link.alignment=HORIZONTAL_ALIGNMENT_LEFT
		team_link.tooltip_text=str(team["name"])+" · Открыть страницу команды"
		team_link.add_theme_font_size_override("font_size",17)
		TeamBackdrops.button(team_link,str(team["tag"]))
		column.add_child(team_link)
		column.add_child(ui._label(ui._t("%d POINTS  ·  %d TITLES  ·  %d/%d SERIES WON  ·  $%d PRIZE") % [team["points"], team["titles"], team["wins"], team["series"], team["prize"]], 12, ui.MUTED, false))
		var roster := HFlowContainer.new()
		card.add_child(roster)
		var active: Dictionary = ContractData.state(ui.career)["contract"]
		for p in Pro.lineup(ui.career, Pro.team(team["tag"]), str(active.get("tag", "")) == str(team["tag"]) and int(ContractData.state(ui.career)["bench_since"]) == 0):
			roster.add_child(ui._profile_button(str(p["id"]), str(p["name"]), 26, 0))
	var pager := HFlowContainer.new()
	ui.page_container.add_child(pager)
	var previous: Button=ui._button("PREVIOUS",func(): ui.set_meta("club_ranking_page",current-1); ui._show_page("CLUBS"),false)
	previous.name="ClubRankPrevious"
	previous.disabled=current==0
	pager.add_child(previous)
	pager.add_child(ui._label("%d / %d"%[current+1,pages],12,ui.MUTED,true))
	var next: Button=ui._button("NEXT",func(): ui.set_meta("club_ranking_page",current+1); ui._show_page("CLUBS"),false)
	next.name="ClubRankNext"
	next.disabled=current>=pages-1
	pager.add_child(next)
	pager.add_child(ui._button("VIEW TOURNAMENTS", Callable(ui, "_show_page").bind("TOURNAMENTS"), true))

static func _loc(_ui,_en: String,ru: String) -> String:
	return ru

static func _tier_color(tier: String) -> Color:
	return Design.GOLD if tier=="T1" else (Design.PINK if tier=="T2" else Design.CYAN)
