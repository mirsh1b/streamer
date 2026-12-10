extends RefCounted
const AgeUI = preload("res://scripts/player_age_ui.gd")
const Planner = preload("res://scripts/career_planner.gd")
const Mail = preload("res://scripts/player_mail.gd")
const MailUI = preload("res://scripts/player_mail_ui.gd")
const Portraits = preload("res://scripts/player_portraits.gd")
const Injuries = preload("res://scripts/player_injuries.gd")

const Design = preload("res://scripts/cyber_design.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Ledger = preload("res://scripts/career_contract_data.gd")
const DynamicCareer = preload("res://scripts/dynamic_career.gd")
const FormModel = preload("res://scripts/player_form.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const AccountModel = preload("res://scripts/faceit_accounts.gd")
const Stats = preload("res://scripts/career_stats.gd")
const Graph = preload("res://scripts/elo_graph.gd")
const ModerationModel = preload("res://scripts/faceit_moderation.gd")

static func jump(ui, parent: Control, title: String, page: String, primary: bool = false) -> void:
	parent.add_child(ui._button(title, Callable(ui, "_show_page").bind(page), primary))

static func overview(ui) -> void:
	var c: Dictionary = ui.career
	var root: Control = ui.page_container
	var width := Design.width(ui)
	career_hero(ui, root)
	var tabs := TabContainer.new()
	tabs.name = "CyberOverview"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.use_hidden_tabs_for_min_size = false
	root.add_child(tabs)
	var pages: Array[VBoxContainer] = []
	var captions := ["Обзор", "Матчи и статистика", "Эфир и друзья", "Форма и ELO"] if ui.ui_language == "ru" else ["Overview", "Matches & stats", "Live & friends", "Form & ELO"]
	for caption in captions:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 8)
		tabs.add_child(page)
		tabs.set_tab_title(pages.size(), caption)
		pages.append(page)
	var wide := width >= 740.0
	hub_overview(ui, pages[0], width)
	var analytics := Design.row(pages[3], wide)
	phase(ui, analytics)
	var trend := Design.accent_card(ui, analytics, "ELO PROGRESSION", "FACEIT · %d ELO" % int(c.get("elo",650)))
	trend.name = "CyberElo"
	var graph := Graph.new()
	graph.language = str(ui.ui_language)
	trend.add_child(graph)
	graph.set_values(c.get("match_archive", []))
	var matches := Design.row(pages[1], wide)
	results(ui, matches)
	statistics(ui, matches)
	var social := Design.row(pages[2], wide)
	social.name = "CyberOverviewSocial"
	live_list(ui, social, false)
	friends(ui, social)
	tabs.current_tab = clampi(int(ui.get_meta("cyber_overview_tab", 0)), 0, pages.size() - 1)
	tabs.tab_changed.connect(func(index: int):
		ui.set_meta("cyber_overview_tab", index)
		if index==2: refresh_live(ui))
	ui.set_meta("overview_clock_revision",_clock_revision(ui))
	var scroll: ScrollContainer = ui.page_scroll
	# Re-sort after the tab minimum size changes; otherwise a previous tall layout
	# can leave a stale scroll range even when the new content already fits.
	tabs.minimum_size_changed.connect(scroll.queue_sort)
	scroll.queue_sort.call_deferred()

static func career_hero(ui, root: Control) -> void:
	var c: Dictionary = ui.career
	var frame := PanelContainer.new()
	frame.name = "CareerHero"
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", Design.panel(Design.CYAN))
	root.add_child(frame)
	var art := TextureRect.new()
	art.name = "CareerHeroArtwork"
	art.texture = Art.optional_webp("res://assets/career_room.webp", "MIRAGE")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.035,0.065,0.10,0.97), Color(0.035,0.065,0.10,0.93)])
	var wash := GradientTexture2D.new()
	wash.gradient = gradient
	wash.width = 128
	wash.height = 2
	var overlay := TextureRect.new()
	overlay.name = "CareerHeroShade"
	overlay.texture = wash
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.stretch_mode = TextureRect.STRETCH_SCALE
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(overlay)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_" + edge, 9)
	frame.add_child(margin)
	var strip := Design.row(margin, Design.width(ui) >= 900.0, 10)
	var identity_box := Design.column(strip, 1.65)
	identity_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identity_box.name = "CyberIdentity"
	var line := Design.row(identity_box,true,8)
	var avatar: Control = Portraits.avatar_button(ui,Vector2(66,66),Art.account_avatar(c,"you"))
	line.add_child(avatar)
	var info := Design.column(line,1.3)
	var nick: Label = ui._label(AccountModel.nickname(c) if AccountModel.signed_in(c) else str(c.get("player_name","ROOKIE")),24,Design.WHITE,true)
	nick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(nick)
	var identity_meta := HFlowContainer.new()
	identity_meta.add_theme_constant_override("h_separation",6)
	info.add_child(identity_meta)
	AgeUI.chip(identity_meta,c,int(c.get("day",1)),ui.ui_language,Design.CYAN)
	identity_meta.add_child(ui._label(ui._t(str(c.get("preferred_role","RIFLER"))),12,Design.MUTED,false))
	var status: Label = ui._label(ui._t(Ledger.status(c)),12,Design.CYAN,true)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(status)
	hub_metric(ui,line,"ELO",str(int(c.get("elo",650))),Design.CYAN)
	hub_metric(ui,line,"OVR","%.1f" % Attributes.overall(Attributes.ensure(c)),Design.GOLD)
	var totals := Stats.safe_stats(c.get("stats_totals",{}))
	var small := Design.column(line,0.9)
	small.add_theme_constant_override("separation", 3)
	for spec in [["K/D",Stats.ratio(float(totals["kills"]),float(totals["deaths"]))],["RATING",Stats.ratio(float(totals["rating_sum"]),float(totals["matches"]))],["HS%",Stats.percent(float(totals["headshots"]),float(totals["kills"]))]]:
		small.add_child(ui._label("%s  %s" % [ui._t(spec[0]),spec[1]],12,Design.WHITE,false))
	var medical := Injuries.describe(c,int(c.get("day",1)),ui.ui_language=="ru")
	if not medical.is_empty():
		var injury: Label = ui._label(medical,12,Design.RED,true)
		injury.name = "DashboardInjuryStatus"
		injury.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		identity_box.add_child(injury)
	var card := Design.column(strip,1.0)
	card.add_theme_constant_override("separation", 3)
	card.name = "CyberToday"
	var clock: Label = ui._label(Clock.stamp(c),11,Design.MUTED,false)
	clock.name = "CyberTodayStamp"
	card.add_child(clock)
	var calendar := Clock.state(c)
	Design.meter(ui,card,"ENERGY",float(calendar["energy"]),Design.CYAN)
	card.get_child(-1).name = "CyberTodayEnergy"
	Design.meter(ui,card,"FATIGUE",float(FormModel.ensure(c)["fatigue"]),Design.VIOLET)
	card.get_child(-1).name = "CyberTodayFatigue"
	var recovery: Label = ui._label("%s · %s %d/%d" % [ui._t(Clock.fatigue_label(c)),ui._t("MATCHES WITHOUT BREAK"),int(calendar["matches_since_break"]),Clock.MAX_STRAIGHT_MATCHES],11,Design.MUTED,false)
	recovery.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recovery.name = "CyberTodayRecovery"
	card.add_child(recovery)
	var buttons := HFlowContainer.new()
	card.add_child(buttons)
	var rest: Button = ui._button("REST 60 MIN",Callable(ui,"_calendar_rest"),false)
	rest.name = "CyberTodayRest"
	rest.disabled = ui.match_busy or ui.activity_busy or not Clock.reason(c,"REST").is_empty()
	rest.custom_minimum_size.y = 25
	buttons.add_child(rest)
	var sleep: Button = ui._button("END DAY / SLEEP",Callable(ui,"_calendar_sleep"),false)
	sleep.name = "CyberTodaySleep"
	sleep.disabled = ui.match_busy or ui.activity_busy
	sleep.custom_minimum_size.y = 25
	buttons.add_child(sleep)

