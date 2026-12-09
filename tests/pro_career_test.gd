extends SceneTree

const GameData = preload("res://scripts/game_data.gd")
const Pro = preload("res://scripts/pro_career.gd")
const Save = preload("res://scripts/save_manager.gd")

func _initialize() -> void:
	var c := GameData.fresh_career()
	var s := Pro.state(c)
	Pro.scout(c)
	assert(s["invitations"].is_empty())
	c["elo"] = 2100
	c["skill"] = 90.0
	c["matches"] = 15
	Pro.scout(c)
	assert(s["invitations"].size() == 2)
	var tag := str(s["invitations"][0]["tag"])
	assert(Pro.team(tag)["tier"] == "T3")
	assert(not Pro.sign(c))
	assert(Pro.start_trial(c, tag))
	assert(not Pro.start_trial(c, tag))
	var good := {"player_rating": 1.2, "won": true, "opponent": "TEST", "map": "MIRAGE", "our_score": 13, "enemy_score": 8}
	var bad := {"player_rating": 0.5, "won": false, "opponent": "TEST", "map": "MIRAGE", "our_score": 4, "enemy_score": 13}
	for i in range(3):
		Pro.record(c, true, good)
	assert(s["trial"]["offer"])
	assert(Pro.sign(c))
	assert(not Pro.sign(c))
	assert(s["contract"]["tier"] == "T3")
	c["day"] += 7
	Pro.tick(c)
	assert(int(s["balance"]) == 140)
	Pro.tick(c)
	assert(int(s["balance"]) == 140)
	var elo := int(c["elo"])
	var matches := int(c["matches"])
	assert(Pro.play(c, false, 42))
	assert(int(c["elo"]) == elo and int(c["matches"]) == matches)
	assert(int(s["matches"]) == 1 and int(s["appearances"]["T3"]) == 1)
	assert(s["history"].size() == 4)
	for i in range(15):
		if int(s["bench_since"]) > 0:
			break
		Pro.record(c, false, bad)
	assert(int(s["bench_since"]) > 0)
	assert(not Pro.play(c, false, 42))
	for i in range(8):
		c["day"] += 1
		Pro.tick(c, 6)
	assert(int(s["bench_since"]) == 0)
	s["appearances"]["T3"] = 15
	s["invitations"] = []
	s["next_scout"] = c["day"]
	Pro.scout(c)
	tag = str(s["invitations"][0]["tag"])
	assert(Pro.team(tag)["tier"] == "T2")
	assert(Pro.start_trial(c, tag))
	for i in range(3):
		Pro.record(c, true, good)
	var balance := int(s["balance"])
	assert(Pro.sign(c))
	assert(s["contract"]["tier"] == "T2" and int(s["balance"]) == balance)
	s["appearances"]["T2"] = 20
	s["next_scout"] = c["day"]
	Pro.scout(c)
	tag = str(s["invitations"][0]["tag"])
	assert(Pro.team(tag)["tier"] == "T1")
	assert(Pro.start_trial(c, tag))
	for i in range(3):
		Pro.record(c, true, good)
	assert(Pro.sign(c))
	assert(s["contract"]["tier"] == "T1")
	var saves := Save.new()
	saves.save_path = "user://pro_test_%d.json" % Time.get_ticks_usec()
	assert(saves.save_career(c))
	var loaded := saves.load_career()
	assert(Pro.state(loaded)["contract"]["tier"] == "T1")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves.save_path))
	saves.free()
	c["day"] = int(s["contract"]["end"])
	Pro.tick(c)
	assert(s["contract"].is_empty())
	print("PASS: scouting gates, trial, contract, salary, official simulation, bench, recovery, transfers to T1, save and expiry.")
	quit()
