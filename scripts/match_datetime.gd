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
