extends RefCounted
const PerformanceModel = preload("res://scripts/match_performance.gd")

# Read-only analysis of the actual round ledger. No RNG, no inferred spatial data.
# Kill actor/target indices refer to scoreboard slots, not account IDs.
static func _integer(value: Variant, low: int, high: int) -> int:
	# JSON round trips represent integer values as floats. Reject arbitrary
	# types, fractional indices and out-of-range values before conversion.
	if not (value is int or value is float) or not is_finite(float(value)):
		return -1
	if float(value) < low or float(value) > high or floorf(float(value)) != float(value):
		return -1
	return int(value)

static func round_metrics(round_data: Dictionary, player: int) -> Dictionary:
	if player < 0 or player >= 10:
		return {}
	var events: Variant = round_data.get("events", [])
	if not events is Array or events.is_empty() or not round_data.get("winner", "") in ["YOU", "OPPONENT"]:
		return {}
	var side := floori(float(player) / 5.0)
	var alive: Array = [[0,1,2,3,4],[5,6,7,8,9]]
	var m := {"opening_win":0,"opening_loss":0,"opening_converted":0,"opening_recovered":0,"kills":0,"deaths":0,"trade_kills":0,"tradeable_deaths":0,"traded_deaths":0,"advantage_deaths":0,"advantage_equalized":0,"clutch_size":0,"clutch_win":0,"clutch_save":0,"close_clutch":0,"close_win":0,"close_save":0,"one_on_one":0,"one_on_one_win":0,"utility_assists":0,"flash_assists":0}
	var last_killer := -1
	var last_victim := -1
	var ended := false
	var saved := false
	var pending_helper := -1
	var pending_target := -1
	var pending_kind := ""
	for event in events:
		if not event is Dictionary or ended:
			return {}
		var kind := str(event.get("type", ""))
		if kind == "round_end":
			ended = true
			continue
		if kind == "save":
			var saver := _integer(event.get("actor"),0,9)
			if saver < 0 or not saver in alive[floori(float(saver)/5.0)]:
				return {}
			saved = saved or saver == player
		if kind in ["flash", "grenade", "assist"]:
			if pending_helper >= 0:
				return {}
			pending_helper = _integer(event.get("actor"),0,9)
			pending_target = _integer(event.get("target"),0,9)
			pending_kind = kind
			if pending_helper < 0 or pending_target < 0:
				return {}
			continue
		if kind != "kill":
			continue
		var a := _integer(event.get("actor"),0,9)
		var v := _integer(event.get("target"),0,9)
		if a < 0 or a >= 10 or v < 0 or v >= 10 or floori(float(a) / 5.0) == floori(float(v) / 5.0) or not a in alive[floori(float(a) / 5.0)] or not v in alive[floori(float(v) / 5.0)]:
			return {}
		if pending_helper >= 0:
			if pending_target != v or pending_helper == a or not pending_helper in alive[floori(float(a)/5.0)]:
				return {}
			if pending_helper == player and pending_kind in ["flash","grenade"]:
				m["utility_assists"] += 1
				m["flash_assists"] += int(pending_kind == "flash")
			pending_helper = -1
		if not event.get("trade",false) is bool:
			return {}
		var trade := bool(event.get("trade", false))
		if trade and (v != last_killer or last_victim < 0 or floori(float(a) / 5.0) != floori(float(last_victim) / 5.0)):
			return {}
		if last_killer == -1:
			m["opening_win"] = int(a == player)
			m["opening_loss"] = int(v == player)
		if a == player:
			m["kills"] += 1
			m["trade_kills"] += int(trade)
		if v == player:
			m["deaths"] += 1
			m["tradeable_deaths"] = int(alive[side].size() > 1)
			m["advantage_deaths"] = int(alive[side].size() > alive[1-side].size())
			m["advantage_equalized"] = int(alive[side].size() == alive[1-side].size()+1)
		if trade and last_victim == player:
			m["traded_deaths"] = 1
		alive[floori(float(v) / 5.0)].erase(v)
		if m["clutch_size"] == 0 and alive[side].size() == 1 and player in alive[side] and alive[1-side].size() >= 1:
			m["clutch_size"] = alive[1-side].size()
		last_killer = a
		last_victim = v
	if not ended or pending_helper >= 0:
		return {}
	# Check the independently recorded round counters when available.
	var deltas: Variant = round_data.get("player_rounds", [])
	if deltas is Array and deltas.size() > player and deltas[player] is Dictionary:
		var d: Dictionary = deltas[player]
		if _integer(d.get("kills"),0,5) != m["kills"] or _integer(d.get("deaths"),0,1) != m["deaths"] or not d.get("traded",false) is bool or bool(d.get("traded",false)) != bool(m["traded_deaths"]):
			return {}
	var won := str(round_data["winner"]) == ("YOU" if side == 0 else "OPPONENT")
	m["opening_converted"] = int(won and m["opening_win"] > 0)
	m["opening_recovered"] = int(won and m["opening_loss"] > 0)
	if m["clutch_size"] > 0:
		m["clutch_win"] = int(won and player in alive[side])
		m["clutch_save"] = int(saved and not won and player in alive[side])
		if m["clutch_size"] <= 2:
			m["close_clutch"] = 1
			m["close_win"] = m["clutch_win"]
			m["close_save"] = m["clutch_save"]
		if m["clutch_size"] == 1:
			m["one_on_one"] = 1
			m["one_on_one_win"] = m["clutch_win"]
	return m

