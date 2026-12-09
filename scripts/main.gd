extends Control

const GameData = preload("res://scripts/game_data.gd")
const MatchSimulator = preload("res://scripts/match_simulator.gd")

const BG := Color(0.027, 0.035, 0.051, 1.0)
const SIDEBAR := Color(0.035, 0.045, 0.063, 1.0)
const PANEL := Color(0.055, 0.067, 0.086, 1.0)
const PANEL_ALT := Color(0.071, 0.086, 0.106, 1.0)
const LINE := Color(0.13, 0.16, 0.19, 1.0)
const TEXT := Color(0.91, 0.94, 0.97, 1.0)
const MUTED := Color(0.53, 0.59, 0.65, 1.0)
const FAINT := Color(0.35, 0.41, 0.47, 1.0)
const ACCENT := Color(0.76, 0.96, 0.28, 1.0)
const ACCENT_DARK := Color(0.20, 0.27, 0.10, 1.0)
const RED := Color(0.96, 0.31, 0.34, 1.0)
const BLUE := Color(0.30, 0.70, 0.96, 1.0)

var career: Dictionary = {}
var active_page := "OVERVIEW"
var selected_map := "MIRAGE"
var page_container: VBoxContainer
var top_title: Label
var elo_top_label: Label
var day_top_label: Label
var nav_buttons: Dictionary = {}
var page_scroll: ScrollContainer
var find_match_button: Button
var match_status_label: Label
var match_busy := false
var match_status := ""



func _ready() -> void:
	career = SaveManager.load_career()
	_build_shell()
	_show_page("OVERVIEW")


func _build_shell() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var shell := HBoxContainer.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_constant_override("separation", 0)
	add_child(shell)

	var sidebar := PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(246, 0)
	sidebar.add_theme_stylebox_override("panel", _make_style(SIDEBAR, LINE, 0))
	shell.add_child(sidebar)

	var side_margin := MarginContainer.new()
	side_margin.add_theme_constant_override("margin_left", 19)
	side_margin.add_theme_constant_override("margin_right", 19)
	side_margin.add_theme_constant_override("margin_top", 25)
	side_margin.add_theme_constant_override("margin_bottom", 20)
	sidebar.add_child(side_margin)

	var side_column := VBoxContainer.new()
	side_column.add_theme_constant_override("separation", 17)
	side_margin.add_child(side_column)

	var brand_row := HBoxContainer.new()
	brand_row.add_theme_constant_override("separation", 11)
	side_column.add_child(brand_row)

	var brand_mark := PanelContainer.new()
	brand_mark.custom_minimum_size = Vector2(38, 38)
	brand_mark.add_theme_stylebox_override("panel", _make_style(ACCENT, ACCENT, 9))
	brand_row.add_child(brand_mark)
	var brand_mark_label := _label("N", 21, BG, true)
	brand_mark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand_mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	brand_mark.add_child(brand_mark_label)

	var brand_text := VBoxContainer.new()
	brand_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_text.add_theme_constant_override("separation", 0)
	brand_row.add_child(brand_text)
	brand_text.add_child(_label("NEXT ROUND", 14, TEXT, true))
	brand_text.add_child(_label("PRO CAREER SIMULATOR", 9, MUTED, true))

	side_column.add_child(_label("YOUR CAREER", 10, FAINT, true))
	var nav_items := [
		{"id": "OVERVIEW", "label": "01   OVERVIEW"},
		{"id": "FACEIT", "label": "02   FACEIT HUB"},
		{"id": "ROSTER", "label": "03   YOUR SQUAD"},
		{"id": "SCENE", "label": "04   PRO SCENE"},
		{"id": "TRAINING", "label": "05   TRAINING"}
	]
	for item in nav_items:
		var page_id: String = item["id"]
		var nav_button := _button(str(item["label"]), Callable(self, "_show_page").bind(page_id), false)
		nav_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		nav_button.custom_minimum_size = Vector2(0, 43)
		nav_buttons[page_id] = nav_button
		side_column.add_child(nav_button)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_column.add_child(spacer)

	var footer_card := _card(side_column, "PLAYER STATUS", "UNSIGNED ROOKIE", 105)
	footer_card.add_child(_label("No org. No contract.", 13, TEXT, true))
	footer_card.add_child(_label("The grind starts now.", 11, MUTED, false))
	footer_card.add_child(_badge("CAREER ACTIVE", ACCENT_DARK, ACCENT))

	var main_column := VBoxContainer.new()
	main_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_column.add_theme_constant_override("separation", 0)
	shell.add_child(main_column)

	var topbar := PanelContainer.new()
	topbar.custom_minimum_size = Vector2(0, 72)
	topbar.add_theme_stylebox_override("panel", _make_style(Color(0.035, 0.045, 0.062, 1.0), LINE, 0))
	main_column.add_child(topbar)

	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 31)
	top_margin.add_theme_constant_override("margin_right", 31)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.add_theme_constant_override("margin_bottom", 12)
	topbar.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 18)
	top_margin.add_child(top_row)

	top_title = _label("CAREER HUB", 12, TEXT, true)
	top_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_title)

	elo_top_label = _label("650 ELO", 12, ACCENT, true)
	top_row.add_child(elo_top_label)
	day_top_label = _label("DAY 01", 11, MUTED, true)
	top_row.add_child(day_top_label)

	var scroll := ScrollContainer.new()
	page_scroll = scroll
	scroll.name = "PageScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	main_column.add_child(scroll)

	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 31)
	content_margin.add_theme_constant_override("margin_right", 31)
	content_margin.add_theme_constant_override("margin_top", 27)
	content_margin.add_theme_constant_override("margin_bottom", 38)
	scroll.add_child(content_margin)

	page_container = VBoxContainer.new()
	page_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_container.add_theme_constant_override("separation", 17)
	content_margin.add_child(page_container)


