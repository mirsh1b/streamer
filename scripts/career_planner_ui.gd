extends RefCounted

const Planner = preload("res://scripts/career_planner.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Attributes = preload("res://scripts/player_attributes.gd")

static func _option(parent: Control, items: Array, selected: String, ui) -> OptionButton:
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item in items:
		picker.add_item(ui._t(str(item)))
	picker.select(maxi(0,items.find(selected)))
	parent.add_child(picker)
	return picker

static func _read_plan(picks: Array, matches: SpinBox, map_picker: OptionButton) -> Dictionary:
	var training: Array = []
	for picker in picks:
		if picker.selected > 0:
			training.append(Planner.FOCUSES[picker.selected-1])
	var maps: Array = ["AUTO"]+Attributes.MAPS
	return {"training":training,"matches":int(matches.value),"map":maps[clampi(map_picker.selected,0,maps.size()-1)]}

static func _apply(ui, day: int, picks: Array, matches: SpinBox, map_picker: OptionButton, weekly: bool) -> void:
	if not ui.activity_busy and not ui.match_busy:
		ui._save_planner_plan(day,_read_plan(picks,matches,map_picker),weekly)

# A workload preview is descriptive only: rest, sleep and fixtures can
# change the actual simulated duration. Never imply a guaranteed schedule.
static func workload(ui,plan: Dictionary) -> String:
	var sessions: int = plan["training"].size()
	var minutes: int = sessions*Calendar.TRAIN_MINUTES+int(plan["matches"])*Calendar.MATCH_RESERVE
	var energy: int = sessions*Calendar.TRAIN_ENERGY+int(plan["matches"])*Calendar.MATCH_ENERGY
	if ui.ui_language=="ru":
		return "Нагрузка: ~%d ч %02d мин · %d энергии (без отдыха)"%[floori(float(minutes)/60.0),minutes%60,energy]
	return "Workload: ~%dh %02dm · %d energy (before rest)"%[floori(float(minutes)/60.0),minutes%60,energy]

static func build(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var busy: bool = ui.activity_busy or ui.match_busy or ui.planner_running
	var day: int = maxi(int(c["day"]),int(ui.planner_day))
	var p := Planner.clean_plan(ui.planner_drafts.get(str(day),Planner.plan(c,day)))
	var card: VBoxContainer = ui._card(parent,"CAREER PLANNER","CHOOSE A DAY IN THE CALENDAR BELOW",0)
	card.name = "CareerPlanner"
	var date_row := HFlowContainer.new()
	card.add_child(date_row)
	date_row.add_child(ui._label(Calendar.date_text(day)+" · "+ui._t(["MON","TUE","WED","THU","FRI","SAT","SUN"][(day-1)%7]),17,ui.ACCENT,true))
	var previous: Button = ui._button("PREVIOUS",Callable(ui,"_select_planner_day").bind(maxi(int(c["day"]),day-1)),false)
	previous.name = "PlannerPreviousDay"
	previous.disabled = busy or day<=int(c["day"])
	date_row.add_child(previous)
	var next: Button = ui._button("NEXT",Callable(ui,"_select_planner_day").bind(day+1),false)
	next.name = "PlannerNextDay"
	next.disabled = busy
	date_row.add_child(next)
	var today: Button = ui._button("TODAY",Callable(ui,"_select_planner_day").bind(int(c["day"])),false)
	today.name = "PlannerToday"
	today.disabled = busy
	date_row.add_child(today)
	var inputs := HFlowContainer.new()
	card.add_child(inputs)
	var picks: Array = []
	for index in range(Calendar.MAX_TRAINING):
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 135
		inputs.add_child(column)
		column.add_child(ui._label(ui._t("TRAINING")+" %d" % (index+1),12,ui.MUTED,true))
		var choice := _option(column,["NONE"]+Planner.FOCUSES,str(p["training"][index]) if index<p["training"].size() else "NONE",ui)
		choice.name = "PlannerTraining"+str(index)
		choice.disabled = busy
		picks.append(choice)
	var match_column := VBoxContainer.new()
	inputs.add_child(match_column)
	match_column.add_child(ui._label("FACEIT · "+ui._t("MATCHES"),12,ui.MUTED,true))
	var count := SpinBox.new()
	count.name = "PlannerMatchCount"
	count.min_value=0
	count.max_value=Calendar.MAX_MATCHES
	count.step=1
	count.value=int(p["matches"])
	count.editable=not busy
	match_column.add_child(count)
	var map_column := VBoxContainer.new()
	map_column.custom_minimum_size.x = 125
	inputs.add_child(map_column)
	map_column.add_child(ui._label(ui._t("MAP"),12,ui.MUTED,true))
	var map_picker := _option(map_column,["AUTO"]+Attributes.MAPS,str(p["map"]),ui)
	map_picker.name = "PlannerMap"
	map_picker.disabled = busy
	var estimate: Label=ui._label(workload(ui,p),13,ui.TEXT,true)
	estimate.name="PlannerWorkload"
	estimate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card.add_child(estimate)
	var draft_notice: Label = ui._label("Несохранённые изменения расписания. Сохрани перед симуляцией." if ui.ui_language=="ru" else "Unsaved schedule changes. Save before simulating.",12,ui.MUTED,true)
	draft_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	draft_notice.visible = ui.planner_drafts.has(str(day))
	card.add_child(draft_notice)
	var remember := func(_value):
		ui._remember_planner_draft(day,_read_plan(picks,count,map_picker))
		draft_notice.visible = ui.planner_drafts.has(str(day))
		estimate.text=workload(ui,_read_plan(picks,count,map_picker))
	for choice in picks:
		choice.item_selected.connect(remember)
	count.value_changed.connect(remember)
	map_picker.item_selected.connect(remember)
	var actions := HFlowContainer.new()
	card.add_child(actions)
	var save_day: Button = ui._button("SAVE THIS DATE",func(): _apply(ui,day,picks,count,map_picker,false),true)
	save_day.name = "PlannerSaveDate"
	save_day.disabled = busy
	actions.add_child(save_day)
	var save_week: Button = ui._button("REPEAT EVERY WEEK",func(): _apply(ui,day,picks,count,map_picker,true),false)
	save_week.name = "PlannerSaveWeek"
	save_week.disabled = busy
	actions.add_child(save_week)
	var reset: Button = ui._button("USE WEEKLY PLAN",Callable(ui,"_clear_planner_day").bind(day),false)
	reset.name = "PlannerResetDate"
	reset.disabled = busy
	actions.add_child(reset)
	card.add_child(ui._label(ui._t("Training runs first, then solo FACEIT. Rest and club fixtures take priority when required."),12,ui.MUTED,false))

static func build_simulation(ui, parent: Control) -> void:
	var c: Dictionary = ui.career
	var busy: bool = ui.activity_busy or ui.match_busy or ui.planner_running
	var ru: bool = ui.ui_language == "ru"
	var skip: VBoxContainer = ui._card(parent,"SIMULATE DAYS","",0)
	skip.name = "CalendarSimulation"
	var hint: Label = ui._label("Выбери срок, затем нажми «Начать симуляцию». Тренировки и матчи выполняются по сохранённому расписанию." if ru else "Choose a duration, then press Start simulation. Saved training and matches will be played.",13,ui.MUTED,false)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skip.add_child(hint)
	var line := HFlowContainer.new()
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
	line.add_child(days)
	days.value_changed.connect(func(value: float): ui._set_planner_days(int(value)))
	for value in [1,7,30,90,365]:
		var preset: Button = ui._button("%d" % value,func(): days.value=value,false)
		preset.name = "PlannerPreset" + str(value)
		preset.disabled = busy
		line.add_child(preset)
	var status: Label = ui._label("",14,ui.ACCENT,true)
	status.name = "CalendarSimulationStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	skip.add_child(status)
	var bar := ProgressBar.new()
	bar.name = "CalendarSimulationProgress"
	bar.custom_minimum_size.y = 22
	bar.max_value = 100.0
	bar.visible = ui.planner_running
	skip.add_child(bar)
	var actions := HFlowContainer.new()
	skip.add_child(actions)
	var start: Button = ui._button("START SIMULATION",Callable(ui,"_simulate_calendar_days"),true)
	start.name = "CalendarStartSimulation"
	start.disabled = busy or int(ui.planner_days)<=0
	actions.add_child(start)
	var stop: Button = ui._button("STOP SIMULATION",Callable(ui,"_cancel_calendar_simulation"),false)
	stop.name = "CalendarStopSimulation"
	stop.disabled = not ui.planner_running
	actions.add_child(stop)
	ui._refresh_planner_controls()
	var last: Dictionary = Planner.state(c)["last_run"]
	if not last.is_empty() and not ui.planner_running:
		var summary := "%s %d / %d · %s %d · FACEIT %d · %s %d · OVR %+.1f · ELO %+d · %s %d" % [ui._t("DAYS"),int(last.get("days",0)),int(last.get("target",0)),ui._t("TRAINING"),int(last.get("training",0)),int(last.get("matches",0)),ui._t("WINS"),int(last.get("wins",0)),float(last.get("ovr",0)),int(last.get("elo",0)),ui._t("OFFICIAL MAPS"),int(last.get("official",0))]
		var result: Label = ui._label(summary,13,ui.TEXT,true)
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skip.add_child(result)
		if bool(last.get("stopped",false)):
			skip.add_child(ui._label("SIMULATION STOPPED",12,ui.MUTED,false))
