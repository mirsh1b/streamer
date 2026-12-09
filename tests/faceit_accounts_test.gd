extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const World = preload("res://scripts/faceit_world.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Progress = preload("res://scripts/career_progress.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Balance = preload("res://scripts/elo_balance.gd")

func _total_elo(c: Dictionary) -> int:
	var total := int(Balance.snapshot(c["faceit_players"])["total_elo"]) + int(c["elo"])
	for a in Accounts.state(c)["npc"].values():
		total += int(a["elo"])
	return total

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	assert(Accounts.rename_first(c, "Main_Test"))
	c["elo"] = 2350
	c["matches"] = 60
	c["wins"] = 40
	c["faceit_history"] = [{"kills": 24, "deaths": 12}]
	var main_skill := float(c["skill"])
	assert(Accounts.create(c, "Alt_Test"))
	assert(c["elo"] == 650 and c["matches"] == 0 and c["faceit_history"].is_empty())
	assert(float(c["skill"]) == main_skill and c["player_name"] == "ROOKIE")
	assert(Rules.social(c)["friends"].is_empty())
	assert(World.player_profile(c)["name"] == "Alt_Test")
	assert(Accounts.primary(c, "elo") == 2350)
	assert(Accounts.primary(c, "matches") == 60)
	assert(not Accounts.create(c, "alt_test"))
	c["elo"] = 720
	c["matches"] = 3
	assert(Accounts.create(c, "Third_Test"))
	assert(not Accounts.create(c, "Fourth_Test"))
	assert(Accounts.switch(c, "main"))
	assert(c["elo"] == 2350 and c["matches"] == 60 and c["wins"] == 40)
	assert(c["faceit_history"].size() == 1)
	assert(Accounts.switch(c, "alt_1"))
	assert(c["elo"] == 720 and c["matches"] == 3)
	var s := Accounts.state(c)
	assert(s["npc"].size() > 0 and s["npc"].size() <= Accounts.NPC_LIMIT)
	var id: String = s["npc"].keys()[0]
	var alias := World.profile(c, id)
	var owner_id := Accounts.owner_id(id)
	var person := World.profile(c, owner_id)
	assert(alias["skill"] == person["skill"] and alias["id"] != person["id"])
	assert(int(alias["matches"]) == 10 and alias["history"].size() == 10)
	assert(int(alias["history"][0]["engine_version"]) == 2)
	# Detection depends on genuine performance, not a forced synthetic K/D.
	assert(Accounts.suspected(alias, {"count": 10, "kd": 1.6, "rating": 1.3}) == (int(alias["elo"]) <= 1800))
	assert(not Accounts.investigate(c, id, false))
	Rules.social(c)["rivals"][id] = {"played": 1, "wins": 0}
	assert(Accounts.investigate(c, id, false))
	assert(not Accounts.investigate(c, id, false))
	var social := Rules.social(c)
	social["shared_matches"][id] = {"played":6,"wins":5,"recent":[],"conflicts":0}
	social["bonds"][id] = {"trust":85}
	social["friend_requests"][id] = {"status":"INCOMING","due":int(c["day"])+3}
	assert(Rules.respond_friend(c,id,true))
	var found := not str(Accounts.investigation(c, id)["revealed"]).is_empty()
	for day in range(2, 31):
		if found:
			break
		c["day"] = day
		assert(Accounts.investigate(c, id, true))
		found = not str(Accounts.investigation(c, id)["revealed"]).is_empty()
	assert(found and Accounts.investigation(c, id)["revealed"] == owner_id)
	Rules.set_friend(c, owner_id, true)
	assert(not Rules.is_friend(c,owner_id))
	assert(World.make_lobby(c,[id,owner_id],"MIRAGE",42,-1).is_empty())
	var lobby := World.make_lobby(c, [id], "MIRAGE", 42, -1)
	assert(lobby["ours"].size() == 5 and lobby["theirs"].size() == 5)
	var seen := {}
	for member in lobby["ours"] + lobby["theirs"]:
		var key := Accounts.owner_id(str(member["id"]))
		assert(not seen.has(key))
		seen[key] = true
	assert(lobby["ours"][1]["id"] == id)
	var previous_matches := int(s["npc"][id]["matches"])
	var main_matches := int(person["matches"])
	var result := Sim.new().simulate_match(c, "MIRAGE", 42, lobby)
	var total_before := _total_elo(c)
	Progress.apply_faceit_result(c, lobby, result)
	assert(_total_elo(c) == total_before, "Account-aware match settlement must conserve Elo.")
	assert(int(s["npc"][id]["matches"]) == previous_matches + 1)
	assert(int(person["matches"]) == main_matches)
	assert(int(c["matches"]) == 4)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	World.ensure_world(restored)
	assert(Accounts.active_id(restored) == "alt_1")
	assert(Accounts.switch(restored, "main"))
	assert(restored["elo"] == 2350 and restored["matches"] == 60)
	assert(World.profile(restored, id)["matches"] == previous_matches + 1)
	assert(Accounts.switch(restored, "alt_1"))
	assert(restored["matches"] == 4)
	assert(Accounts.set_avatar(restored,7))
	assert(Accounts.set_local_pin(restored,"","1234"))
	Accounts.sign_out(restored)
	assert(not Accounts.signed_in(restored))
	assert(not Accounts.sign_in(restored,"alt_1","9999"))
	assert(Accounts.sign_in(restored,"alt_1","1234"))
	assert(Accounts.avatar_choice(restored)==7)
	assert(Accounts.sign_in(restored,"main",""))
	assert(Accounts.avatar_choice(restored)==-1 and restored["elo"]==2350)
	assert(Accounts.sign_in(restored,"alt_1","1234"))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(restored))
	assert(Accounts.avatar_choice(saved)==7)
	Accounts.sign_out(saved)
	assert(not Accounts.sign_in(saved,"alt_1",""))
	assert(Accounts.sign_in(saved,"alt_1","1234"))
	print("PASS: three isolated accounts, shared identity, NPC alias stats, investigation cooldown, unique lobby owners and JSON migration.")
	quit()