func _show_page(page_id: String) -> void:
	var changed_page := active_page != page_id
	active_page = page_id
	if page_container == null:
		return

	find_match_button = null
	match_status_label = null
	for child in page_container.get_children():
		page_container.remove_child(child)
		child.queue_free()
	if changed_page:
		page_scroll.set_deferred("scroll_vertical", 0)
		page_scroll.set_deferred("scroll_horizontal", 0)

	for key in nav_buttons.keys():
		var button: Button = nav_buttons[key]
		var is_active: bool = str(key) == page_id
		button.add_theme_stylebox_override("normal", _make_style(PANEL_ALT if is_active else SIDEBAR, ACCENT_DARK if is_active else SIDEBAR, 9))
		button.add_theme_stylebox_override("hover", _make_style(PANEL_ALT, LINE, 9))
		button.add_theme_color_override("font_color", ACCENT if is_active else MUTED)
		button.add_theme_color_override("font_hover_color", TEXT)

	match page_id:
		"FACEIT":
			top_title.text = "FACEIT MATCHMAKING"
			_build_faceit()
		"ROSTER":
			top_title.text = "YOUR SQUAD"
			_build_roster()
		"SCENE":
			top_title.text = "THE PROFESSIONAL SCENE"
			_build_pro_scene()
		"TRAINING":
			top_title.text = "PLAYER DEVELOPMENT"
			_build_training()
		_:
			active_page = "OVERVIEW"
			top_title.text = "CAREER HUB"
			_build_overview()

	_refresh_topbar()


func _refresh_topbar() -> void:
	elo_top_label.text = "%s ELO  ·  %s" % [str(int(career.get("elo", 650))), GameData.tier_for_elo(int(career.get("elo", 650)))]
	day_top_label.text = "DAY %02d" % int(career.get("day", 1))


