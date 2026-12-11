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
	var opening_resolved := false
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
			pending_helper = -1
			pending_target = -1
			pending_kind = ""
			continue
		if kind == "save":
			var saver := _integer(event.get("actor"),0,9)
			if saver < 0 or not saver in alive[floori(float(saver)/5.0)]:
				return {}
			saved = saved or saver == player
		if kind in ["hit", "miss"]:
			# A nonlethal contact breaks the previous trade chain. Utility on
			# that contact is pressure, not a completed kill assist.
			last_killer = -1
			last_victim = -1
			pending_helper = -1
			pending_target = -1
			pending_kind = ""
			continue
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
			pending_target = -1
			pending_kind = ""
		if not event.get("trade",false) is bool:
			return {}
		var trade := bool(event.get("trade", false))
		if trade and (v != last_killer or last_victim < 0 or floori(float(a) / 5.0) != floori(float(last_victim) / 5.0)):
			return {}
		if not opening_resolved:
			m["opening_win"] = int(a == player)
			m["opening_loss"] = int(v == player)
			opening_resolved = true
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
	if not ended:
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
	var item: Label = ui._label(value, size, color, false)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(item)

static func _rounds_text(numbers: Array) -> String:
	var labels := PackedStringArray()
	for n in numbers.slice(0,12):
		labels.append(str(n))
	return ", ".join(labels) + (" …" if numbers.size() > 12 else "")

static func _metric_tile(ui,parent: Control,heading: String,value: String,detail: String,tint: Color,ratio: float=-1.0) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(132,86)
	var skin: StyleBoxFlat = ui._make_style(ui.PANEL_ALT,ui.LINE,8)
	skin.border_width_left = 3
	skin.border_color = tint.darkened(0.25)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,9)
	frame.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",3)
	margin.add_child(body)
	_line(ui,body,heading.to_upper(),ui.MUTED,10)
	var amount: Label = ui._label(value,24,tint,true)
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_child(amount)
	var note: Label = ui._label(detail,10,ui.MUTED,false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)
	if ratio >= 0.0:
		var meter: ProgressBar = ui._progress(clampf(ratio,0.0,1.0)*100.0,tint)
		meter.custom_minimum_size.y = 5
		meter.show_percentage = false
		meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(meter)

static func _tag(ui,parent: Control,value: String,tint: Color) -> void:
	var chip := PanelContainer.new()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel",ui._make_style(tint.darkened(0.82),tint.darkened(0.38),5))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left",7)
	margin.add_theme_constant_override("margin_right",7)
	margin.add_theme_constant_override("margin_top",3)
	margin.add_theme_constant_override("margin_bottom",3)
	chip.add_child(margin)
	var text: Label = ui._label(value,9,tint,true)
	text.autowrap_mode = TextServer.AUTOWRAP_OFF
	margin.add_child(text)
	parent.add_child(chip)

static func _fact_card(ui,parent: Control,heading: String,body_text: String,tint: Color) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skin: StyleBoxFlat = ui._make_style(ui.PANEL_ALT,ui.LINE,7)
	skin.border_width_left = 2
	skin.border_color = tint.darkened(0.35)
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,9)
	frame.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",3)
	margin.add_child(stack)
	_line(ui,stack,heading,ui.TEXT,12)
	_line(ui,stack,body_text,ui.MUTED,11)

static func _note_card(ui,parent: Control,heading: String,body_text: String,tint: Color) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var skin: StyleBoxFlat = ui._make_style(ui.PANEL,ui.LINE,8)
	skin.border_width_left = 3
	skin.border_color = tint
	frame.add_theme_stylebox_override("panel",skin)
	parent.add_child(frame)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,10)
	frame.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",4)
	margin.add_child(stack)
	_line(ui,stack,heading, tint,12)
	_line(ui,stack,body_text,ui.MUTED,11)

