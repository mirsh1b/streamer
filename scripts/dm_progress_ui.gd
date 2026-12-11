extends RefCounted
const Progress = preload("res://scripts/dm_progress.gd")
const Chart = preload("res://scripts/dm_progress_chart.gd")
const Duels = preload("res://scripts/dm_duel_stats.gd")
const Form = preload("res://scripts/player_form.gd")
const Dates = preload("res://scripts/career_dates.gd")
const ACCENT := Color("#b39aff")
const MUTED := Color("#a0abc1")

static func localize(_ui,ru: String,_en: String) -> String:
	return ru

static func text(parent: Control,value: String,size: int,color: Color=Color.WHITE,wrap: bool=false) -> Label:
	var l := Label.new()
	l.text=value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func card(parent: Control,title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#171c27")
	style.border_color=Color("#30384a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]: style.set_content_margin(side,10)
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",6)
	panel.add_child(box)
	if not title.is_empty(): text(box,title,17)
	return box

static func picker(parent: Control,key: String,items: Array,selected: int) -> OptionButton:
	var p := OptionButton.new()
	p.name=key
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for item in items: p.add_item(str(item[0]),int(item[1]))
	p.select(maxi(0,p.get_item_index(selected)))
	parent.add_child(p)
	return p

static func duration(ui,parent: Control,connected: bool) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	text(line,"Лимит",12,MUTED)
	var items := []
	for target in Progress.DURATIONS: items.append(["Без лимита" if target==0 else "%d мин"%target,target])
	var p := picker(line,"DMDuration",items,int(ui.get_meta("dm_target_minutes",0)))
	p.disabled=ui.activity_busy or connected or ui.dm_waiting
	p.tooltip_text="Только время на сервере. Энергия, усталость и другие ограничения действуют."
	p.item_selected.connect(func(i: int):
		if not ui.activity_busy: ui.set_meta("dm_target_minutes",p.get_item_id(i)))

static func cohort(ui,e: Dictionary) -> String:
	var n := int(e["matches"])
	if n==0: return "Нет завершённых матчей"
	var openings := int(e["opening_win"])+int(e["opening_loss"])
	var opening := "%.1f%%"%(100.0*float(e["opening_win"])/openings) if openings>0 else "—"
	return "Матчей %d · Победы %.1f%% · Рейтинг %.2f\nK/D %s · Первые дуэли %s\nУсталость %.1f · Бонус +%.2f"%[n,100.0*float(e["wins"])/n,float(e["rating"])/n,Duels.kd([e["k"],e["d"]]),opening,float(e["fatigue"])/n,float(e["bonus"])/n]

static func build(ui,root: Control,s: Dictionary) -> void:
	var box := card(root,"")
	box.name="DMProgressCard"
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation",8)
	box.add_child(filters)
	var title := VBoxContainer.new()
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation",1)
	filters.add_child(title)
	text(title,"DEATHMATCH / PERFORMANCE",12,ACCENT)
	text(title,"Динамика тренировок",22)
	var items := []
	for days in [7,30,90]: items.append(["%d дней"%days,days])
	var periods := picker(filters,"DMProgressPeriod",items,int(ui.get_meta("dm_progress_period",30)))
	var metrics := picker(filters,"DMProgressMetric",[["Минуты DM",0],["K/min",1],["HS%",2],["Прирост навыков",3]],int(ui.get_meta("dm_progress_metric",0)))
	for filter in [periods,metrics]:
		filter.size_flags_horizontal=Control.SIZE_FILL
		filter.custom_minimum_size.x=140
		filter.clip_text=true
	var kpis := HBoxContainer.new()
	box.add_child(kpis)
	var values: Array[Label]=[]
	for metric_title in ["Тренировки","Время","K/D","HS%","K/min"]:
		var item := card(kpis,"")
		text(item,metric_title,12,MUTED)
		values.append(text(item,"—",24,ACCENT))
	var chart := Chart.new()
	chart.name="DMProgressChart"
	chart.studio_mode=true
	box.add_child(chart)
	var coverage := text(box,"",12,MUTED,true)
	coverage.name="DMProgressCoverage"
	var faceit := card(root,"DM → FACEIT · эффективность разминки")
	faceit.name="DMFaceitEffect"
	var readiness := text(faceit,"",13,Color("#74e3cf"),true)
	var cohorts := HBoxContainer.new()
	faceit.add_child(cohorts)
	var warm := card(cohorts,"С бонусом DM")
	var cold := card(cohorts,"Без бонуса DM")
	var warm_value := text(warm,"",13,Color.WHITE,true)
	warm_value.name="DMFaceitWarm"
	var cold_value := text(cold,"",13,Color.WHITE,true)
	cold_value.name="DMFaceitNone"
	var evidence := text(faceit,"",12,MUTED,true)
	evidence.name="DMFaceitEvidence"
	var render := func():
		var length := periods.get_selected_id()
		var kind := metrics.get_selected_id()
		ui.set_meta("dm_progress_period",length)
		ui.set_meta("dm_progress_metric",kind)
		var day := int(ui.career.get("day",1))
		var data := Progress.period(s,day,length)
		var total: Dictionary=data["total"]
		var kills := int(total["k"])
		var mins := int(total["minutes"])
		var texts := [str(total["sessions"]),"%d мин"%mins,Duels.kd([kills,total["d"]]),"%.1f%%"%(100.0*float(total["hs"])/kills) if kills>0 else "—","%.2f"%(float(kills)/mins) if mins>0 else "—"]
		for i in range(values.size()): values[i].text=texts[i]
		var points: Array=data["points"]
		for point in points:
			var date := Dates.date(int(point["day"]))
			point["label"]="%02d.%02d"%[int(date["day"]),int(date["month"])]
		chart.configure(points,kind,["","","%",""][kind])
		chart.empty_message="Пока нет данных за этот период"
		coverage.text="%s — %s · По дню начала сессии · Наведите на график для деталей"%[str(points.front().get("label","—")),str(points.back().get("label","—"))] if not points.is_empty() else "—"
		if bool(data["partial"]): coverage.text+="\n"+"Старый сейв: полная история доступна с дня %d; ранние данные могут быть неполными."%data["since"]
		var comparison := Progress.faceit_period(s,day,length)
		warm_value.text=cohort(ui,comparison["warm"])
		cold_value.text=cohort(ui,comparison["none"])
		readiness.text="Сейчас: бонус к дуэли +%.2f. Короткая разминка 9–30 мин, усталость ниже 35."%Form.dm_warmup_bonus(ui.career)
		evidence.text="Все аккаунты FACEIT · завершённые матчи. Без бонуса не означает без тренировки. Роль, ELO, усталость и соперники влияют на результат; сравнение не доказывает причину."
		if mini(int(comparison["warm"]["matches"]),int(comparison["none"]["matches"]))<10:
			evidence.text+="\n"+"Мало данных: нужно минимум 10 матчей в каждой группе для сравнения."
	periods.item_selected.connect(func(_i: int): render.call())
	metrics.item_selected.connect(func(_i: int): render.call())
	render.call()
