extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Live = preload("res://scripts/live_faceit.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	var clock := Clock.state(c)
	for hour in range(24):
		clock["minute"] = hour * 60
		assert(Rules.search_ranges(c)[0] == (2000 if hour >= 22 or hour < 8 else 100))
		assert(Rules.search_ranges(c).back() == 999999)
	assert(UI.event_text("Searching · ELO ±3500 · 8s", "ru") == "Поиск · ELO ±3500 · 8 с")
	assert(UI.event_text("Searching · open range · 12s", "ru") == "Поиск · любой ELO · 12 с")
	clock["minute"] = 120
	assert(Clock.reason(c,"FACEIT").is_empty())
	assert(not Clock.reason(c,"TRAINING").is_empty())
	clock["energy"] = 0
	assert(not Clock.reason(c,"FACEIT").is_empty())
	clock["energy"] = 100
	World.ensure_world(c)
	c["elo"] = 2000
	clock = Clock.state(c)
	clock["minute"] = 1080
	var available: Array = []
	for p in c["faceit_players"]:
		if Rules.available(c,str(p["id"]),1,1080) and not Moderation.banned(c,str(p["id"]),1) and not World.potential_account_buyer(p):
			available.append(p)
	assert(available.size() >= 100, "Evening fixture requires at least 100 eligible NPCs")
	for i in range(available.size()):
		available[i]["elo"] = 2000 if i < 80 else 4000
	var blocked_id := str(available[0]["id"])
	Rules.set_restriction(c,blocked_id,"blocked",true)
	var narrow := World.make_lobby(c,[],"MIRAGE",42,100)
	assert(narrow.get("ours",[]).size()==5 and narrow.get("theirs",[]).size()==5)
	for p in narrow["ours"]+narrow["theirs"]:
		assert(absi(int(p["elo"])-2000)<=100)
	var mixed := 0
	var max_gap := 0.0
	for seed_value in range(20):
		var lobby := World.make_lobby(c,[],"MIRAGE",seed_value,999999)
		assert(lobby.get("ours",[]).size()==5 and lobby.get("theirs",[]).size()==5)
		var owners := {}
		var elite := false
		for p in lobby["ours"]+lobby["theirs"]:
			var owner := Accounts.owner_id(str(p["id"]))
			assert(not owners.has(owner) and owner != blocked_id)
			owners[owner] = true
			elite = elite or int(p["elo"]) >= 4000
		if elite:
			mixed += 1
		max_gap = maxf(max_gap,absf(float(lobby["our_avg"])-float(lobby["enemy_avg"])))
	assert(mixed > 0, "Open range must admit distant Elo beyond the nearest 80")
	print("PASS: open pool mixed 2000/4000 in ",mixed,"/20 lobbies; max team-average gap=",max_gap)
	clock["minute"] = 120
	var night_available: Array = []
	for p in c["faceit_players"]:
		if Rules.available(c,str(p["id"]),1,120) and not Moderation.banned(c,str(p["id"]),1) and not World.potential_account_buyer(p):
			night_available.append(p)
	print("Night fixture available=",night_available.size())
	assert(night_available.size() >= 10)
	for i in range(night_available.size()):
		night_available[i]["elo"] = 2000 if i%2==0 else 4000
	var night_mixed := 0
	for seed_value in range(20):
		var lobby := World.make_lobby(c,[],"MIRAGE",seed_value,2000)
		if lobby.is_empty():
			continue
		for p in lobby["ours"]+lobby["theirs"]:
			if int(p["elo"]) >= 4000:
				night_mixed += 1
				break
	assert(night_mixed > 0,"Night fixture should admit 4000 Elo into a 2000 Elo lobby")
	print("PASS: night mixed lobbies=",night_mixed,"/20; fatigue and energy restrictions retained")
	quit()
