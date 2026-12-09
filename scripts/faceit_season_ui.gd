extends RefCounted

const Awards = preload("res://scripts/faceit_season_awards.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

static func _line(ui, parent: Control, message: String, color: Color) -> void:
	var label: Label = ui._label(message, 13, color, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func build(ui) -> void:
	var c: Dictionary = ui.career
	Rules.sync_season(c)
	var s := Awards.state(c)
	var current := Rules.season_number(c)
	var choices: Array = [current]
	for key in s["archive"]:
		if int(key) != current:
			choices.append(int(key))
	choices.sort()
	choices.reverse()
	if not choices.has(ui.faceit_award_season):
		ui.faceit_award_season = current
	var number: int = ui.faceit_award_season
	ui._add_page_header("FACEIT / SEASON AWARDS", "FACEIT Season Top 20", "Final Elo before reset decides the ranking. At least 10 season matches are required. Separate from professional awards.")
	var overview: VBoxContainer = ui._card(ui.page_container, "FACEIT SEASON", "", 0)
	var picker := OptionButton.new()
	picker.name = "FaceitSeasonPicker"
	for option in choices:
		picker.add_item("%s %d%s" % [ui._t("SEASON"), option, " · " + ui._t("LIVE RACE") if int(option) == current else ""])
	picker.select(choices.find(number))
	picker.item_selected.connect(func(index: int):
		ui.faceit_award_season = int(choices[index])
		ui._show_page("FACEIT_SEASON"))
	overview.add_child(picker)
	var archive: Dictionary = s["archive"].get(str(number), {})
	var rows: Array = []
	var personal: Dictionary = {}
	var active_key := "you:" + Accounts.active_id(c)
	if number == current:
		rows = Awards.standings(c)
		for p in rows:
			if p["id"] == active_key:
				personal = p
				break
		_line(ui, overview, "%s · %d %s" % [ui._t("LIVE RACE"), Rules.season_days_left(c), ui._t("DAYS LEFT")], ui.ACCENT)
		if int(s["tracked_from"]) > (Rules.season_period(int(c["day"])) - 1) * Rules.SEASON_DAYS + 1:
			_line(ui, overview, ui._t("Partial season: NPC activity tracked from this update; no historic medals."), ui.MUTED)
	else:
		rows = archive.get("top", [])
		personal = archive.get("own", {}).get(active_key, {})
		_line(ui, overview, "%s · %s %d" % [ui._t("FINAL RESULTS"), ui._t("DAY"), int(archive.get("end_day", 0))], ui.ACCENT)
		if bool(archive.get("partial", false)):
			_line(ui, overview, ui._t("Partial season: NPC activity tracked from this update; no historic medals."), ui.MUTED)
	var top: VBoxContainer = ui._card(ui.page_container, "FACEIT SEASON TOP 20", "", 0)
	if rows.is_empty():
		_line(ui, top, ui._t("No eligible accounts yet."), ui.MUTED)
	else:
		var leader: Dictionary = rows[0]
		_line(ui, top, "%s · %s · %d ELO" % [ui._t("CURRENT LEADER" if number == current else "FACEIT SEASON WINNER"), leader["name"], leader["elo"]], ui.ACCENT)
	for index in range(mini(20, rows.size())):
		var p: Dictionary = rows[index]
		var line := HBoxContainer.new()
		top.add_child(line)
		var rank: Label = ui._label("#%02d" % int(p["rank"]), 14, ui.ACCENT if index == 0 else ui.MUTED, true)
		rank.custom_minimum_size.x = 40
		line.add_child(rank)
		var id := str(p["id"])
		var nickname := str(p["name"])
		if bool(p["own"]) and id != active_key:
			var own_label: Label = ui._label(nickname + " · " + ui._t("YOUR ACCOUNT"), 13, ui.TEXT, true)
			own_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			own_label.clip_text = true
			line.add_child(own_label)
		else:
			var button: Button = ui._profile_button("you" if bool(p["own"]) else id, nickname, 25, 115)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(button)
		var value: Label = ui._label("%d ELO · %+d · %d %s" % [p["elo"], p["gain"], p["played"], ui._t("MATCHES")], 12, ui.ACCENT if id == active_key else ui.TEXT, true)
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(value)
	var mine: VBoxContainer = ui._card(ui.page_container, "YOUR SEASON RESULT", Accounts.nickname(c), 0)
	if personal.is_empty():
		_line(ui, mine, ui._t("Not eligible or not tracked in this season."), ui.MUTED)
	else:
		_line(ui, mine, "#%d · %d ELO · %+d · %d %s" % [personal["rank"], personal["elo"], personal["gain"], personal["played"], ui._t("MATCHES")], ui.ACCENT)
	profile(ui, mine, "you")
	var back: Button = ui._button("BACK TO FACEIT", Callable(ui, "_faceit_open_play"), false)
	back.name = "FaceitSeasonBack"
	back.disabled = ui.match_busy or ui.activity_busy
	mine.add_child(back)
	var personal_archive: VBoxContainer = ui._card(ui.page_container, "PERSONAL SEASON ARCHIVE", "", 0)
	var history: Array = Rules.sync_season(c)["archive"]
	if history.is_empty():
		_line(ui, personal_archive, ui._t("No completed seasons yet."), ui.MUTED)
	for index in range(history.size()-1,-1,-1):
		var entry: Dictionary = history[index]
		_line(ui, personal_archive, "%s %d · %+d ELO · #%d · %d %s · %s" % [ui._t("SEASON"),int(entry["number"]),int(entry.get("delta",0)),int(entry.get("rank",0)),int(entry.get("matches",0)),ui._t("MATCHES"),ui._t(str(entry.get("reward","")))],ui.TEXT)
		if entry.has("reset_elo"):
			_line(ui,personal_archive,"%d → %d ELO" % [int(entry["elo"]),int(entry["reset_elo"])],ui.MUTED)

static func profile(ui, parent: Control, id: String) -> void:
	var h := Awards.honors(ui.career, id)
	if h.is_empty():
		return
	_line(ui, parent, "FACEIT · %d %s · %d TOP 20 · %d TOP 10 · %s #%d" % [h["champion"], ui._t("SEASON WINS"), h["top20"], h["top10"], ui._t("BEST RANK"), h["best_rank"]], ui.ACCENT)