func _build_overview() -> void:
	_add_page_header("CAREER / SEASON 01", "Your name starts here.", "One player. One goal. Build a reputation, climb the ladder and earn a place on the pro stage.")

	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 15)
	page_container.add_child(hero_row)

	var intro := _card(hero_row, "", "", 225)
	intro.add_child(_badge("OPEN CIRCUIT  /  ROOKIE CONTRACT", ACCENT_DARK, ACCENT))
	intro.add_child(_label("FROM PUBLIC LOBBIES\nTO THE BIG STAGE", 29, TEXT, true))
	intro.add_child(_label("No team history. No tournament wins. Just your first season and a long road ahead.", 13, MUTED, false))
	intro.add_child(_button("ENTER FACEIT HUB   →", Callable(self, "_show_page").bind("FACEIT"), true))

	var target_card := _card(hero_row, "NEXT MILESTONE", "YOUR FIRST PROFESSIONAL GATE", 225)
	var current_elo := int(career.get("elo", 650))
	var target: Dictionary = GameData.next_target(current_elo)
	if current_elo >= 2100:
		target_card.add_child(_label("T1 / INTERNATIONAL STAGE", 22, ACCENT, true))
		target_card.add_child(_progress(100.0, ACCENT))
		target_card.add_child(_label("TOP TIER REACHED  ·  KEEP YOUR PLACE", 10, ACCENT, true))
	else:
		target_card.add_child(_label(str(target["tier"]) + " SCENE ACCESS", 23, TEXT, true))
		target_card.add_child(_label("%s / %s ELO" % [str(current_elo), str(int(target["elo"]))], 12, MUTED, true))
		target_card.add_child(_progress(_tier_progress(), ACCENT))
		target_card.add_child(_label("%d ELO TO QUALIFY" % maxi(0, int(target["elo"]) - current_elo), 11, ACCENT, true))

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 12)
	page_container.add_child(stats_row)

	var matches := int(career.get("matches", 0))
	var wins := int(career.get("wins", 0))
	var losses := int(career.get("losses", 0))
	var win_rate := 0.0 if matches == 0 else float(wins) / float(matches) * 100.0
	_add_stat_card(stats_row, "CURRENT ELO", str(int(career.get("elo", 650))), "Starting rating: 650")
	_add_stat_card(stats_row, "MATCH RECORD", "%dW  /  %dL" % [wins, losses], "%d matches played" % matches)
	_add_stat_card(stats_row, "WIN RATE", "%d%%" % roundi(win_rate), "Build consistency")
	_add_stat_card(stats_row, "PLAYER SKILL", "%d / 100" % roundi(float(career.get("skill", 34.0))), "Individual development")

	var lower_row := HBoxContainer.new()
	lower_row.add_theme_constant_override("separation", 15)
	page_container.add_child(lower_row)

	var form_card := _card(lower_row, "RECENT FORM", "LAST MATCHES", 165)
	var history: Array = career.get("history", [])
	var form_row := HFlowContainer.new()
	form_row.add_theme_constant_override("h_separation", 7)
	form_row.add_theme_constant_override("v_separation", 5)
	form_card.add_child(form_row)
	if history.is_empty():
		form_row.add_child(_label("NO MATCHES YET", 12, MUTED, true))
	else:
		for entry in history:
			var won: bool = bool(entry.get("won", false))
			form_row.add_child(_badge("W" if won else "L", Color(0.10, 0.25, 0.16, 1.0) if won else Color(0.28, 0.11, 0.13, 1.0), ACCENT if won else RED))
	form_card.add_child(_label("Every match moves your career forward.", 11, MUTED, false))

	var scene_card := _card(lower_row, "THE PRO SCENE", "THREE LEVELS. ONE DESTINATION.", 165)
	for tier in ["T3", "T2", "T1"]:
		var tier_row := HBoxContainer.new()
		tier_row.add_child(_label(tier, 13, ACCENT if _tier_unlocked(tier) else TEXT, true))
		var tier_spacer := Control.new()
		tier_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tier_row.add_child(tier_spacer)
		tier_row.add_child(_label("UNLOCKED" if _tier_unlocked(tier) else "LOCKED", 10, ACCENT if _tier_unlocked(tier) else FAINT, true))
		scene_card.add_child(tier_row)


