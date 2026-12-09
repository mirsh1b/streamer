extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const A = preload("res://scripts/player_attributes.gd")
const R = preload("res://scripts/role_system.gd")
const W = preload("res://scripts/faceit_world.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	W.ensure_world(c)
	var counts := {"ORDINARY":0,"PROMISING":0,"TALENT":0,"PRODIGY":0}
	var high := 0
	var sum_ovr := 0.0
	for p in c["faceit_players"]:
		var d := A.ensure(p)
		counts[d["talent_class"]] += 1
		assert(float(d["potential"]) + 0.1 >= A.overall(d))
		high += int(A.overall(d) >= 90.0)
		sum_ovr += A.overall(d)
	assert(counts == {"ORDINARY":900,"PROMISING":78,"TALENT":20,"PRODIGY":2})
	assert(high <= 22)
	var legacy := {"id":"npc_0000","skill":91.0}
	var d := A.ensure(legacy)
	d.erase("talent_version")
	d["potential"] = 100.0
	assert(A.overall(A.ensure(legacy)) < 89.0)
	assert(float(d["potential"]) <= 82.0)
	var ordinary := {"id":"npc_0000","skill":50.0}
	A.ensure(ordinary)
	R.init_profile(ordinary)
	for i in range(5000):
		R.train(ordinary, str(ordinary["preferred_role"]), 0.1)
	assert(R.skill(ordinary,str(ordinary["preferred_role"])) <= 72.01)
	var start := A.overall(ordinary["development"])
	for day in range(2, 366 * 5):
		A.sync_age(ordinary, day)
		A.train_npc(ordinary,"RIFLER",0.15)
	assert(A.overall(ordinary["development"]) >= start - 8.0)
	assert(A.overall(ordinary["development"]) <= 84.01)
	# Stress migration with deliberately inflated legacy NPCs, then check every skill.
	var perfect_slots := 0
	var exceptional := 0
	for p in c["faceit_players"]:
		var profile: Dictionary = p["development"]
		profile["talent_version"] = 1
		for key in A.MECHANICS+A.MENTAL:
			profile["attributes"][key] = 100.0
		for map_name in A.MAPS:
			profile["maps"][map_name] = 100.0
		for role in R.ROLES:
			p["role_skills"][role] = 100.0
	c["talent_balance_v2"] = false
	W.ensure_world(c)
	for p in c["faceit_players"]:
		var profile := A.ensure(p)
		var has_exceptional := false
		for key in A.MECHANICS+A.MENTAL:
			var value := float(profile["attributes"][key])
			assert(value<=A.attribute_limit(profile,key))
			perfect_slots += int(value>=99.5)
			has_exceptional = has_exceptional or value>=95.0
		exceptional += int(has_exceptional)
		for role in R.ROLES:
			assert(float(p["role_skills"][role])<=A.role_limit(profile,role==p["preferred_role"]))
		for map_name in A.MAPS:
			assert(float(profile["maps"][map_name])<=A.map_limit(profile))
	assert(perfect_slots==2 and exceptional<=22)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c))
	W.ensure_world(saved)
	for i in range(1000):
		assert(saved["faceit_players"][i]["development"]["talent_class"] == c["faceit_players"][i]["development"]["talent_class"])
	print("PASS: talent quotas ", counts, "; initial 90+ OVR ", high, "; mean OVR ", sum_ovr / 1000.0, "; migration and specialization bounds.")
	quit()