static func build(ui, parent: Control, result: Dictionary) -> void:
	var report := analyze(result)
	var card: VBoxContainer = ui._card(parent, _text(ui,"Разбор матча","Match review"), "", 0)
	card.name = "MatchAnalysis"
	card.add_theme_constant_override("separation",10)
	var board: Variant = result.get("scoreboard",[])
	if board is Array:
		for row in board:
			if row is Dictionary and row.get("id","")=="you" and row.get("playing_style","") in PerformanceModel.STYLES:
				var style_row := HBoxContainer.new()
				style_row.add_theme_constant_override("separation",7)
				card.add_child(style_row)
				_tag(ui,style_row,_text(ui,"PLAYSTYLE","СТИЛЬ ИГРЫ"),ui.ACCENT)
				_line(ui,style_row,PerformanceModel.style_label(str(row["playing_style"]),ui.ui_language=="ru"),ui.TEXT,12)
			break

	var valid := int(report["valid"])
	var total := int(report["total"])
	var coverage := float(valid)/float(total) if total>0 else 0.0
	var coverage_tint := Color("#83d6ac") if coverage>=0.8 else Color("#e6b36f")
	var sample_header := HBoxContainer.new()
	sample_header.add_theme_constant_override("separation",8)
	card.add_child(sample_header)
	var sample_title: Label = ui._label(_text(ui,"ROUND LEDGER","ЖУРНАЛ РАУНДОВ"),10,ui.MUTED,true)
	sample_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sample_header.add_child(sample_title)
	_tag(ui,sample_header,"%d / %d  ·  %.0f%%" % [valid,total,coverage*100.0],coverage_tint)
	if total>0:
		var coverage_bar: ProgressBar = ui._progress(coverage*100.0,coverage_tint)
		coverage_bar.custom_minimum_size.y = 5
		coverage_bar.show_percentage = false
		card.add_child(coverage_bar)
	_line(ui,card,_text(ui,"Проверены только раунды с полным и согласованным журналом событий.","Only rounds with a complete, internally consistent event ledger are included."),ui.MUTED,11)
	if valid == 0:
		_note_card(ui,card,_text(ui,"АНАЛИЗ НЕДОСТУПЕН","ANALYSIS UNAVAILABLE"),_text(ui,"Нет пригодного журнала раундов. Статистика не подменяется нулями и догадками.","No usable round ledger is available. Missing data is not replaced with zeroes or guesses."),ui.MUTED)
		return

	var m: Dictionary = report["metrics"]
	var openings: int = m["opening_win"] + m["opening_loss"]
	var contested_clutches: int = m["clutch_size"]-m["clutch_save"]
	var overview := GridContainer.new()
	overview.columns = 4 if ui.page_scroll.size.x>=1040.0 else 2
	overview.add_theme_constant_override("h_separation",7)
	overview.add_theme_constant_override("v_separation",7)
	overview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(overview)
	_metric_tile(ui,overview,_text(ui,"Первые дуэли","OPENINGS"),"%d / %d" % [m["opening_win"],openings],_text(ui,"Победы / попытки","Wins / attempts"),Color("#e6b36f"),float(m["opening_win"])/float(openings) if openings>0 else -1.0)
	_metric_tile(ui,overview,_text(ui,"Размены","TRADES"),str(m["trade_kills"]),_text(ui,"Твоих разменов","Trade kills"),Color("#8fc9ed"))
	_metric_tile(ui,overview,_text(ui,"Клатчи","CLUTCHES"),"%d / %d" % [m["clutch_win"],contested_clutches],_text(ui,"Победы / без сейвов","Wins / contested"),Color("#c1a8f3"),float(m["clutch_win"])/float(contested_clutches) if contested_clutches>0 else -1.0)
	_metric_tile(ui,overview,_text(ui,"Гранаты","UTILITY"),str(m["utility_assists"]),_text(ui,"Ассисты гранатами","Utility assists"),Color("#83d6ac"))

	var details_frame := PanelContainer.new()
	details_frame.add_theme_stylebox_override("panel",ui._make_style(ui.PANEL,ui.LINE,8))
	card.add_child(details_frame)
	var details_margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		details_margin.add_theme_constant_override("margin_"+edge,9)
	details_frame.add_child(details_margin)
	var details_stack := VBoxContainer.new()
	details_stack.add_theme_constant_override("separation",7)
	details_margin.add_child(details_stack)
	var details := VBoxContainer.new()
	details.name = "AnalysisDetails"
	details.hide()
	details.add_theme_constant_override("separation",6)
	var toggle_row := HBoxContainer.new()
	toggle_row.add_theme_constant_override("separation",8)
	details_stack.add_child(toggle_row)
	var toggle_caption: Label = ui._label(_text(ui,"РАЗБОР ПО ЭПИЗОДАМ","ROUND-BY-ROUND DETAIL"),10,ui.MUTED,true)
	toggle_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle_row.add_child(toggle_caption)
	var toggle: Button = ui._button(_text(ui,"Показать  ↓","Show details  ↓"),func(): pass,false)
	toggle.name = "AnalysisDetailsToggle"
	toggle.custom_minimum_size = Vector2(124,30)
	toggle.pressed.connect(func():
		details.visible = not details.visible
		toggle.text = _text(ui,"Скрыть  ↑","Hide details  ↑") if details.visible else _text(ui,"Показать  ↓","Show details  ↓")
	)
	toggle_row.add_child(toggle)

	var facts := [
		[_text(ui,"Первые дуэли","Opening duels"),_text(ui,"%d побед / %d поражений (участие в %d раундах)","%d wins / %d losses (in %d rounds)") % [m["opening_win"],m["opening_loss"],openings],Color("#e6b36f")],
		[_text(ui,"Результат первых дуэлей","Opening impact"),_text(ui,"После твоего первого фрага команда выиграла %d из %d раундов; после первой смерти — %d из %d.","Team won %d of %d rounds after your opening kill; %d of %d after your opening death.") % [m["opening_converted"],m["opening_win"],m["opening_recovered"],m["opening_loss"]],Color("#e6b36f")],
		[_text(ui,"Размены","Trades"),_text(ui,"%d разменов тобой; %d из %d твоих смертей при живых союзниках разменяли","%d trade kills; %d of %d deaths with teammates alive were traded") % [m["trade_kills"],m["traded_deaths"],m["tradeable_deaths"]],Color("#8fc9ed")],
		[_text(ui,"Клатчи 1v1 и сложнее","Clutches 1v1 and harder"),_text(ui,"%d побед / %d поражений / %d сохранений оружия","%d wins / %d losses / %d saves") % [m["clutch_win"],m["clutch_size"]-m["clutch_win"]-m["clutch_save"],m["clutch_save"]],Color("#c1a8f3")],
		[_text(ui,"Клатчи по сложности","Clutch difficulty"),_text(ui,"1v1: %d / %d побед. 1v1–1v2: %d / %d побед (без сейвов).","1v1: %d / %d wins. 1v1–1v2: %d / %d wins (excluding saves).") % [m["one_on_one_win"],m["one_on_one"],m["close_win"],m["close_clutch"]-m["close_save"]],Color("#c1a8f3")],
		[_text(ui,"Игра с командой","Team contribution"),_text(ui,"%d ассистов гранатами, из них %d флешками","%d utility assists, including %d flash assists") % [m["utility_assists"],m["flash_assists"]],Color("#83d6ac")],
		[_text(ui,"Численное преимущество","Numbers advantage"),_text(ui,"%d смертей при преимуществе; в %d случаях твоя смерть сравняла число живых игроков.","%d deaths with a numbers advantage; %d of them equalized alive player counts.") % [m["advantage_deaths"],m["advantage_equalized"]],Color("#e6b36f")]
	]
	for fact in facts:
		_fact_card(ui,details,str(fact[0]),str(fact[1]),fact[2])
	if openings >= 4 and m["opening_win"] > m["opening_loss"]:
		_note_card(ui,details,_text(ui,"СИЛЬНАЯ СТОРОНА","STRENGTH"),_text(ui,"Чаще выигрывал первые дуэли, чем проигрывал.","You won more opening duels than you lost."),Color("#83d6ac"))
	if m["clutch_win"] > 0:
		_note_card(ui,details,_text(ui,"РЕШАЮЩИЕ РАУНДЫ","CLUTCH ROUNDS"),_text(ui,"Выигранные клатчи: ","Won clutches: ")+_rounds_text(report["evidence"]["clutch_win"]),Color("#c1a8f3"))
	_note_card(ui,details,_text(ui,"ГРАНИЦЫ АНАЛИЗА","ANALYSIS LIMITS"),_text(ui,"Движок не хранит координаты. Смерть без размена или при преимуществе — повод разобрать раунд, а не доказанная ошибка позиции.","The game does not store coordinates. Untraded or advantage deaths are review cues, not proven positioning errors."),ui.MUTED)
	details_stack.add_child(details)

	var recs: Array = report["recommendations"]
	if recs.is_empty():
		var enough_sample := valid>=12 and valid*5>=total*4
		_note_card(ui,card,_text(ui,"БЕЗ СЛУЧАЙНЫХ СОВЕТОВ","NO GUESSWORK"),_text(ui,"Для рекомендаций нужны минимум 12 проверенных раундов и покрытие не ниже 80%. Сейчас данных недостаточно.","Coaching requires at least 12 verified rounds and at least 80% ledger coverage. The current sample does not meet that bar.") if not enough_sample else _text(ui,"По заданным критериям повторяющихся проблем не обнаружено. Дополнительная тренировка не назначается наугад.","No repeated issue met the review thresholds. No arbitrary training recommendation is assigned."),ui.MUTED)
	else:
		var training := VBoxContainer.new()
		training.name = "SuggestedPractice"
		training.add_theme_constant_override("separation",8)
		card.add_child(training)
		var training_header := HBoxContainer.new()
		training_header.add_theme_constant_override("separation",8)
		training.add_child(training_header)
		var training_title: Label = ui._label(_text(ui,"ПЛАН РАБОТЫ","PRACTICE PLAN"),12,ui.TEXT,true)
		training_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		training_header.add_child(training_title)
		_tag(ui,training_header,"%d %s" % [recs.size(),_text(ui,"НАПРАВЛЕНИЯ","FOCUS AREAS")],ui.ACCENT)
		var names := {"AIM":"AIM LAB","TEAM PLAY":"TEAM PLAY LAB","CLUTCH":"CLUTCH LAB","GAME SENSE":"DEMO REVIEW"}
		var reasons := {
			"opening_loss": [_text(ui,"Проигранные первые дуэли","Lost opening duels"),_text(ui,"Отработай первый выстрел и наведение. Исход дуэли зависит также от соперника и закупки.","Practice first-shot accuracy and crosshair placement. Opponents and equipment also affect outcomes."),Color("#e6b36f")],
			"untraded": [_text(ui,"Неразменянные смерти при живых союзниках","Untraded deaths with teammates alive"),_text(ui,"Отработай совместные выходы и коммуникацию. Это командный показатель, а не только твоя ошибка.","Practice coordinated entries and communication. This is a team measure, not solely your fault."),Color("#8fc9ed")],
			"clutch_loss": [_text(ui,"Проигранные ситуации 1v1–1v2 без сейва","Lost 1v1–1v2 situations excluding saves"),_text(ui,"Отработай решения в меньшинстве. Такие раунды изначально сложные, низкий процент сам по себе не означает плохую игру.","Practice late-round decisions. These situations are inherently difficult; a low rate alone is not poor play."),Color("#c1a8f3")],
			"advantage_equalized": [_text(ui,"Смерти, сравнявшие число живых игроков","Deaths that equalized alive player counts"),_text(ui,"Разбери решения в этих раундах; проверяй тайминги и риск, а не предполагаемые координаты.","Review decisions in these rounds; check risk and timing, not invented coordinates."),Color("#e6b36f")]
		}
		for i in range(recs.size()):
			var rec: Dictionary = recs[i]
			var focus := str(rec["focus"])
			var reason: Array = reasons[rec["reason"]]
			var tint: Color = reason[2]
			var callout := PanelContainer.new()
			callout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var callout_skin: StyleBoxFlat = ui._make_style(ui.PANEL_ALT,ui.LINE,8)
			callout_skin.border_width_left = 3
			callout_skin.border_color = tint
			callout.add_theme_stylebox_override("panel",callout_skin)
			training.add_child(callout)
			var callout_margin := MarginContainer.new()
			for edge in ["left","right","top","bottom"]:
				callout_margin.add_theme_constant_override("margin_"+edge,10)
			callout.add_child(callout_margin)
			var copy := VBoxContainer.new()
			copy.add_theme_constant_override("separation",5)
			callout_margin.add_child(copy)
			var heading := HBoxContainer.new()
			heading.add_theme_constant_override("separation",8)
			copy.add_child(heading)
			var focus_label: Label = ui._label(str(names[focus]),14,tint,true)
			focus_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			heading.add_child(focus_label)
			_tag(ui,heading,"%d / %d" % [int(rec["count"]),int(rec["sample"])],tint)
			_line(ui,copy,str(reason[0]),ui.TEXT,12)
			_line(ui,copy,str(reason[1]),ui.MUTED,11)
			_line(ui,copy,_text(ui,"Раунды: ","Rounds: ")+_rounds_text(report["evidence"][rec["reason"]]),ui.MUTED,10)
			var actions := HFlowContainer.new()
			actions.add_theme_constant_override("h_separation",6)
			copy.add_child(actions)
			var button: Button = ui._button(_text(ui,"К тренировке  →","Open training  →"),Callable(ui,"_open_analysis_training").bind(focus),i==0)
			button.name = "AnalysisTraining_"+focus.replace(" ","_")
			button.disabled = ui.match_busy or ui.activity_busy or ui.planner_running
			actions.add_child(button)
			if focus=="AIM" and rec.get("reason","")=="opening_loss":
				var dm_button: Button = ui._button(_text(ui,"План CYBERSHOKE","CYBERSHOKE plan"),Callable(ui,"_open_analysis_dm").bind(report),false)
				dm_button.name = "AnalysisDMProgram"
				dm_button.disabled = ui.match_busy or ui.activity_busy or ui.planner_running
				actions.add_child(dm_button)