func _build_faceit() -> void:
	_add_page_header("COMPETITIVE / SOLO QUEUE", "Prove it in the server.", "Queue into a simulated 5v5 match. Every round is calculated, every result changes your ELO.")

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 15)
	page_container.add_child(top_row)

	var queue_card := _card(top_row, "MATCHMAKING", "STANDARD 5V5  ·  SOLO QUEUE", 275)
	queue_card.add_child(_label("FIRST TO 13", 25, TEXT, true))
	queue_card.add_child(_label("MR12 regulation · side switch · overtime at 12:12", 12, MUTED, false))
	queue_card.add_child(_label("SELECT MAP", 10, FAINT, true))

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 10)
	queue_card.add_child(map_row)
	var map_picker := OptionButton.new()
	map_picker.custom_minimum_size = Vector2(180, 42)
	map_picker.add_theme_stylebox_override("normal", _make_style(PANEL_ALT, LINE, 8))
	map_picker.add_theme_color_override("font_color", TEXT)
	map_picker.add_theme_font_size_override("font_size", 12)
	map_picker.focus_mode = Control.FOCUS_ALL
	map_picker.disabled = match_busy
	for map_name in ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]:
		map_picker.add_item(map_name)
	map_picker.select(maxi(0, ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"].find(selected_map)))
	map_picker.item_selected.connect(_on_map_selected)
	map_row.add_child(map_picker)
	map_row.add_child(_label("MAP POOL  /  5 MAPS", 10, MUTED, true))

	find_match_button = _button("SEARCHING..." if match_busy else "FIND MATCH   →", Callable(self, "_run_match"), true)
	find_match_button.name = "FindMatch"
	find_match_button.disabled = match_busy
	queue_card.add_child(find_match_button)
	match_status_label = _label(match_status if not match_status.is_empty() else "Ready to queue. Offline 5v5 simulation.", 12, MUTED, false)
	match_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	queue_card.add_child(match_status_label)

	var rank_card := _card(top_row, "YOUR LADDER", "PERSONAL RATING", 275)
	rank_card.add_child(_label(str(int(career.get("elo", 650))), 39, ACCENT, true))
	rank_card.add_child(_label(GameData.tier_for_elo(int(career.get("elo", 650))) + " DIVISION", 11, TEXT, true))
	rank_card.add_child(_progress(_tier_progress(), ACCENT))
	var target: Dictionary = GameData.next_target(int(career.get("elo", 650)))
	if int(career.get("elo", 650)) >= 2100:
		rank_card.add_child(_label("TOP TIER  ·  T1", 10, ACCENT, true))
		rank_card.add_child(_label("INTERNATIONAL STAGE UNLOCKED", 11, TEXT, true))
	else:
		rank_card.add_child(_label("NEXT GATE  ·  %s" % str(target["tier"]), 10, MUTED, true))
		rank_card.add_child(_label("%d ELO REQUIRED" % int(target["elo"]), 11, TEXT, true))
	rank_card.add_child(_label("ELO uses a 32-point K-factor and opponent strength.", 10, FAINT, false))

	var last_match: Dictionary = career.get("last_match", {})
	var report := _card(page_container, "MATCH REPORT", "LATEST RESULT", 230)
	if last_match.is_empty():
		report.add_child(_label("No matches played yet.", 16, TEXT, true))
		report.add_child(_label("Start your first 5v5 to generate a live scoreline, round timeline and match rating.", 12, MUTED, false))
	else:
		var score_row := HBoxContainer.new()
		score_row.add_theme_constant_override("separation", 15)
		report.add_child(score_row)
		var result_text := "VICTORY" if bool(last_match.get("won", false)) else "DEFEAT"
		score_row.add_child(_badge(result_text, ACCENT_DARK if bool(last_match.get("won", false)) else Color(0.28, 0.11, 0.13, 1.0), ACCENT if bool(last_match.get("won", false)) else RED))
		score_row.add_child(_label("%d  —  %d" % [int(last_match.get("our_score", 0)), int(last_match.get("enemy_score", 0))], 30, TEXT, true))
		score_row.add_child(_label(str(last_match.get("opponent", "OPPONENT")), 12, MUTED, true))
		var delta: int = int(last_match.get("elo_delta", 0))
		report.add_child(_label("%s ELO   ·   %s   ·   MVP: %s   ·   %s" % [_signed(delta), str(last_match.get("map", "MIRAGE")), str(last_match.get("mvp", "—")), str(last_match.get("player_rating", 1.0))], 11, ACCENT if delta >= 0 else RED, true))
		report.add_child(_label("ROUND TIMELINE", 10, FAINT, true))
		var rounds: Array = last_match.get("rounds", [])
		var timeline := GridContainer.new()
		timeline.columns = 12
		timeline.add_theme_constant_override("h_separation", 4)
		timeline.add_theme_constant_override("v_separation", 4)
		report.add_child(timeline)
		for round_data in rounds:
			var our_round: bool = str(round_data.get("winner", "")) == "YOU"
			var chip := PanelContainer.new()
			chip.custom_minimum_size = Vector2(28, 28)
			chip.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.28, 0.17, 1.0) if our_round else Color(0.30, 0.12, 0.14, 1.0), Color(0.12, 0.28, 0.17, 1.0) if our_round else Color(0.30, 0.12, 0.14, 1.0), 4))
			var chip_label := _label("%d %s" % [int(round_data.get("number", 0)), "W" if our_round else "L"], 10, ACCENT if our_round else RED, true)
			chip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			chip.add_child(chip_label)
			timeline.add_child(chip)
		var recent_log := _label(" ", 11, MUTED, false)
		recent_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not rounds.is_empty():
			var log_lines := PackedStringArray()
			var first_index := maxi(0, rounds.size() - 5)
			for index in range(first_index, rounds.size()):
				var round_data: Dictionary = rounds[index]
				log_lines.append("R%02d  %s  ·  %s" % [int(round_data.get("number", index + 1)), str(round_data.get("winner", "")), str(round_data.get("note", ""))])
			recent_log.text = "\n".join(log_lines)
		report.add_child(recent_log)


