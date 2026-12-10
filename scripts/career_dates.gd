extends RefCounted

# Simulation day IDs stay relative to career start.
const EPOCH := 1796083200 # 2026-12-01, Tuesday
const WEEKDAY_OFFSET := 1 # Monday = 0

static func date(day: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(EPOCH+(day-1)*86400)

static func weekday(day: int) -> int:
	return posmod(day-1+WEEKDAY_OFFSET,7)

static func week(day: int) -> int:
	return floori(float(maxi(1,day)-1+WEEKDAY_OFFSET)/7.0)

static func month_bounds(day: int) -> Vector2i:
	var current := date(maxi(1,day))
	var first := maxi(1,day)-int(current["day"])+1
	var year := int(current["year"])
	var month := int(current["month"])
	var lengths := [31,28,31,30,31,30,31,31,30,31,30,31]
	var length: int = lengths[month-1]
	if month==2 and year%4==0 and (year%100!=0 or year%400==0): length=29
	return Vector2i(first,first+length-1)

static func month_title(day: int, language: String = "en") -> String:
	var current := date(day)
	var names := ["Январь","Февраль","Март","Апрель","Май","Июнь","Июль","Август","Сентябрь","Октябрь","Ноябрь","Декабрь"] if language=="ru" else ["January","February","March","April","May","June","July","August","September","October","November","December"]
	return "%s %d"%[names[int(current["month"])-1],int(current["year"])]
