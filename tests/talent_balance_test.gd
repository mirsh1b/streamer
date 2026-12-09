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
		assert(float(d["potential"]) >= A.overall(d))
		high += int(A.overall(d) >= 90.0)
		sum_ovr += A.overall(d)
	assert(counts == {"ORDINARY":900,"PROMISING":78,"TALENT":20,"PRODIGY":2})
	assert(high <= 22)
	var legacy := {"id":"npc_0000","skill":91.0}
	var d := A.ensure(legacy)
	d.erase("talent_version")
	d["potential"] = 100.0
	assert(A.overall(A.ensure(legacy)) == 91.0)
	assert(float(d["potential"]) >= 91.0)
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
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c))
	W.ensure_world(saved)
	for i in range(1000):
		assert(saved["faceit_players"][i]["development"]["talent_class"] == c["faceit_players"][i]["development"]["talent_class"])
	print("PASS: talent quotas ", counts, "; initial 90+ OVR ", high, "; mean OVR ", sum_ovr / 1000.0, "; migration and specialization bounds.")
	quit()
