extends SceneTree
const Month = preload("res://scripts/calendar_month_ui.gd")
const Dates = preload("res://scripts/career_dates.gd")
var calls: Array[int] = []
var checks := 0
var cases := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",message)

func _record(day: int) -> void:
	calls.append(day)

func _run() -> void:
	var day := 1
	var feb_leap := 0
	var april := 0
	for d in range(1,3654):
		var date := Dates.date(d)
		var bounds := Dates.month_bounds(d)
		check(bounds.x<=d and d<=bounds.y,"month containment %d"%d)
		check(Dates.date(bounds.x)["day"]==1 and Dates.date(bounds.y+1)["day"]==1,"month endpoints %d"%d)
		check(Dates.weekday(d)==posmod(int(date["weekday"])+6,7),"weekday %d"%d)
		check(Dates.week(d+1)-Dates.week(d)==int(Dates.weekday(d)==6),"week transition %d"%d)
		if date["year"]==2028 and date["month"]==2 and date["day"]==1: feb_leap=d
		if date["year"]==2027 and date["month"]==4 and date["day"]==1: april=d
	check(Dates.date(1)["month"]==12 and Dates.date(1)["day"]==1 and Dates.date(1)["year"]==2026 and Dates.weekday(1)==1,"start")
	check(Dates.month_bounds(31)==Vector2i(1,31) and Dates.month_bounds(32)==Vector2i(32,62),"December/January")
	check(Dates.month_bounds(63)==Vector2i(63,90),"February 2027")
	check(Dates.month_bounds(feb_leap).y-feb_leap==28,"February 2028")
	print("DATE CHECKS ",checks," over 3653 days")
	var baseline := "baseline" in OS.get_cmdline_user_args()
	var starts := [1] if baseline else [1,32,63,april,feb_leap]
	var widths := [1320] if baseline else [460,600,900,1000,1320]
	var languages := [true] if baseline else [true,false]
	for first in starts:
		var bounds := Dates.month_bounds(first)
		var rows: Array = []
		for d in range(bounds.x,bounds.y+1):
			var number := int(Dates.date(d)["day"])
			var events := PackedStringArray(["FACEIT %d · Training"%(number%5),"DM 30m · AIM 2"])
			if number%4==0: events.insert(0,"18:00 Club fixture")
			rows.append({"day":d,"number":number,"weekday":Dates.weekday(d),"short":"DAY","date":str(Dates.date(d)["day"])+" / "+str(Dates.date(d)["month"]),"events":events,"details":events,"matches":number%5,"training":number%3,"dm":30,"aim":2,"draft":number%2==0,"workload":"~ 3h 25m · 60 energy"})
		for width in widths:
			for ru in languages:
				var today := bounds.x+2
				var scroll := ScrollContainer.new()
				scroll.size = Vector2(width,720)
				root.add_child(scroll)
				var page := VBoxContainer.new()
				page.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				scroll.add_child(page)
				calls.clear()
				Month.build(page,Dates.month_title(today,"ru" if ru else "en"),ru,today,bounds.x,rows,false,width,_record)
				for i in range(3): await process_frame
				var last := page.find_child("CalendarMonthDay%d"%bounds.y,true,false) as Button
				var past := page.find_child("CalendarMonthDay%d"%bounds.x,true,false) as Button
				var current := page.find_child("CalendarMonthDay%d"%today,true,false) as Button
				var title := page.find_child("CalendarPreviewDate",true,false) as Label
				var label_text := str(rows[today-bounds.x]["date"])
				check(past.disabled and not current.disabled and not last.disabled,"date disabled state")
				check(current.button_pressed and not past.button_pressed,"stale selection fallback")
				check(title.text==label_text,"stale selection preview")
				past.pressed.emit()
				check((page.find_child("CalendarPreviewDate",true,false) as Label).text==label_text,"past callback ignored")
				last.pressed.emit()
				check(calls.is_empty(),"preview never invokes edit")
				check(last.button_pressed,"last date selected")
				var selected := 0
				for tile in last.button_group.get_buttons(): selected+=int(tile.button_pressed)
				check(selected==1,"exclusive selection")
				check((page.find_child("CalendarPreviewDate",true,false) as Label).text==str(rows[-1]["date"]),"last date preview")
				if not baseline:
					check(int((page.find_child("CalendarPreviewMatches",true,false) as Label).text)==int(rows[-1]["matches"]),"last date match count")
				(page.find_child("CalendarEditSelected",true,false) as Button).pressed.emit()
				check(calls==[bounds.y],"edit correct date")
				var agenda := page.find_children("CalendarAgenda*","Button",true,false)
				check(agenda.size()==3,"agenda count")
				(agenda[0] as Button).pressed.emit()
				check(calls==[bounds.y],"agenda only selects")
				check((page.find_child("CalendarPreviewDate",true,false) as Label).text==str(rows[3]["date"]),"agenda date")
				(page.find_child("CalendarMonthToday",true,false) as Button).pressed.emit()
				check(calls==[bounds.y,today],"today edit")
				for i in range(3): await process_frame
				check(not scroll.get_h_scroll_bar().visible,"horizontal overflow width=%d lang=%s min=%s"%[width,ru,page.get_combined_minimum_size()])
				var day_buttons := page.find_children("CalendarMonthDay*","Button",true,false)
				check(day_buttons.size()==bounds.y-bounds.x+1,"exact month days")
				var bar := page.find_child("CalendarMonthProgress",true,false) as ProgressBar
				check(int(bar.value)==2 and int(bar.max_value)==rows.size(),"progress")
				root.remove_child(scroll)
				scroll.queue_free()
				await process_frame
				# Busy panel must not accept date selection even on stale signal.
				var busy_page := VBoxContainer.new()
				root.add_child(busy_page)
				Month.build(busy_page,"Busy",ru,today,today,rows,true,width,_record)
				check((busy_page.find_child("CalendarMonthToday",true,false) as Button).disabled,"busy today")
				check((busy_page.find_child("CalendarEditSelected",true,false) as Button).disabled,"busy edit")
				var busy_last := busy_page.find_child("CalendarMonthDay%d"%bounds.y,true,false) as Button
				check(busy_last.disabled,"busy day")
				busy_last.pressed.emit()
				check((busy_page.find_child("CalendarPreviewDate",true,false) as Label).text==label_text,"busy stale callback ignored")
				root.remove_child(busy_page)
				busy_page.queue_free()
				await process_frame
				cases+=1
	print("UI CASES ",cases," CHECKS ",checks," FAILURES ",failures)
	quit(0 if failures==0 else 1)
