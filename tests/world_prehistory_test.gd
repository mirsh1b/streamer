extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Prehistory = preload("res://scripts/world_prehistory.gd")

func _initialize() -> void:
	_check_invalid_cache()
	var c := Data.fresh_career()
	World.ensure_world(c)
	var archive: Dictionary = c["world_prehistory"]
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
	World.ensure_world(restored)
	assert(int(restored["world_prehistory"]["match_count"]) == int(archive["match_count"]))
	assert(int(restored["faceit_players"][0]["matches"]) == int(c["faceit_players"][0]["matches"]))
	var independent := Data.fresh_career()
	World.ensure_world(independent)
	assert(independent["world_prehistory"]["match_count"] == archive["match_count"])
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
	print("PASS: ", archive["match_count"], " full maps, ", rounds, " rounds, authentic lifetime counts, shared identities, Elo ledger, cache isolation.")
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

func _check_invalid_cache() -> void:
	var key := "regression_%d" % Time.get_ticks_usec()
	var path := "user://world_prehistory_%s.bin" % key
	var players: Array = []
	players.resize(World.POPULATION)
	var fixtures := [
		{"key":key},
		{"key":key,"players":players,"archive":{}},
		{"key":key,"players":players,"aliases":{},"archive":{"version":Prehistory.VERSION}},
		{"key":key,"players":players,"aliases":{},"archive":{"version":Prehistory.VERSION,"maps":null}}
	]
	for payload in fixtures:
		var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		assert(file != null)
		file.store_var(payload, false)
		file.close()
		var result := Prehistory._read_cache(key)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		assert(result.is_empty(), "Malformed cache accepted")
	print("PASS: incomplete cache payloads rejected without loading invalid fields.")
