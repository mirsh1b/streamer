extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Cups = preload("res://scripts/tournaments.gd")
const Pro = preload("res://scripts/pro_career.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	c["faceit_players"][0]["country"] = "PL"
	c["single_region_migrated"] = false
	World.ensure_world(c)
	for p in c["faceit_players"]:
		assert(p["country"] == "EU")
	assert(Rules.social(c)["country"] == "EU")
	assert(Rules.SERVERS.size() == 1 and Rules.REGIONS.size() == 1)
	var s := Cups.state(c)
	assert(Cups.rankings(c).size() == 9)
	c["day"] = 6
	Cups.advance(c)
	assert(s["archive"].size() == 3)
	var prize := 0
	for e in s["events"]:
		assert(e["finished"] and e["matches"].size() == 4 and e["finalists"].size() == 2)
		assert(e["champion"] != e["runner_up"])
		for series in e["matches"]:
			for played_map in series["maps"]:
				assert(int(played_map["engine_version"]) == 2)
				assert(int(played_map["round_count"]) == int(played_map["a"]) + int(played_map["b"]))
		var final: Dictionary = e["matches"][3]
		assert(maxi(final["a_maps"], final["b_maps"]) == 2)
		prize += int(e["prize"])
	var paid := 0
	for club in s["clubs"].values():
		paid += int(club["prize"])
	assert(paid == prize)
	Cups.advance(c)
	assert(s["archive"].size() == 3)
	c["day"] = 20
	Cups.advance(c)
	assert(s["archive"].size() == 6 and s["edition"] == 2)
	var player := Data.fresh_career()
	player["skill"] = 90.0
	player["elo"] = 1600
	var p := Pro.state(player)
	p["contract"] = {"tag":"POL","tier":"T3","start":1,"end":100,"daily":20}
	p["confidence"] = 100
	Cups.state(player)
	player["day"] = 6
	Cups.advance(player)
	assert(int(p["matches"]) >= 2)
	assert(int(player["elo"]) == 1600 and int(player["matches"]) == 0)
	assert(int(Cups.state(player)["player_prize"]) > 0)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(player))
	Cups.advance(restored)
	assert(Cups.state(restored)["archive"].size() == 3)
	print("PASS: single EU region, cup schedule, BO3 final, prizes, club rankings, player appearance, no duplicate processing and save round trip.")
	quit()
