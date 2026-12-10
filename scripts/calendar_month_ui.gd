extends RefCounted
const SharedUI = preload("res://scripts/interface_ui.gd")

const INK := Color("#eef5ff")
const MUTED := Color("#95a9bf")
const CYAN := Color("#64d9e3")
const GREEN := Color("#42e6ad")
const GOLD := Color("#ffd073")
const VIOLET := Color("#ad8dff")
const PANEL := Color("#101925")
const LINE := Color("#2b3b4e")

static func _surface(bg: Color, border: Color, radius: int = 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

# Shared visual treatment for the two primary calendar actions.
static func _action(button: Button) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size",13)
	for state in ["normal","hover","pressed","disabled"]:
		var tint := CYAN if state!="disabled" else MUTED
		var bg := Color("#1b3945") if state=="normal" else (Color("#2a505c") if state=="hover" else (Color("#16303b") if state=="pressed" else Color("#18222d")))
		var style := _surface(bg,tint.darkened(0.35),8)
		style.set_content_margin(SIDE_LEFT,12)
		style.set_content_margin(SIDE_RIGHT,12)
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_color",INK)
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_pressed_color",CYAN)
	button.add_theme_color_override("font_hover_pressed_color",CYAN)
	button.add_theme_color_override("font_focus_color",INK)
	button.add_theme_stylebox_override("hover_pressed",button.get_theme_stylebox("pressed"))
	var focus := _surface(Color.TRANSPARENT,CYAN,8)
	focus.set_border_width_all(2)
	focus.draw_center=false
	button.add_theme_stylebox_override("focus",focus)

static func _label(value: String, size: int, tint: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",tint)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func _margin(parent: Control, inset: int) -> MarginContainer:
	var m := MarginContainer.new()
	for edge in ["left","right","top","bottom"]: m.add_theme_constant_override("margin_"+edge,inset)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(m)
	return m

static func _metric(parent: Control, caption: String, value: String, tint: Color, value_name: String = "") -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _surface(Color("#192635"),LINE.lerp(tint,0.22),8)
	style.border_width_left = 3
	frame.add_theme_stylebox_override("panel",style)
	parent.add_child(frame)
	var m := _margin(frame,7)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",1)
	m.add_child(col)
	var name_label := _label(caption,11,MUTED)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_label)
	var number := _label(value,25,tint)
	number.add_theme_font_override("font",SharedUI.strong_font(number.get_theme_font("font")))
	if not value_name.is_empty(): number.name = value_name
	col.add_child(number)

static func _event_color(value: String) -> Color:
	if value.begins_with("18:00"): return GOLD
	if value.begins_with("DM") or value.begins_with("AIM"): return VIOLET
	if value.contains("FACEIT"): return CYAN
	return INK

# A month-progress indicator uses completed calendar days, not simulation speed.
static func _month_progress(parent: Control, elapsed: int, total: int, ru: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	row.add_child(_label(("Прошло %d из %d дней" if ru else "%d of %d days elapsed")%[elapsed,total],11,MUTED))
	var bar := ProgressBar.new()
	bar.name = "CalendarMonthProgress"
	bar.max_value = maxi(1,total)
	bar.value = elapsed
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0,6)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background",_surface(Color("#223140"),Color("#223140"),3))
	bar.add_theme_stylebox_override("fill",_surface(CYAN,CYAN,3))
	row.add_child(bar)

static func _preview(parent: VBoxContainer, row: Dictionary, ru: bool, busy: bool, callback: Callable) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	var top := HBoxContainer.new()
	parent.add_child(top)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation",0)
	top.add_child(title_box)
	var title := _label(str(row["date"]),19,INK)
	title.name = "CalendarPreviewDate"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(title)
	var weekend := int(row["weekday"])>=5
	title_box.add_child(_label(("ВЫХОДНОЙ" if ru else "WEEKEND") if weekend else ("БУДНИЙ ДЕНЬ" if ru else "WEEKDAY"),10,GREEN if weekend else MUTED))
	var edit := Button.new()
	edit.name = "CalendarEditSelected"
	edit.text = "Изменить план  ›" if ru else "Edit plan  ›"
	edit.disabled = busy
	SharedUI.set_button_hint(edit,"Сначала заверши текущую активность." if ru else "Finish the current activity first.")
	edit.custom_minimum_size.y = 34
	_action(edit)
	edit.pressed.connect(callback.bind(int(row["day"])))
	top.add_child(edit)
	var metrics := GridContainer.new()
	metrics.columns = 2
	metrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(metrics)
	_metric(metrics,"FACEIT",str(row.get("matches",0)),CYAN,"CalendarPreviewMatches")
	_metric(metrics,"AIM",str(row.get("aim",0)),VIOLET)
	_metric(metrics,"ТРЕНИРОВКИ" if ru else "TRAINING",str(row.get("training",0)),INK)
	_metric(metrics,"DM · МИН" if ru else "DM · MIN",str(row.get("dm",0)),VIOLET)
	var workload := str(row.get("workload",""))
	if not workload.is_empty():
		var estimate := _label(workload,12,MUTED)
		estimate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parent.add_child(estimate)
	if bool(row.get("draft",false)):
		parent.add_child(_label("Несохранённый план" if ru else "Unsaved draft",12,GOLD))
	parent.add_child(_label("ПЛАН И СОБЫТИЯ" if ru else "PLAN & EVENTS",11,MUTED))
	for event in row.get("details",row["events"]):
		var entry := HBoxContainer.new()
		entry.add_theme_constant_override("separation",6)
		parent.add_child(entry)
		var tint := _event_color(str(event))
		var mark := ColorRect.new()
		mark.color = tint
		mark.custom_minimum_size = Vector2(3,0)
		entry.add_child(mark)
		var line := _label(str(event),12,tint)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.add_child(line)

# Only display events supplied by the actual career calendar. The agenda
# never generates fixtures or advances time; buttons merely select a date.
static func _agenda(parent: Control, rows: Array, today: int, ru: bool, busy: bool, select_day: Callable) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel",_surface(Color("#111d29"),LINE,8))
	parent.add_child(frame)
	var m := _margin(frame,9)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",5)
	m.add_child(col)
	col.add_child(_label("БЛИЖАЙШИЕ МАТЧИ И КУБКИ" if ru else "UPCOMING MATCHES & CUPS",11,GOLD))
	var shown := 0
	for row in rows:
		var day := int(row["day"])
		if day<today: continue
		for event in row["events"]:
			if not str(event).begins_with("18:00"): continue
			var button := Button.new()
			button.name = "CalendarAgenda%d_%d"%[day,shown]
			button.text = "%02d · %s  ›"%[int(row["number"]),str(event)]
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			button.tooltip_text = str(row["date"])+"\n"+str(event)
			button.custom_minimum_size.y = 31
			button.add_theme_font_size_override("font_size",12)
			var agenda_style := _surface(Color("#1b2936"),LINE.lerp(GOLD,0.15),6)
			agenda_style.border_width_left = 3
			agenda_style.set_content_margin(SIDE_LEFT,8)
			button.add_theme_stylebox_override("normal",agenda_style)
			var agenda_hover := _surface(Color("#2a3844"),GOLD,6)
			agenda_hover.border_width_left = 3
			agenda_hover.set_content_margin(SIDE_LEFT,8)
			button.add_theme_stylebox_override("hover",agenda_hover)
			button.add_theme_color_override("font_color",GOLD)
			button.disabled = busy
			SharedUI.set_button_hint(button,"Сначала заверши текущую активность." if ru else "Finish the current activity first.",button.tooltip_text)
			button.pressed.connect(select_day.bind(day))
			col.add_child(button)
			shown+=1
			if shown>=3: break
		if shown>=3: break
	if shown==0:
		var empty := _label("До конца месяца событий нет" if ru else "No events before month end",12,MUTED)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(empty)

static func _day(grid: GridContainer, row: Dictionary, today: int, selected: int, ru: bool, busy: bool, compact: bool, callback: Callable, group: ButtonGroup) -> void:
	var day := int(row["day"])
	var past := day<today
	var weekend := int(row["weekday"])>=5
	var current := day==today
	var chosen := day==selected and not past
	var bg := Color("#131f2c") if not weekend else Color("#132b2c")
	if past: bg = Color("#121923")
	if current: bg = Color("#172c34")
	var border := CYAN.darkened(0.35) if current else (Color("#30524b") if weekend else LINE)
	var button := Button.new()
	button.name = "CalendarMonthDay%d"%day
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0,73 if compact else 88)
	button.clip_contents = true
	button.toggle_mode = true
	button.button_group = group
	button.set_pressed_no_signal(chosen)
	button.disabled = busy or past
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW
	var day_skin := _surface(bg,border)
	if current: day_skin.border_width_top=3
	elif weekend and not past: day_skin.border_width_left=2
	button.add_theme_stylebox_override("normal",day_skin)
	button.add_theme_stylebox_override("hover",_surface(bg.lightened(0.10),CYAN))
	var selected_style := _surface(Color("#23434f"),CYAN)
	selected_style.set_border_width_all(2)
	button.add_theme_stylebox_override("pressed",selected_style)
	button.add_theme_stylebox_override("hover_pressed",selected_style)
	button.add_theme_stylebox_override("disabled",_surface(bg,LINE.darkened(0.25)))
	var focus := _surface(Color.TRANSPARENT,CYAN)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus",focus)
	button.pressed.connect(callback.bind(day))
	grid.add_child(button)
	var events: PackedStringArray = row["events"]
	button.tooltip_text = str(row["date"])+"\n"+"\n".join(events)
	var blocked_reason := ("Сначала заверши текущую активность." if ru else "Finish the current activity first.") if busy else ("Прошедший день нельзя изменить." if ru else "Past days cannot be edited.")
	SharedUI.set_button_hint(button,blocked_reason,button.tooltip_text)
	var inset := _margin(button,7 if compact else 9)
	inset.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body := VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_constant_override("separation",2)
	inset.add_child(body)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(top)
	var number := _label(str(row["number"]),22 if compact else 26,MUTED.darkened(0.25) if past else (GREEN if weekend else INK))
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(number)
	var status_text := ("СЕГ" if ru else "TODAY") if current else str(row["short"])
	if bool(row.get("draft",false)): status_text += " *"
	if events.size()>2: status_text += " +%d"%(events.size()-2)
	var status := _label(status_text,9 if compact else 10,CYAN if current else MUTED)
	if current:
		status.add_theme_stylebox_override("normal",_surface(Color("#214750"),CYAN.darkened(0.35),4))
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		status.custom_minimum_size.x=29 if compact else 42
	top.add_child(status)
	var limit := 2
	for i in range(mini(limit,events.size())):
		var tint := MUTED if past else _event_color(events[i])
		var event_row := HBoxContainer.new()
		event_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		event_row.add_theme_constant_override("separation",4)
		body.add_child(event_row)
		var dot := ColorRect.new()
		dot.color = tint.darkened(0.25)
		dot.custom_minimum_size = Vector2(3,9)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		event_row.add_child(dot)
		var line := _label(events[i],10 if compact else 12,tint)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		event_row.add_child(line)

