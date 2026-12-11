extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	var s := Clock.state(c)
	var condition := Form.ensure(c)
	for i in range(3):
		assert(Clock.begin(c, "FACEIT"))
		Form.update(c, "MATCH", 1, 1.0, true, 24)
	assert(s["matches_since_break"] == 3)
	assert(Clock.reason(c, "FACEIT").is_empty(), "Three matches alone must not force a break")
	assert(Clock.begin(c, "REST"))
	Clock.complete_rest(c)
	assert(s["matches_since_break"] == 0 and int(s["energy"]) == 58)
	assert(Clock.begin(c, "FACEIT"))
	Form.update(c, "MATCH", 1, 1.0, true, 24)
	assert(float(condition["fatigue"]) > 40.0)
	condition["fatigue"] = 70.0
	s["energy"] = 100
	for action in ["FACEIT", "TRAINING", "OFFICIAL", "TRIAL", "AIM_DUEL"]:
		assert(not Clock.begin(c, action))
	var tired_power := Form.modifier(condition)
	Clock.complete_rest(c)
	assert(float(condition["fatigue"]) == 62.0)
	assert(not Clock.begin(c, "FACEIT"))
	s["energy"] = 0
	s["matches_since_break"] = 3
	Clock.complete_sleep(c, 60)
	assert(int(s["energy"]) == 13 and float(condition["fatigue"]) == 56.0)
	assert(int(s["matches_since_break"]) == 3)
	Clock.complete_sleep(c, 480)
	assert(int(s["energy"]) == 100 and float(condition["fatigue"]) == 8.0)
	assert(int(s["matches_since_break"]) == 0 and int(s["last_sleep_minutes"]) == 480)
	assert(Form.modifier(condition) > tired_power)
	s["matches"] = 20
	s["matches_since_break"] = 12
	assert(Clock.reason(c, "FACEIT").is_empty(), "Match counts alone must not block a rested player")
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Clock.state(restored)["last_sleep_minutes"] == 480)
	assert(float(Form.ensure(restored)["fatigue"]) == 8.0)
	# Longer games add more fatigue with the same permanent attributes.
	var short := Data.fresh_career()
	var long := Data.fresh_career()
	Form.update(short, "MATCH", 1, 1.0, true, 13)
	Form.update(long, "MATCH", 1, 1.0, true, 45)
	assert(float(Form.ensure(long)["fatigue"]) > float(Form.ensure(short)["fatigue"]))
	assert(Clock.state({"day":1})["matches_since_break"] == 0)
	print("PASS: uncapped match counts, exhaustion across activities, duration-based sleep, save persistence and overtime fatigue.")
	quit()
