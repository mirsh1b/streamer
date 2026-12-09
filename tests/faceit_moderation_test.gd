extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Mod = preload("res://scripts/faceit_moderation.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Calendar = preload("res://scripts/career_calendar.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var aliases: Dictionary = Accounts.state(c)["npc"]
	assert(not aliases.is_empty())
	var id := str(aliases.keys()[0])
	var owner := Accounts.owner_id(id)
	var social := Rules.social(c)
	social["rivals"][id] = {"played": 1, "wins": 0}
	social["moderation_encounters"] = {id: 1}
	assert(not Accounts.can_investigate(c, id, "ASK"))
	assert(Accounts.investigate_method(c, id, "HISTORY"))
	assert(not Accounts.investigate_method(c, id, "STYLE"))
	social["shared_matches"][id] = {"played":6,"wins":5,"recent":[],"conflicts":0}
	social["bonds"][id] = {"trust":85}
	social["friend_requests"][id] = {"status":"INCOMING","due":int(c["day"])+3}
	assert(Rules.respond_friend(c,id,true))
	for day in range(2, 60):
		if not str(Accounts.investigation(c, id)["revealed"]).is_empty():
			break
		c["day"] = day
		assert(Accounts.investigate_method(c, id, "STYLE" if day % 3 == 0 else ("CONTACTS" if day % 3 == 1 else "ASK")))
	assert(Accounts.investigation(c, id)["revealed"] == owner)
	assert(Accounts.investigation(c, id)["confidence"] == 100)
	var day := int(c["day"])
	social["moderation_encounters"][id] = day
	assert(Mod.submit_player(c, id, "SMURFING"))
	assert(not Mod.submit_player(c, id, "SMURFING"))
	assert(not Mod.submit_player(c, "you", "SMURFING"))
	assert(Mod._submit(c, "npc_0001", id, "SMURFING", day))
	assert(Mod._submit(c, "npc_0002", id, "SMURFING", day + 1))
	Mod.review(c, day + 2)
	assert(Mod.personal_cases(c)[0]["status"] == "PENDING")
	Mod.review(c, day + 3)
	assert(Mod.personal_cases(c)[0]["status"] != "PENDING")
	var rng := RandomNumberGenerator.new()
	rng.seed = 182713
	var sanctions := 0
	for j in range(50000):
		sanctions += int(rng.randf() < Mod.BAN_CHANCE)
	assert(sanctions > 100 and sanctions < 400)
	assert(not Mod._verified(c, "npc_0000", "SMURFING"))
	assert(not Mod._verified(c, id, "CHEATING"))
	assert(Mod._verified(c, id, "SMURFING"))
	# Exercise the actual review branch deterministically, without changing production odds.
	var forced := Data.fresh_career()
	World.ensure_world(forced)
	var key := Mod._case_key(id, "SMURFING")
	var serial := 1
	while serial < 10000:
		rng.seed = ("%s/%d/%d" % [key, serial, 4]).hash()
		if rng.randf() < Mod.BAN_CHANCE:
			break
		serial += 1
	assert(serial < 10000)
	Mod.state(forced)["serial"] = serial - 1
	assert(Mod._submit(forced, "npc_0000", id, "SMURFING", 1))
	assert(Mod._submit(forced, "npc_0001", id, "SMURFING", 2))
	assert(Mod._submit(forced, "npc_0002", id, "SMURFING", 2))
	Mod.review(forced, 4)
	assert(Mod.banned(forced, id, 4))
	assert(Mod.state(forced)["total_bans"] == 1)
	Mod.review(forced, 4)
	assert(Mod.state(forced)["total_bans"] == 1)
	Mod.state(c)["bans"][owner] = day + 10
	c["day"] = day + 4
	assert(Mod.banned(c, id) and Mod.banned(c, owner))
	assert(World.make_lobby(c, [id], "MIRAGE", 42).is_empty())
	var lobby := World.make_lobby(c, [], "MIRAGE", 42)
	for p in lobby["ours"] + lobby["theirs"]:
		assert(Accounts.owner_id(str(p["id"])) != owner)
	Mod.state(c)["bans"]["you"] = day + 10
	assert(World.make_lobby(c, [], "MIRAGE", 42).is_empty())
	assert(not Calendar.reason(c, "FACEIT").is_empty())
	assert(Accounts.create(c, "Mod_Test_Alt"))
	assert(Mod.banned(c, "you"))
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Mod.banned(restored, "you"))
	assert(not Mod.banned(restored, "you", day + 10))
	print("PASS: staged investigation, report cooldown, independent reporters, delayed review, rare sanction rate, ban enforcement, account switching and save.")
	quit()
