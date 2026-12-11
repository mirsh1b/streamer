extends SceneTree

const Attributes = preload("res://scripts/player_attributes.gd")
const Roles = preload("res://scripts/role_system.gd")
const GameData = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Simulator = preload("res://scripts/match_simulator.gd")

func _initialize() -> void:
	var career := GameData.fresh_career()
	career["skill"] = 64.0
	var data := Attributes.ensure(career)
	assert(is_equal_approx(Attributes.overall(data), 64.0))
	assert(data["attributes"].size() == 10 and data["maps"].size() == 5)
	var before: Dictionary = data["attributes"].duplicate(true)
	assert(Attributes.train(career, "AIM"))
	assert(float(data["attributes"]["aim"]) > float(before["aim"]))
	assert(data["attributes"]["utility"] == before["utility"])
	assert(is_equal_approx(float(career["skill"]), Attributes.overall(data)))
	var map_before := float(data["maps"]["MIRAGE"])
	Attributes.practice(career, "MIRAGE", "RIFLER", 1.2)
	assert(float(data["maps"]["MIRAGE"]) > map_before)
	var legacy := {"id":"legacy","skill": 50.0,"preferred_role":"LURK","role_skills":{"ENTRY":50.0,"AWP":50.0,"SUPPORT":50.0,"LURK":82.0,"IGL":50.0},"role_matches":{"LURK":7}}
	Roles.init_profile(legacy)
	assert(legacy["preferred_role"] == "RIFLER" and legacy["role_skills"]["RIFLER"] == 82.0)
	assert(legacy["role_matches"]["RIFLER"] == 7 and not legacy["role_skills"].has("LURK"))
	World.ensure_world(career)
	for p in career["faceit_players"]:
		assert(p["development"]["attributes"].size() == 10)
		assert(p["role_skills"].size() == 5)
		assert(is_equal_approx(float(p["skill"]), Attributes.overall(p["development"])))
	var history_profile: Dictionary={"id":"npc_history","skill":60.0,"day":1}
	var history_data: Dictionary=Attributes.ensure(history_profile,"npc_history")
	for history_day in range(2,1001): Attributes.record_history(history_profile,history_day)
	Attributes.record_history(history_profile,1002)
	Attributes.record_history(history_profile,1001)
	assert(history_data["history_v1"].size()==1002,"Development history must remain complete beyond 36 days.")
	assert(int(history_data["history_v1"][-3]["day"])==1000 and int(history_data["history_v1"][-2]["day"])==1001 and int(history_data["history_v1"][-1]["day"])==1002,"Late snapshots must be inserted in chronological order.")
	assert(Attributes.history_at(history_data,1001)["day"]==1001,"Historical profile lookup must work across a long career.")
	var a := GameData.fresh_career()
	var b := GameData.fresh_career()
	a["skill"] = 50.0
	b["skill"] = 50.0
	var da := Attributes.ensure(a)
	var db := Attributes.ensure(b)
	for key in Attributes.MECHANICS:
		da["attributes"][key] = 80.0
		db["attributes"][key] = 20.0
	for key in Attributes.MENTAL:
		da["attributes"][key] = 20.0
		db["attributes"][key] = 80.0
	assert(Attributes.overall(da) == Attributes.overall(db))
	var first := Simulator.new()
	var second := Simulator.new()
	first.start_match(a, "MIRAGE", 42)
	second.start_match(b, "MIRAGE", 42)
	assert(first._power(0, 0, true, "BALANCED") > second._power(0, 0, true, "BALANCED"))
	var restored: Dictionary = JSON.parse_string(JSON.stringify(career))
	assert(is_equal_approx(Attributes.overall(Attributes.ensure(restored)), float(career["skill"])))
	# JSON may change the last binary digits of a float even at full precision.
	# Training uses 0.001 steps; tolerate only serialization noise, not lost gains.
	var expected_attributes: Dictionary = career["development"]["attributes"]
	var restored_attributes: Dictionary = restored["development"]["attributes"]
	assert(restored_attributes.size() == expected_attributes.size())
	for key in expected_attributes:
		assert(restored_attributes.has(key))
		assert(restored_attributes[key] is float or restored_attributes[key] is int)
		assert(absf(float(restored_attributes[key]) - float(expected_attributes[key])) <= 1e-9, "Attribute changed on JSON round-trip: " + str(key))
	print("PASS: migration, targeted training, map practice, role migration, 1000 NPC profiles, equal-OVR specialization and JSON persistence.")
	quit()