static func hub_metric(ui, parent: Control, heading: String, value: String, tint: Color) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", Design.BaseUI.surface(Color("#102334"),Color("#25465d"),9))
	parent.add_child(frame)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	frame.add_child(box)
	var label: Label = ui._label(heading,12,Design.MUTED,false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	var number: Label = ui._label(value,30,tint,true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(number)

static func hub_card(ui, parent: Control, heading: String) -> VBoxContainer:
	var body: VBoxContainer = ui._card(parent, heading, "", 0)
	var frame := body.get_parent().get_parent() as PanelContainer
	frame.add_theme_stylebox_override("panel", Design.BaseUI.surface(Color("#0e1b29"), Color("#264660"), 12))
	body.add_theme_constant_override("separation", 5)
	var padding := body.get_parent() as MarginContainer
	for edge in ["left","right","top","bottom"]: padding.add_theme_constant_override("margin_" + edge, 8)
	if body.get_child_count()>0:
		var heading_label := body.get_child(0) as Label
		heading_label.add_theme_color_override("font_color", Color("#d9f4ff"))
	return body

static func hub_text(ui, en: String, ru: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func hub_overview(ui, parent: Control, width: float) -> void:
	var c: Dictionary = ui.career
	var wide := width >= 980.0
	var layout := Design.row(parent, wide, 10)
	layout.name = "CareerHubColumns"
	var left := Design.column(layout, 1.0)
	var middle := Design.column(layout, 1.0)
	var right := Design.column(layout, 1.18)
	var events := hub_card(ui, left, hub_text(ui,"UPCOMING PLAN","БЛИЖАЙШИЙ ПЛАН"))
	events.name = "CareerHubPlan"
	var day := int(c.get("day", 1))
	for offset in range(3):
		var p := Planner.plan(c, day + offset)
		var items: PackedStringArray = []
		for focus in p["training"]:
			items.append(ui._t(str(focus)))
		if int(p["matches"]) > 0: items.append("FACEIT ×%d" % int(p["matches"]))
		if int(p["dm_minutes"]) > 0: items.append("DM · %d min" % int(p["dm_minutes"]))
		if int(p["aim_duels"]) > 0: items.append("AIM Hub ×%d" % int(p["aim_duels"]))
		if items.is_empty(): items.append(hub_text(ui,"Free day","Свободный день"))
		var title_text := Clock.date_text(day + offset) + "\n" + " · ".join(items)
		var edit: Button = ui._button(title_text, Callable(ui,"_select_planner_day").bind(day + offset), false)
		edit.name = "CareerHubPlanDay%d" % offset
		edit.alignment = HORIZONTAL_ALIGNMENT_LEFT
		edit.custom_minimum_size.y = 60 if ui.get_viewport_rect().size.y >= 820 else 49
		edit.tooltip_text = hub_text(ui,"Edit plan","Изменить план") + " · " + title_text
		edit.add_theme_font_size_override("font_size",14)
		events.add_child(edit)

	var quick := hub_card(ui, left, hub_text(ui,"QUICK ACTIONS","БЫСТРЫЕ ДЕЙСТВИЯ"))
	var actions := HFlowContainer.new()
	quick.add_child(actions)
	jump(ui, actions, "TRAINING", "TRAINING", true)
	jump(ui, actions, "FACEIT", "FACEIT")
	jump(ui, actions, "CYBERSHOKE", "CYBERSHOKE")
	jump(ui, actions, "AIM HUB", "AIM")
	for button in actions.get_children():
		button.custom_minimum_size.y = 26
	var month := hub_card(ui, middle, hub_text(ui,"CALENDAR","КАЛЕНДАРЬ"))
	month.name = "CareerHubMonth"
	var current := Time.get_datetime_dict_from_unix_time(Clock.EPOCH + (day - 1) * 86400)
	var shift := clampi(int(ui.get_meta("career_hub_month_shift",0)), -120, 120)
	var index := int(current["year"]) * 12 + int(current["month"]) - 1 + shift
	var now := {"year":floori(float(index)/12.0),"month":posmod(index,12)+1}
	var months := ["Январь","Февраль","Март","Апрель","Май","Июнь","Июль","Август","Сентябрь","Октябрь","Ноябрь","Декабрь"] if ui.ui_language == "ru" else ["January","February","March","April","May","June","July","August","September","October","November","December"]
	var month_header := Design.row(month,true,4)
	var previous: Button = ui._button("‹", func(): hub_month_shift(ui, -1), false)
	previous.custom_minimum_size = Vector2(30,26)
	month_header.add_child(previous)
	var title: Label = ui._label("%s %d" % [months[int(now["month"]) - 1],int(now["year"])], 18, Design.WHITE, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	month_header.add_child(title)
	var next: Button = ui._button("›", func(): hub_month_shift(ui, 1), false)
	next.custom_minimum_size = Vector2(30,26)
	month_header.add_child(next)
	var first := Time.get_unix_time_from_datetime_dict({"year":now["year"],"month":now["month"],"day":1,"hour":0,"minute":0,"second":0})
	var start := int((first - Clock.EPOCH) / 86400) + 1
	var offset := (int(Time.get_datetime_dict_from_unix_time(first)["weekday"]) + 6) % 7
	var weekdays := ["Пн","Вт","Ср","Чт","Пт","Сб","Вс"] if ui.ui_language == "ru" else ["Mo","Tu","We","Th","Fr","Sa","Su"]
	var names := Design.row(month, true, 3)
	for name_text in weekdays:
		var label: Label = ui._label(name_text, 11, Design.MUTED, false)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.add_child(label)
	var weeks := 4
	while int(Time.get_datetime_dict_from_unix_time(first + (weeks * 7 - offset) * 86400)["month"]) == int(now["month"]): weeks += 1
	for week in range(weeks):
		var row := Design.row(month, true, 3)
		for weekday in range(7):
			var cell_day := start + week * 7 + weekday - offset
			var date := Time.get_datetime_dict_from_unix_time(Clock.EPOCH + (cell_day - 1) * 86400)
			var in_month := int(date["month"]) == int(now["month"])
			var b: Button = ui._button(str(date["day"]) if in_month else "", Callable(ui,"_select_planner_day").bind(cell_day), cell_day == day)
			b.name = "CareerHubDate%d" % cell_day
			b.custom_minimum_size = Vector2(24, 27 if ui.get_viewport_rect().size.y >= 820 else 24)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not in_month or cell_day < day
			if in_month and cell_day >= day:
				var plan := Planner.plan(c,cell_day)
				b.tooltip_text = Clock.date_text(cell_day) + " · FACEIT ×%d · %s ×%d" % [int(plan["matches"]),ui._t("TRAINING"),plan["training"].size()]
				if cell_day != day and Planner.state(c)["dates"].has(str(cell_day)):
					b.add_theme_color_override("font_color",Design.CYAN)
			row.add_child(b)
	var journal := hub_card(ui, middle, hub_text(ui,"TODAY'S ACTIVITY","СОБЫТИЯ ДНЯ"))
	var count := 0
	for entry in Clock.state(c)["history"]:
		if not entry is Dictionary or int(entry.get("day",0)) != day: continue
		var label: Label = ui._label("%s · %s" % [str(entry.get("start","")),ui._t(str(entry.get("activity","")))],12,Design.WHITE,false)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		journal.add_child(label)
		count += 1
		if count >= 3: break
	if count == 0: journal.add_child(ui._label(hub_text(ui,"No completed activities","Пока нет завершённых действий"),12,Design.MUTED,false))
	var form := hub_card(ui, right, hub_text(ui,"PLAYER FORM","ФОРМА ИГРОКА"))
	var f := FormModel.ensure(c)
	Design.meter(ui, form, "FORM", float(f["form"]), Design.CYAN)
	Design.meter(ui, form, "CONFIDENCE", float(f["confidence"]), Design.VIOLET)
	if ui.get_viewport_rect().size.y >= 820:
		form.add_child(ui._label(hub_text(ui,"Elo trend","ДИНАМИКА ELO"),11,Design.MUTED,false))
		var graph := Graph.new()
		graph.language = str(ui.ui_language)
		form.add_child(graph)
		graph.custom_minimum_size.y = 90
		graph.set_values(c.get("match_archive", []))
	results(ui, right, 3 if ui.get_viewport_rect().size.y >= 820 else 2)
	var mail := hub_card(ui, right, hub_text(ui,"NOTIFICATIONS","УВЕДОМЛЕНИЯ") + " · %d" % Mail.unread(c))
	mail.name = "CareerHubMail"
	var shown := 0
	for message in Mail.state(c)["messages"]:
		if not message is Dictionary or bool(message.get("archived",false)): continue
		var line: Label = ui._label(("●  " if not bool(message.get("read",false)) else "○  ") + MailUI.subject(ui,message),12,Design.CYAN if not bool(message.get("read",false)) else Design.MUTED,false)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mail.add_child(line)
		shown += 1
		if shown >= 2: break
	if shown == 0: mail.add_child(ui._label(hub_text(ui,"No notifications","Нет уведомлений"),12,Design.MUTED,false))
	jump(ui, mail, "INBOX", "INBOX")

static func hub_month_shift(ui, delta: int) -> void:
	if ui.match_busy or ui.activity_busy or ui.planner_running: return
	ui.set_meta("career_hub_month_shift", clampi(int(ui.get_meta("career_hub_month_shift",0))+delta,-120,120))
	ui._show_page("OVERVIEW")

static func career_snapshot(ui, parent: Control, wide: bool) -> void:
	var c: Dictionary = ui.career
	var ru: bool = ui.ui_language == "ru"
	var row := Design.row(parent, wide)
	var form := Design.accent_card(ui, row, "FORM" if not ru else "ФОРМА И МОТИВАЦИЯ", "", Design.VIOLET)
	var f := FormModel.ensure(c)
	var d := DynamicCareer.state(c)
	Design.meter(ui, form, "FORM", float(f["form"]), Design.VIOLET)
	Design.meter(ui, form, "MOTIVATION", float(d["motivation"]), Design.PINK)
	Design.meter(ui, form, "CONFIDENCE", float(f["confidence"]), Design.CYAN)
	var progress := Design.accent_card(ui, row, "ELO PROGRESSION", "", Design.GOLD)
	var values := Design.row(progress, true)
	Design.metric(ui, values, "ELO", str(int(c.get("elo", 650))), Design.GOLD)
	var totals := Stats.safe_stats(c.get("stats_totals", {}))
	Design.metric(ui, values, "MATCHES", str(int(totals["matches"])))
	Design.metric(ui, values, "WIN RATE", Stats.percent(float(totals["wins"]), float(totals["matches"])), Design.GREEN)
	if ui.get_viewport_rect().size.y >= 820:
		var graph := Graph.new()
		graph.language = str(ui.ui_language)
		progress.add_child(graph)
		graph.set_values(c.get("match_archive", []))

static func identity(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var body := Design.accent_card(ui,parent,"PLAYER STATUS")
	body.name = "CyberIdentity"
	var line := Design.row(body,true)
	line.add_child(Portraits.avatar_button(ui,Vector2(70,70),Art.account_avatar(c,"you")))
	var text := Design.column(line)
	var nickname: Label = ui._label(AccountModel.nickname(c) if AccountModel.signed_in(c) else str(c.get("player_name","ROOKIE")),27,Design.WHITE,true)
	nickname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(nickname)
	var identity_meta := HFlowContainer.new()
	identity_meta.add_theme_constant_override("h_separation",6)
	text.add_child(identity_meta)
	AgeUI.chip(identity_meta,c,int(c.get("day",1)),ui.ui_language,Design.CYAN)
	identity_meta.add_child(ui._label(ui._t(str(c.get("preferred_role","RIFLER"))),12,Design.MUTED,true))
	text.add_child(ui._label("%s  ·  %d ELO" % [ui._t(Ledger.status(c)),int(c.get("elo",650))],13,Design.CYAN,true))
	Design.metric(ui,line,"OVR","%.1f" % Attributes.overall(Attributes.ensure(c)),Design.GOLD)
	var medical := Injuries.describe(c,int(c.get("day",1)),ui.ui_language=="ru")
	if not medical.is_empty():
		var injury_label: Label = ui._label(medical,13,Color("#ff646c"),true)
		injury_label.name = "DashboardInjuryStatus"
		injury_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(injury_label)
	var totals := Stats.safe_stats(c.get("stats_totals",{}))
	var numbers := Design.row(body,true,4)
	Design.metric(ui,numbers,"K/D",Stats.ratio(float(totals["kills"]),float(totals["deaths"])))
	Design.metric(ui,numbers,"RATING",Stats.ratio(float(totals["rating_sum"]),float(totals["matches"])),Design.CYAN)
	Design.metric(ui,numbers,"HS%",Stats.percent(float(totals["headshots"]),float(totals["kills"])))
	var controls := HFlowContainer.new()
	body.add_child(controls)
	controls.add_child(ui._button("MY PROFILE",Callable(ui,"_open_profile").bind("you"),false))
	jump(ui,controls,"FACEIT", "FACEIT",true)

static func phase(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var d := DynamicCareer.state(c)
	var form := FormModel.ensure(c)
	var status := str(d["phase"])
	var tint := Design.RED if status=="CAREER CRISIS" else (Design.GREEN if status=="BREAKTHROUGH" else Design.PINK)
	var card := Design.accent_card(ui,parent,"DYNAMIC CAREER","",tint)
	card.name = "CyberPhase"
	card.add_child(ui._badge(ui._t(status),Design.ALT,tint))
	Design.meter(ui,card,"MOTIVATION",float(d["motivation"]),Design.PINK)
	Design.meter(ui,card,"CONFIDENCE",float(form["confidence"]),Design.CYAN)
	Design.meter(ui,card,"FORM",float(form["form"]),Design.VIOLET)
	Design.separator(card)
	var events: Array = d["events"]
	for i in range(mini(2,events.size())):
		if events[i] is Dictionary:
			var entry: Dictionary = events[i]
			card.add_child(ui._label("%s %d · %s" % [ui._t("DAY"),int(entry.get("day",1)),ui._t(str(entry.get("kind","")))],12,Design.MUTED,false))
	if events.is_empty():
		card.add_child(ui._label("No messages yet.",12,Design.MUTED,false))
	jump(ui,card,"CAREER & TRANSFERS","CAREER",true)

static func today(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var calendar := Clock.state(c)
	var card := Design.accent_card(ui,parent,"TODAY",Clock.stamp(c))
	card.name = "CyberToday"
	card.get_child(1).name = "CyberTodayStamp"
	Design.meter(ui,card,"ENERGY",float(calendar["energy"]),Design.CYAN)
	card.get_child(-1).name = "CyberTodayEnergy"
	var fatigue := float(FormModel.ensure(c)["fatigue"])
	Design.meter(ui,card,"FATIGUE",fatigue,Design.PINK)
	card.get_child(-1).name = "CyberTodayFatigue"
	var recovery: Label = ui._label("%s · %s %d/%d" % [ui._t(Clock.fatigue_label(c)), ui._t("MATCHES WITHOUT BREAK"), int(calendar["matches_since_break"]), Clock.MAX_STRAIGHT_MATCHES], 11, Design.MUTED, false)
	recovery.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recovery.name = "CyberTodayRecovery"
	card.add_child(recovery)
	var buttons := HFlowContainer.new()
	card.add_child(buttons)
	jump(ui,buttons,"TRAINING","TRAINING")
	var rest: Button = ui._button("REST 60 MIN",Callable(ui,"_calendar_rest"),false)
	rest.disabled = ui.match_busy or ui.activity_busy or not Clock.reason(c,"REST").is_empty()
	rest.name = "CyberTodayRest"
	buttons.add_child(rest)
	var sleep: Button = ui._button("END DAY / SLEEP",Callable(ui,"_calendar_sleep"),false)
	sleep.disabled = ui.match_busy or ui.activity_busy
	sleep.name = "CyberTodaySleep"
	buttons.add_child(sleep)
	var count := 0
	for entry in calendar["history"]:
		if not entry is Dictionary or int(entry.get("day",0))!=int(c.get("day",1)):
			continue
		card.add_child(ui._label("%s · %s" % [str(entry.get("start","")),ui._t(str(entry.get("activity","")))],11,Design.MUTED,false))
		count+=1
		if count>=2:
			break

static func _clock_revision(ui) -> int:
	var c: Dictionary = ui.career
	return hash([c.get("day"),c.get("elo"),c.get("stats_totals",{}),c.get("match_archive",[]).size(),Ledger.state(c).get("matches",0),Ledger.status(c),Mail.state(c).get("serial",0),Mail.unread(c),Planner.state(c).get("dates",{}),DynamicCareer.state(c),Clock.state(c).get("history",[]),FormModel.ensure(c),Attributes.ensure(c),Injuries.describe(c,int(c.get("day",1)),ui.ui_language=="ru")])

static func _meter_value(root: Control, key: String, value: float) -> void:
	var row := root.find_child(key,true,false) as HBoxContainer
	if row == null: return
	var bar := row.get_child(1) as ProgressBar
	var label := row.get_child(2) as Label
	bar.value = value
	label.text = "%d%%" % roundi(value)

static func refresh_clock(ui) -> void:
	var card := ui.page_container.find_child("CyberToday",true,false) as Control
	if card == null: return
	var c: Dictionary = ui.career
	var calendar := Clock.state(c)
	var stamp := card.find_child("CyberTodayStamp",true,false) as Label
	stamp.text = Clock.stamp(c)
	_meter_value(card,"CyberTodayEnergy",float(calendar["energy"]))
	_meter_value(card,"CyberTodayFatigue",float(FormModel.ensure(c)["fatigue"]))
	var recovery := card.find_child("CyberTodayRecovery",true,false) as Label
	recovery.text = "%s · %s %d/%d" % [ui._t(Clock.fatigue_label(c)), ui._t("MATCHES WITHOUT BREAK"), int(calendar["matches_since_break"]), Clock.MAX_STRAIGHT_MATCHES]
	var rest := card.find_child("CyberTodayRest",true,false) as Button
	var sleep := card.find_child("CyberTodaySleep",true,false) as Button
	rest.disabled = ui.match_busy or ui.activity_busy or not Clock.reason(c,"REST").is_empty()
	sleep.disabled = ui.match_busy or ui.activity_busy

static func refresh_live(ui) -> void:
	if ui.active_page!="OVERVIEW": return
	var social := ui.page_container.find_child("CyberOverviewSocial",true,false) as Control
	if social == null: return
	for child in social.get_children():
		social.remove_child(child)
		child.queue_free()
	live_list(ui,social,false)
	friends(ui,social)

static func refresh_clock_page(ui) -> bool:
	# A tournament, career event or other real structural change still needs a rebuild.
	if int(ui.get_meta("overview_clock_revision",-1)) != _clock_revision(ui):
		return false
	refresh_clock(ui)
	var tabs := ui.page_container.find_child("CyberOverview",true,false) as TabContainer
	if tabs == null: return false
	if tabs.current_tab==2: refresh_live(ui)
	return true

static func results(ui, parent: Control, limit: int = 5) -> void:
	var card := hub_card(ui,parent,"RECENT RESULTS")
	card.name = "CyberRecentResults"
	var history: Array = ui.career.get("match_archive",[])
	for i in range(history.size()-1,maxi(-1,history.size()-limit-1),-1):
		if not history[i] is Dictionary:
			continue
		var m: Dictionary = history[i]
		var line := Design.row(card,true,4)
		var won := bool(m.get("won",false))
		line.add_child(ui._badge("W" if won else "L",Design.ALT,Design.GREEN if won else Design.RED))
		var name_label: Label = ui._label(str(m.get("map","—"))+"  "+str(m.get("score","—")),12,Design.WHITE,true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(name_label)
		line.add_child(ui._label("%+d" % int(m.get("delta",0)),12,Design.GREEN if int(m.get("delta",0))>=0 else Design.RED,true))
	if history.is_empty():
		card.add_child(ui._label("NO MATCHES YET",12,Design.MUTED,false))
	jump(ui,card,"OPEN STATISTICS","STATS")

static func statistics(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var s := Stats.safe_stats(c.get("stats_totals",{}))
	var card := Design.accent_card(ui,parent,"KEY STATISTICS","ALL TRACKED FACEIT MATCHES")
	card.name = "CyberStats"
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(grid)
	Design.metric(ui,grid,"MATCHES",str(int(s["matches"])))
	Design.metric(ui,grid,"WIN RATE",Stats.percent(float(s["wins"]),float(s["matches"])),Design.GREEN)
	Design.metric(ui,grid,"K/D",Stats.ratio(float(s["kills"]),float(s["deaths"])))
	Design.metric(ui,grid,"RATING",Stats.ratio(float(s["rating_sum"]),float(s["matches"])),Design.CYAN)
	Design.metric(ui,grid,"ADR",Stats.ratio(float(s["damage"]),float(s["rounds"])))
	Design.metric(ui,grid,"HS%",Stats.percent(float(s["headshots"]),float(s["kills"])))

static func live_list(ui, parent: Control, detailed: bool = false) -> void:
	var card := Design.accent_card(ui,parent,"LIVE MATCHES","TOP 5 / AVG ELO",Design.PINK)
	card.name = "CyberLiveList"
	# Read existing match snapshots only. No queue, simulation or reservation changes.
	var games: Array = ui.live_world.top_games(ui.career)
	var count := 0
	for game in games:
		if not game is Dictionary or not game.get("lobby",{}) is Dictionary:
			continue
		var lobby: Dictionary = game.get("lobby",{})
		if lobby.get("ours",[]).is_empty() or lobby.get("theirs",[]).is_empty():
			continue
		var result: Dictionary = {}
		# During scene handover, do not replay saved NPC games just to build a dashboard.
		if detailed or ui.startup_complete:
			result = ui.live_world.match_result(game)
		var box := Design.row(card,true,5)
		box.add_child(ui._label("#%d" % (count+1),13,Design.PINK,true))
		var info := Design.column(box)
		info.add_child(ui._label("%s  ·  %.0f ELO" % [str(lobby.get("map","—")),(float(lobby.get("our_avg",0))+float(lobby.get("enemy_avg",0)))/2.0],11,Design.MUTED,false))
		var score := "—:—" if result.is_empty() else "%d:%d" % [int(result.get("our_score",0)),int(result.get("enemy_score",0))]
		var names: Label = ui._label("%s  %s  %s" % [str(lobby["ours"][0].get("name","A")),score,str(lobby["theirs"][0].get("name","B"))],14,Design.CYAN,true)
		names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(names)
		var watch: Button = ui._button("WATCH",Callable(ui,"_watch_live").bind(str(game["id"])),true)
		box.add_child(watch)
		count+=1
		if count>= (8 if detailed else 5):
			break
		Design.separator(card)
	if count==0:
		card.add_child(ui._label("No active matches. Continue time to see new games.",12,Design.MUTED,false))
	if not detailed:
		jump(ui,card,"ALL LIVE MATCHES","LIVE")

static func friends(ui, parent: Control) -> void:
	var s := Rules.social(ui.career)
	var contacts: Array = _contact_preview(ui,s) if AccountModel.signed_in(ui.career) else []
	var online := 0
	for contact in contacts:
		online+=int(contact["status"] in ["ONLINE","PARTY","IN MATCH"])
	var card := Design.accent_card(ui,parent,"FRIENDS","%d / %d · %s" % [online,contacts.size(),ui._t("ONLINE")])
	card.name = "CyberFriends"
	for index in range(mini(5,contacts.size())):
		var p: Dictionary = contacts[index]
		var line := Design.row(card,true,5)
		line.add_child(Art.view(Art.account_avatar(ui.career,str(p["id"])),Vector2(29,29)))
		var info := Design.column(line)
		var person := World.profile(ui.career,str(p["id"]))
		var name_label: Label = ui._label(AgeUI.append_caption(str(p["name"]),person,int(ui.career.get("day",1)),ui.ui_language),13,Design.WHITE,true)
		name_label.tooltip_text=AgeUI.hint(person,int(ui.career.get("day",1)),ui.ui_language)
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		info.add_child(name_label)
		info.add_child(ui._label("%s · %d ELO" % [ui._t(str(p["status"])),int(p["elo"])],11,Design.GREEN if p["status"] in ["ONLINE","PARTY"] else Design.MUTED,false))
		var message: Button = ui._button("MESSAGE",Callable(ui,"_open_social_contact").bind(str(p["id"])),false)
		message.custom_minimum_size.x = 86
		message.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		message.clip_text = false
		line.add_child(message)
	if contacts.is_empty():
		var notice := "No friends yet." if AccountModel.signed_in(ui.career) else ("Sign in to FACEIT to use friends and messages." if ui.ui_language=="en" else "Войди в FACEIT, чтобы пользоваться друзьями и сообщениями.")
		card.add_child(ui._label(notice,12,Design.MUTED,false))
	var actions := HFlowContainer.new()
	card.add_child(actions)
	jump(ui,actions,"FRIENDS","SOCIAL",true)
	jump(ui,actions,"FIND PLAYERS","LADDER")

static func social_extras(ui) -> void:
	if ui.social_tab!="FRIENDS":
		return
	var root: Control = ui.page_container
	var workspace := root.get_node_or_null("SocialWorkspace") as Control
	var wide := Design.width(ui)>=1370.0
	if workspace!=null and wide:
		var layout := HBoxContainer.new()
		layout.name = "CyberSocial"
		layout.add_theme_constant_override("separation",8)
		var index := workspace.get_index()
		root.remove_child(workspace)
		root.add_child(layout)
		root.move_child(layout,index)
		workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		workspace.size_flags_stretch_ratio = 2.2
		layout.add_child(workspace)
		var side := Design.column(layout,1.0)
		live_list(ui,side)
		social_events(ui,side)
	else:
		var row := Design.row(root,Design.width(ui)>=760.0)
		live_list(ui,row)
		social_events(ui,row)

static func social_events(ui, parent: Control) -> void:
	var s := Rules.social(ui.career)
	var card := Design.accent_card(ui,parent,"REQUESTS & REACTIONS","",Design.PINK)
	card.name = "CyberSocialEvents"
	var pending := 0
	for request in s.get("friend_requests",{}).values():
		if request is Dictionary and request.get("status","")=="INCOMING":
			pending += 1
	var counts := Design.row(card,true,4)
	Design.metric(ui,counts,"FRIEND REQUESTS",str(pending),Design.PINK)
	Design.metric(ui,counts,"INVITATIONS",str(s["invites"].size()),Design.CYAN)
	card.add_child(ui._button("INVITATIONS",Callable(ui,"_set_social_tab").bind("INVITES"),false))
	var count := 0
	for entry in s.get("dialogue_feed",[]):
		if not entry is Dictionary or str(entry.get("id","")) in s["blocked"] or str(entry.get("id","")) in s["muted"]:
			continue
		var profile := World.profile(ui.career,str(entry.get("id","")))
		if profile.is_empty():
			continue
		card.add_child(ui._label("%s · %s" % [str(profile.get("name","")),ui._t(str(entry.get("intent","")))],12,Design.MUTED,false))
		count+=1
		if count>=3:
			break
	card.add_child(ui._button("MESSAGES",Callable(ui,"_set_social_tab").bind("MESSAGES"),true))


static func _contact_preview(ui, social: Dictionary) -> Array:
	var contacts: Array = []
	var c: Dictionary = ui.career
	var live := World.live_ids(c)
	var hour := Rules.queue_hour(c)
	var day := int(c.get("day",1))
	for raw in social["friends"]:
		var id := str(raw)
		if not Rules.is_friend(c,id):
			continue
		var p := World.profile(c,id)
		if p.is_empty():
			continue
		var status := "OFFLINE"
		if ModerationModel.banned(c,id):
			status = "BANNED"
		elif ui.party_ids.has(id):
			status = "PARTY"
		elif live.has(AccountModel.owner_id(id)):
			status = "IN MATCH"
		elif Rules.available(c,id,day,int(c.get("calendar",{}).get("minute",hour*60))):
			status = "ONLINE"
		var bond: Dictionary = social.get("bonds",{}).get(id,{})
		contacts.append({"id":id,"name":str(p.get("name",id)),"elo":int(p.get("elo",650)),"status":status,"favorite":bool(bond.get("favorite",false)),"priority":0 if status=="PARTY" else (1 if status=="ONLINE" else (2 if status=="IN MATCH" else 3))})
	contacts.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if bool(a["favorite"]) != bool(b["favorite"]):
			return bool(a["favorite"])
		if int(a["priority"]) != int(b["priority"]):
			return int(a["priority"]) < int(b["priority"])
		return str(a["name"]) < str(b["name"]))
	return contacts
