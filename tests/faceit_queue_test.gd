extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Clock = preload("res://scripts/career_calendar.gd")
const UI = preload("res://scripts/interface_ui.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Live = preload("res://scripts/live_faceit.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")
const Activity = preload("res://scripts/npc_activity.gd")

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
	# Shared queue is persistent and never admits merely online NPCs.
	clock["minute"] = 1080
	Queue.refresh(c,1,1080,[],[])
	assert(Queue.count(c)>0)
	var rows: Dictionary = Queue.state(c)["entries"]
	var joined := int(Queue.state(c)["joined"])
	Queue.refresh(c,1,1080,[],[])
	assert(int(Queue.state(c)["joined"])==joined)
	var first := str(rows.keys()[0])
	assert(Rules.presence(c,first)==Queue.STATUS)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Queue.queued(restored,first))
	Queue.refresh(restored,1,1080,[],[first])
	assert(not Queue.queued(restored,first))
	var diagnostics: Dictionary = {}
	var shared := World.make_lobby(c,[],"MIRAGE",123,999999,true,[],diagnostics)
	assert(not shared.is_empty())
	assert(int(diagnostics.get("queued",-1))==Queue.count(c))
	assert(int(diagnostics.get("compatible",-1))>=9 and int(diagnostics["compatible"])<=Queue.count(c),"Displayed pool must count real eligible ordinary owners")
	for member in shared["ours"]+shared["theirs"]:
		if member["id"]!="you": assert(Queue.queued(c,str(member["id"])))
	# A declined participant leaves; non-decliners stay. Find deterministic
	# nonce rather than changing the production probability.
	var invitation := shared.duplicate(true)
	var rejected: Array = []
	for serial in range(250):
		var trial := {"shared_faceit_queue":Queue.state(c).duplicate(true)}
		Queue.state(trial)["serial"] = serial
		rejected = Queue.invite(trial,invitation,1,1080)
		if rejected.is_empty(): continue
		for member in invitation["ours"]+invitation["theirs"]:
			var id := str(member["id"])
			if id!="you": assert(Queue.queued(trial,id)==(not id in rejected))
		break
	assert(not rejected.is_empty())
	var before := Queue.count(c)
	Queue.begin_human(c,[],1080)
	Queue.reserve_human(c,shared,false)
	var reserved_id := str(shared["theirs"][0]["id"])
	assert(Rules.presence(c,reserved_id)=="FACEIT ACCEPTED")
	Queue.release_human(c)
	assert(Queue.count(c)==before and Queue.queued(c,reserved_id))
	Queue.begin_human(c,[],1080)
	Queue.reserve_human(c,shared,false)
	World.claim_shared(c,shared)
	Queue.reserve_human(c,shared,true)
	assert(Rules.presence(c,reserved_id)=="IN MATCH")
	Queue.release_human(c)
	assert(Queue.count(c)==before-9)
	for member in shared["ours"]+shared["theirs"]:
		assert(not Queue.queued(c,str(member["id"])))
	Queue.refresh(c,1,1080,World.live_ids(c),[])
	assert(Queue.count(c)==before-9)
	# Future time / unavailable / expired entries are removed.
	var expired := str(Queue.state(c)["entries"].keys()[0])
	Queue.state(c)["entries"][expired]["until"] = 1081
	Queue.refresh(c,1,1082,[],[])
	assert(not Queue.queued(c,expired))
	var penalty_start := Queue.stamp(1,1080)
	Queue.leave(c,"you",penalty_start,30)
	assert(Queue.cooldown_remaining(c,"you",penalty_start)==30)
	assert(Queue.cooldown_remaining(c,"you",penalty_start+29)==1)
	assert(Queue.cooldown_remaining(c,"you",penalty_start+30)==0)
	print("PASS: shared queue arrivals, save/reload, waiting status, exclusions, refusal, claim, cancellation and 30-minute player cooldown")
	quit()
