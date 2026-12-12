extends RefCounted

const Planner = preload("res://scripts/career_planner.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const BLUE := Color("#89c5ff")
const TRAIN := Color("#70d7e5")
const FACEIT := Color("#ffad76")
const DM := Color("#baaeff")
const AIM := Color("#65d9ad")
const GOLD := Color("#f0c77c")

# Activity cards share neutral chrome and use color only to identify their type.
static func _block(ui,parent: Control,title: String,subtitle: String,tint: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := StyleBoxFlat.new()
	skin.bg_color=Color("#101e30")
	skin.border_color=Color("#304960").lerp(tint,0.28)
	skin.set_border_width_all(1)
	skin.border_width_top=2
	skin.set_corner_radius_all(10)
	skin.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",7)
	panel.add_child(body)
	var heading: Label=ui._label(title,17,tint,true)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(heading)
	if not subtitle.is_empty():
		var sub: Label=ui._label(subtitle,12,ui.MUTED,false)
		sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		body.add_child(sub)
	return body

static func _field(ui,parent: Control,caption: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",4)
	parent.add_child(column)
	var label: Label=ui._label(caption,12,ui.MUTED,true)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	column.add_child(label)
	return column

static func _size_input(control: Control) -> void:
	control.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	control.custom_minimum_size.y=36
	if control is SpinBox:
		var spin := control as SpinBox
		spin.get_line_edit().add_theme_font_size_override("font_size",16)
	elif control is OptionButton:
		var picker := control as OptionButton
		picker.fit_to_longest_item=false
		picker.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

static func _size_action(button: Button) -> void:
	button.custom_minimum_size.y=38
	button.size_flags_horizontal=Control.SIZE_EXPAND_FILL

static func _workload_hint(ui,plan: Dictionary) -> String:
	var minutes: int=plan["training"].size()*Calendar.TRAIN_MINUTES+int(plan["matches"])*Calendar.MATCH_RESERVE+int(plan.get("dm_minutes",0))+int(plan.get("aim_duels",0))*Calendar.AIM_MINUTES
	var energy: int=plan["training"].size()*Calendar.TRAIN_ENERGY+int(plan["matches"])*Calendar.MATCH_ENERGY+ceili(float(plan.get("dm_minutes",0))/Planner.DM.STEP)+int(plan.get("aim_duels",0))*Calendar.AIM_ENERGY
	var ru: bool=ui.ui_language=="ru"
	if minutes>1440 or energy>100:
		return "Высокая нагрузка: часть занятий может не поместиться в день. Отдых и обязательные матчи имеют приоритет." if ru else "Heavy workload: some activities may not fit in the day. Rest and fixtures take priority."
	if minutes==0:
		return "Свободный день · личные занятия не запланированы." if ru else "Free day · no personal activities scheduled."
	return "Оценка без отдыха, ожидания и обязательных матчей." if ru else "Estimate excludes recovery, waiting and official fixtures."

static func _option(parent: Control, items: Array, selected: String, ui) -> OptionButton:
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in items:
		picker.add_item(("Автоматически" if ui.ui_language=="ru" else "Automatic") if str(item)=="AUTO TRAINING" else ui._t(str(item)))
	picker.select(maxi(0,items.find(selected)))
	_size_input(picker)
	parent.add_child(picker)
	return picker

static func _read_plan(picks: Array, matches: SpinBox, map_picker: OptionButton,extra: Array) -> Dictionary:
	var training: Array = []
	for picker in picks:
		if picker.selected > 0:
			training.append("AUTO" if picker.selected==Planner.FOCUSES.size()+1 else Planner.FOCUSES[picker.selected-1])
	var maps: Array = ["AUTO"]+Attributes.MAPS
	return Planner.clean_plan({"training":training,"matches":int(matches.value),"map":maps[clampi(map_picker.selected,0,maps.size()-1)],"dm_minutes":int(extra[0].value),"dm_weapon":Planner.DM.WEAPONS[extra[1].selected],"aim_duels":int(extra[2].value),"aim_mode":Planner.Aim.MODES[extra[3].selected]})

static func _apply(ui, day: int, picks: Array, matches: SpinBox, map_picker: OptionButton,extra: Array, weekly: bool) -> void:
	if not ui.activity_busy and not ui.match_busy and not ui.planner_running:
		ui._save_planner_plan(day,_read_plan(picks,matches,map_picker,extra),weekly)

# A workload preview is descriptive only: rest, sleep and fixtures can
# change the actual simulated duration. Never imply a guaranteed schedule.
static func workload(ui,plan: Dictionary) -> String:
	var sessions: int = plan["training"].size()
	var minutes: int = sessions*Calendar.TRAIN_MINUTES+int(plan["matches"])*Calendar.MATCH_RESERVE
	minutes += int(plan.get("dm_minutes",0))+int(plan.get("aim_duels",0))*Calendar.AIM_MINUTES
	var energy: int = sessions*Calendar.TRAIN_ENERGY+int(plan["matches"])*Calendar.MATCH_ENERGY+ceili(float(plan.get("dm_minutes",0))/Planner.DM.STEP)+int(plan.get("aim_duels",0))*Calendar.AIM_ENERGY
	if ui.ui_language=="ru":
		return "Нагрузка: ~%d ч %02d мин · %d энергии (без отдыха)"%[floori(float(minutes)/60.0),minutes%60,energy]
	return "Workload: ~%dh %02dm · %d energy (before rest)"%[floori(float(minutes)/60.0),minutes%60,energy]

# Planned activity durations, not fixed start times. No simulation or state writes.
static func preview_strip(ui, parent: Control) -> HBoxContainer:
	var track := HBoxContainer.new()
	track.name="PlannerActivityPreview"
	track.add_theme_constant_override("separation",6)
	parent.add_child(track)
	var captions := ["Тренировки","DM","1 на 1","FACEIT"] if ui.ui_language=="ru" else ["Training","DM","1v1","FACEIT"]
	var colors := [TRAIN,DM,AIM,FACEIT]
	for i in range(4):
		var tile := PanelContainer.new()
		tile.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var skin := StyleBoxFlat.new()
		skin.bg_color=Color("#111e2a")
		skin.border_color=colors[i].darkened(0.55)
		skin.set_border_width_all(1)
		skin.border_width_top=2
		skin.set_corner_radius_all(6)
		skin.content_margin_left=4
		skin.content_margin_right=4
		skin.content_margin_top=3
		skin.content_margin_bottom=3
		tile.add_theme_stylebox_override("panel",skin)
		track.add_child(tile)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation",2)
		tile.add_child(col)
		var title: Label=ui._label(captions[i],11,colors[i],true)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		col.add_child(title)
		var value: Label=ui._label("—",19,ui.TEXT,true)
		value.name="PlannerPreviewMinutes%d"%i
		value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(value)
	return track

static func update_preview(ui, track: Control, plan: Dictionary) -> void:
	var minutes := [plan["training"].size()*Calendar.TRAIN_MINUTES,int(plan.get("dm_minutes",0)),int(plan.get("aim_duels",0))*Calendar.AIM_MINUTES,int(plan["matches"])*Calendar.MATCH_RESERVE]
	for i in range(minutes.size()):
		var value := track.find_child("PlannerPreviewMinutes%d"%i,true,false) as Label
		value.text="%d %s"%[int(minutes[i]),"мин" if ui.ui_language=="ru" else "min"]

static func build(ui, parent: Control, width: float = 900.0) -> void:
	var c: Dictionary = ui.career
	var busy: bool = ui.activity_busy or ui.match_busy or ui.planner_running
	var day: int = clampi(int(ui.planner_day),int(c["day"]),Calendar.Dates.month_bounds(int(c["day"])).y)
	var p := Planner.clean_plan(ui.planner_drafts.get(str(day),Planner.plan(c,day)))
	var ru: bool=ui.ui_language=="ru"
	var card: VBoxContainer = ui._card(parent,"План дня" if ru else "Day plan","",0)
	card.name = "CareerPlanner"
	card.add_theme_constant_override("separation",10)
	var date_header := _block(ui,card,"01  /  Дата и расписание" if ru else "01  /  Date and schedule","",BLUE)
	var date_row := HFlowContainer.new()
	date_row.add_theme_constant_override("h_separation",8)
	date_row.add_theme_constant_override("v_separation",6)
	date_header.add_child(date_row)
	date_row.add_child(ui._label(Calendar.display_date(day,ui.ui_language),26,BLUE,true))
	var previous: Button = ui._button("PREVIOUS",Callable(ui,"_select_planner_day").bind(maxi(int(c["day"]),day-1)),false)
	previous.name = "PlannerPreviousDay"
	previous.disabled = busy or day<=int(c["day"])
	UI.set_button_hint(previous,ui._t("Finish the current activity first.") if busy else ui._t("Current day cannot be moved back."))
	date_row.add_child(previous)
	var next: Button = ui._button("NEXT",Callable(ui,"_select_planner_day").bind(day+1),false)
	next.name = "PlannerNextDay"
	next.disabled = busy or day>=Calendar.Dates.month_bounds(int(c["day"])).y
	UI.set_button_hint(next,ui._t("Finish the current activity first.") if busy else ui._t("No more days in this month."))
	date_row.add_child(next)
	var today: Button = ui._button("TODAY",Callable(ui,"_select_planner_day").bind(int(c["day"])),false)
	today.name = "PlannerToday"
	today.disabled = busy
	UI.set_button_hint(today,ui._t("Finish the current activity first."))
	date_row.add_child(today)
	for button in [previous,next,today]:
		button.custom_minimum_size.y=36
	var month_button: Button=ui._button("Месяц" if ru else "Month",Callable(ui,"_select_page_section").bind("WEEK"),false)
	month_button.custom_minimum_size.y=36
	month_button.disabled=busy
	date_row.add_child(month_button)
	var saved_source: String
	if Planner.state(c)["dates"].has(str(day)):
		saved_source="Сохранённый план этой даты" if ru else "Saved plan for this date"
	else:
		saved_source="Недельный шаблон · "+Calendar.weekday_text(day,ui.ui_language) if ru else "Weekly template · "+Calendar.weekday_text(day,ui.ui_language)
	var source_label: Label=ui._label(("Черновик · не сохранён" if ru else "Draft · unsaved") if ui.planner_drafts.has(str(day)) else saved_source,13,BLUE,true)
	source_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	date_header.add_child(source_label)
	var training_block := _block(ui,card,"02  /  Тренировки" if ru else "02  /  Training","Выбери направления развития. Пустые слоты не выполняются." if ru else "Choose skill focuses. Empty slots are skipped.",TRAIN)
	var inputs := GridContainer.new()
	inputs.columns=3 if width>=680.0 else 1
	inputs.add_theme_constant_override("h_separation",8)
	inputs.add_theme_constant_override("v_separation",6)
	training_block.add_child(inputs)
	var picks: Array = []
	for index in range(Calendar.MAX_TRAINING):
		var column := _field(ui,inputs,("Сессия %d" if ru else "Session %d")%(index+1))
		var choice := _option(column,["NONE"]+Planner.FOCUSES+["AUTO TRAINING"],("AUTO TRAINING" if str(p["training"][index])=="AUTO" else str(p["training"][index])) if index<p["training"].size() else "NONE",ui)
		choice.name = "PlannerTraining"+str(index)
		choice.disabled = busy
		picks.append(choice)
	var activities := GridContainer.new()
	activities.columns=3 if width>=740.0 else (2 if width>=470.0 else 1)
	activities.add_theme_constant_override("h_separation",8)
	activities.add_theme_constant_override("v_separation",8)
	card.add_child(activities)
	var faceit_block := _block(ui,activities,"03  /  FACEIT","",FACEIT)
	var match_column := _field(ui,faceit_block,"Матчи" if ru else "Matches")
	var count := SpinBox.new()
	count.name = "PlannerMatchCount"
	count.min_value=0
	count.max_value=Planner.MAX_PLANNED_MATCHES
	count.step=1
	count.value=int(p["matches"])
	count.editable=not busy
	match_column.add_child(count)
	_size_input(count)
	var map_column := _field(ui,faceit_block,"Карта" if ru else "Map")
	var map_picker := _option(map_column,["AUTO"]+Attributes.MAPS,str(p["map"]),ui)
	map_picker.name = "PlannerMap"
	map_picker.disabled = busy
	var dm_block := _block(ui,activities,"04  /  DM","",DM)
	var dm_column := _field(ui,dm_block,"Минуты" if ru else "Minutes")
	var dm_count := SpinBox.new()
	dm_count.name = "PlannerDMMinutes"
	dm_count.max_value = Planner.MAX_DM_MINUTES
	dm_count.step = Planner.DM.STEP
	dm_count.value = int(p["dm_minutes"])
	dm_count.editable = not busy
	dm_column.add_child(dm_count)
	_size_input(dm_count)
	var weapon_field := _field(ui,dm_block,"Оружие" if ru else "Weapon")
	var dm_weapon := _option(weapon_field,Planner.DM.WEAPONS,str(p["dm_weapon"]),ui)
	dm_weapon.disabled = busy
	var aim_block := _block(ui,activities,"05  /  AIM 1v1","",AIM)
	var aim_column := _field(ui,aim_block,"Дуэли" if ru else "Duels")
	var aim_count := SpinBox.new()
	aim_count.name = "PlannerAimDuels"
	aim_count.max_value = Calendar.MAX_AIM
	aim_count.step = 1
	aim_count.value = int(p["aim_duels"])
	aim_count.editable = not busy
	aim_column.add_child(aim_count)
	_size_input(aim_count)
	var mode_field := _field(ui,aim_block,"Режим" if ru else "Mode")
	var aim_mode := _option(mode_field,Planner.Aim.MODES,str(p["aim_mode"]),ui)
	aim_mode.disabled = busy
	var extra := [dm_count,dm_weapon,aim_count,aim_mode]
	var totals := _block(ui,card,"Итог дня" if ru else "Day workload","",BLUE)
	var estimate: Label=ui._label(workload(ui,p),20,ui.TEXT,true)
	estimate.name="PlannerWorkload"
	estimate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	totals.add_child(estimate)
	var preview := preview_strip(ui,totals)
	update_preview(ui,preview,p)
	var workload_note: Label=ui._label(_workload_hint(ui,p),13,GOLD,false)
	workload_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	totals.add_child(workload_note)
	var draft_notice: Label = ui._label("Несохранённые изменения расписания. Сохрани перед симуляцией." if ui.ui_language=="ru" else "Unsaved schedule changes. Save before simulating.",12,ui.MUTED,true)
	draft_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	draft_notice.visible = ui.planner_drafts.has(str(day))
	card.add_child(draft_notice)
	var remember := func(_value):
		ui._remember_planner_draft(day,_read_plan(picks,count,map_picker,extra))
		draft_notice.visible = ui.planner_drafts.has(str(day))
		var plan := _read_plan(picks,count,map_picker,extra)
		estimate.text=workload(ui,plan)
		workload_note.text=_workload_hint(ui,plan)
		source_label.text=("Черновик · не сохранён" if ru else "Draft · unsaved") if draft_notice.visible else saved_source
		update_preview(ui,preview,plan)
	for choice in picks:
		choice.item_selected.connect(remember)
	count.value_changed.connect(remember)
	map_picker.item_selected.connect(remember)
	dm_count.value_changed.connect(remember)
	dm_weapon.item_selected.connect(remember)
	aim_count.value_changed.connect(remember)
	aim_mode.item_selected.connect(remember)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation",7)
	card.add_child(actions)
	var save_day: Button = ui._button("Сохранить только эту дату" if ru else "Save this date only",func(): _apply(ui,day,picks,count,map_picker,extra,false),true)
	_size_action(save_day)
	save_day.name = "PlannerSaveDate"
	save_day.disabled = busy
	UI.set_button_hint(save_day,ui._t("Finish the current activity first."))
	actions.add_child(save_day)
	var repeat_block := _block(ui,card,"Недельный шаблон" if ru else "Weekly template","Применяется к этому дню недели. Отдельно сохранённые даты сохраняют собственный план." if ru else "Applies to this weekday. Other saved dates retain their own plans.",BLUE)
	var repeat_actions := VBoxContainer.new()
	repeat_actions.add_theme_constant_override("separation",6)
	repeat_block.add_child(repeat_actions)
	var save_week: Button = ui._button("Повторять каждый "+Calendar.weekday_text(day,ui.ui_language) if ru else "Repeat every "+Calendar.weekday_text(day,ui.ui_language),func(): _apply(ui,day,picks,count,map_picker,extra,true),false)
	_size_action(save_week)
	save_week.name = "PlannerSaveWeek"
	save_week.disabled = busy
	UI.set_button_hint(save_week,ui._t("Finish the current activity first."))
	repeat_actions.add_child(save_week)
	var reset: Button = ui._button("Вернуть шаблон для этой даты" if ru else "Restore weekly template for this date",Callable(ui,"_clear_planner_day").bind(day),false)
	_size_action(reset)
	reset.name = "PlannerResetDate"
	reset.disabled = busy
	UI.set_button_hint(reset,ui._t("Finish the current activity first."))
	repeat_actions.add_child(reset)
	card.add_child(ui._label("Тренировки → DM → 1 на 1 → FACEIT. Отдых и клубные матчи имеют приоритет." if ui.ui_language=="ru" else "Training → DM → 1v1 → FACEIT. Rest and club fixtures take priority.",12,ui.MUTED,false))

static func build_simulation(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var busy: bool = ui.activity_busy or ui.match_busy or ui.planner_running
	var ru: bool = ui.ui_language == "ru"
	var skip: VBoxContainer = ui._card(parent,"Симуляция" if ru else "Simulation","Переход по сохранённому расписанию" if ru else "Advance with the saved schedule",0)
	skip.name = "CalendarSimulation"
	skip.add_theme_constant_override("separation",10)
	var hint: Label = ui._label("Выбери срок, затем нажми «Начать симуляцию». Тренировки и матчи выполняются по сохранённому расписанию." if ru else "Choose a duration, then press Start simulation. Saved training and matches will be played.",13,ui.MUTED,false)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skip.add_child(hint)
	var line := VBoxContainer.new()
	line.add_theme_constant_override("separation",6)
	skip.add_child(line)
	line.add_child(ui._label("DAYS TO SIMULATE",13,ui.TEXT,true))
	var days := SpinBox.new()
	days.name = "CalendarSkipDays"
	days.min_value = 0
	days.max_value = Planner.MAX_DAYS
	days.step = 1
	days.value = clampi(int(ui.planner_days),0,Planner.MAX_DAYS)
	days.editable = not busy
	days.custom_minimum_size.x = 100
	_size_input(days)
	line.add_child(days)
	days.value_changed.connect(func(value: float): ui._set_planner_days(int(value)))
	var presets := GridContainer.new()
	presets.columns=3
	presets.add_theme_constant_override("h_separation",5)
	presets.add_theme_constant_override("v_separation",5)
	line.add_child(presets)
	for value in [1,7,30,90,365,1825,3650]:
		var preset: Button = ui._button("%d" % value,func(): days.value=value,false)
		preset.name = "PlannerPreset" + str(value)
		preset.disabled = busy
		UI.set_button_hint(preset,ui._t("Finish the current activity first."),("%d дн." if ru else "%d days")%value)
		_size_action(preset)
		presets.add_child(preset)
	var status: Label = ui._label("",14,ui.ACCENT,true)
	status.name = "CalendarSimulationStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skip.add_child(status)
	var metrics := PanelContainer.new()
	metrics.name = "CalendarSimulationMetrics"
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("#101c29")
	surface.border_color = Color("#294454")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(8)
	surface.content_margin_left = 16
	surface.content_margin_right = 16
	surface.content_margin_top = 14
	surface.content_margin_bottom = 14
	metrics.add_theme_stylebox_override("panel",surface)
	skip.add_child(metrics)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",10)
	metrics.add_child(stack)
	stack.add_child(ui._label("ХОД СИМУЛЯЦИИ" if ru else "SIMULATION PROGRESS",12,ui.ACCENT,true))
	var tiles := VBoxContainer.new()
	tiles.add_theme_constant_override("separation",8)
	stack.add_child(tiles)
	for spec in [["CalendarDaysValue","ИГРОВЫЕ ДНИ" if ru else "GAME DAYS"],["CalendarETAValue","ОСТАЛОСЬ (ОЦЕНКА)" if ru else "ESTIMATED REMAINING"],["CalendarPaceValue","1 ИГРОВОЙ ДЕНЬ" if ru else "1 GAME DAY"]]:
		var tile := VBoxContainer.new()
		tile.custom_minimum_size.x = 0
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tiles.add_child(tile)
		tile.add_child(ui._label(str(spec[1]),11,ui.MUTED,true))
		var value: Label = ui._label("—",28,ui.ACCENT if spec[0]=="CalendarETAValue" else ui.TEXT,true)
		value.name = str(spec[0])
		tile.add_child(value)
	var bar := ProgressBar.new()
	bar.name = "CalendarSimulationProgress"
	bar.custom_minimum_size.y = 14
	bar.max_value = 100.0
	bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#253545")
	track.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ui.ACCENT
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background",track)
	bar.add_theme_stylebox_override("fill",fill)
	stack.add_child(bar)
	var detail: Label = ui._label("",12,ui.MUTED,false)
	detail.name = "CalendarETADetail"
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(detail)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation",6)
	skip.add_child(actions)
	var start: Button = ui._button("START SIMULATION",Callable(ui,"_simulate_calendar_days"),true)
	start.name = "CalendarStartSimulation"
	_size_action(start)
	start.disabled = busy or int(ui.planner_days)<=0
	actions.add_child(start)
	var stop: Button = ui._button("STOP SIMULATION",Callable(ui,"_cancel_calendar_simulation"),false)
	stop.name = "CalendarStopSimulation"
	_size_action(stop)
	stop.disabled = not ui.planner_running
	actions.add_child(stop)
	ui._refresh_planner_controls()
	var last: Dictionary = Planner.state(c)["last_run"]
	if not last.is_empty() and not ui.planner_running:
		var summary := "%s %d / %d · %s %d · FACEIT %d · %s %d · OVR %+.1f · ELO %+d · %s %d" % [ui._t("DAYS"),int(last.get("days",0)),int(last.get("target",0)),ui._t("TRAINING"),int(last.get("training",0)),int(last.get("matches",0)),ui._t("WINS"),int(last.get("wins",0)),float(last.get("ovr",0)),int(last.get("elo",0)),ui._t("OFFICIAL MAPS"),int(last.get("official",0))]
		summary += " · DM %d min · 1v1 %d"%[int(last.get("dm_minutes",0)),int(last.get("aim_duels",0))]
		var result: Label = ui._label(summary,13,ui.TEXT,true)
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skip.add_child(result)
		if bool(last.get("stopped",false)):
			skip.add_child(ui._label("SIMULATION STOPPED",12,ui.MUTED,false))
