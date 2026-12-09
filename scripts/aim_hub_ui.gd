extends RefCounted
const Aim = preload("res://scripts/aim_hub.gd")
const World = preload("res://scripts/faceit_world.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const GREEN := Color("#c4f447")
const WHITE := Color("#edf3fa")
const MUTED := Color("#a5b5c5")
const RED := Color("#f65057")

static func _localized(ui, en: String, ru: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func build(ui) -> void:
	Aim.expire(ui.career)
	var s := Aim.state(ui.career)
	var cal := Calendar.state(ui.career)
	var busy: bool = ui.match_busy or ui.activity_busy
	ui._add_page_header("AIM HUB / 1V1", _localized(ui, "Prove your mechanics", "Докажи свой аим"), _localized(ui, "Separate duel rating. No FACEIT Elo changes.", "Отдельный рейтинг дуэлей. Elo FACEIT не меняется."))
	var summary: VBoxContainer = ui._card(ui.page_container, _localized(ui,"YOUR AIM CAREER","КАРЬЕРА В АИМКАХ"), "", 0)
	summary.add_child(ui._label(_localized(ui,"%d AIM ELO  ·  %d W / %d L  ·  %d 🏆","%d AIM ELO · %d побед / %d поражений · %d кубков") % [int(s["elo"]),int(s["wins"]),int(s["losses"]),int(s["titles"])], 23, GREEN, true))
	summary.add_child(ui._label(_localized(ui,"Peak: %d · Duels today: %d/6","Пик: %d · Дуэлей сегодня: %d/6") % [int(s["peak"]),int(cal["aim"])], 14, MUTED, false))
	var controls: VBoxContainer = ui._card(ui.page_container, _localized(ui,"RANKED DUEL","РЕЙТИНГОВАЯ ДУЭЛЬ"), _localized(ui,"FIRST TO 13 · 15 MIN · 8 ENERGY","ДО 13 · 15 МИН · 8 ЭНЕРГИИ"), 0)
	var picker := OptionButton.new()
	for mode in Aim.MODES:
		picker.add_item({"RIFLE": "Винтовки", "PISTOL": "Пистолеты", "AWP": "AWP"}.get(mode, mode) if ui.ui_language == "ru" else mode)
	picker.select(maxi(0,Aim.MODES.find(ui.aim_mode)))
	picker.disabled = busy
	picker.item_selected.connect(Callable(ui,"_aim_select_mode"))
	controls.add_child(picker)
	controls.add_child(ui._label("%s · %s %.1f / 100" % [ui._t(str(Aim.MAPS[ui.aim_mode])),_localized(ui,"Mechanical strength","Механическая сила"),Aim.power(ui.career,ui.aim_mode)], 17, WHITE, true))
	var weights: Dictionary = Aim.WEIGHTS[ui.aim_mode]
	var labels := {"aim":"Аим","reaction":"Реакция","spray":"Спрей","movement":"Движение","crosshair":"Прицел","clutch":"Самообладание","positioning":"Позиция"}
	for key in weights:
		controls.add_child(ui._label("%s · %.0f%%" % [labels[key] if ui.ui_language == "ru" else Attributes.LABELS[key], float(weights[key])*100.0], 12, MUTED, false))
	var reason := Calendar.reason(ui.career,"AIM_DUEL")
	var search: Button = ui._button(_localized(ui,"FIND OPPONENT","НАЙТИ СОПЕРНИКА"),Callable(ui,"_aim_find"),true)
	search.disabled = busy or not reason.is_empty()
	controls.add_child(search)
	if not ui.aim_opponent.is_empty():
		var p := World.profile(ui.career,ui.aim_opponent)
		if not p.is_empty():
			controls.add_child(ui._profile_button(str(p["id"]),"%s · %d AIM ELO" % [p["name"],Aim.rating(ui.career,p)]))
			var play: Button = ui._button(_localized(ui,"PLAY DUEL","ИГРАТЬ ДУЭЛЬ"),Callable(ui,"_aim_play").bind(false),true)
			play.disabled = busy or not reason.is_empty()
			controls.add_child(play)
	if not reason.is_empty():
		controls.add_child(ui._label(reason,12,RED,false))
	var discipline: Dictionary = s["mode_stats"].get(ui.aim_mode, {})
	controls.add_child(ui._label(_localized(ui,"Discipline record: %d wins / %d duels","Статистика дисциплины: %d побед / %d дуэлей") % [int(discipline.get("wins",0)),int(discipline.get("played",0))],13,MUTED,false))
	var cup: Dictionary = s["cup"]
	var tournament: VBoxContainer = ui._card(ui.page_container,_localized(ui,"WEEKLY AIM CUP","ЕЖЕНЕДЕЛЬНЫЙ AIM CUP"),_localized(ui,"8 PLAYERS · SINGLE ELIMINATION · $200 WINNER","8 ИГРОКОВ · НА ВЫЛЕТ · $200 ЧЕМПИОНУ"),0)
	tournament.add_child(ui._label(_localized(ui,"Requires 5 duels. One entry per 7 days.","Нужно 5 дуэлей. Одна заявка за 7 дней."),13,MUTED,false))
	if cup.get("status","") == "ACTIVE":
		var names := [_localized(ui,"Quarterfinal","Четвертьфинал"),_localized(ui,"Semifinal","Полуфинал"),_localized(ui,"Final","Финал")]
		var rival := World.profile(ui.career,str(cup["remaining"][1]))
		tournament.add_child(ui._label("%s · %s · %s" % [names[int(cup["stage"])],ui._t(str(cup["mode"])),rival.get("name","?")],18,GREEN,true))
		tournament.add_child(ui._label(_localized(ui,"Deadline: day %d","До дня %d") % int(cup["deadline"]),12,MUTED,false))
		var next: Button = ui._button(_localized(ui,"PLAY CUP ROUND","ИГРАТЬ ЭТАП КУБКА"),Callable(ui,"_aim_play").bind(true),true)
		next.disabled = busy or not reason.is_empty()
		tournament.add_child(next)
		var remaining: Array = cup["remaining"]
		for i in range(0,remaining.size(),2):
			var left := World.profile(ui.career,str(remaining[i]))
			var right := World.profile(ui.career,str(remaining[i+1]))
			tournament.add_child(ui._label("%s  —  %s" % [left.get("name",remaining[i]),right.get("name",remaining[i+1])],13,WHITE,false))
	else:
		var enter: Button = ui._button(_localized(ui,"ENTER CUP","ВСТУПИТЬ В КУБОК"),Callable(ui,"_aim_enter_cup"),true)
		enter.disabled = busy or int(s["played"]) < 5 or int(ui.career["day"]) < int(s["next_cup_day"])
		tournament.add_child(enter)
		tournament.add_child(ui._label(_localized(ui,"Next entry: day %d","Следующая заявка: день %d") % int(s["next_cup_day"]),12,MUTED,false))
	for match_row in cup.get("results",[]):
		var a := str(match_row["a"])
		var b := str(match_row["b"])
		var pa := World.profile(ui.career,a)
		var pb := World.profile(ui.career,b)
		tournament.add_child(ui._label("%s %s %s" % [pa.get("name",a),match_row["score"],pb.get("name",b)],13,WHITE,false))
	if cup.has("champion"):
		var champion := World.profile(ui.career,str(cup["champion"]))
		tournament.add_child(ui._label(_localized(ui,"Champion: %s","Чемпион: %s") % champion.get("name",cup["champion"]),15,GREEN,true))
	if not s["history"].is_empty():
		var last: Dictionary = s["history"][0]
		var report: VBoxContainer = ui._card(ui.page_container, _localized(ui,"LAST DUEL","ПОСЛЕДНЯЯ ДУЭЛЬ"), str(last["map"]),0)
		report.add_child(ui._label("%d : %d · %s" % [last["our_score"],last["enemy_score"],last["name"]],26,GREEN if last["won"] else RED,true))
		var flow := HFlowContainer.new()
		report.add_child(flow)
		for round_winner in last["rounds"]:
			flow.add_child(ui._badge("W" if int(round_winner)==0 else "L",GREEN if int(round_winner)==0 else RED,Color("#090e17")))
	var history: VBoxContainer = ui._card(ui.page_container,_localized(ui,"DUEL HISTORY","ИСТОРИЯ ДУЭЛЕЙ"),_localized(ui,"LAST 40 MATCHES","ПОСЛЕДНИЕ 40 МАТЧЕЙ"),0)
	for r in s["history"]:
		history.add_child(ui._label("%s · %s · %d:%d · %+d ELO" % [r["name"],ui._t(str(r["mode"])),r["our_score"],r["enemy_score"],r["elo_delta"]],13,GREEN if r["won"] else RED,false))
	var board: VBoxContainer = ui._card(ui.page_container,_localized(ui,"AIM LADDER","РЕЙТИНГ АИМА"),_localized(ui,"TOP 15 · SAME NPC WORLD","ТОП-15 · ЕДИНЫЙ МИР NPC"),0)
	var rows := Aim.ladder(ui.career)
	var rank := 0
	for row in rows:
		rank += 1
		if rank <= 15 or row["id"] == "you":
			board.add_child(ui._profile_button(str(row["id"]), "#%d · %s · %d" % [rank,row["name"],row["elo"]],24))