func _build_roster() -> void:
	_add_page_header("TEAM / TEMPORARY STACK", "Five players. One shared goal.", "Your first lineup is a pickup squad. Develop your own level, then earn the attention of established teams.")

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 15)
	page_container.add_child(row)

	var squad := _card(row, "ROOKIE MIX", "CURRENT 5-PLAYER LINEUP", 310)
	var players := [
		{"name": "YOU  /  ROOKIE", "role": "ENTRY / FLEX", "rating": roundi(float(career.get("skill", 34.0))), "you": true},
		{"name": "f0x", "role": "RIFLER", "rating": 61, "you": false},
		{"name": "mellow", "role": "SUPPORT", "rating": 57, "you": false},
		{"name": "rune", "role": "AWPer", "rating": 63, "you": false},
		{"name": "vex", "role": "IGL", "rating": 59, "you": false}
	]
	for player in players:
		var player_row := HBoxContainer.new()
		player_row.add_theme_constant_override("separation", 12)
		var name_column := VBoxContainer.new()
		name_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_column.add_child(_label(str(player["name"]), 13, ACCENT if bool(player["you"]) else TEXT, true))
		name_column.add_child(_label(str(player["role"]), 9, MUTED, true))
		player_row.add_child(name_column)
		player_row.add_child(_badge("%d SKILL" % int(player["rating"]), ACCENT_DARK if bool(player["you"]) else PANEL_ALT, ACCENT if bool(player["you"]) else MUTED))
		squad.add_child(player_row)
		_add_rule(squad)

	var goals := _card(row, "SCOUTING REPORT", "WHAT GETS YOU NOTICED", 310)
	goals.add_child(_label("01  CONSISTENCY", 13, TEXT, true))
	goals.add_child(_label("Build a positive match record instead of chasing one big scoreboard.", 11, MUTED, false))
	goals.add_child(_label("02  INDIVIDUAL IMPACT", 13, TEXT, true))
	goals.add_child(_label("Improve aim, utility and game sense to raise your player rating.", 11, MUTED, false))
	goals.add_child(_label("03  COMPETITIVE RESULTS", 13, TEXT, true))
	goals.add_child(_label("Reach 1,400 ELO to enter the fictional T3 regional circuit.", 11, MUTED, false))
	goals.add_child(_button("VIEW PRO SCENE   →", Callable(self, "_show_page").bind("SCENE"), false))


func _build_pro_scene() -> void:
	_add_page_header("THE ECOSYSTEM / TIER 01—03", "The stage is waiting.", "A fictional competitive ecosystem with regional, advanced and international teams. Earn the rating to enter each tier.")

	var current_elo := int(career.get("elo", 650))
	var scene_data: Array[Dictionary] = GameData.scene_rosters()
	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 13)
	page_container.add_child(tier_row)

	for tier_data in scene_data:
		var tier_name: String = str(tier_data["tier"])
		var threshold: int = int(tier_data["threshold"])
		var unlocked: bool = current_elo >= threshold
		var tier_card := _card(tier_row, tier_name + "  /  " + str(tier_data["subtitle"]), "%d ELO TO ENTER" % threshold, 300)
		tier_card.add_child(_badge("ACCESS GRANTED" if unlocked else "LOCKED", ACCENT_DARK if unlocked else PANEL_ALT, ACCENT if unlocked else FAINT))
		for team in tier_data["teams"]:
			var team_row := HBoxContainer.new()
			team_row.add_child(_label(str(team["tag"]), 11, ACCENT if unlocked else MUTED, true))
			var team_spacer := Control.new()
			team_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			team_row.add_child(team_spacer)
			team_row.add_child(_label(str(team["name"]), 10, TEXT, true))
			tier_card.add_child(team_row)
			tier_card.add_child(_label("STAR  /  %s     TEAM RATING  %d" % [str(team["star"]), int(team["rating"])], 9, MUTED, false))
			var roster_names := PackedStringArray()
			for player_name in team["players"]:
				roster_names.append(str(player_name))
			var roster_label := _label("PLAYERS  /  " + ", ".join(roster_names), 10, MUTED, false)
			roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tier_card.add_child(roster_label)
			_add_rule(tier_card)

	var note := _card(page_container, "SCENE NOTE", "FICTIONAL TEAMS · ORIGINAL PLAYER NAMES", 88)
	note.add_child(_label("T1, T2 and T3 rosters are original game data. Real FACEIT, Valve, tournament and player databases are not connected in this starter build.", 11, MUTED, false))


