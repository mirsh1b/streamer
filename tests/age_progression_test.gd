extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const A = preload("res://scripts/player_attributes.gd")
const W = preload("res://scripts/faceit_world.gd")
const Calendar = preload("res://scripts/career_calendar.gd")

func path(sessions_per_day: int, matches_per_day: int, days_per_week: int, years: int) -> Dictionary:
	var c := Data.fresh_career()
	var d := A.ensure(c)
	var focus := ["AIM","UTILITY","GAME SENSE","MOVEMENT"]
	var sessions := 0
	for day in range(1, years * 366 + 1):
		c["day"] = day
		A.sync_age(c, day)
		if (day - 1) % 7 < days_per_week:
			for session in range(sessions_per_day):
				assert(A.train(c, focus[sessions % focus.size()], 0.9))
				sessions += 1
			for match_index in range(matches_per_day):
				A.practice(c, "MIRAGE", "RIFLER", 1.0, false, "FACEIT", 24)
		if int(d["age"]) < 22:
			assert(A.overall(d) < 98.5, "99 OVR before the 22nd birthday.")
	return c

func _initialize() -> void:
	var fresh := Data.fresh_career()
	var d := A.ensure(fresh)
	assert(d["age"] == 16 and A.is_birthday(d, 1))
	assert(d["potential"] == 99.0)
	for n in range(500):
		A.train(fresh, ["AIM", "UTILITY", "GAME SENSE", "MOVEMENT"][n % 4])
	assert(A.overall(d) <= 52.1, "Training spam bypassed the age ceiling.")
	var fast := path(1, 3, 6, 7)
	var moderate := path(1, 2, 5, 8)
	var regular := path(1, 1, 5, 9)
	var slow := path(1, 1, 4, 10)
	var casual := path(1, 1, 3, 11)
	var idle := path(0, 0, 0, 10)
	assert(fast["development"]["peak_reached_age"] == 22)
	assert(moderate["development"]["peak_reached_age"] == 23)
	assert(regular["development"]["peak_reached_age"] == 24)
	assert(slow["development"]["peak_reached_age"] == 25)
	assert(casual["development"]["peak_reached_age"] == 26)
	assert(A.overall(idle["development"]) < 40.0)
	assert(A.overall(fast["development"]) == 99.0)
	var before := A.overall(fast["development"])
	fast["day"] = 1 + 20 * 366
	A.sync_age(fast, int(fast["day"]))
	assert(fast["development"]["age"] >= 36)
	assert(A.overall(fast["development"]) < before)
	assert(float(fast["development"]["peak_ovr"]) == 99.0)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(slow))
	assert(A.ensure(restored)["birth_day"] == slow["development"]["birth_day"])
	assert(A.ensure(restored)["training_sessions"] == slow["development"]["training_sessions"])
	var birthday_career := Data.fresh_career()
	birthday_career["day"] = 365
	W.ensure_world(birthday_career)
	Calendar.state(birthday_career)["minute"] = 1439
	assert(int(A.ensure(birthday_career)["age"]) == 16)
	Calendar.advance(birthday_career, 1)
	assert(int(A.ensure(birthday_career)["age"]) == 17)
	assert(Calendar.state(birthday_career)["history"][0]["activity"] == "BIRTHDAY")
	var legacy := Data.fresh_career()
	legacy["day"] = 367
	assert(int(A.ensure(legacy)["age"]) == 17)
	W.ensure_world(legacy)
	var npc: Dictionary = legacy["faceit_players"][0]
	var age := int(npc["development"]["age"])
	var old_day := int(npc["development"]["age_day"])
	A.sync_age(npc, old_day + 367)
	assert(int(npc["development"]["age"]) >= age + 1 and int(npc["development"]["age"]) <= age + 2)
	assert(npc["career_life"]["birth_day"] == npc["development"]["birth_day"])
	var old_ovr := float(npc["skill"])
	A.sync_age(npc, old_day + 367)
	assert(float(npc["skill"]) == old_ovr)
	print("PASS: birthday, age ceiling, peak ages 22/23/24/25/26, inactivity, decline, NPC aging, migration and save persistence.")
	quit()
