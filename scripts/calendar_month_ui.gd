extends RefCounted

const INK := Color("#eef5ff")
const MUTED := Color("#95a9bf")
const CYAN := Color("#64d9e3")
const GREEN := Color("#42e6ad")
const GOLD := Color("#ffd073")
const VIOLET := Color("#ad8dff")
const PANEL := Color("#101a26")
const LINE := Color("#293a4c")

static func _surface(bg: Color, border: Color, radius: int = 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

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

static func _metric(parent: Control, caption: String, value: String, tint: Color) -> void:
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel",_surface(Color("#182635"),LINE,7))
	parent.add_child(frame)
	var m := _margin(frame,7)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",1)
	m.add_child(col)
	var name_label := _label(caption,11,MUTED)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_label)
	col.add_child(_label(value,19,tint))

static func _event_color(value: String) -> Color:
	if value.begins_with("18:00"): return GOLD
	if value.begins_with("DM") or value.begins_with("AIM"): return VIOLET
	if value.contains("FACEIT"): return CYAN
	return INK

static func _preview(parent: VBoxContainer, row: Dictionary, ru: bool, busy: bool, callback: Callable) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
	var top := HBoxContainer.new()
	parent.add_child(top)
	var title := _label(str(row["date"]),21,INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var edit := Button.new()
	edit.name = "CalendarEditSelected"
	edit.text = "Изменить план  ›" if ru else "Edit plan  ›"
	edit.disabled = busy
	edit.custom_minimum_size.y = 34
	edit.add_theme_stylebox_override("normal",_surface(Color("#203b45"),CYAN,7))
	edit.add_theme_stylebox_override("hover",_surface(Color("#31505a"),CYAN,7))
	edit.pressed.connect(callback.bind(int(row["day"])))
	top.add_child(edit)
	var metrics := GridContainer.new()
	metrics.columns = 2
	metrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(metrics)
	_metric(metrics,"FACEIT",str(row.get("matches",0)),CYAN)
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
	for event in row.get("details",row["events"]):
		var line := _label("•  "+str(event),13,_event_color(str(event)))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		parent.add_child(line)

static func _day(grid: GridContainer, row: Dictionary, today: int, selected: int, ru: bool, busy: bool, compact: bool, callback: Callable, group: ButtonGroup) -> void:
	var day := int(row["day"])
	var past := day<today
	var weekend := int(row["weekday"])>=5
	var current := day==today
	var chosen := day==selected
	var bg := Color("#111b27") if not weekend else Color("#142a2a")
	if past: bg = Color("#111821")
	if current: bg = Color("#193540")
	var border := CYAN if current else (Color("#30524b") if weekend else LINE)
	var button := Button.new()
	button.name = "CalendarMonthDay%d"%day
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0,77 if compact else 98)
	button.clip_contents = true
	button.toggle_mode = true
	button.button_group = group
	button.set_pressed_no_signal(chosen)
	button.disabled = busy or past
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW
	button.add_theme_stylebox_override("normal",_surface(bg,border))
	button.add_theme_stylebox_override("hover",_surface(bg.lightened(0.10),CYAN))
	var selected_style := _surface(Color("#213d49"),CYAN)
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
	var status_text := ("СЕГОДНЯ" if ru else "TODAY") if current else str(row["short"])
	if events.size()>2: status_text += " +%d"%(events.size()-2)
	var status := _label(status_text,9 if compact else 10,CYAN if current else MUTED)
	top.add_child(status)
	var limit := 2
	for i in range(mini(limit,events.size())):
		var tint := MUTED if past else _event_color(events[i])
		var line := _label(events[i],10 if compact else 12,tint)
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body.add_child(line)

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
	col.add_child(_label(title,26,INK))
	var jump := Button.new()
	jump.name = "CalendarMonthToday"
	jump.text = "Сегодня" if ru else "Today"
	jump.custom_minimum_size = Vector2(80,34)
	jump.disabled = busy
	jump.add_theme_stylebox_override("normal",_surface(Color("#203b45"),CYAN,7))
	jump.add_theme_stylebox_override("hover",_surface(Color("#31505a"),CYAN,7))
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
	var compact := width<1150.0
	var split := width>=1000.0
	var content: BoxContainer = HBoxContainer.new() if split else VBoxContainer.new()
	content.add_theme_constant_override("separation",10)
	body.add_child(content)
	var detail_frame := PanelContainer.new()
	detail_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_frame.custom_minimum_size.x = 280 if split else 0
	detail_frame.add_theme_stylebox_override("panel",_surface(Color("#142331"),LINE,9))
	var detail_margin := _margin(detail_frame,10)
	var detail := VBoxContainer.new()
	detail.name = "CalendarSelectedDay"
	detail.add_theme_constant_override("separation",7)
	detail_margin.add_child(detail)
	var chosen_row: Dictionary = {}
	for row in rows:
		if int(row["day"])==selected: chosen_row=row
	if not chosen_row.is_empty(): _preview(detail,chosen_row,ru,busy,callback)
	var select_day := func(day: int):
		for row in rows:
			if int(row["day"])==day:
				_preview(detail,row,ru,busy,callback)
				break
	var columns := 7 if width>=740.0 else (4 if width>=460.0 else 2)
	var grid := GridContainer.new()
	grid.name = "CalendarMonthGrid"
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",5)
	var group := ButtonGroup.new()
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
	var legend := HFlowContainer.new()
	legend.add_theme_constant_override("h_separation",12)
	body.add_child(legend)
	legend.add_child(_label("● Сегодня / выбор" if ru else "● Today / selection",11,CYAN))
	legend.add_child(_label("● Выходные" if ru else "● Weekend",11,GREEN))
	legend.add_child(_label("● Прошедшие даты" if ru else "● Past dates",11,MUTED))
	legend.add_child(_label("● Матчи клуба / кубки" if ru else "● Club matches / cups",11,GOLD))
	legend.add_child(_label("● AIM / DM" if ru else "● AIM / DM",11,VIOLET))
