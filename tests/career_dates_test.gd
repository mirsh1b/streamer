extends SceneTree
const Dates = preload("res://scripts/career_dates.gd")
func _initialize() -> void:
	assert(Dates.date(1)["year"]==2026 and Dates.date(1)["month"]==12 and Dates.date(1)["day"]==1)
	assert(Dates.weekday(1)==1 and Dates.weekday(5)==5 and Dates.weekday(6)==6)
	assert(Dates.month_bounds(1)==Vector2i(1,31))
	assert(Dates.month_bounds(31)==Vector2i(1,31))
	assert(Dates.month_bounds(32)==Vector2i(32,62))
	assert(Dates.date(32)["year"]==2027 and Dates.date(32)["month"]==1 and Dates.date(32)["day"]==1)
	assert(Dates.month_bounds(63)==Vector2i(63,90))
	for day in range(1,2000):
		var bounds := Dates.month_bounds(day)
		assert(day>=bounds.x and day<=bounds.y)
		assert(Dates.date(bounds.x)["day"]==1)
		assert(Dates.date(bounds.y+1)["day"]==1)
		assert(Dates.weekday(day)==posmod(int(Dates.date(day)["weekday"])+6,7))
		assert(Dates.week(day+1)-Dates.week(day)==int(Dates.weekday(day)==6))
	print("PASS: December 2026 start, real weekdays, year rollover and month boundaries (including leap February)")
	quit()
