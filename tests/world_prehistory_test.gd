extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Prehistory = preload("res://scripts/world_prehistory.gd")
const AimHistory = preload("res://tests/aim_zero_history_test.gd")

func _initialize() -> void:
	AimHistory.verify_zero_start()
	var first_start := Time.get_ticks_msec()
	var c := Data.fresh_career()
	World.ensure_world(c)
	var archive: Dictionary = c["world_prehistory"]
	var first_ms := Time.get_ticks_msec()-first_start
	var aim_first := AimHistory.verify(c)
	print("AIM HISTORY FIRST ",JSON.stringify(aim_first))
	assert(not str(archive.get("generation_seed","")).is_empty())
	assert(World.roster_complete(c["faceit_players"],c))
	assert(int(archive["match_count"])==Prehistory.expected_match_count(c["faceit_players"],Accounts.state(c)["npc"]))
	_check_rotating_byes()
	assert(Prehistory.complete(archive, c["faceit_players"], Accounts.state(c)["npc"]))
	var malformed_archive := archive.duplicate()
	malformed_archive.erase("maps")
	assert(not Prehistory.complete(malformed_archive, c["faceit_players"], Accounts.state(c)["npc"]))
	var malformed_players: Array = c["faceit_players"].duplicate()
	malformed_players[0] = {"matches":20,"history":null}
	assert(not Prehistory.complete(archive, malformed_players, Accounts.state(c)["npc"]))
	var ratings: Dictionary = archive["seed_ratings"].duplicate()
	var counts := {}
	var rounds := 0
	var seen := {}
	for game in archive["maps"]:
		assert(not seen.has(game["id"]))
		seen[game["id"]] = true
		assert(game["rows"].size() == 10 and int(game["rounds"]) == int(game["a"]) + int(game["b"]))
		var owners := {}
		var kills := 0
		var deaths := 0
		var delta := 0
		for row in game["rows"]:
			var id := str(row["id"])
			var owner := Accounts.owner_id(id)
			assert(not owners.has(owner))
			owners[owner] = true
			assert(int(row["engine_version"]) == 2 and int(row["elo_before"]) == int(ratings[id]))
			ratings[id] += int(row["elo_delta"])
			assert(int(ratings[id]) == int(row["elo_after"]) and int(ratings[id]) >= 400)
			counts[id] = int(counts.get(id, 0)) + 1
			delta += int(row["elo_delta"])
			kills += int(row["kills"])
			deaths += int(row["deaths"])
		assert(kills == deaths and delta == 0)
		rounds += int(game["rounds"])
	assert(rounds == int(archive["rounds"]))
	for p in c["faceit_players"] + Accounts.state(c)["npc"].values():
		var id := str(p["id"])
		if id=="npc_900130":
			assert(int(p["matches"])==0 and int(p["elo"])==650 and p["history"].is_empty())
			assert(not counts.has(id))
			continue
		assert(int(p["matches"]) == int(counts[id]) and int(p["elo"]) == int(ratings[id]))
		assert(p["history"].size() == mini(20, int(counts[id])))
		for row in p["history"]:
			assert(seen.has(row["prehistory_id"]))
	assert(int(c["day"]) == 1 and int(c["matches"]) == 0 and int(c["elo"]) == 650)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	# Godot JSON decodes numbers as floats. Compare the entire persisted
	# ledger in its decoded representation, not int-vs-float JSON spelling.
	var expected_maps := JSON.stringify(JSON.parse_string(JSON.stringify(archive["maps"])),"",true,true)
	World.ensure_world(restored)
	assert(restored["world_prehistory"]["aim"]==JSON.parse_string(JSON.stringify(archive["aim"])))
	assert(AimHistory.verify(restored)["matches"]==aim_first["matches"])
	assert(restored["world_prehistory"]["generation_seed"]==archive["generation_seed"])
	assert(JSON.stringify(restored["world_prehistory"]["maps"],"",true,true)==expected_maps,"Reload changed the persisted prehistory match ledger")
	assert(int(restored["world_prehistory"]["match_count"]) == int(archive["match_count"]))
	assert(int(restored["faceit_players"][0]["matches"]) == int(c["faceit_players"][0]["matches"]))
	var independent := Data.fresh_career()
	var second_start := Time.get_ticks_msec()
	World.ensure_world(independent)
	var other: Dictionary = independent["world_prehistory"]
	var aim_second := AimHistory.verify(independent)
	assert(aim_first["seed"]!=aim_second["seed"] and archive["aim"]["maps"]!=other["aim"]["maps"])
	print("AIM HISTORY SECOND ",JSON.stringify(aim_second))
	assert(other["match_count"] == archive["match_count"])
	assert(Prehistory.complete(other,independent["faceit_players"],Accounts.state(independent)["npc"]))
	assert(other["generation_seed"] != archive["generation_seed"],"New careers reused a generation seed")
	assert(other["maps"] != archive["maps"],"New careers reused match history")
	var changed_elos := 0
	for i in range(World.POPULATION):
		if int(c["faceit_players"][i]["elo"])!=int(independent["faceit_players"][i]["elo"]): changed_elos+=1
	assert(changed_elos>0,"New careers reused NPC Elo")
	print("PASS: unique careers, seeds ",archive["generation_seed"]," / ",other["generation_seed"],"; changed NPC Elo=",changed_elos,"; first_ms=",first_ms," second_ms=",Time.get_ticks_msec()-second_start,"; rounds=",archive["rounds"]," / ",other["rounds"])
	c["faceit_players"][0]["elo"] = 9999
	assert(int(independent["faceit_players"][0]["elo"]) != 9999)
	World.ensure_world(c)
	assert(int(c["faceit_players"][0]["elo"]) == 9999)
	# Old-slot upgrade must preserve existing identity records and not add twice.
	var legacy: Dictionary = independent.duplicate(true)
	legacy["faceit_players"] = legacy["faceit_players"].slice(0,1000)
	legacy.erase("streamer_expansion_v1")
	legacy.erase("roster_expansion_v1")
	var old_rows: Array = legacy["faceit_players"].duplicate(true)
	World.ensure_world(legacy)
	assert(legacy["faceit_players"].size()==World.POPULATION)
	for i in range(1000):
		assert(legacy["faceit_players"][i]==old_rows[i])
	for i in range(1000,World.POPULATION):
		assert(legacy["faceit_players"][i]["matches"]==0)
		assert(legacy["faceit_players"][i]["history"].is_empty())
	World.ensure_world(legacy)
	assert(legacy["faceit_players"].size()==World.POPULATION)
	print("PASS: ", archive["match_count"], " full maps, ", rounds, " rounds, authentic lifetime counts, shared identities, Elo ledger, independent careers.")
	quit()


func _check_rotating_byes() -> void:
	for n in [21,23,29,30,31,1153]:
		var players: Array=[]
		var played := {}
		for i in range(n):
			var id := "test_%04d"%i
			players.append({"id":id,"elo":650+i})
			played[id]=0
		for wave in range(Prehistory.MAIN_WAVES):
			var seen := {}
			var groups := Prehistory._main_groups(players,wave)
			assert(groups.size()==floori(float(n)/10.0))
			for group in groups:
				assert(group.size()==10)
				for p in group:
					assert(not seen.has(p["id"]))
					seen[p["id"]]=true
					played[p["id"]]+=1
		var low := Prehistory.MAIN_WAVES-ceili(float(Prehistory.MAIN_WAVES*(n%10))/float(n))
		for count in played.values(): assert(count>=low and count<=Prehistory.MAIN_WAVES)
	print("PASS: arbitrary roster sizes and rotating prehistory byes")
