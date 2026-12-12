extends RefCounted

const Calendar = preload("res://scripts/career_calendar.gd")

# Match timestamps are absolute in-game minutes from day 1, minute 0.
# Missing/invalid legacy values remain unknown; never infer a start from finish.
static func valid_stamp(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value) and float(value)>=0.0 and float(value)<1000000000.0

static func format(stamp: Variant) -> String:
	if not valid_stamp(stamp): return ""
	var absolute := int(stamp)
	var day := floori(float(absolute)/1440.0)+1
	return Calendar.date_text(day)+" "+Calendar.clock_text(posmod(absolute,1440))

static func label(stamp: Variant,ru: bool=true) -> String:
	var value := format(stamp)
	if value.is_empty(): return ""
	return ("Начало матча: " if ru else "Match start: ")+value

static func compact(stamp: Variant) -> String:
	return format(stamp)

# Prefer validated archived evidence, then the individual recorded row.
# Never infer missing clocks from match length, day or current calendar.
static func stamps(entry: Dictionary,card: Dictionary={}) -> Dictionary:
	var result: Dictionary={}
	for key in ["started_at","finished_at"]:
		var value: Variant=card.get(key)
		if not valid_stamp(value): value=entry.get(key)
		if valid_stamp(value): result[key]=int(value)
	if result.has_all(["started_at","finished_at"]) and int(result["finished_at"])<int(result["started_at"]):
		result.erase("finished_at")
	return result

static func interval(entry: Dictionary,ru: bool=true,card: Dictionary={}) -> String:
	var times:=stamps(entry,card)
	var started: Variant=times.get("started_at")
	var finished: Variant=times.get("finished_at")
	if valid_stamp(started) and valid_stamp(finished):
		var a:=int(started)
		var b:=int(finished)
		if floori(float(a)/1440.0)==floori(float(b)/1440.0):
			return Calendar.date_text(floori(float(a)/1440.0)+1)+" · "+Calendar.clock_text(posmod(a,1440))+"–"+Calendar.clock_text(posmod(b,1440))
		return format(a)+" – "+format(b)
	if valid_stamp(started): return (("Нач. " if ru else "Start ")+format(started)+(" · Кон. —" if ru else " · End —"))
	if valid_stamp(finished): return (("Нач. — · Кон. " if ru else "Start — · End ")+format(finished))
	return "Нач. — · Кон. —" if ru else "Start — · End —"

static func description(entry: Dictionary,ru: bool=true,card: Dictionary={}) -> String:
	var times:=stamps(entry,card)
	var a:=format(times.get("started_at"))
	var b:=format(times.get("finished_at"))
	return ("Начало: " if ru else "Start: ")+(a if not a.is_empty() else "—")+("  ·  Окончание: " if ru else "  ·  End: ")+(b if not b.is_empty() else "—")

# UI-only formatting. Always reserve two lines in compact cards, so selecting
# an old match or crossing midnight never shifts the graph and adjacent rows.
static func duration_text(entry: Dictionary,ru: bool=true,card: Dictionary={}) -> String:
	var times:=stamps(entry,card)
	if not times.has_all(["started_at","finished_at"]): return ""
	var minutes:=int(times["finished_at"])-int(times["started_at"])
	if minutes<60: return "%d мин"%minutes if ru else "%d min"%minutes
	var hours:=floori(float(minutes)/60.0)
	var rest:=posmod(minutes,60)
	return ("%d ч %02d мин" if ru else "%dh %02dm")%[hours,rest]

static func display_lines(entry: Dictionary,ru: bool=true) -> String:
	var times:=stamps(entry)
	var a: Variant=times.get("started_at")
	var b: Variant=times.get("finished_at")
	if valid_stamp(a) and valid_stamp(b):
		var first_day:=floori(float(a)/1440.0)+1
		var last_day:=floori(float(b)/1440.0)+1
		if first_day==last_day:
			return Calendar.date_text(first_day)+"  ·  "+duration_text(entry,ru)+"\n"+Calendar.clock_text(posmod(int(a),1440))+"  →  "+Calendar.clock_text(posmod(int(b),1440))
		return ("Нач. " if ru else "Start ")+format(a)+"\n"+("Кон. " if ru else "End ")+format(b)
	if valid_stamp(a):
		return Calendar.date_text(floori(float(a)/1440.0)+1)+"\n"+Calendar.clock_text(posmod(int(a),1440))+"  →  —"
	if valid_stamp(b):
		return Calendar.date_text(floori(float(b)/1440.0)+1)+"\n—  →  "+Calendar.clock_text(posmod(int(b),1440))
	var day: Variant=entry.get("day")
	var date: String=Calendar.date_text(int(day)) if valid_stamp(day) and int(day)>0 and not bool(entry.get("generated_history",false)) else ("Дата неизвестна" if ru else "Date unknown")
	return date+"\n"+("Время не сохранено" if ru else "Time not recorded")
