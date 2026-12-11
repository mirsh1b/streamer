extends RefCounted
const Encounters=preload("res://scripts/identity_encounters.gd")
const BoostEvidence=preload("res://scripts/identity_boost_evidence.gd")
const Memory=preload("res://scripts/identity_encounter_memory.gd")
const DisclosureHistory=preload("res://scripts/identity_disclosure_history.gd")
const INK:=Color("#ededed")
const MUTED:=Color("#adadad")
const ACCENT:=Color("#ff8c56")
const COUNTER:=Color("#9cb9d3")

static func _text(ui, parent: Control, message: String, size: int, tint: Color, strong: bool=false) -> Label:
	var label: Label=ui._label(message,size,tint,strong)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

static func _metric(ui,parent: Control,title: String,value: String,tint: Color) -> void:
	var tile:=PanelContainer.new()
	tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("#242424")
	skin.border_color=tint.darkened(0.35)
	skin.set_border_width_all(1)
	skin.border_width_left=3
	skin.set_corner_radius_all(6)
	skin.set_content_margin_all(9)
	tile.add_theme_stylebox_override("panel",skin)
	parent.add_child(tile)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",3)
	tile.add_child(body)
	_text(ui,body,title,11,MUTED,true)
	_text(ui,body,value,24,tint,true)

# A historical encounter is not a verified ownership link. Only account
# nicknames recorded in the observer's own matches are shown in the selector.
static func build(ui,parent: Control,profile: Dictionary,id: String) -> void:
	var ru: bool=ui.ui_language=="ru"
	var card: VBoxContainer=ui._card(parent,"УЗНАВАНИЕ ИГРОКОВ" if ru else "PLAYER RECOGNITION","ЛИЧНЫЕ НАБЛЮДЕНИЯ" if ru else "PERSONAL OBSERVATIONS",0)
	card.name="FaceitRecognitionPanel"
	_text(ui,card,"Сравнение по личным встречам на разных аккаунтах. Совпадения не доказывают общую личность." if ru else "Compare personal encounters across accounts. Similarities do not establish a shared identity.",12,MUTED)
	if profile.is_empty() or id.is_empty() or id=="you": return
	var raw_uid: Variant=profile.get("account_uid",id) if id.begins_with("npc_alt_") else profile.get("faceit_account_uid","faceit_primary_"+id)
	if not raw_uid is String or raw_uid.is_empty(): return
	var target: String=raw_uid
	var raw_history: Variant=ui.career.get("faceit_history",[])
	var day: int=int(ui.career.get("day",1))
	_account_changes(ui,card,target,day,ru,BoostEvidence.history(ui.career))
	var known:=DisclosureHistory.comparison(ui.career,"you",target)
	_show_disclosures(ui,card,known,ru)
	var views:=Memory.recent_views(ui.career,"you",raw_history if raw_history is Array else [],day)
	var history: Array=[]
	for view in views: history.append({"profile_match_id":view["event"]})
	var candidates: Dictionary={}
	var target_count:=0
	var last_day:=0
	for view in views:
		var accounts: Dictionary=view["accounts"]
		if accounts.has(target):
			target_count+=1
			last_day=maxi(last_day,int(view["day"]))
		for uid in accounts:
			if uid==target: continue
			var old: Dictionary=candidates.get(uid,{})
			if old.is_empty() or int(view["day"])>int(old["day"]) or (int(view["day"])==int(old["day"]) and int(view["event"])>int(old["event"])):
				candidates[uid]={"uid":uid,"name":accounts[uid]["name"],"day":view["day"],"event":view["event"]}
	_text(ui,card,("Личных матчей в памяти: %d" if ru else "Personal matches remembered: %d")%views.size(),11,MUTED)
	if target_count>0:
		_text(ui,card,("Встречались: %d · Последняя встреча: день %d" if ru else "Encounters: %d · Last seen: day %d")%[target_count,last_day],13,INK,true)
	if (target_count==0 and known["first_days"].is_empty()) or candidates.is_empty():
		_text(ui,card,"Недостаточно сохранённых личных встреч для сравнения." if ru else "Not enough recorded personal encounters to compare.",14,ACCENT,true)
		return
	var options: Array=candidates.values()
	options.sort_custom(func(a,b): return str(a["name"]).naturalnocasecmp_to(str(b["name"]))<0 if a["name"]!=b["name"] else str(a["uid"])<str(b["uid"]))
	var picker:=OptionButton.new()
	picker.name="FaceitRecognitionCandidate"
	picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	picker.clip_text=true
	picker.custom_minimum_size.y=34
	picker.add_item("Выбрать знакомый аккаунт" if ru else "Choose an encountered account")
	for row in options:
		picker.add_item("%s · %s %d · #%s"%[row["name"],"день" if ru else "day",int(row["day"]),row["event"]])
	picker.select(0)
	card.add_child(picker)
	var result:=VBoxContainer.new()
	result.name="FaceitRecognitionEvidence"
	result.add_theme_constant_override("separation",7)
	card.add_child(result)
	picker.item_selected.connect(func(index: int):
		for child in result.get_children():
			result.remove_child(child)
			child.queue_free()
		if index<1 or index>options.size(): return
		var candidate: Dictionary=options[index-1]
		var evidence:=Encounters.compare(ui.career,"you",history,target,str(candidate["uid"]),day)
		var states: Dictionary={"UNKNOWN":["Недостаточно сведений","Not enough evidence"],"POSSIBLE":["Слабое совпадение","Weak similarity"],"MIXED":["Противоречивые сведения","Mixed evidence"],"COUNTER_EVIDENCE":["Одновременная игра","Simultaneous play"]}
		var state: Array=states.get(evidence["state"],states["UNKNOWN"])
		_text(ui,result,str(state[0 if ru else 1]),17,INK,true)
		var pair_history:=DisclosureHistory.comparison(ui.career,"you",target,str(candidate["uid"]))
		_show_disclosures(ui,result,pair_history,ru,true)
		var metrics:=HFlowContainer.new()
		metrics.add_theme_constant_override("h_separation",6)
		metrics.add_theme_constant_override("v_separation",6)
		result.add_child(metrics)
		_metric(ui,metrics,"КАРТА + РОЛЬ" if ru else "MAP + ROLE",str(evidence["support"]),ACCENT)
		_metric(ui,metrics,"В ОДНОМ МАТЧЕ" if ru else "SAME MATCH",str(evidence["counter"]),COUNTER)
		for row in evidence["events"]:
			var label: String=("Совпадение карты и роли" if ru else "Matching map and role") if row["direction"]=="SUPPORT" else ("Оба аккаунта были в одном матче" if ru else "Both accounts played in the same match")
			_text(ui,result,"%s %d · %s"%["День" if ru else "Day",int(row["day"]),label],12,MUTED)
		_text(ui,result,"Одновременная игра относится к операторам в том матче, а не к владельцам аккаунтов." if ru else "Simultaneous play concerns operators in that match, not account ownership.",11,MUTED)
	)