static func build(parent: Control, title: String, ru: bool, today: int, selected: int, rows: Array, busy: bool, width: float, callback: Callable) -> void:
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_stylebox_override("panel",_surface(PANEL,LINE,12))
	parent.add_child(shell)
	var margin := _margin(shell,12)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",8)
	margin.add_child(body)
	var heading := HBoxContainer.new()
	body.add_child(heading)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(col)
	col.add_child(_label("КАРЬЕРА / РАСПИСАНИЕ" if ru else "CAREER / SCHEDULE",11,CYAN))
	var month_title := _label(title,30,INK)
	month_title.add_theme_font_override("font",SharedUI.strong_font(month_title.get_theme_font("font")))
	col.add_child(month_title)
	var jump := Button.new()
	jump.name = "CalendarMonthToday"
	jump.text = "Сегодня" if ru else "Today"
	jump.custom_minimum_size = Vector2(80,34)
	jump.disabled = busy
	SharedUI.set_button_hint(jump,"Сначала заверши текущую активность." if ru else "Finish the current activity first.")
	_action(jump)
	jump.pressed.connect(callback.bind(today))
	heading.add_child(jump)
	var remaining := 0
	var matches := 0
	var training := 0
	for row in rows:
		if int(row["day"])>=today:
			remaining+=1
			matches+=int(row.get("matches",0))
			training+=int(row.get("training",0))
	var metrics := GridContainer.new()
	metrics.columns = 3 if width>=600.0 else 1
	metrics.add_theme_constant_override("h_separation",6)
	body.add_child(metrics)
	_metric(metrics,"ДНЕЙ ОСТАЛОСЬ" if ru else "DAYS LEFT",str(remaining),CYAN)
	_metric(metrics,"FACEIT · ПЛАН" if ru else "FACEIT · PLAN",str(matches),INK)
	_metric(metrics,"ТРЕНИРОВКИ · ПЛАН" if ru else "TRAINING · PLAN",str(training),INK)
	_month_progress(body,rows.size()-remaining,rows.size(),ru)
	var compact := width<1150.0
	var split := width>=1000.0
	var content: BoxContainer = HBoxContainer.new() if split else VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	body.add_child(content)
	var detail_frame := PanelContainer.new()
	detail_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_frame.custom_minimum_size.x = 280 if split else 0
	detail_frame.add_theme_stylebox_override("panel",_surface(Color("#152331"),LINE.lerp(CYAN,0.12),10))
	var detail_margin := _margin(detail_frame,10)
	var detail := VBoxContainer.new()
	detail.name = "CalendarSelectedDay"
	detail.add_theme_constant_override("separation",7)
	var sidebar := VBoxContainer.new()
	sidebar.add_theme_constant_override("separation",12)
	detail_margin.add_child(sidebar)
	sidebar.add_child(detail)
	var chosen_row: Dictionary = {}
	for row in rows:
		if int(row["day"])==selected: chosen_row=row
	if chosen_row.is_empty() or int(chosen_row.get("day",0))<today:
		for row in rows:
			if int(row["day"])==today:
				chosen_row=row
				selected=today
				break
	if not chosen_row.is_empty() and int(chosen_row["day"])>=today: _preview(detail,chosen_row,ru,busy,callback)
	var group := ButtonGroup.new()
	var select_day := func(day: int):
		if busy or day<today: return
		for row in rows:
			if int(row["day"])==day:
				_preview(detail,row,ru,busy,callback)
				for tile in group.get_buttons():
					tile.set_pressed_no_signal(tile.name=="CalendarMonthDay%d"%day)
				break
	var columns := 7 if width>=740.0 else (4 if width>=460.0 else 2)
	var grid := GridContainer.new()
	grid.name = "CalendarMonthGrid"
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	if not split: content.add_child(detail_frame)
	grid.size_flags_stretch_ratio = 2.8
	content.add_child(grid)
	if split: content.add_child(detail_frame)
	if columns==7:
		var names := ["ПН","ВТ","СР","ЧТ","ПТ","СБ","ВС"] if ru else ["MON","TUE","WED","THU","FRI","SAT","SUN"]
		for i in range(7):
			var day_label := _label(names[i],11,GREEN if i>=5 else MUTED)
			day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			day_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(day_label)
		if not rows.is_empty():
			for i in range(int(rows[0]["weekday"])):
				grid.add_child(Control.new())
	for row in rows: _day(grid,row,today,selected,ru,busy,compact,select_day,group)
	if columns==7 and not rows.is_empty():
		for i in range(6-int(rows[-1]["weekday"])): grid.add_child(Control.new())
	_agenda(sidebar if split else body,rows,today,ru,busy,select_day)
	var legend := HFlowContainer.new()
	legend.add_theme_constant_override("h_separation",12)
	body.add_child(legend)
	legend.add_child(_label("● Сегодня / выбор" if ru else "● Today / selection",11,CYAN))
	legend.add_child(_label("● Выходные" if ru else "● Weekend",11,GREEN))
	legend.add_child(_label("● Прошедшие даты" if ru else "● Past dates",11,MUTED))
	legend.add_child(_label("● Матчи клуба / кубки" if ru else "● Club matches / cups",11,GOLD))
	legend.add_child(_label("● AIM / DM" if ru else "● AIM / DM",11,VIOLET))