static func analyze(result: Dictionary, id: String = "you") -> Dictionary:
	var board: Variant = result.get("scoreboard", [])
	var rounds: Variant = result.get("rounds", [])
	var report := {"total":0,"valid":0,"metrics":{},"evidence":{},"recommendations":[]}
	if not board is Array or board.size() != 10 or not rounds is Array:
		return report
	report["total"] = rounds.size()
	var player := -1
	for i in range(board.size()):
		if board[i] is Dictionary and str(board[i].get("id", "")) == id:
			if player >= 0:
				return report
			player = i
	if player < 0:
		return report
	var totals := {"opening_win":0,"opening_loss":0,"opening_converted":0,"opening_recovered":0,"kills":0,"deaths":0,"trade_kills":0,"tradeable_deaths":0,"traded_deaths":0,"advantage_deaths":0,"advantage_equalized":0,"clutch_size":0,"clutch_win":0,"clutch_save":0,"close_clutch":0,"close_win":0,"close_save":0,"one_on_one":0,"one_on_one_win":0,"utility_assists":0,"flash_assists":0}
	var evidence := {"opening_loss":[],"untraded":[],"advantage_deaths":[],"advantage_equalized":[],"clutch_loss":[],"clutch_win":[]}
	for i in range(rounds.size()):
		if not rounds[i] is Dictionary:
			continue
		var m := round_metrics(rounds[i], player)
		if m.is_empty():
			continue
		report["valid"] += 1
		for key in totals:
			totals[key] += int(m[key] > 0) if key == "clutch_size" else int(m[key])
		for key in ["opening_loss", "advantage_deaths", "advantage_equalized", "clutch_win"]:
			if m[key] > 0:
				evidence[key].append(i+1)
		if m["tradeable_deaths"] > m["traded_deaths"]:
			evidence["untraded"].append(i+1)
		if m["close_clutch"] > 0 and m["close_win"] == 0 and m["close_save"] == 0:
			evidence["clutch_loss"].append(i+1)
	report["metrics"] = totals
	report["evidence"] = evidence
	# Refuse to coach from tiny or badly incomplete samples. The thresholds are
	# transparent heuristics, not pro benchmarks or causal diagnoses.
	if report["valid"] < 12 or report["valid"] * 5 < report["total"] * 4:
		return report
	var recs: Array = report["recommendations"]
	var openings: int = totals["opening_win"] + totals["opening_loss"]
	if openings >= 4 and totals["opening_loss"] >= 3 and totals["opening_win"] * 5 <= openings * 2:
		recs.append({"focus":"AIM","reason":"opening_loss","count":totals["opening_loss"],"sample":openings})
	var untraded: int = totals["tradeable_deaths"] - totals["traded_deaths"]
	if untraded >= 4 and untraded * 5 >= totals["tradeable_deaths"] * 3:
		recs.append({"focus":"TEAM PLAY","reason":"untraded","count":untraded,"sample":totals["tradeable_deaths"]})
	var contested: int = totals["close_clutch"] - totals["close_save"]
	var losses: int = contested - totals["close_win"]
	if losses >= 3 and totals["close_win"] * 4 <= contested:
		recs.append({"focus":"CLUTCH","reason":"clutch_loss","count":losses,"sample":contested})
	if totals["advantage_equalized"] >= 3:
		recs.append({"focus":"GAME SENSE","reason":"advantage_equalized","count":totals["advantage_equalized"],"sample":totals["deaths"]})
	return report