# Historical disclosure is deliberately separate from suspicion metrics.
# No person name, owner lookup, current verification or navigation is added.
static func _show_disclosures(ui,parent: Control,known: Dictionary,ru: bool,pair: bool=false) -> void:
	var days: Array=known["first_days"]
	var shared: Array=known["shared"]
	if (pair and shared.is_empty()) or (not pair and days.is_empty()): return
	var pane:=VBoxContainer.new()
	pane.name="HistoricalDisclosure"
	pane.add_theme_constant_override("separation",4)
	parent.add_child(pane)
	_text(ui,pane,"ПРОЧИТАННОЕ РАСКРЫТИЕ LINK" if ru else "ACKNOWLEDGED LINK DISCLOSURE",11,COUNTER,true)
	if pair:
		_text(ui,pane,"Один человек ранее лично раскрыл тебе оба аккаунта." if ru else "A person previously shared both accounts directly with you.",14,INK,true)
		for row in shared:
			_text(ui,pane,("Первый аккаунт: день %d · Второй: день %d" if ru else "First account: day %d · Second: day %d")%[row["first_day"],row["second_day"]],12,MUTED)
	else:
		_text(ui,pane,("Лично прочитанные раскрытия: %d · Первое: день %d" if ru else "Acknowledged disclosures: %d · First: day %d")%[days.size(),days[0]],13,INK,true)
	_text(ui,pane,"Это исторические сведения, не доказательство текущего владельца. Они не открывают доступ к закрытому профилю." if ru else "Historical knowledge, not proof of the current owner. It does not unlock a private profile.",11,MUTED)

