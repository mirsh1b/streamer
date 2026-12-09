extends RefCounted
const Memories = preload("res://scripts/career_memories.gd")

const Design = preload("res://scripts/cyber_design.gd")
const Art = preload("res://scripts/visual_assets.gd")
const Awards = preload("res://scripts/annual_awards.gd")
const AwardsUI = preload("res://scripts/awards_ui.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Market = preload("res://scripts/club_market.gd")
const Dynamic = preload("res://scripts/dynamic_career.gd")
const TABS = ["DYNAMICS","PROGRESS","HONORS","HISTORY","MUSEUM"]

static func loc(ui, en: String, ru: String) -> String:
	return ru if ui.ui_language == "ru" else en

static func tabs(ui) -> HFlowContainer:
	var bar := HFlowContainer.new()
	bar.name = "CyberCareerTabs"
	bar.add_theme_constant_override("h_separation",5)
	bar.add_theme_constant_override("v_separation",5)
	ui.page_container.add_child(bar)
	var labels := [loc(ui,"Dynamics & transfers","Динамика и трансферы"),loc(ui,"Progress & reputation","Прогресс и репутация"),loc(ui,"Achievements","Достижения"),loc(ui,"Career history","История карьеры"),loc(ui,"Museum","Музей")]
	for i in range(TABS.size()):
		var key: String = TABS[i]
		var button: Button = Button.new()
		button.text = labels[i]
		button.custom_minimum_size.y = 31
		button.focus_mode = Control.FOCUS_ALL
		button.name = "CareerTab"+key
		button.set_meta("career_tab",key)
		button.toggle_mode = true
		button.pressed.connect(func(): select_tab(ui,bar,key))
		bar.add_child(button)
	return bar

static func frame(body: Control) -> Control:
	return body.get_parent().get_parent() as Control

static func groups(ui, bar: HFlowContainer, top: Control, market: Control, summary: Control, amateur: Control, history: Control, results: Control, timeline: Control, rows: Array) -> void:
	top.name = "CareerDynamicsGroup"
	market.name = "CareerTransfersGroup"
	summary.name = "CareerProgressGroup"
	amateur.name = "CareerAmateurGroup"
	history.name = "CareerHistoryGroup"
	results.name = "CareerResultsGroup"
	timeline.name = "CareerTimelineGroup"
	var honors := Design.accent_card(ui,ui.page_container,loc(ui,"CAREER ACHIEVEMENTS","ДОСТИЖЕНИЯ КАРЬЕРЫ"),"",Design.GOLD)
	frame(honors).name = "CareerHonorsGroup"
	var own := Awards.honors(ui.career,"you")
	var metrics := GridContainer.new()
	metrics.columns = 2 if Design.width(ui)<740.0 else 4
	honors.add_child(metrics)
	Design.metric(ui,metrics,"MVP",str(own.get("mvps",0)),Design.GOLD)
	Design.metric(ui,metrics,loc(ui,"Titles","Титулы"),str(own.get("titles",0)),Design.CYAN)
	Design.metric(ui,metrics,loc(ui,"Top 20","Топ-20"),str(own.get("top20",0)),Design.PINK)
	Design.metric(ui,metrics,loc(ui,"Best player","Игрок года"),str(own.get("number_one",0)),Design.VIOLET)
	AwardsUI.profile(ui,honors,"you")
	var museum := Design.accent_card(ui,ui.page_container,loc(ui,"CAREER MUSEUM","МУЗЕЙ КАРЬЕРЫ"),"",Design.GOLD)
	frame(museum).name = "CareerMuseumGroup"
	_museum(ui,museum)
	honors.add_child(ui._button(loc(ui,"OPEN AWARDS","ОТКРЫТЬ НАГРАДЫ"),Callable(ui,"_show_page").bind("AWARDS"),true))
	var transfers := Design.accent_card(ui,ui.page_container,loc(ui,"TRANSFER HISTORY","ИСТОРИЯ ТРАНСФЕРОВ"),"",Design.VIOLET)
	frame(transfers).name = "CareerTransferHistoryGroup"
	if rows.is_empty():
		transfers.add_child(ui._label(loc(ui,"No completed transfers yet.","Завершённых трансферов пока нет."),13,Design.MUTED,false))
	for e in rows:
		if not e is Dictionary:
			continue
		var text := loc(ui,"Day %d · %s → %s · $%d","День %d · %s → %s · $%d") % [int(e.get("day",0)),str(e.get("from","—")),str(e.get("to","—")),int(e.get("fee",0))]
		var label: Label = ui._label(text,13,Design.WHITE,false)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		transfers.add_child(label)
	select_tab(ui,bar,str(ui.get_meta("cyber_career_tab","DYNAMICS")))

static func select_tab(ui, bar: HFlowContainer, key: String) -> void:
	if not key in TABS:
		key = "DYNAMICS"
	ui.set_meta("cyber_career_tab",key)
	for b in bar.get_children():
		if b is Button:
			var selected: bool = str(b.get_meta("career_tab",""))==key
			b.set_pressed_no_signal(selected)
			Design.action(b,selected,Design.PINK if selected else Design.CYAN)
	var states := {"CareerDynamicsViewsTabs":key=="DYNAMICS","CareerDynamicsGroup":key=="DYNAMICS","CareerTransfersGroup":key=="DYNAMICS","CareerProgressGroup":key=="PROGRESS","CareerAmateurGroup":key=="PROGRESS","CareerHistoryGroup":key=="HISTORY","CareerResultsGroup":key=="HISTORY","CareerTimelineGroup":key=="HISTORY","CareerHonorsGroup":key=="HONORS","CareerMuseumGroup":key=="MUSEUM","CareerTransferHistoryGroup":key=="HISTORY"}
	for node_name in states:
		var node := ui.page_container.find_child(node_name,true,false) as Control
		if node != null:
			node.visible = bool(states[node_name])
	ui.page_scroll.set_deferred("scroll_vertical",0)

static func referral(ui,parent: Control,entry: Dictionary) -> void:
	if entry.get("source","")!="NETWORK" or str(entry.get("recommended_name","")).is_empty():
		return
	var credit: Label=ui._label(loc(ui,"Recommended by %s","По рекомендации: %s")%str(entry["recommended_name"]),12,Design.CYAN,true)
	credit.name="CareerReferralCredit"
	credit.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(credit)

static func scouting(ui,parent: Control,tier: String,report: Dictionary) -> void:
	var eligible := bool(report["eligible"])
	var score := float(report["score"])
	var minimum := float(report["minimum"])
	var card := Design.accent_card(ui,parent,tier,"",Design.GREEN if eligible else Design.VIOLET)
	card.name="ScoutReport_"+tier
	var header := Design.row(card,true,4)
	var score_label: Label=ui._label("%.1f / %.1f"%[score,minimum],19,Design.WHITE,true)
	score_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(score_label)
	header.add_child(ui._badge(loc(ui,"READY","ГОТОВ") if eligible else loc(ui,"DEVELOPING","В РАЗВИТИИ"),Design.ALT,Design.GREEN if eligible else Design.MUTED))
	card.add_child(ui._progress(score,Design.GREEN if eligible else Design.VIOLET))
	var summary: Label=ui._label(loc(ui,"Scouting score reached","Порог скаутинга достигнут") if score>=minimum else loc(ui,"%.1f points to target","До порога %.1f балла")%(minimum-score),12,Design.MUTED,false)
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(summary)
	if tier!="T3" and report.has("hard_gates"):
		var gate_text := loc(ui,"Minimum: Elo %d / %d · OVR %.1f / %.0f · Previous tier maps %d / %d","Минимум: ELO %d / %d · OVR %.1f / %.0f · Карты предыдущего тира %d / %d")%[int(report["actual_elo"]),int(report["required_elo"]),float(report["actual_skill"]),float(report["required_skill"]),int(report["actual_maps"]),int(report["required_maps"])]
		var gate_label: Label=ui._label(gate_text,12,Design.MUTED,false)
		gate_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		card.add_child(gate_label)
		var recent: Label=ui._label(loc(ui,"Recent rating %.2f / 1.00 · Samples %d / 8","Недавний рейтинг %.2f / 1,00 · Карт %d / 8")%[float(report["recent_rating"]),int(report["samples"])],12,Design.GREEN if bool(report["recent_ok"]) else Design.MUTED,false)
		recent.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		card.add_child(recent)
	elif score>=minimum and not eligible:
		var hint: Label=ui._label(loc(ui,"More experience or base skill required.","Не хватает опыта или базового навыка."),12,Design.MUTED,false)
		hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		card.add_child(hint)
	var details := VBoxContainer.new()
	details.name="ScoutFactors_"+tier
	details.visible=false
	var toggle: Button=ui._button(loc(ui,"Show factors","Показать факторы"),func(): details.visible=not details.visible,false)
	toggle.name="ScoutToggle_"+tier
	card.add_child(toggle)
	card.add_child(details)
	var names := {"ELO":"Elo","FORM":loc(ui,"Form","Форма"),"CONSISTENCY":loc(ui,"Consistency","Стабильность"),"ROLE":loc(ui,"Role","Роль"),"POTENTIAL":loc(ui,"Potential","Потенциал"),"CHARACTER":loc(ui,"Character","Характер"),"TOURNAMENTS":loc(ui,"Tournaments","Турниры"),"EXPERIENCE":loc(ui,"Experience","Опыт"),"RESPECT":loc(ui,"Respect","Уважение")}
	for key in report["factors"]:
		Design.meter(ui,details,str(names.get(key,key)),float(report["factors"][key]),Design.CYAN)

static func contract(ui, parent: Control, deal: Dictionary, s: Dictionary, day: int) -> void:
	var team := Pro.team(str(deal["tag"]),ui.career)
	var line := Design.row(parent,true,6)
	line.add_child(Art.view(Art.logo(str(deal["tag"])),Vector2(42,42)))
	var info := Design.column(line)
	var name_label: Label = ui._label(str(team.get("name",deal["tag"])),16,Design.WHITE,true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(name_label)
	info.add_child(ui._label("%s · %s" % [str(deal["tier"]),loc(ui,"BENCHED","ЗАПАС") if int(s["bench_since"])>0 else loc(ui,"STARTER","ОСНОВА")],11,Design.MUTED,false))
	referral(ui,parent,deal)
	Design.separator(parent)
	_value(ui,parent,loc(ui,"Contract expires","Контракт до"),loc(ui,"Day %d (%d left)","День %d (осталось %d)") % [int(deal["end"]),maxi(0,int(deal["end"])-day)])
	_value(ui,parent,loc(ui,"Weekly salary","Зарплата в неделю"),"$%d" % (int(deal["daily"])*7),Design.WHITE)
	_value(ui,parent,loc(ui,"Win bonus / map","Бонус за победу / карта"),"$%d" % int(deal.get("win_bonus",0)),Design.GREEN)
	_value(ui,parent,loc(ui,"Buyout","Выкуп"),"$%d" % int(deal["buyout"]),Design.GOLD)
	Design.meter(ui,parent,loc(ui,"Coach trust","Доверие"),float(s["confidence"]),Design.CYAN)
	Design.meter(ui,parent,loc(ui,"Coach relation","Отношения"),float(s["coach_relation"]),Design.PINK)

static func _value(ui,parent: Control,title: String,value: String,tint: Color = Design.WHITE) -> void:
	var row := Design.row(parent,true,5)
	var heading: Label = ui._label(title,12,Design.MUTED,false)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(heading)
	var number: Label = ui._label(value,12,tint,true)
	number.size_flags_horizontal = Control.SIZE_FILL
	number.autowrap_mode = TextServer.AUTOWRAP_OFF if value.length()<=18 else TextServer.AUTOWRAP_WORD_SMART
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)

static func offer(ui, parent: Control, offer_data: Dictionary, s: Dictionary) -> void:
	var tag := str(offer_data["tag"])
	var card := Design.accent_card(ui,parent,"","",Design.PINK)
	var row := Design.row(card,true,6)
	row.add_child(Art.view(Art.logo(tag),Vector2(34,34)))
	var info := Design.column(row)
	var title: Label = ui._label(str(Pro.team(tag,ui.career).get("name",tag)),14,Design.WHITE,true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)
	info.add_child(ui._badge(loc(ui,"CONTRACT","КОНТРАКТ")+" · "+str(offer_data["tier"]),Design.ALT,Design.PINK))
	referral(ui,card,offer_data)
	_value(ui,card,loc(ui,"Salary / week","Зарплата / нед."),"$%d" % (int(offer_data["daily"])*7))
	_value(ui,card,loc(ui,"Bonus / win","Бонус / победа"),"$%d" % int(offer_data.get("win_bonus",0)),Design.GREEN)
	_value(ui,card,loc(ui,"Term / expires","Срок / до дня"),"%d / %d" % [int(offer_data["duration"]),int(offer_data["expires"])])
	_value(ui,card,loc(ui,"Negotiations / buyout","Переговоры / выкуп"),"%d/3 · $%d" % [int(offer_data["rounds"]),int(offer_data["buyout"])])
	var actions := HFlowContainer.new()
	card.add_child(actions)
	if int(offer_data["rounds"])<3:
		ui._career_button(actions,loc(ui,"+15% salary","+15% зарплаты"),"negotiate_salary",tag)
		ui._career_button(actions,loc(ui,"+25% bonus","+25% бонуса"),"negotiate_bonus",tag)
	if s["loan"].is_empty() and Market.affordable(ui.career,tag,int(offer_data["daily"]),Dynamic.transfer_fee(ui.career),int(offer_data.get("win_bonus",0))):
		ui._career_button(actions,loc(ui,"ACCEPT CONTRACT","ПРИНЯТЬ"),"sign",tag,true)
	else:
		ui._career_line(card,"Transfer currently unavailable: budget or active loan.")

static func result_row(ui,parent: Control,entry: Dictionary) -> void:
	var row := Design.row(parent,true,6)
	var won := bool(entry.get("won",false))
	row.add_child(ui._badge(loc(ui,"W","П") if won else loc(ui,"L","Пор."),Design.ALT,Design.GREEN if won else Design.RED))
	row.add_child(ui._label(str(entry.get("day",0)),11,Design.MUTED,false))
	row.add_child(Art.view(Art.logo(str(entry.get("tag",""))),Vector2(21,21)))
	var names: Label = ui._label("%s — %s" % [str(entry.get("tag","—")),str(entry.get("opponent","—"))],12,Design.WHITE,true)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(names)
	row.add_child(ui._label(str(entry.get("score","—")),14,Design.CYAN if won else Design.RED,true))
	var detail: Label = ui._label("%s · %s · %.2f" % [loc(ui,"Trial","Просмотр") if bool(entry.get("trial",false)) else loc(ui,"Official","Офиц."),str(entry.get("map","—")),float(entry.get("rating",0))],11,Design.MUTED,false)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(detail)
	Design.separator(parent)


static func offer_filters(ui,parent: Control, contracts: int, trials: int) -> Array:
	var bar := HFlowContainer.new()
	bar.name = "CareerOfferFilters"
	parent.add_child(bar)
	var contract_list := VBoxContainer.new()
	contract_list.name = "CareerContractOffers"
	var trial_list := VBoxContainer.new()
	trial_list.name = "CareerTrialOffers"
	contract_list.add_theme_constant_override("separation",5)
	trial_list.add_theme_constant_override("separation",5)
	var keys := ["ALL","CONTRACTS","TRIALS"]
	var captions := [loc(ui,"All","Все")+" (%d)" % (contracts+trials),loc(ui,"Contracts","Контракты")+" (%d)" % contracts,loc(ui,"Trials","Просмотры")+" (%d)" % trials]
	for i in range(keys.size()):
		var key: String = keys[i]
		var button := Button.new()
		button.name = "CareerFilter"+key
		button.text = captions[i]
		button.toggle_mode = true
		button.set_meta("offer_filter",key)
		button.custom_minimum_size.y = 28
		button.pressed.connect(func(): _filter(ui,bar,contract_list,trial_list,key))
		bar.add_child(button)
	parent.add_child(contract_list)
	parent.add_child(trial_list)
	if contracts==0:
		contract_list.add_child(ui._label(loc(ui,"No contract offers.","Нет предложений контрактов."),12,Design.MUTED,false))
	if trials==0:
		trial_list.add_child(ui._label(loc(ui,"No trial invitations.","Нет приглашений на просмотр."),12,Design.MUTED,false))
	_filter(ui,bar,contract_list,trial_list,str(ui.get_meta("career_offer_filter","ALL")))
	return [contract_list,trial_list]

static func _filter(ui,bar: Control,contracts: Control,trials: Control,key: String) -> void:
	if not key in ["ALL","CONTRACTS","TRIALS"]:
		key = "ALL"
	ui.set_meta("career_offer_filter",key)
	contracts.visible = key!="TRIALS"
	trials.visible = key!="CONTRACTS"
	for child in bar.get_children():
		if child is Button:
			var selected: bool = child.get_meta("offer_filter","")==key
			child.set_pressed_no_signal(selected)
			Design.action(child,selected,Design.CYAN)

static func _museum(ui,parent: Control) -> void:
	var m := Memories.museum(ui.career)
	var entries: Dictionary = m["unlocked"]
	var labels := {"FIRST_CONTRACT":loc(ui,"First pro contract","Первый профессиональный контракт"),"FIRST_TROPHY":loc(ui,"First team trophy","Первый командный трофей"),"FIRST_PRO_WIN":loc(ui,"First FACEIT win against a pro","Первая победа над про на FACEIT"),"WORLD_TOP20":loc(ui,"World Top 20 (annual awards)","Топ-20 мира (итоги года)"),"MILLION":loc(ui,"Career income $1,000,000","Заработан $1 000 000"),"MAJOR":loc(ui,"Played at a Major","Участие в Major")}
	parent.add_child(ui._label(loc(ui,"Unlocked %d / %d · Recorded income $%d","Открыто %d / %d · Учтённый доход $%d") % [entries.size(),Memories.MILESTONES.size(),Memories.income(ui.career)],14,Design.GOLD,true))
	var note: Label = ui._label(loc(ui,"Earned from actual results, not tasks. Old saves may have unknown dates. Major requires an actual Major event.","Только реальные результаты. У старых сохранений дата может быть неизвестна. Major требует настоящего турнира Major."),12,Design.MUTED,false)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)
	var grid := GridContainer.new()
	grid.columns = 2 if Design.width(ui)>=760.0 else 1
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",6)
	parent.add_child(grid)
	for key in Memories.MILESTONES:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation",1)
		grid.add_child(box)
		var entry := Memories.dictionary(entries.get(key))
		var title: Label = ui._label(("◆ " if not entry.is_empty() else "◇ ")+str(labels[key]),13,Design.GOLD if not entry.is_empty() else Design.MUTED,true)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(title)
		var detail := loc(ui,"Not unlocked","Не открыто")
		if not entry.is_empty():
			var day := int(entry.get("day",0))
			detail = loc(ui,"Day %d","День %d")%day if day>0 else loc(ui,"Date unknown","Дата неизвестна")
			if not str(entry.get("detail","")).is_empty(): detail += " · "+str(entry["detail"])
		var description: Label = ui._label(detail,12,Design.WHITE if not entry.is_empty() else Design.MUTED,false)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(description)
	parent.add_child(HSeparator.new())
	var best: Dictionary = m["best"]
	parent.add_child(ui._label(loc(ui,"CAREER RECORD · BEST MATCH","РЕКОРД КАРЬЕРЫ · ЛУЧШИЙ МАТЧ"),15,Design.GOLD,true))
	if best.is_empty():
		parent.add_child(ui._label(loc(ui,"No completed matches recorded.","Пока нет завершённых матчей."),13,Design.MUTED,false))
		return
	var detail := "%.2f rating · %s"%[float(best.get("rating",0.0)),str(best.get("source",""))]
	if not str(best.get("map","")).is_empty(): detail += " · "+str(best["map"])
	if not str(best.get("score","")).is_empty(): detail += " · "+str(best["score"])
	if int(best.get("kills",-1))>=0: detail += " · %d/%d K/D"%[int(best["kills"]),int(best.get("deaths",0))]
	var day := int(best.get("day",0))
	detail += " · "+(loc(ui,"Day %d","День %d")%day if day>0 else loc(ui,"Date unknown","Дата неизвестна"))
	var record: Label = ui._label(detail,14,Design.WHITE,true)
	record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(record)