func _build_training() -> void:
	_add_page_header("PLAYER DEVELOPMENT / OFF-SERVER", "Turn practice into progress.", "Training raises your individual skill rating, which contributes to your team's simulated round strength.")

	var overview := _card(page_container, "INDIVIDUAL SKILL", "CURRENT PLAYER DEVELOPMENT", 125)
	overview.add_child(_label("%d / 100" % roundi(float(career.get("skill", 34.0))), 31, ACCENT, true))
	overview.add_child(_progress(float(career.get("skill", 34.0)), ACCENT))
	overview.add_child(_label("Training does not directly award ELO. It improves your performance in future matches.", 10, MUTED, false))

	var training_row := HBoxContainer.new()
	training_row.add_theme_constant_override("separation", 13)
	page_container.add_child(training_row)
	_add_training_card(training_row, "AIM LAB", "AIM", "Crosshair placement, first bullet accuracy and controlled sprays.", 2.5)
	_add_training_card(training_row, "UTILITY ROOM", "UTILITY", "Smokes, flashes, map control and reliable team setups.", 2.0)
	_add_training_card(training_row, "DEMO REVIEW", "GAME SENSE", "Decision-making, rotations, trading and clutch discipline.", 2.2)


func _add_training_card(parent: Control, title: String, category: String, description: String, gain: float) -> void:
	var card := _card(parent, title, "FOCUS SESSION", 235)
	card.add_child(_label("+%.1f SKILL" % gain, 24, ACCENT, true))
	card.add_child(_label(description, 11, MUTED, false))
	card.add_child(_button("START SESSION", Callable(self, "_train").bind(category), false))


func _train(category: String) -> void:
	var gains := {"AIM": 2.5, "UTILITY": 2.0, "GAME SENSE": 2.2}
	var gain: float = float(gains.get(category, 2.0))
	career["skill"] = snappedf(minf(100.0, float(career.get("skill", 34.0)) + gain), 0.1)
	career["day"] = int(career.get("day", 1)) + 1
	SaveManager.save_career(career)
	_show_page("TRAINING")


func _run_match() -> void:
	if match_busy:
		return
	match_busy = true
	var queued_map: String = selected_map
	match_status = "Searching for opponents on %s..." % queued_map
	_show_page("FACEIT")
	await get_tree().create_timer(0.55).timeout
	var simulator := MatchSimulator.new()
	var result: Dictionary = simulator.simulate_match(career, queued_map)
	if result.is_empty() or not result.has("rounds"):
		match_busy = false
		match_status = "Match could not be generated. Try again."
		_show_page(active_page)
		return
	career["matches"] = int(career.get("matches", 0)) + 1
	if bool(result["won"]):
		career["wins"] = int(career.get("wins", 0)) + 1
		career["streak"] = maxi(0, int(career.get("streak", 0))) + 1
	else:
		career["losses"] = int(career.get("losses", 0)) + 1
		career["streak"] = mini(0, int(career.get("streak", 0)) - 1)

	var previous_elo := int(career.get("elo", 650))
	career["elo"] = maxi(400, previous_elo + int(result["elo_delta"]))
	result["elo_delta"] = int(career["elo"]) - previous_elo
	career["skill"] = snappedf(minf(100.0, float(career.get("skill", 34.0)) + 0.15), 0.1)
	career["day"] = int(career.get("day", 1)) + 1

	var history: Array = career.get("history", [])
	history.append({
		"won": bool(result["won"]),
		"score": "%d-%d" % [int(result["our_score"]), int(result["enemy_score"])],
		"opponent": str(result["opponent"]),
		"elo_delta": int(result["elo_delta"])
	})
	while history.size() > 8:
		history.pop_front()
	career["history"] = history
	career["last_match"] = result
	var saved: bool = SaveManager.save_career(career)
	match_busy = false
	match_status = "Match complete: %d - %d  |  %s ELO" % [int(result["our_score"]), int(result["enemy_score"]), _signed(int(result["elo_delta"]))]
	if not saved:
		match_status += "  |  Save failed. Progress is only in memory."
	_show_page(active_page)