static func _text(ui, ru: String, en: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func _line(ui, parent: Control, value: String, color: Color, size: int = 14) -> void:
	var label: Label = ui._label(value, size, color, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

static func _rounds_text(numbers: Array) -> String:
	var labels := PackedStringArray()
	for n in numbers.slice(0,12):
		labels.append(str(n))
	return ", ".join(labels) + (" …" if numbers.size() > 12 else "")

static func build(ui, parent: Control, result: Dictionary) -> void:
	var report := analyze(result)
	var card: VBoxContainer = ui._card(parent, _text(ui,"Разбор матча","Match review"), "", 0)
	card.name = "MatchAnalysis"
	var board: Variant = result.get("scoreboard",[])
	if board is Array:
		for row in board:
			if row is Dictionary and row.get("id","")=="you" and row.get("playing_style","") in PerformanceModel.STYLES:
				_line(ui,card,_text(ui,"Стиль: ","Style: ")+PerformanceModel.style_label(str(row["playing_style"]),ui.ui_language=="ru"),ui.ACCENT)
				break
	_line(ui,card,_text(ui,"Разобрано %d / %d раундов","%d / %d rounds analyzed") % [report["valid"],report["total"]],ui.MUTED,12)
	if report["valid"] == 0:
		_line(ui,card,_text(ui,"Нет журнала раундов. Для этого матча анализ недоступен.","No usable round ledger. Analysis unavailable for this match."),ui.MUTED)
		return
	var m: Dictionary = report["metrics"]
	var openings: int = m["opening_win"] + m["opening_loss"]
	var overview := HFlowContainer.new()
	overview.add_theme_constant_override("h_separation", 8)
	overview.add_theme_constant_override("v_separation", 6)
	card.add_child(overview)
	var tiles := [
		[_text(ui,"Первые дуэли","Openings"), "%d / %d" % [m["opening_win"], openings], _text(ui,"Победы / попытки","Wins / attempts")],
		[_text(ui,"Размены","Trades"), str(m["trade_kills"]), _text(ui,"Твоих разменов","Trade kills")],
		[_text(ui,"Клатчи","Clutches"), "%d / %d" % [m["clutch_win"], m["clutch_size"]-m["clutch_save"]], _text(ui,"Победы / без сейвов","Wins / contested")],
		[_text(ui,"Гранаты","Utility"), str(m["utility_assists"]), _text(ui,"Ассисты гранатами","Utility assists")]
	]
	for tile in tiles:
		var metric: VBoxContainer = ui._card(overview, "", "", 0)
		(metric.get_parent().get_parent() as Control).custom_minimum_size.x = 130
		_line(ui,metric,str(tile[0]),ui.MUTED,12)
		_line(ui,metric,str(tile[1]),ui.TEXT,24)
		_line(ui,metric,str(tile[2]),ui.MUTED,11)
	var details := VBoxContainer.new()
	details.name = "AnalysisDetails"
	details.hide()
	var toggle: Button = ui._button(_text(ui,"Подробнее о раундах","Round details"), func(): pass, false)
	toggle.name = "AnalysisDetailsToggle"
	toggle.pressed.connect(func():
		details.visible = not details.visible
		toggle.text = _text(ui,"Свернуть подробности","Hide details") if details.visible else _text(ui,"Подробнее о раундах","Round details"))
	var facts := [
		[_text(ui,"Первые дуэли","Opening duels"),_text(ui,"%d побед / %d поражений (участие в %d раундах)","%d wins / %d losses (in %d rounds)") % [m["opening_win"],m["opening_loss"],openings]],
		[_text(ui,"Результат первых дуэлей","Opening impact"),_text(ui,"После твоего первого фрага команда выиграла %d из %d раундов; после первой смерти — %d из %d.","Team won %d of %d rounds after your opening kill; %d of %d after your opening death.") % [m["opening_converted"],m["opening_win"],m["opening_recovered"],m["opening_loss"]]],
		[_text(ui,"Размены","Trades"),_text(ui,"%d разменов тобой; %d из %d твоих смертей при живых союзниках разменяли","%d trade kills; %d of %d deaths with teammates alive were traded") % [m["trade_kills"],m["traded_deaths"],m["tradeable_deaths"]]],
		[_text(ui,"Клатчи 1v1 и сложнее","Clutches 1v1 and harder"),_text(ui,"%d побед / %d поражений / %d сохранений оружия","%d wins / %d losses / %d saves") % [m["clutch_win"],m["clutch_size"]-m["clutch_win"]-m["clutch_save"],m["clutch_save"]]],
		[_text(ui,"Клатчи по сложности","Clutch difficulty"),_text(ui,"1v1: %d / %d побед. 1v1–1v2: %d / %d побед (без сейвов).", "1v1: %d / %d wins. 1v1–1v2: %d / %d wins (excluding saves).") % [m["one_on_one_win"],m["one_on_one"],m["close_win"],m["close_clutch"]-m["close_save"]]],
		[_text(ui,"Игра с командой","Team contribution"),_text(ui,"%d ассистов гранатами, из них %d флешками","%d utility assists, including %d flash assists") % [m["utility_assists"],m["flash_assists"]]],
		[_text(ui,"Численное преимущество","Numbers advantage"),_text(ui,"%d смертей при преимуществе; в %d случаях твоя смерть сравняла число живых игроков.","%d deaths with a numbers advantage; %d of them equalized alive player counts.") % [m["advantage_deaths"],m["advantage_equalized"]]]
	]
	for fact in facts:
		details.add_child(ui._label(str(fact[0]),14,ui.TEXT,true))
		_line(ui,details,str(fact[1]),ui.MUTED)
	if openings >= 4 and m["opening_win"] > m["opening_loss"]:
		_line(ui,card,_text(ui,"Сильная сторона: чаще выигрывал первые дуэли, чем проигрывал.","Strength: won more opening duels than lost."),ui.ACCENT)
	if m["clutch_win"] > 0:
		_line(ui,details,_text(ui,"Выигранные клатчи — раунды: ","Won clutches — rounds: ")+_rounds_text(report["evidence"]["clutch_win"]),ui.ACCENT)
	_line(ui,details,_text(ui,"Позиционирование: движок не хранит координаты. Смерть без размена или при преимуществе — повод разобрать раунд, а не доказанная ошибка позиции.","Positioning: no spatial telemetry. Untraded or advantage deaths are review cues, not proven positioning errors."),ui.MUTED,12)
	var recs: Array = report["recommendations"]
	if recs.is_empty():
		_line(ui,card,_text(ui,"Недостаточно данных или нет повторяющихся проблем по заданным критериям. Не назначаем тренировку наугад.","Insufficient evidence or no repeated pattern under the review rules. No arbitrary training recommendation."),ui.MUTED)
		card.add_child(toggle)
		card.add_child(details)
		return
	var training: VBoxContainer = ui._card(card,_text(ui,"Что потренировать","Suggested practice"),"",0)
	var names := {"AIM":"AIM LAB","TEAM PLAY":"TEAM PLAY LAB","CLUTCH":"CLUTCH LAB","GAME SENSE":"DEMO REVIEW"}
	var reasons := {
		"opening_loss": [_text(ui,"Проигранные первые дуэли","Lost opening duels"),_text(ui,"Отработай первый выстрел и наведение. Исход дуэли зависит также от соперника и закупки.","Practice first-shot accuracy and crosshair placement. Opponents and equipment also affect outcomes.")],
		"untraded": [_text(ui,"Неразменянные смерти при живых союзниках","Untraded deaths with teammates alive"),_text(ui,"Отработай совместные выходы и коммуникацию. Это командный показатель, а не только твоя ошибка.","Practice coordinated entries and communication. This is a team measure, not solely your fault.")],
		"clutch_loss": [_text(ui,"Проигранные ситуации 1v1–1v2 без сейва","Lost 1v1–1v2 situations excluding saves"),_text(ui,"Отработай решения в меньшинстве. Такие раунды изначально сложные, низкий процент сам по себе не означает плохую игру.","Practice late-round decisions. These situations are inherently difficult; a low rate alone is not poor play.")],
		"advantage_equalized": [_text(ui,"Смерти, сравнявшие число живых игроков","Deaths that equalized alive player counts"),_text(ui,"Разбери решения в этих раундах; проверяй тайминги и риск, а не предполагаемые координаты.","Review decisions in these rounds; check risk and timing, not invented coordinates.")]
	}
	for i in range(recs.size()):
		var rec: Dictionary = recs[i]
		var target: VBoxContainer = training if i == 0 else details
		var focus := str(rec["focus"])
		var reason: Array = reasons[rec["reason"]]
		target.add_child(ui._label(str(names[focus]),16,ui.TEXT,true))
		_line(ui,target,"%s: %d / %d" % [reason[0],rec["count"],rec["sample"]],ui.ACCENT)
		_line(ui,target,str(reason[1]),ui.MUTED,13)
		_line(ui,target,_text(ui,"Раунды: ","Rounds: ")+_rounds_text(report["evidence"][rec["reason"]]),ui.MUTED,12)
		var button: Button = ui._button(_text(ui,"К тренировке","Open training"),Callable(ui,"_open_analysis_training").bind(focus),i == 0)
		button.name = "AnalysisTraining_"+focus.replace(" ","_")
		button.disabled = ui.match_busy or ui.activity_busy or ui.planner_running
		target.add_child(button)
		if focus=="AIM" and rec.get("reason","")=="opening_loss":
			var dm_button: Button = ui._button(_text(ui,"Программа CYBERSHOKE","CYBERSHOKE drill plan"),Callable(ui,"_open_analysis_dm").bind(report),false)
			dm_button.name = "AnalysisDMProgram"
			dm_button.disabled = ui.match_busy or ui.activity_busy or ui.planner_running
			target.add_child(dm_button)

	card.add_child(toggle)
	card.add_child(details)
