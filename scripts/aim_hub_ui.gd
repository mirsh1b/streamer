extends RefCounted

const AgeUI = preload("res://scripts/player_age_ui.gd")
const UISizes = preload("res://scripts/interface_ui.gd")

const Aim = preload("res://scripts/aim_hub.gd")
const SharedSkin = preload("res://scripts/interface_ui.gd")
const World = preload("res://scripts/faceit_world.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Assets = preload("res://scripts/visual_assets.gd")
const BG := Color("#0e1013")
const PANEL := Color("#15181c")
const ALT := Color("#1b1e23")
const LINE := Color("#303338")
const ORANGE := Color("#ff5900")
const WHITE := Color("#f0f1f3")
const MUTED := Color("#969ba4")
const GREEN := Color("#62d65d")
const RED := Color("#ff555b")
const TABS := ["DUELS", "CUPS", "HISTORY", "LADDER"]
const FILTERS := ["ALL", "RIFLE", "PISTOL", "AWP"]
static var _theme: Theme

static func _localized(ui, en: String, ru: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func surface(fill: Color, edge: Color = LINE, pad: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(7)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

static func platform_theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = UISizes.FONT_BODY
	t.set_color("font_color", "Label", WHITE)
	t.set_color("font_color", "Button", WHITE)
	t.set_color("font_hover_color", "Button", WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)
	for kind in ["Button","OptionButton"]:
		t.set_stylebox("normal", kind, surface(ALT))
		t.set_stylebox("hover", kind, surface(Color("#26292e"), ORANGE))
		t.set_stylebox("pressed", kind, surface(Color("#3a251b"), ORANGE))
		t.set_stylebox("disabled", kind, surface(PANEL))
	t.set_stylebox("panel", "PanelContainer", surface(PANEL))
	t.set_stylebox("background", "ProgressBar", surface(Color("#282b30"), Color("#282b30"), 0))
	t.set_stylebox("fill", "ProgressBar", surface(ORANGE, ORANGE, 0))
	SharedSkin.apply_control_skin(t, BG, ALT, LINE, ORANGE, WHITE, MUTED)
	_theme = t
	return t

static func label(value: String, font_size: int = 14, color: Color = WHITE, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
	return l

static func column(parent: Control, gap: int = 8) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", gap)
	parent.add_child(c)
	return c

static func row(parent: Control, gap: int = 8) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_constant_override("separation", gap)
	parent.add_child(r)
	return r

static func panel(parent: Control, title: String = "", edge: Color = LINE, fill: Color = PANEL, pad: int = 10) -> VBoxContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", surface(fill, edge, pad))
	parent.add_child(p)
	var c := column(p, 6)
	if not title.is_empty():
		c.add_child(label(title, 17, WHITE, true))
	return c

static func action(parent: Control, title: String, callback: Callable, primary: bool = false, selected: bool = false, height: int = UISizes.BUTTON_HEIGHT) -> Button:
	var b := Button.new()
	b.text = title
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = title
	b.custom_minimum_size.y = height
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", surface(ORANGE if primary else (Color("#382319") if selected else ALT), ORANGE if primary or selected else LINE, 5))
	b.add_theme_stylebox_override("hover", surface(Color("#ff7127") if primary else Color("#30251e"), ORANGE, 5))
	b.add_theme_stylebox_override("pressed", surface(Color("#d94700") if primary else Color("#42281b"), ORANGE, 5))
	b.add_theme_stylebox_override("disabled", surface(Color("#202226"), LINE, 5))
	b.add_theme_color_override("font_color", ORANGE if selected and not primary else WHITE)
	b.add_theme_color_override("font_disabled_color", MUTED)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

static func metric(parent: Control, caption: String, value: String, tint: Color = WHITE) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := surface(Color("#1b1b20"),Color("#39363d"),5)
	skin.border_width_top=2
	skin.border_color=tint.darkened(0.55) if tint!=WHITE else Color("#39363d")
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var c := column(frame,2)
	var title := label(caption,12,MUTED,true)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(title)
	var l := label(value,24,tint)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y=28
	c.add_child(l)

static func meter(parent: Control, value: float, maximum: float = 100.0, height: int = 6) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maxf(1.0, maximum)
	bar.value = clampf(value, 0.0, bar.max_value)
	bar.custom_minimum_size.y = height
	bar.show_percentage = false
	parent.add_child(bar)
	return bar

static func line(parent: Control, left: String, right: String, tint: Color = WHITE) -> void:
	var r := row(parent, 5)
	var a := label(left, 13, MUTED, true)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(a)
	var b := label(right, 13, tint, true)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(b)

static func heading(parent: Control, title: String, subtitle: String) -> void:
	parent.add_child(label(title, 27, WHITE, true))
	parent.add_child(label(subtitle, 13, MUTED, true))

static func avatar(parent: Control, ui, id: String, size_value: int = UISizes.LIST_AVATAR) -> void:
	parent.add_child(Assets.view(Assets.account_avatar(ui.career, id), Vector2(size_value, size_value)))

static func name_for(ui, id: String) -> String:
	if id == "you":
		return str(ui.career.get("player_name", "PLAYER"))
	if id.is_empty():
		return "—"
	var p := World.profile(ui.career, id)
	return str(p.get("name", id))

static func profile_link(ui,parent: Control,id: String,caption: String,font_size: int = 13,tint: Color = WHITE) -> Button:
	var link: Button = ui._nickname_button(id,caption,font_size,tint)
	parent.add_child(link)
	return link

static func profile_line(ui,parent: Control,title: String,id: String,tint: Color = WHITE) -> void:
	var r := row(parent,5)
	var key := label(title,13,MUTED,true)
	key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(key)
	profile_link(ui,r,id,name_for(ui,id),13,tint)

static func winrate(wins: int, count: int) -> String:
	return "%.1f%%" % (100.0 * float(wins) / count) if count > 0 else "—"

static func _tab_name(ui, tab: String) -> String:
	match tab:
		"DUELS": return _localized(ui, "Duels", "Дуэли")
		"CUPS": return _localized(ui, "Cups", "Кубки")
		"HISTORY": return _localized(ui, "History", "История")
		_: return _localized(ui, "Ladder", "Ладдер")

# Keep dense secondary content on a separate local tab instead of below
# the primary matchmaking/cup actions. Hidden tabs never define min size.
static func subviews(ui,parent: Control,key: String,titles: Array) -> Array:
	var tabs := TabContainer.new()
	tabs.name = key+"Views"
	tabs.use_hidden_tabs_for_min_size = false
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(tabs)
	var views: Array = []
	for i in range(titles.size()):
		var view := VBoxContainer.new()
		view.add_theme_constant_override("separation",6)
		tabs.add_child(view)
		tabs.set_tab_title(i,str(titles[i]))
		views.append(view)
	tabs.current_tab = clampi(int(ui.get_meta(key,0)),0,views.size()-1)
	tabs.tab_changed.connect(func(index: int): ui.set_meta(key,index))
	return views

static func build(ui) -> void:
	Aim.sync_cups(ui.career)
	var s := Aim.state(ui.career)
	var cal := Calendar.state(ui.career)
	var busy: bool = ui.activity_busy or ui.match_busy
	var root := panel(ui.page_container, "", Color("#202328"), BG, 6)
	root.name = "AimHubWebsite"
	root.theme = platform_theme()
	var outer := root.get_parent() as Control
	outer.custom_minimum_size.y = 0.0
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var browser := row(root,8)
	var brand := label("AIM HUB",23,ORANGE)
	brand.custom_minimum_size.x = 115
	browser.add_child(brand)
	var descriptor := label(_localized(ui,"COMPETITIVE 1V1  /  From faceit to legend","СОРЕВНОВАТЕЛЬНЫЕ 1V1  /  From faceit to legend"),12,MUTED)
	descriptor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	browser.add_child(descriptor)
	var close := action(browser,_localized(ui,"← Career","← В карьеру"),Callable(ui,"_aim_close"),false,false,34)
	close.name = "AimBrowserClose"
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.custom_minimum_size.x = 116
	close.disabled = busy
	var wide: bool = ui.get_viewport_rect().size.x >= 1060.0
	var layout := row(root,8)
	layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var page := column(layout,8)
	var top := panel(page,"",LINE,PANEL,6)
	var header: Control = row(top,8) if wide else column(top,4)
	var tabs := row(header, 4)
	tabs.size_flags_stretch_ratio = 1.8
	for tab in TABS:
		var b := action(tabs, _tab_name(ui, tab), Callable(ui, "_aim_switch_tab").bind(tab), false, ui.aim_tab == tab, 38)
		b.name = "AimTab" + tab
		b.disabled = busy
	var profile := row(header, 8)
	avatar(profile, ui, "you", 30)
	var nick := label(str(ui.career.get("player_name", "PLAYER")),15)
	nick.custom_minimum_size.x = 50
	nick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.add_child(nick)
	var rating_label := label("AIM Elo  %d" % int(s["elo"]), 15, ORANGE)
	rating_label.custom_minimum_size.x = 100
	profile.add_child(rating_label)
	var energy := label(_localized(ui, "Energy %d/100", "Энергия %d/100") % int(cal["energy"]), 13, MUTED)
	energy.custom_minimum_size.x = 108
	energy.name = "AimEnergy"
	profile.add_child(energy)
	if ui.activity_busy and ui.activity_name == "AIM_DUEL":
		var live := panel(page, _localized(ui, "DUEL IN PROGRESS", "ДУЭЛЬ ИДЁТ"), ORANGE)
		live.name = "AimLive"
		live.add_child(label(_localized(ui, "The match is being played. The result will appear here.", "Матч идёт. Результат появится здесь после завершения."), 16, MUTED, true))
		var progress := meter(live, float(ui.activity_progress), 100.0, 10)
		progress.name = "AimLiveProgress"
		return
	match ui.aim_tab:
		"CUPS": _cups(ui, page, s)
		"HISTORY": _history(ui, page, s)
		"LADDER": _ladder(ui, page, s)
		_: _duels(ui, page, s, cal)

static func _duels(ui, page: Control, s: Dictionary, cal: Dictionary) -> void:
	var offer := Aim.money_offer(ui.career)
	heading(page, _localized(ui, "Competitive 1v1", "Соревновательные дуэли 1v1"), _localized(ui, "All played duels · separate AIM Elo · FACEIT rating is unaffected", "Статистика всех дуэлей · отдельный AIM Elo · рейтинг FACEIT не меняется"))
	var stats := row(panel(page,"",LINE,PANEL,8),7)
	metric(stats, "AIM Elo", str(int(s["elo"])), ORANGE)
	metric(stats, _localized(ui, "Peak", "Пик"), str(int(s["peak"])))
	metric(stats, _localized(ui, "Wins", "Победы"), str(int(s["wins"])), GREEN)
	metric(stats, _localized(ui, "Losses", "Поражения"), str(int(s["losses"])), RED)
	metric(stats, _localized(ui,"Win rate","Процент побед"), winrate(int(s["wins"]), int(s["played"])))
	metric(stats,_localized(ui,"Cups","Кубки"),str(int(s["titles"])),ORANGE)
	metric(stats,_localized(ui,"Prize earnings","Призовые"),"$%d"%int(s["prize"]),ORANGE)
	var cash_title := _localized(ui,"Cash duels","Денежные дуэли") + (" · 1" if not offer.is_empty() else "")
	var views := subviews(ui,page,"AimDuelView",[_localized(ui,"Ranked","Рейтинг"),_localized(ui,"Strength & community","Сила и сообщество"),cash_title])
	var duel_tabs := views[0].get_parent() as TabContainer
	_cash_duels(ui,views[2],offer)
	var horizontal: bool = ui.get_viewport_rect().size.x >= 1060.0
	var content: Control = row(views[0],8) if horizontal else column(views[0])
	var info_content: Control = row(views[1],8) if horizontal else column(views[1])
	var info_left := column(info_content,6)
	var info_right := column(info_content,6)
	var left := column(content)
	left.size_flags_stretch_ratio = 1.65
	var selection := panel(left, _localized(ui, "SELECT DISCIPLINE", "ВЫБЕРИ ДИСЦИПЛИНУ"))
	selection.add_child(label(_localized(ui,"1v1 · first to 13 · %d min · %d energy", "1v1 · до 13 раундов · %d мин · %d энергии") % [Calendar.AIM_MINUTES,Calendar.AIM_ENERGY],13,MUTED,true))
	var modes := row(selection, 8)
	for i in range(Aim.MODES.size()):
		var mode: String = Aim.MODES[i]
		var selected: bool = ui.aim_mode == mode
		var card := panel(modes, "", ORANGE if selected else LINE, Color("#292019") if selected else ALT, 5)
		var picture := Assets.view(Assets.aim_art(mode), Vector2(0,72 if ui.get_viewport_rect().size.y<820.0 else 104))
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		card.add_child(picture)
		var choose := action(card, mode, Callable(ui, "_aim_select_mode").bind(i), false, selected, 37)
		choose.name = "AimMode" + mode
		choose.disabled = ui.match_busy or ui.activity_busy
		var caption := label(str(Aim.MAPS[mode]), 12, MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(caption)
		var mode_stat: Dictionary = s["mode_stats"].get(mode,{})
		var played := int(mode_stat.get("played",0))
		var wins := int(mode_stat.get("wins",0))
		var discipline_stats := label(_localized(ui,"%d games · %s wins","%d дуэлей · %s побед") % [played,winrate(wins,played)],12,MUTED,true)
		discipline_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(discipline_stats)
	if not offer.is_empty():
		var invitation := action(left,_localized(ui,"Cash duel invitation available →","Есть предложение денежной дуэли →"),func(): duel_tabs.current_tab = 2,false,false,38)
		invitation.name = "AimCashInvitation"
		invitation.disabled = ui.match_busy or ui.activity_busy
	var mechanics := panel(info_left, _localized(ui, "MECHANICAL STRENGTH", "МЕХАНИЧЕСКАЯ СИЛА"))
	var power := Aim.power(ui.career, ui.aim_mode)
	mechanics.add_child(label("%.1f / 100" % power, 29, WHITE))
	meter(mechanics, power)
	var weights: Dictionary = Aim.WEIGHTS[ui.aim_mode]
	var labels := {"aim":"Аим","reaction":"Реакция","spray":"Спрей","movement":"Движение","crosshair":"Прицел","clutch":"Самообладание","positioning":"Позиция"}
	for key in weights:
		var r := row(mechanics, 6)
		var l := label(str(labels.get(key,key)) if ui.ui_language == "ru" else str(Attributes.LABELS.get(key,key)), 13, MUTED, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var bar := meter(r, float(weights[key]) * 100.0)
		bar.custom_minimum_size.x = 60
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := label("%.0f%%" % (float(weights[key])*100.0), 13)
		value.custom_minimum_size.x = 42
		r.add_child(value)
	var right := column(content)
	var today := panel(right, _localized(ui, "TODAY", "ДУЭЛИ СЕГОДНЯ"))
	today.add_child(label("%d / %d" % [int(cal["aim"]), Calendar.MAX_AIM_CUP if int(cal["aim"])>Calendar.MAX_AIM else Calendar.MAX_AIM], 26, ORANGE))
	var slots := row(today, 4)
	for i in range(Calendar.MAX_AIM_CUP if int(cal["aim"])>Calendar.MAX_AIM else Calendar.MAX_AIM):
		var c := ColorRect.new()
		c.color = ORANGE if i < int(cal["aim"]) else Color("#34373b")
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.custom_minimum_size.y = 7
		slots.add_child(c)
	line(today,_localized(ui,"Cup map allowance","Лимит с кубками"),str(Calendar.MAX_AIM_CUP))
	line(today, _localized(ui, "Energy", "Энергия"), "%d / 100" % int(cal["energy"]))
	meter(today, float(cal["energy"]))
	var rules := panel(info_right, _localized(ui, "MATCH RULES", "ПРАВИЛА ДУЭЛИ"))
	line(rules, _localized(ui, "Format", "Формат"), "1v1")
	line(rules, _localized(ui, "First to", "До"), _localized(ui, "13 rounds", "13 раундов"))
	line(rules, _localized(ui, "Duration", "Длительность"), _localized(ui, "%d min", "%d мин") % Calendar.AIM_MINUTES)
	line(rules, _localized(ui, "Energy cost", "Стоимость"), str(Calendar.AIM_ENERGY))
	var d: Dictionary = s["mode_stats"].get(ui.aim_mode,{})
	line(rules, _localized(ui, "Discipline W / games", "Победы / дуэли"), "%d / %d" % [int(d.get("wins",0)),int(d.get("played",0))])
	var reason := Calendar.reason(ui.career, "AIM_DUEL")
	var controls := panel(right,_localized(ui,"RANKED MATCHMAKING","РЕЙТИНГОВЫЙ ПОДБОР"),ORANGE)
	controls.add_child(label("%s · %s" % [ui.aim_mode,str(Aim.MAPS[ui.aim_mode])],13,MUTED,true))
	right.move_child(controls.get_parent(),0)
	if not ui.aim_opponent.is_empty():
		var p := World.profile(ui.career, ui.aim_opponent)
		if not p.is_empty():
			controls.add_child(label(_localized(ui, "OPPONENT FOUND", "СОПЕРНИК НАЙДЕН"), 13, GREEN))
			var r := row(controls)
			avatar(r, ui, str(p["id"]), 42)
			var info := column(r, 2)
			profile_link(ui,info,str(p["id"]),str(p["name"]),19)
			info.add_child(label("%d AIM Elo" % Aim.rating(ui.career,p), 14, ORANGE))
			var play := action(controls,_localized(ui,"▶ PLAY DUEL","▶ ИГРАТЬ ДУЭЛЬ"),Callable(ui,"_aim_play").bind(false),true,false,43)
			play.name = "AimPlay"
			play.disabled = ui.match_busy or ui.activity_busy or not reason.is_empty()
	var search := action(controls,_localized(ui,"FIND DUEL","НАЙТИ ДУЭЛЬ") if ui.aim_opponent.is_empty() else _localized(ui,"Find another opponent","Найти другого соперника"),Callable(ui,"_aim_find"),ui.aim_opponent.is_empty(),false,44)
	search.name = "AimFind"
	search.disabled = ui.match_busy or ui.activity_busy or not reason.is_empty()
	if not reason.is_empty():
		controls.add_child(label(ui._t(reason), 13, RED, true))
	elif not ui.aim_notice.is_empty():
		controls.add_child(label(ui.aim_notice, 13, MUTED, true))
	var feed := panel(info_right,_localized(ui,"RECENT COMMUNITY DUELS","ПОСЛЕДНИЕ ДУЭЛИ ИГРОКОВ"))
	feed.name = "AimNpcDuels"
	if s["npc_history"].is_empty():
		feed.add_child(label(_localized(ui,"No recorded community duels yet. Advance game time.","Пока нет записанных дуэлей. Продвинь игровое время."),13,MUTED,true))
	for duel in s["npc_history"].slice(0,3 if ui.get_viewport_rect().size.y<820.0 else 6):
		if not duel is Dictionary:
			continue
		var r := row(feed,6)
		profile_link(ui,r,str(duel.get("a","")),str(duel.get("a_name","—")),14)
		r.add_child(label("%d : %d"%[int(duel.get("our_score",0)),int(duel.get("enemy_score",0))],14,WHITE))
		profile_link(ui,r,str(duel.get("b","")),str(duel.get("name","—")),14)
		r.add_child(label("%s · %+d / %+d" % [str(duel.get("mode","")),int(duel.get("a_delta",0)),int(duel.get("b_delta",0))],12,MUTED,true))

static func _cash_duels(ui, page: Control, offer: Dictionary) -> void:
	var cash_layout: Control = row(page,8) if ui.get_viewport_rect().size.x >= 1060.0 else column(page)
	var cash_search := panel(cash_layout,_localized(ui,"CASH MATCHMAKING","ПОИСК ДУЭЛИ НА ДЕНЬГИ"),ORANGE,PANEL,12)
	cash_search.name = "AimCashSearch"
	cash_search.size_flags_stretch_ratio = 1.4
	var balance := int(Aim._cup_wallet(ui.career,"you").get("balance",0))
	var reason := Calendar.reason(ui.career,"AIM_DUEL")
	var grouped: bool = not ui.party_ids.is_empty()
	var busy: bool = ui.match_busy or ui.activity_busy
	var balance_row := row(cash_search,10)
	metric(balance_row,_localized(ui,"Available balance","Доступный баланс"),"$%d"%balance,ORANGE)
	metric(balance_row,_localized(ui,"AIM Elo","AIM Elo"),_localized(ui,"Unchanged","Не меняется"))
	cash_search.add_child(label(_localized(ui,"Select the discipline and your entry. Opponents must also have the funds.","Выбери дисциплину и свой взнос. У соперника тоже должны быть деньги."),14,MUTED,true))
	var modes := row(cash_search,6)
	for i in range(Aim.MODES.size()):
		var mode: String = Aim.MODES[i]
		var pick := action(modes,mode,Callable(ui,"_aim_select_mode").bind(i),false,ui.aim_mode==mode,38)
		pick.name = "AimCashMode"+mode
		pick.disabled = busy
	var stakes := row(cash_search,6)
	for stake in [5,25,50,100,250]:
		var search := action(stakes,"$%d"%stake,Callable(ui,"_aim_find_money").bind(stake),false,false,44)
		search.name = "AimCashStake%d"%stake
		search.disabled = busy or grouped or not reason.is_empty() or balance<stake or not offer.is_empty()
	if grouped:
		cash_search.add_child(label(_localized(ui,"Leave your party to search for a cash duel.","Выйди из группы, чтобы искать денежную дуэль."),14,RED,true))
	elif not reason.is_empty():
		cash_search.add_child(label(ui._t(reason),14,RED,true))
	elif balance<5:
		cash_search.add_child(label(_localized(ui,"At least $5 is required. Ranked duels are free.","Нужно минимум $5. Рейтинговые дуэли бесплатны."),14,MUTED,true))
	elif not ui.aim_notice.is_empty():
		cash_search.add_child(label(ui.aim_notice,14,MUTED,true))
	var cash_card := panel(cash_layout,_localized(ui,"DUEL INVITATION","ПРЕДЛОЖЕНИЕ ДУЭЛИ"),ORANGE if not offer.is_empty() else LINE,PANEL,12)
	if offer.is_empty():
		cash_card.add_child(label(_localized(ui,"No invitation","Нет предложения"),23,WHITE,true))
		cash_card.add_child(label(_localized(ui,"Cash matches are rare. Search may take time or find nobody. The opponent must be available.","Денежные дуэли редки. Поиск может занять время и закончиться без соперника."),14,MUTED,true))
		return
	profile_line(ui,cash_card,_localized(ui,"Opponent","Соперник"),str(offer["id"]))
	cash_card.add_child(label(str(offer["text"]),14,WHITE,true))
	line(cash_card,_localized(ui,"Discipline","Дисциплина"),str(offer.get("mode","RIFLE")),ORANGE)
	var stake := int(offer["stake"])
	line(cash_card,_localized(ui,"Your entry","Твой взнос"),"$%d"%stake)
	line(cash_card,_localized(ui,"Winner receives","Победитель получает"),"$%d"%(2*stake),GREEN)
	line(cash_card,_localized(ui,"Net result","Чистый результат"),"+$%d / -$%d"%[stake,stake])
	line(cash_card,_localized(ui,"Invitation expires","Истекает через"),_localized(ui,"%d min","%d мин")%maxi(0,int(offer.get("expires",0))-int(Calendar.state(ui.career)["minute"])))
	var buttons := row(cash_card,6)
	var accept := action(buttons,_localized(ui,"ACCEPT","ПРИНЯТЬ"),Callable(ui,"_aim_play").bind(false,"",true),true,false,42)
	accept.name = "AimCashAccept"
	accept.disabled = busy or grouped or not reason.is_empty() or balance<stake
	var decline := action(buttons,_localized(ui,"DECLINE","ОТКАЗАТЬСЯ"),func():
		Aim.state(ui.career)["money_offer"] = {}
		ui._save_faceit_social()
		ui._show_page("AIM"),false,false,42)
	decline.name = "AimCashDecline"
	decline.disabled = busy

static func cup_pairs(cup: Dictionary) -> Array:
	var stages: Array = []
	var capacity := int(cup.get("capacity",8))
	var entrants: Array = cup.get("roster", []).duplicate() if cup.get("roster", []) is Array else []
	for stage in range(Aim.rounds_for(capacity)):
		stages.append([])
		var played: Array = cup.get("results", []).filter(func(r) -> bool: return r is Dictionary and int(r.get("stage",-1)) == stage)
		var next: Array = []
		for i in range((capacity >> 1) >> stage):
			var pair := {"a": str(entrants[i*2]) if i*2 < entrants.size() else "", "b": str(entrants[i*2+1]) if i*2+1 < entrants.size() else "", "score":"—:—", "winner":""}
			if i < played.size():
				pair = played[i]
			elif Aim.is_final(cup,stage):
				pair["best_of"] = 3
				if cup.get("status","")=="ACTIVE" and Aim.is_final(cup):
					var series := Aim.final_series(cup)
					if not series.is_empty():
						pair["a"] = series["a"]
						pair["b"] = series["b"]
						pair["score"] = "%d:%d" % series["wins"]
						pair["maps"] = series["maps"]
			stages[stage].append(pair)
			next.append(str(pair.get("winner","")))
		entrants = next
	return stages

class BracketLines extends Control:
	var pairs := 1
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(14, 0)
		resized.connect(queue_redraw)
	func _draw() -> void:
		var unit := size.y / float(pairs * 2)
		for i in range(pairs):
			var y1 := (float(i * 2) + 0.5) * unit
			var y2 := y1 + unit
			var middle := size.x * 0.5
			var ink := Color("#ff5900")
			draw_line(Vector2(0,y1), Vector2(middle,y1), ink, 1.5)
			draw_line(Vector2(0,y2), Vector2(middle,y2), ink, 1.5)
			draw_line(Vector2(middle,y1), Vector2(middle,y2), ink, 1.5)
			draw_line(Vector2(middle,(y1+y2)*0.5), Vector2(size.x,(y1+y2)*0.5), ink, 1.5)

static func _bracket(ui, parent: Control, cup: Dictionary) -> void:
	var bracket := panel(parent, _localized(ui,"TOURNAMENT BRACKET","СЕТКА ТУРНИРА"))
	bracket.name = "AimCupBracket"
	var stages := cup_pairs(cup)
	var captions := [_localized(ui,"Round of 16","1/8 финала"),_localized(ui,"Quarterfinal","Четвертьфинал"),_localized(ui,"Semifinal","Полуфинал"),_localized(ui,"Final · BO3","Финал · BO3")]
	if ui.get_viewport_rect().size.y<820.0 and stages[0].size()>4:
		var stages_views := subviews(ui,bracket,"AimBracketStage",captions.slice(4-stages.size()))
		for index in range(stages.size()):
			var grid := GridContainer.new()
			grid.columns = 4 if ui.get_viewport_rect().size.x>=1060.0 else 2
			stages_views[index].add_child(grid)
			for pair in stages[index]: _bracket_pair(ui,grid,pair,cup)
		return
	var headers := row(bracket,10)
	for caption in captions.slice(4-stages.size()):
		var h := label(caption, 12, MUTED, true)
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		headers.add_child(h)
	var body := row(bracket, 0)
	for stage in range(stages.size()):
		var col := column(body,0)
		col.custom_minimum_size.y = maxi(155,stages[0].size()*39)
		for pair in stages[stage]:
			var cellbox := VBoxContainer.new()
			cellbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cellbox.alignment = BoxContainer.ALIGNMENT_CENTER
			col.add_child(cellbox)
			_bracket_pair(ui,cellbox,pair,cup)
		if stage<stages.size()-1:
			var links := BracketLines.new()
			links.pairs = stages[stage+1].size()
			body.add_child(links)

static func _bracket_pair(ui,parent: Control,pair: Dictionary,cup: Dictionary) -> void:
	var compact := true
	var mine: bool = pair.get("a","") == "you" or pair.get("b","") == "you"
	var c := panel(parent,"",ORANGE if mine else LINE,Color("#302319") if mine else ALT,2 if compact else 3)
	c.add_theme_constant_override("separation",0 if compact else 2)
	var scores: PackedStringArray = str(pair.get("score","—:—")).split(":")
	for i in range(2):
		var id := str(pair.get("a" if i==0 else "b",""))
		var r := row(c,4)
		if not id.is_empty():
			avatar(r,ui,id,14 if compact else 16)
		var projected: bool = id in cup.get("projected",[])
		var tint := ORANGE if id=="you" else (MUTED if projected else (GREEN if not id.is_empty() and id==pair.get("winner","") else WHITE))
		var n := profile_link(ui,r,id,name_for(ui,id)+(" *" if projected else ""),12,tint)
		if projected:
			n.tooltip_text += " · "+_localized(ui,"Expected entrant, not registered","Ожидаемый участник, не зарегистрирован")
		var score := label(scores[i] if scores.size()==2 else "—",12 if compact else 14,tint)
		score.custom_minimum_size.x = 24
		r.add_child(score)
	if int(pair.get("best_of",1))==3:
		var scores_by_map: Array[String] = []
		for map_result in pair.get("maps",[]):
			scores_by_map.append("%d:%d" % [int(map_result["our_score"]),int(map_result["enemy_score"])])
		c.add_child(label("BO3"+(" · "+" / ".join(scores_by_map) if not scores_by_map.is_empty() else ""),12,MUTED,true))

static func _cup_stamp(stamp: int) -> String:
	return Calendar.date_text(floori(float(stamp)/1440.0)+1)+" "+Calendar.clock_text(stamp%1440)

static func _cups(ui, page: Control, s: Dictionary) -> void:
	var events := Aim.daily_events(ui.career)
	var reg := Aim.sync_cups(ui.career,ui.aim_cup_id)
	if reg.is_empty():
		reg = Aim.sync_cups(ui.career)
		ui.aim_cup_id = str(reg.get("id",""))
	var cup: Dictionary = s["cup"]
	var active: bool = cup.get("status","")=="ACTIVE" and str(cup.get("id","legacy"))==str(reg["id"])
	var roster: Array = reg["roster"]
	var capacity := int(reg.get("capacity",8))
	page.add_child(label(_localized(ui,"Daily cups","Ежедневные кубки"),19,WHITE,true))
	var listing := panel(page,"",LINE,PANEL,6)
	var cards := row(listing,8)
	for event in events:
		var id := str(event["id"])
		var card := panel(cards,"",ORANGE if id==str(reg["id"]) else LINE,Color("#302319") if id==str(reg["id"]) else ALT,6)
		var status := str(event["status"])
		var statuses := {"OPEN":_localized(ui,"Registration","Регистрация"),"PENDING":_localized(ui,"Soon","Скоро"),"STARTED":_localized(ui,"Playing","Идёт"),"FINISHED":_localized(ui,"Finished","Завершён"),"CANCELLED":_localized(ui,"Cancelled","Отменён")}
		var event_row := row(card,8)
		var info := column(event_row,3)
		info.size_flags_stretch_ratio = 2.0
		info.add_child(label("%s · %s · %d" % [Calendar.clock_text(int(event["close"])%1440),str(event["mode"]),int(event.get("capacity",8))],16,WHITE,true))
		info.add_child(label("$%d · %d/%d · %s" % [Aim.prize_for(event,true)+Aim.prize_for(event,false)+(200 if Aim.prize_for(event,true)>=500 else 0),event["roster"].size(),int(event.get("capacity",8)),str(statuses.get(status,status))],13,ORANGE,true))
		info.add_child(label((_localized(ui,"Up to","До")+" %d AIM Elo"%int(event["max_elo"])) if int(event.get("max_elo",0))>0 else _localized(ui,"Open rating","Без ограничения рейтинга"),12,MUTED,true))
		var pick := action(event_row,_localized(ui,"VIEW BRACKET","СМОТРЕТЬ СЕТКУ"),Callable(ui,"_aim_pick_cup").bind(id),false,id==str(reg["id"]),30)
		pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pick.name = "AimCupSelect_"+id
		pick.disabled = ui.match_busy or ui.activity_busy
	var wide: bool = ui.get_viewport_rect().size.x>=1060.0
	var content: Control = row(page,8) if wide else column(page)
	var body := column(content,8)
	body.size_flags_stretch_ratio = 3.2
	var views := subviews(ui,body,"AimCupView",[_localized(ui,"Bracket","Сетка"),_localized(ui,"Entrants & rules","Участники и правила")])
	var bracket_view: Control = views[0]
	var roster_view: Control = views[1]
	var side := column(content,6)
	if wide:
		side.custom_minimum_size.x = 245
	var conditions := panel(side,_localized(ui,"REGISTRATION","РЕГИСТРАЦИЯ"),ORANGE,PANEL,6)
	line(conditions,_localized(ui,"Registered","Записано"),"%d / %d"%[roster.size(),capacity],ORANGE)
	conditions.name = "AimCupRegistration"
	line(conditions,_localized(ui,"Opens","Открытие"),_cup_stamp(int(reg["open"])))
	line(conditions,_localized(ui,"Deadline / start","Закрытие / старт"),_cup_stamp(int(reg["close"])))
	line(conditions,_localized(ui,"AIM rating limit","Лимит рейтинга AIM"),str(int(reg["max_elo"])) if int(reg.get("max_elo",0))>0 else _localized(ui,"Open","Открытый"))
	line(conditions,_localized(ui,"Winner prize","Приз чемпиона"),"$%d" % Aim.prize_for(reg,true))
	line(conditions,_localized(ui,"Runner-up","2-е место"),"$%d"%Aim.prize_for(reg,false))
	if Aim.entry_fee(reg)>0:
		line(conditions,_localized(ui,"Semifinalists","3–4-е места"),"$100")
		line(conditions,_localized(ui,"Entry fee","Вступительный взнос"),"$%d"%Aim.entry_fee(reg),ORANGE)
	line(conditions,_localized(ui,"Play five duels","Сыграть 5 дуэлей"),"%d / 5" % mini(5,int(s["played"])),GREEN if int(s["played"])>=5 else MUTED)
	var reason := Aim.entry_reason(ui.career,str(reg["id"]))
	var statuses := {"NO_MONEY":_localized(ui,"Insufficient funds for entry","Недостаточно денег для участия"),"REGISTERED":_localized(ui,"You are registered — advance time until start","Ты записан — продвинь время до старта"),"COMPLETED":_localized(ui,"Your cup is finished","Твой кубок завершён"),"FULL":_localized(ui,"All places taken","Все места заняты"),"CLOSED":_localized(ui,"Registration closed","Регистрация закрыта"),"NOT_OPEN":_localized(ui,"Registration not open yet","Регистрация ещё не открыта"),"QUALIFICATION":_localized(ui,"Play five duels first","Сначала сыграй 5 дуэлей"),"ACTIVE_CUP":_localized(ui,"Finish your active cup","Заверши текущий кубок"),"RATING_LIMIT":_localized(ui,"Above rating limit — choose an open cup","Рейтинг выше лимита — выбери открытый кубок")}
	if active:
		var names := [_localized(ui,"Round of 16","1/8 финала"),_localized(ui,"Quarterfinal","Четвертьфинал"),_localized(ui,"Semifinal","Полуфинал"),_localized(ui,"Final","Финал")]
		var final := Aim.is_final(cup)
		conditions.add_child(label(names[4-Aim.rounds_for(capacity)+int(cup["stage"])]+(" · BO3" if final else " · BO1"),19,ORANGE))
		if final:
			var series := Aim.final_series(cup)
			var wins: Array = series["wins"]
			var own_score: Array = wins if series["a"]=="you" else [wins[1],wins[0]]
			line(conditions,_localized(ui,"Series score","Счёт серии"),"%d:%d"%own_score,ORANGE)
			line(conditions,_localized(ui,"Next map","Следующая карта"),"%d / 3"%(series["maps"].size()+1))
			line(conditions,_localized(ui,"Per map","За карту"),"%d %s · %d %s"%[Calendar.AIM_MINUTES,_localized(ui,"min","мин"),Calendar.AIM_ENERGY,_localized(ui,"energy","энергии")])
		profile_line(ui,conditions,_localized(ui,"Opponent","Соперник"),Aim.next_opponent(cup))
		line(conditions,_localized(ui,"Play before","Сыграть до"),_cup_stamp(Aim.deadline_stamp(cup)))
		var next := action(conditions,_localized(ui,"PLAY NEXT MAP","ИГРАТЬ СЛЕДУЮЩУЮ КАРТУ") if final else _localized(ui,"PLAY CUP ROUND","ИГРАТЬ ЭТАП КУБКА"),Callable(ui,"_aim_play").bind(true),true,false,42)
		next.name = "AimCupPlay"
		next.disabled = ui.match_busy or ui.activity_busy or not Calendar.reason(ui.career,"AIM_DUEL",true).is_empty() or (int(ui.career["day"])-1)*1440+int(Calendar.state(ui.career)["minute"])+Calendar.AIM_MINUTES>Aim.deadline_stamp(cup)
	else:
		conditions.add_child(label(str(statuses.get(reason,_localized(ui,"Registration open","Регистрация открыта"))),15,GREEN if reason in ["","REGISTERED"] else ORANGE,true))
		var enter := action(conditions,_localized(ui,"REGISTER","ЗАПИСАТЬСЯ"),Callable(ui,"_aim_enter_cup"),true,false,42)
		enter.name = "AimCupEnter"
		enter.disabled = ui.match_busy or ui.activity_busy or not reason.is_empty()
		if reg["status"]=="OPEN" and roster.has("you"):
			var leave := action(conditions,_localized(ui,"WITHDRAW","ОТМЕНИТЬ ЗАЯВКУ"),Callable(ui,"_aim_leave_cup"))
			leave.name = "AimCupWithdraw"
			leave.disabled = ui.match_busy or ui.activity_busy
	var rules := panel(roster_view,_localized(ui,"RULES","ПРАВИЛА"),LINE,PANEL,6)
	rules.add_child(label(_localized(ui,"First come, first served. The cup starts at the deadline, even without you. Cup duels do not change AIM Elo.","Места занимают по очереди. Кубок стартует по дедлайну даже без тебя. Кубковые дуэли не меняют AIM Elo."),13,MUTED,true))
	line(rules,_localized(ui,"Format","Формат"),"BO1 → BO3")
	line(rules,_localized(ui,"Finalist prize","Приз финалиста"),"$%d" % Aim.prize_for(reg,false))
	var bracket: Dictionary = cup if active else reg.get("bracket",{})
	var preview := bracket.is_empty()
	if preview:
		bracket = Aim.preview_bracket(reg)
	_bracket(ui,bracket_view,bracket)
	if preview:
		bracket_view.add_child(label(_localized(ui,"* Expected player, not yet registered.","* Ожидаемый игрок, ещё не зарегистрирован."),12,MUTED,true))
	elif bracket.has("champion"):
		profile_line(ui,bracket_view,_localized(ui,"Champion","Чемпион"),str(bracket["champion"]),GREEN)
	var entrants := panel(roster_view,_localized(ui,"REGISTERED PLAYERS","ЗАПИСАВШИЕСЯ ИГРОКИ"),LINE,PANEL,6)
	entrants.name = "AimCupEntrants"
	roster_view.move_child(entrants.get_parent(),0)
	var roster_grid := GridContainer.new()
	roster_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_grid.columns = (4 if ui.get_viewport_rect().size.y<820.0 else 2) if wide else 1
	roster_grid.add_theme_constant_override("h_separation",8)
	roster_grid.add_theme_constant_override("v_separation",5)
	entrants.add_child(roster_grid)
	for i in range(capacity):
		var slot := panel(roster_grid,"",LINE,ALT,2)
		var r := row(slot,5)
		var id := str(roster[i]) if i<roster.size() else ""
		if not id.is_empty():
			avatar(r,ui,id,18)
		var nick := profile_link(ui,r,id,"%02d  %s" % [i+1,name_for(ui,id) if not id.is_empty() else _localized(ui,"Free slot","Свободное место")],12,ORANGE if id=="you" else (MUTED if id.is_empty() else WHITE))
		if not id.is_empty():
			var profile: Dictionary = ui.career if id=="you" else World.profile(ui.career,id)
			if not profile.is_empty():
				if id!="you":
					var group := Aim.activity_group(ui.career,profile)
					var group_name := _localized(ui,"FACEIT grinder","FACEIT-гриндер") if group=="GRINDER" else (_localized(ui,"Free agent","Свободный агент") if group=="FREE" else group+" PRO")
					nick.tooltip_text += " · "+group_name+" · "+_localized(ui,"AIM prize earnings","Призовые AIM")+": $%d" % int(s["npc_stats"].get(id,{}).get("cup_prize",0))
					if ui.get_viewport_rect().size.y>=820.0:
						r.add_child(label(group_name,11,MUTED))
				r.add_child(label("%d Elo" % Aim.rating(ui.career,profile),13,MUTED))
	if not active and preview and not cup.is_empty() and cup.has("champion"):
		var previous := panel(roster_view,_localized(ui,"YOUR LAST CUP","ТВОЙ ПОСЛЕДНИЙ КУБОК"),LINE,PANEL,6)
		profile_line(ui,previous,_localized(ui,"Champion","Чемпион"),str(cup["champion"]),GREEN)
		line(previous,_localized(ui,"Prize","Приз"),"$%d" % int(cup.get("prize",0)))

static func cell(parent: Control, value: String, width: float, tint: Color = WHITE, expand: bool = false) -> Label:
	var l := label(value,13,tint)
	l.custom_minimum_size.x = width
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

static func _history(ui, page: Control, s: Dictionary) -> void:
	heading(page,_localized(ui,"Duel history","История дуэлей"),_localized(ui,"Last 40 duels · Ranked, cups, friendly and cash","Последние 40 дуэлей · рейтинг, кубки, товарищеские и денежные"))
	var source: Array = s["history"]
	var recent_wins := 0
	for match_row in source:
		if match_row is Dictionary:
			recent_wins += int(bool(match_row.get("won",false)))
	var summary := row(panel(page))
	metric(summary,_localized(ui,"Recent duels","Последние дуэли"),str(source.size()))
	metric(summary,_localized(ui,"Wins","Победы"),str(recent_wins),GREEN)
	metric(summary,_localized(ui,"Losses","Поражения"),str(source.size()-recent_wins),RED)
	metric(summary,_localized(ui,"Win rate","Процент побед"),winrate(recent_wins,source.size()))
	var indices: Array = []
	for i in range(source.size()):
		if not source[i] is Dictionary:
			continue
		if ui.aim_history_filter == "ALL" or str(source[i].get("mode","")) == ui.aim_history_filter:
			indices.append(i)
	var content: Control = row(page,10) if ui.get_viewport_rect().size.x >= 1100.0 else column(page)
	var history := panel(content,_localized(ui,"MATCHES","МАТЧИ"))
	history.size_flags_stretch_ratio = 1.3
	var filter := OptionButton.new()
	filter.name = "AimHistoryFilter"
	for mode in FILTERS:
		filter.add_item(_localized(ui,"All disciplines","Все дисциплины") if mode=="ALL" else mode)
	filter.select(maxi(0,FILTERS.find(ui.aim_history_filter)))
	filter.item_selected.connect(Callable(ui,"_aim_filter_history"))
	history.add_child(filter)
	var head := row(history,4)
	cell(head,_localized(ui,"Day","День"),37,MUTED)
	cell(head,_localized(ui,"Opponent","Соперник"),60,MUTED,true)
	cell(head,_localized(ui,"Mode","Режим"),52,MUTED)
	cell(head,_localized(ui,"Score","Счёт"),45,MUTED)
	cell(head,"Elo",41,MUTED)
	var page_size := 5 if ui.get_viewport_rect().size.y<820.0 else (8 if ui.get_viewport_rect().size.y<1000.0 else 10)
	var pages := maxi(1, ceili(float(indices.size())/float(page_size)))
	ui.aim_history_page = clampi(ui.aim_history_page,0,pages-1)
	var start: int = ui.aim_history_page * page_size
	var visible := indices.slice(start,start+page_size)
	if not int(ui.aim_history_index) in visible:
		ui.aim_history_index = int(visible[0]) if not visible.is_empty() else -1
	for idx in visible:
		var r: Dictionary = source[idx]
		var tint := GREEN if bool(r.get("won",false)) else RED
		var selected: bool = int(idx)==int(ui.aim_history_index)
		var linebox := panel(history,"",ORANGE if selected else LINE,Color("#302319") if selected else ALT,3)
		var rrow := row(linebox,4)
		cell(rrow,str(int(r.get("day",1))),37,MUTED)
		var opponent := profile_link(ui,rrow,str(r.get("b","")),str(r.get("name","—")),13)
		opponent.custom_minimum_size.x = 60
		cell(rrow,str(r.get("mode","—")),52)
		var report := action(rrow,"%d:%d" % [int(r.get("our_score",0)),int(r.get("enemy_score",0))],Callable(ui,"_aim_pick_history").bind(int(idx)),false,selected,28)
		report.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		report.custom_minimum_size.x = 55
		report.tooltip_text = _localized(ui,"Open duel report","Открыть разбор дуэли")
		report.add_theme_color_override("font_color",tint)
		cell(rrow,"%+d" % int(r.get("elo_delta",0)) if bool(r.get("ranked",false)) else "—",41,tint)
	if visible.is_empty():
		history.add_child(label(_localized(ui,"No duels yet.","Дуэлей пока нет."),16,MUTED,true))
	var pager := row(history)
	var prev := action(pager,"‹",Callable(ui,"_aim_history_turn").bind(-1))
	prev.disabled = ui.aim_history_page==0
	var counter := label("%d / %d" % [ui.aim_history_page+1,pages],14,MUTED)
	counter.custom_minimum_size.x = 52
	pager.add_child(counter)
	var next := action(pager,"›",Callable(ui,"_aim_history_turn").bind(1))
	next.disabled = ui.aim_history_page+1>=pages
	var detail := panel(content,_localized(ui,"DUEL REPORT","РАЗБОР ДУЭЛИ"))
	detail.name = "AimHistoryDetail"
	if ui.aim_history_index < 0:
		detail.add_child(label(_localized(ui,"Choose a completed duel.","Выбери завершённую дуэль."),14,MUTED,true))
		return
	var last: Dictionary = source[ui.aim_history_index]
	var tint := GREEN if bool(last.get("won",false)) else RED
	detail.add_child(label("%s · %s" % [str(last.get("mode","")),str(last.get("map",""))],13,MUTED))
	var duel := row(detail)
	var a := column(duel,4)
	avatar(a,ui,"you",42)
	profile_link(ui,a,"you",name_for(ui,"you"),16)
	var score := label("%d : %d" % [int(last.get("our_score",0)),int(last.get("enemy_score",0))],29,tint)
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duel.add_child(score)
	var b := column(duel,4)
	avatar(b,ui,str(last.get("b","")),42)
	profile_link(ui,b,str(last.get("b","")),str(last.get("name","—")),16)
	detail.add_child(label(_localized(ui,"Victory","Победа") if bool(last.get("won",false)) else _localized(ui,"Defeat","Поражение"),17,tint))
	if int(last.get("best_of",1))==3:
		line(detail,_localized(ui,"Final · BO3","Финал · BO3"),_localized(ui,"Map %d · series %s","Карта %d · серия %s") % [int(last.get("series_map",1)),str(last.get("series_score",""))],ORANGE)
	var is_cash := last.has("money_stake")
	var is_ranked := bool(last.get("ranked",false))
	var kind := _localized(ui,"Ranked","Рейтинг") if is_ranked else (_localized(ui,"Cash duel","Денежная дуэль") if is_cash else (_localized(ui,"Friendly duel","Товарищеская дуэль") if bool(last.get("friendly_challenge",false)) else _localized(ui,"Cup","Кубок")))
	line(detail,_localized(ui,"Duel type","Тип дуэли"),kind,ORANGE)
	line(detail,"AIM Elo","%+d" % int(last.get("elo_delta",0)) if is_ranked else _localized(ui,"Unchanged","Без изменений"),tint if is_ranked else MUTED)
	if is_cash:
		line(detail,_localized(ui,"Entry","Взнос"),"$%d"%int(last.get("money_stake",0)))
		var profit := int(last.get("money_profit",0))
		line(detail,_localized(ui,"Net result","Чистый результат"),("+$%d"%profit) if profit>=0 else ("-$%d"%absi(profit)),GREEN if profit>=0 else RED)
	line(detail,_localized(ui,"Round wins / losses","Раунды: победы / поражения"),"%d / %d" % [int(last.get("our_score",0)),int(last.get("enemy_score",0))])
	line(detail,_localized(ui,"Day","День"),str(int(last.get("day",1))))
	detail.add_child(label(_localized(ui,"ROUND TIMELINE","ХРОНОЛОГИЯ РАУНДОВ"),13,MUTED))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",4)
	detail.add_child(flow)
	var number := 0
	for winner in last.get("rounds",[]):
		number += 1
		var won := int(winner)==0
		var block := PanelContainer.new()
		block.add_theme_stylebox_override("panel",surface(Color("#21412b") if won else Color("#492429"),GREEN if won else RED,4))
		block.custom_minimum_size = Vector2(24,25)
		block.tooltip_text = "%d: %s" % [number,"W" if won else "L"]
		flow.add_child(block)
		var l := label(str(number),12,GREEN if won else RED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		block.add_child(l)
	detail.add_child(label(_localized(ui,"Only recorded match data is shown.","Показаны только сохранённые данные дуэли."),12,MUTED,true))

static func _ladder(ui, page: Control, s: Dictionary) -> void:
	heading(page,_localized(ui,"AIM HUB ladder","Ладдер AIM HUB"),_localized(ui,"Top 15 • Ranked by AIM Elo • All disciplines","Топ-15 • По AIM Elo • Все дисциплины"))
	var ranks := Aim.ladder(ui.career)
	var own_rank := 0
	var own_row: Dictionary = {}
	var active_count := 0
	for i in range(ranks.size()):
		if bool(ranks[i]["ranked"]): active_count += 1
		if ranks[i]["id"] == "you":
			own_row = ranks[i]
			if bool(ranks[i]["ranked"]): own_rank = i+1
	var summary := row(panel(page))
	metric(summary,_localized(ui,"Your rank","Твоё место"),"#%d" % own_rank if own_rank>0 else _localized(ui,"Unranked","Без места"),ORANGE)
	metric(summary,_localized(ui,"Ranked players","В рейтинге"),"%d / %d"%[active_count,ranks.size()])
	metric(summary,"AIM Elo",str(int(s["elo"])),ORANGE)
	metric(summary,_localized(ui,"Peak","Пик"),str(int(s["peak"])))
	metric(summary,"Winrate",winrate(int(s["wins"]),int(s["played"])))
	var board := panel(page)
	board.name = "AimLadderTable"
	var r := row(board,5)
	cell(r,"#",30,MUTED)
	cell(r,_localized(ui,"Player","Игрок"),100,MUTED,true)
	cell(r,"AIM Elo",72,MUTED)
	cell(r,_localized(ui,"Peak","Пик"),54,MUTED)
	cell(r,_localized(ui,"Duels","Дуэли"),50,MUTED)
	cell(r,_localized(ui,"W / L","В / П"),60,MUTED)
	cell(r,"Winrate",60,MUTED)
	cell(r,_localized(ui,"Power","Сила"),54,MUTED)
	var limit := mini(15,active_count)
	var page_size := 4 if ui.get_viewport_rect().size.y<820.0 else (10 if ui.get_viewport_rect().size.y<1000.0 else 15)
	var pages := maxi(1,ceili(float(limit)/float(page_size)))
	var current := clampi(int(ui.get_meta("aim_ladder_page",0)),0,pages-1)
	for i in range(current*page_size,mini(limit,(current+1)*page_size)):
		_ladder_row(ui,board,ranks[i],i+1,s)
	if own_rank==0:
		_ladder_row(ui,board,own_row,0,s)
	elif own_rank>15 and current==pages-1:
		_ladder_row(ui,board,ranks[own_rank-1],own_rank,s)
	var pager := row(board,5)
	var previous := action(pager,"‹",func(): ui.set_meta("aim_ladder_page",current-1); ui._show_page("AIM"))
	previous.name = "AimLadderPrevious"
	previous.disabled = current==0
	pager.add_child(label("%d / %d"%[current+1,pages],13,MUTED))
	var next := action(pager,"›",func(): ui.set_meta("aim_ladder_page",current+1); ui._show_page("AIM"))
	next.name = "AimLadderNext"
	next.disabled = current>=pages-1
	board.add_child(label(_localized(ui,"Only players with ranked duels have a place. New players start at 0 Elo.","Место получают только сыгравшие рейтинговую дуэль. Новые игроки начинают с 0 Elo.") if int(s["rating_version"])>=Aim.RATING_VERSION else _localized(ui,"Legacy rating history is preserved.","История прежнего рейтинга сохранена."),12,MUTED,true))

static func _ladder_row(ui, board: Control, p: Dictionary, rank: int, s: Dictionary) -> void:
	var own: bool = p["id"]=="you"
	var c := panel(board,"",ORANGE if own else LINE,Color("#332219") if own else (ALT if rank%2==0 else PANEL),3)
	var r := row(c,5)
	cell(r,str(rank) if rank>0 else "—",30,ORANGE if own or rank<=3 else MUTED)
	var person := row(r,4)
	person.custom_minimum_size.x = 100
	avatar(person,ui,str(p["id"]),24)
	var profile: Dictionary = ui.career if own else World.profile(ui.career,str(p["id"]))
	var nick := profile_link(ui,person,str(p["id"]),AgeUI.append_caption(str(p["name"]),profile,int(ui.career.get("day",1)),ui.ui_language),14,ORANGE if own else WHITE)
	var age_hint := AgeUI.hint(profile,int(ui.career.get("day",1)),ui.ui_language)
	if not age_hint.is_empty(): nick.tooltip_text += "\n"+age_hint
	var npc_stat: Dictionary = s["npc_stats"].get(p["id"],{})
	if not own:
		nick.tooltip_text += " · "+_localized(ui,"AIM cup titles / prize earnings","Титулы AIM / призовые")+": %d / $%d" % [int(npc_stat.get("cup_titles",0)),int(npc_stat.get("cup_prize",0))]
	cell(r,str(int(p["elo"])),72,ORANGE if own else WHITE)
	var stats: Dictionary = s if own else s["npc_stats"].get(p["id"],{})
	cell(r,str(int(stats.get("peak",0))) if not stats.is_empty() else "—",54)
	cell(r,str(int(stats.get("played",0))) if not stats.is_empty() else "—",50)
	cell(r,"%d / %d" % [int(stats.get("wins",0)),int(stats.get("losses",0))] if not stats.is_empty() else "—",60)
	cell(r,winrate(int(stats.get("wins",0)),int(stats.get("played",0))) if not stats.is_empty() else "—",60)
	cell(r,"%.1f" % Aim.power(profile,ui.aim_mode) if not profile.is_empty() else "—",54)