func _on_map_selected(index: int) -> void:
	var maps := ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
	if index >= 0 and index < maps.size():
		selected_map = maps[index]


func _add_page_header(kicker: String, title: String, description: String) -> void:
	page_container.add_child(_label(kicker, 10, ACCENT, true))
	page_container.add_child(_label(title, 31, TEXT, true))
	var description_label := _label(description, 14, MUTED, false)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page_container.add_child(description_label)


func _add_stat_card(parent: Control, title: String, value: String, note: String) -> void:
	var card := _card(parent, title, "", 108)
	card.add_child(_label(value, 24, TEXT, true))
	card.add_child(_label(note, 10, MUTED, false))


func _card(parent: Control, heading: String = "", subheading: String = "", min_height: float = 0.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, min_height)
	panel.add_theme_stylebox_override("panel", _make_style(PANEL, LINE, 12))
	parent.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	if not heading.is_empty():
		column.add_child(_label(heading, 11, TEXT, true))
	if not subheading.is_empty():
		column.add_child(_label(subheading, 9, FAINT, true))
	return column


func _badge(text_value: String, background: Color, foreground: Color) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_stylebox_override("panel", _make_style(background, background, 6))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_right", 9)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	badge.add_child(margin)
	margin.add_child(_label(text_value, 9, foreground, true))
	return badge


func _button(text_value: String, callback: Callable, accent: bool) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0, 43)
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("disabled", _make_style(PANEL_ALT, LINE, 8))
	button.add_theme_color_override("font_color", BG if accent else TEXT)
	button.add_theme_color_override("font_hover_color", BG if accent else ACCENT)
	button.add_theme_color_override("font_pressed_color", BG if accent else ACCENT)
	button.add_theme_stylebox_override("normal", _make_style(ACCENT if accent else PANEL_ALT, ACCENT if accent else LINE, 8))
	button.add_theme_stylebox_override("hover", _make_style(Color(0.84, 1.0, 0.40, 1.0) if accent else Color(0.10, 0.13, 0.16, 1.0), ACCENT if accent else LINE, 8))
	button.add_theme_stylebox_override("pressed", _make_style(ACCENT if accent else PANEL, ACCENT if accent else LINE, 8))
	button.pressed.connect(callback)
	return button


func _label(text_value: String, size: int, color: Color, strong: bool) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size + 2 if size <= 14 else size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if not strong and text_value.length() > 45 else TextServer.AUTOWRAP_OFF
	if strong:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.15))
	return label


func _make_style(background: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 0
	style.content_margin_right = 0
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	return style


func _progress(value: float, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = clampf(value, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 9)
	bar.add_theme_stylebox_override("background", _make_style(PANEL_ALT, PANEL_ALT, 5))
	bar.add_theme_stylebox_override("fill", _make_style(fill_color, fill_color, 5))
	return bar


func _add_rule(parent: Control) -> void:
	var rule := ColorRect.new()
	rule.color = LINE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size = Vector2(0, 1)
	parent.add_child(rule)


func _tier_progress() -> float:
	var elo := int(career.get("elo", 650))
	var target: Dictionary = GameData.next_target(elo)
	var floor_value := int(target["floor"])
	var target_value := int(target["elo"])
	if target_value <= floor_value:
		return 100.0
	return clampf(float(elo - floor_value) / float(target_value - floor_value) * 100.0, 0.0, 100.0)


func _tier_unlocked(tier: String) -> bool:
	var elo := int(career.get("elo", 650))
	match tier:
		"T3":
			return elo >= 1400
		"T2":
			return elo >= 1750
		"T1":
			return elo >= 2100
	return false


func _signed(value: int) -> String:
	return ("+" if value >= 0 else "") + str(value)
