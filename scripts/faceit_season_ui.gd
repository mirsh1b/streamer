extends RefCounted
const RoleDisplay = preload("res://scripts/role_choice.gd")
const RoleWorld = preload("res://scripts/faceit_world.gd")

const Awards = preload("res://scripts/faceit_season_awards.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Badge = preload("res://scripts/faceit_level_badge.gd")
const GOLD := Color("#f5ce83")
const SILVER := Color("#d5d5d5")
const BRONZE := Color("#e9a47e")

static func loc(ui,en: String,ru: String) -> String:
	return ru if ui.ui_language=="ru" else en

static func tint(rank: int) -> Color:
	return GOLD if rank==1 else SILVER if rank==2 else BRONZE if rank==3 else Color("#a4a4a4")

static func skin(ui,content: Control,accent: Color) -> void:
	var frame := content.get_parent().get_parent() as PanelContainer
	var style: StyleBoxFlat=ui._make_style(Color("#1b1e25"),accent.darkened(0.55),8)
	style.border_width_top=2
	frame.add_theme_stylebox_override("panel",style)

static func value(ui,parent: Control,message: String,width: float,color: Color,px: int=13) -> Label:
	var l: Label=ui._label(message,px,color,true)
	l.custom_minimum_size.x=width
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func _line(ui, parent: Control, message: String, color: Color) -> void:
	var label: Label = ui._label(message, 13, color, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func top_page_size(height: float) -> int:
	return 6 if height<820.0 else (9 if height<1000.0 else 12)

static func _change_top_page(ui,index: int) -> void:
	ui.set_meta("season_top_page",index)
	ui._show_page("FACEIT_SEASON")
	var target: Control=ui.page_container.find_child("SeasonTopPagerHeader",true,false) as Control
	if is_instance_valid(target): ui.page_scroll.ensure_control_visible.call_deferred(target)

# Explicit minimum widths: the shared button factory trims long text, so
# a shrink-to-minimum HBox could previously leave navigation at zero width.
static func _top_pager(ui,parent: Control,page: int,pages: int,limit: int,page_size: int,header: bool) -> void:
	var nav := HBoxContainer.new()
	nav.name="SeasonTopPagerHeader" if header else "SeasonTopPagerFooter"
	nav.add_theme_constant_override("separation",6)
	parent.add_child(nav)
	var count: Label=ui._label(loc(ui,"Ranks %d–%d / %d","Места %d–%d из %d")%[page*page_size+1,mini(limit,(page+1)*page_size),limit],12,ui.MUTED,true)
	count.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	nav.add_child(count)
	if pages<=1: return
	var previous: Button=ui._button(loc(ui,"‹ Back","‹ Назад"),func(): _change_top_page(ui,page-1),false)
	previous.name="SeasonTopPrevious" if header else "SeasonTopPreviousFooter"
	previous.custom_minimum_size=Vector2(96,32)
	previous.text=loc(ui,"‹ Back","‹ Назад")
	previous.disabled=page==0
	nav.add_child(previous)
	var current: Label=ui._label("%d / %d"%[page+1,pages],13,ui.TEXT,true)
	current.custom_minimum_size.x=54
	current.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	current.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	nav.add_child(current)
	var next: Button=ui._button(loc(ui,"Next ›","Далее ›"),func(): _change_top_page(ui,page+1),true)
	next.name="SeasonTopNext" if header else "SeasonTopNextFooter"
	next.custom_minimum_size=Vector2(104,32)
	next.text=loc(ui,"Next ›","Далее ›")
	next.disabled=page>=pages-1
	nav.add_child(next)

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
	var back: Button = ui._button("BACK TO FACEIT", Callable(ui, "_faceit_open_play"), false)
	back.name = "FaceitSeasonBack"
	back.disabled = ui.match_busy or ui.activity_busy
	ui.page_container.add_child(back)
	ui._section_bar("FACEIT_SEASON_VIEW",[["TOP","Топ-20","Top 20"],["MINE","Мой результат","My result"],["ARCHIVE","Архив","Archive"]],"TOP")
	var top_page: VBoxContainer=ui._section_content("TOP")
	var own_page: VBoxContainer=ui._section_content("MINE")
	var archive_page: VBoxContainer=ui._section_content("ARCHIVE")
	var split: BoxContainer=HBoxContainer.new() if ui.page_scroll.size.x>=1080.0 else VBoxContainer.new()
	split.add_theme_constant_override("separation",12)
	top_page.add_child(split)
	var overview: VBoxContainer = ui._card(split, "FACEIT SEASON", "", 0)
	var overview_frame:=overview.get_parent().get_parent() as PanelContainer
	if not split.vertical:
		overview_frame.custom_minimum_size.x=240
		overview_frame.size_flags_horizontal=Control.SIZE_FILL
	var season_title: Label=ui._label(loc(ui,"Season %d","Сезон %d")%number,32,ui.TEXT,true)
	overview.add_child(season_title)
	var picker := OptionButton.new()
	picker.name = "FaceitSeasonPicker"
	for option in choices:
		picker.add_item("%s %d%s" % [ui._t("SEASON"), option, " · " + ui._t("LIVE RACE") if int(option) == current else ""])
	picker.select(choices.find(number))
	picker.item_selected.connect(func(index: int):
		ui.faceit_award_season = int(choices[index])
		ui.set_meta("season_top_page",0)
		ui._show_page("FACEIT_SEASON"))
	overview.add_child(picker)
	skin(ui,overview,GOLD)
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
		_line(ui,overview,loc(ui,"ACTIVE SEASON","ТЕКУЩИЙ СЕЗОН"),ui.ACCENT)
		var remaining: int=Rules.season_days_left(c)
		var days: Label=ui._label(str(remaining),42,ui.ACCENT,true)
		overview.add_child(days)
		_line(ui,overview,loc(ui,"Days remaining","Дней осталось"),ui.MUTED)
		var progress:=ProgressBar.new()
		progress.max_value=Rules.SEASON_DAYS
		progress.value=clampi(Rules.SEASON_DAYS-remaining,0,Rules.SEASON_DAYS)
		progress.show_percentage=false
		progress.custom_minimum_size.y=8
		progress.add_theme_stylebox_override("background",ui._make_style(Color("#242932"),Color("#383d45"),4))
		progress.add_theme_stylebox_override("fill",ui._make_style(Color("#f28a45"),Color("#f28a45"),4))
		overview.add_child(progress)
		if int(s["tracked_from"]) > (Rules.season_period(int(c["day"])) - 1) * Rules.SEASON_DAYS + 1:
			_line(ui, overview, ui._t("Partial season: NPC activity tracked from this update; no historic medals."), ui.MUTED)
	else:
		rows = archive.get("top", [])
		personal = archive.get("own", {}).get(active_key, {})
		_line(ui, overview, "%s · %s %d" % [ui._t("FINAL RESULTS"), ui._t("DAY"), int(archive.get("end_day", 0))], ui.ACCENT)
		if bool(archive.get("partial", false)):
			_line(ui, overview, ui._t("Partial season: NPC activity tracked from this update; no historic medals."), ui.MUTED)
	var top: VBoxContainer = ui._card(split, "FACEIT SEASON TOP 20", "", 0)
	(top.get_parent().get_parent() as PanelContainer).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	skin(ui,top,Color("#848484"))
	if rows.is_empty():
		var empty:=VBoxContainer.new()
		empty.custom_minimum_size.y=160
		empty.alignment=BoxContainer.ALIGNMENT_CENTER
		top.add_child(empty)
		var mark: Label=ui._label("◇",38,GOLD,true)
		mark.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		empty.add_child(mark)
		var title: Label=ui._label(loc(ui,"No eligible accounts yet","Пока нет участников"),21,ui.TEXT,true)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		empty.add_child(title)
		var caption: Label=ui._label(loc(ui,"At least 10 season matches are required.","Требуется не менее 10 матчей сезона."),13,ui.MUTED,false)
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		empty.add_child(caption)
	else:
		var leader: Dictionary = rows[0]
		var caption := "%s · %s · %d ELO" % [ui._t("CURRENT LEADER" if number == current else "FACEIT SEASON WINNER"), leader["name"], leader["elo"]]
		var leader_id := str(leader["id"])
		if bool(leader.get("own",false)) and leader_id!=active_key:
			_line(ui,top,caption,ui.ACCENT)
		else:
			top.add_child(ui._profile_button("you" if bool(leader.get("own",false)) else leader_id,caption,26,100,"FACEIT"))
	var limit := mini(20,rows.size())
	var page_size := mini(top_page_size(ui.get_viewport_rect().size.y),clampi(floori((ui.page_scroll.size.y-410.0)/44.0),3,12))
	var pages := maxi(1,ceili(float(limit)/float(page_size)))
	var page := clampi(int(ui.get_meta("season_top_page",0)),0,pages-1)
	ui.set_meta("season_top_page",page)
	if not rows.is_empty():
		_top_pager(ui,top,page,pages,limit,page_size,true)
		var columns:=HBoxContainer.new()
		columns.add_theme_constant_override("separation",8)
		top.add_child(columns)
		value(ui,columns,"#",45,ui.MUTED,11)
		var player_title: Label=ui._label(loc(ui,"PLAYER","ИГРОК"),11,ui.MUTED,true)
		player_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		columns.add_child(player_title)
		value(ui,columns,loc(ui,"ROLE","РОЛЬ"),70,ui.MUTED,11)
		value(ui,columns,loc(ui,"LEVEL / ELO","УРОВЕНЬ / ELO"),128,ui.MUTED,11)
		value(ui,columns,loc(ui,"GAIN","ПРИРОСТ"),60,ui.MUTED,11)
		value(ui,columns,loc(ui,"GAMES","ИГРЫ"),44,ui.MUTED,11)
	for index in range(page*page_size,mini(limit,(page+1)*page_size)):
		var p: Dictionary = rows[index]
		var frame:=PanelContainer.new()
		var medal:=tint(int(p["rank"]))
		var highlighted: bool=str(p["id"])==active_key
		frame.add_theme_stylebox_override("panel",ui._make_style(Color("#282828").lerp(medal,0.12) if int(p["rank"])<=3 else Color("#232323"),ui.ACCENT if highlighted else medal.darkened(0.65),5))
		top.add_child(frame)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",8)
		frame.add_child(line)
		value(ui,line,"#%02d"%int(p["rank"]),45,medal,15)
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
			button.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			button.add_theme_stylebox_override("hover",ui._make_style(Color("#424242"),medal,4))
			line.add_child(button)
		var preferred := RoleDisplay.preferred(p)
		if number==current:
			preferred=RoleDisplay.preferred(c if bool(p["own"]) else RoleWorld.profile(c,id))
		value(ui,line,preferred,70,RoleDisplay.ink(preferred),11)
		line.add_child(Badge.make(int(p["elo"]),ui.ui_language=="ru",32,int(p["rank"])))
		value(ui,line,"%d ELO"%int(p["elo"]),88,ui.ACCENT,15)
		value(ui,line,"%+d"%int(p["gain"]),60,Color("#79cf98") if int(p["gain"])>=0 else Color("#eb7878"))
		value(ui,line,str(p["played"]),44,ui.MUTED)
	if pages>1: _top_pager(ui,top,page,pages,limit,page_size,false)
	var mine: VBoxContainer = ui._card(own_page, "YOUR SEASON RESULT", Accounts.nickname(c), 0)
	skin(ui,mine,Color("#f28a45"))
	if personal.is_empty():
		_line(ui, mine, ui._t("Not eligible or not tracked in this season."), ui.MUTED)
	else:
		var identity:=HBoxContainer.new()
		mine.add_child(identity)
		identity.add_child(Badge.make(int(personal["elo"]),ui.ui_language=="ru",48,int(personal["rank"])))
		_line(ui,identity,"#%d   ·   %d ELO"%[int(personal["rank"]),int(personal["elo"])],ui.ACCENT)
		_line(ui,mine,loc(ui,"Season gain: %+d ELO  ·  %d games","За сезон: %+d ELO  ·  %d матчей")%[int(personal["gain"]),int(personal["played"])],ui.TEXT)
	profile(ui, mine, "you")
	var personal_archive: VBoxContainer = ui._card(archive_page, "PERSONAL SEASON ARCHIVE", "", 0)
	var history: Array = Rules.sync_season(c)["archive"]
	if history.is_empty():
		_line(ui, personal_archive, ui._t("No completed seasons yet."), ui.MUTED)
	for index in range(history.size()-1,-1,-1):
		var entry: Dictionary = history[index]
		var history_card: VBoxContainer=ui._card(personal_archive,"", "",0)
		skin(ui,history_card,tint(int(entry.get("rank",0))))
		_line(ui, history_card, "%s %d · %+d ELO · #%d · %d %s · %s" % [ui._t("SEASON"),int(entry["number"]),int(entry.get("delta",0)),int(entry.get("rank",0)),int(entry.get("matches",0)),ui._t("MATCHES"),ui._t(str(entry.get("reward","")))],ui.TEXT)
		if entry.has("reset_elo"):
			_line(ui,history_card,"%d → %d ELO" % [int(entry["elo"]),int(entry["reset_elo"])],ui.MUTED)
	ui._finish_sections("TOP")

static func profile(ui, parent: Control, id: String) -> void:
	var h := Awards.honors(ui.career, id)
	if h.is_empty():
		return
	_line(ui, parent, "FACEIT · %d %s · %d TOP 20 · %d TOP 10 · %s #%d" % [h["champion"], ui._t("SEASON WINS"), h["top20"], h["top10"], ui._t("BEST RANK"), h["best_rank"]], ui.ACCENT)