static func _account_changes(ui,parent: Control,uid: String,day: int,ru: bool,history_rows: Array) -> void:
	var dossier:=BoostEvidence.dossier(ui.career,"you",uid,history_rows,day)
	var report: Dictionary=dossier["summary"]
	var pane:=VBoxContainer.new()
	pane.name="AccountChangeEvidence"
	pane.add_theme_constant_override("separation",5)
	parent.add_child(pane)
	var states: Dictionary={"UNKNOWN":["Недостаточно данных","Insufficient evidence"],"POSSIBLE":["Есть сомнения","Some doubts"],"SUSPICIOUS":["Повторяющиеся несоответствия","Repeated inconsistencies"],"COUNTER_EVIDENCE":["Обычное поведение наблюдалось","Normal behavior observed"],"HEARSAY":["Непроверенный слух","Unverified hearsay"]}
	var status: Array=states.get(report["state"],states["UNKNOWN"])
	_text(ui,pane,"ПОВЕДЕНИЕ АККАУНТА" if ru else "ACCOUNT BEHAVIOR",11,MUTED,true)
	_text(ui,pane,str(status[0 if ru else 1]),16,ACCENT if report["state"] in ["POSSIBLE","SUSPICIOUS","HEARSAY"] else COUNTER,true)
	_text(ui,pane,("Личных признаков: %d · Против: %d · Слухов: %d" if ru else "Personal clues: %d · Counter: %d · Hearsay: %d")%[int(report["support"]),int(report["counter"]),int(report["rumors"])],12,MUTED)
	if int(report.get("ambiguous",0))>0:
		_text(ui,pane,("Спорные записи: %d · не учитываются в выводе" if ru else "Disputed entries: %d · excluded from assessment")%int(report["ambiguous"]),12,MUTED)
	var labels: Array[String]=[]
	for channel in report["channels"]:
		match str(channel):
			"STYLE": labels.append("стиль игры" if ru else "play style")
			"PERFORMANCE": labels.append("результативность" if ru else "performance")
			"COMMUNICATION": labels.append("общение" if ru else "communication")
	if not labels.is_empty(): _text(ui,pane,", ".join(labels),12,INK)
	_text(ui,pane,"Это не доказательство буста или смены владельца. Форма, роль и случайность тоже меняются." if ru else "This is not proof of boosting or ownership change. Form, roles and chance also vary.",11,MUTED)
	var timeline: Array=dossier["timeline"]
	if timeline.is_empty(): return
	var toggle:=Button.new()
	toggle.name="AccountEvidenceHistoryToggle"
	toggle.text=("История наблюдений · %d" if ru else "Observation history · %d")%timeline.size()
	toggle.alignment=HORIZONTAL_ALIGNMENT_LEFT
	toggle.toggle_mode=true
	toggle.custom_minimum_size.y=34
	pane.add_child(toggle)
	var history:=VBoxContainer.new()
	history.name="AccountEvidenceHistory"
	history.add_theme_constant_override("separation",4)
	history.hide()
	pane.add_child(history)
	# Lazy details; opening/closing never records more evidence.
	toggle.toggled.connect(func(open: bool):
		history.visible=open
		if not open or history.get_child_count()>0: return
		var scroll:=ScrollContainer.new()
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y=minf(260.0,maxf(48.0,36.0*timeline.size()))
		history.add_child(scroll)
		var rows:=VBoxContainer.new()
		rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		rows.add_theme_constant_override("separation",5)
		scroll.add_child(rows)
		var channel_names: Dictionary={"STYLE":["Стиль игры","Play style"],"PERFORMANCE":["Результативность","Performance"],"COMMUNICATION":["Манера общения","Communication style"],"RUMOR":["Личный разговор","Private conversation"]}
		var kind_names: Dictionary={"SUPPORT":["Отклонение","Change observed"],"COUNTER":["Привычное поведение","Usual behavior"],"HEARSAY":["Непроверенный слух","Unverified hearsay"],"DISPUTED":["Противоречивые записи","Conflicting records"]}
		for row in timeline:
			var kind:=str(row["kind"])
			var channel: Array=channel_names.get(row["channel"],["Наблюдение","Observation"])
			var label: Array=kind_names.get(kind,["Неизвестно","Unknown"])
			var tint:=MUTED if kind=="DISPUTED" else (ACCENT if kind=="SUPPORT" or kind=="HEARSAY" else COUNTER)
			_text(ui,rows,"%s %d · %s — %s"%["День" if ru else "Day",int(row["day"]),str(channel[0 if ru else 1]),str(label[0 if ru else 1])],12,tint)
		_text(ui,rows,"История охватывает последние 90 игровых дней. Слухи не учитываются как доказательства." if ru else "History covers the last 90 in-game days. Hearsay never counts as direct evidence.",11,MUTED)
	)
