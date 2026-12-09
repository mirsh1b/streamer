extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const AC = preload("res://scripts/faceit_anticheat.gd")
const Mod = preload("res://scripts/faceit_moderation.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _initialize() -> void:
	var c:=Data.fresh_career()
	c["player_name"]="QA"
	for i in range(1000):
		c["faceit_players"].append({"id":"npc_%04d"%i,"name":"fictional%d.exe"%i,"elo":1100,"skill":45.0,"country":"EU","history":[],"matches":0})
	AC.initialize(c)
	var initial: int=c["faceit_players"].filter(func(p): return not AC.mode(p).is_empty()).size()
	assert(initial>=5 and initial<=10)
	for day in range(2,366):
		AC.daily(c,day)
		var count: int=c["faceit_players"].filter(func(p): return not AC.mode(p).is_empty()).size()
		assert(count>=5 and count<=10)
	var team: Array=[]
	for i in range(10):
		var p: Dictionary=c["faceit_players"][400+i].duplicate(true)
		p.erase("_ac_mode")
		team.append(p)
	var target:=str(team[5]["id"])
	var honest_kills:=0
	var cheat_kills:=0
	for seed in range(24):
		var clean_job:=Batch.job(team.slice(0,5),team.slice(5,10),"MIRAGE",seed)
		var clean: Dictionary=Sim.new().simulate_match({},"MIRAGE",seed,clean_job["lobby"])
		assert(clean.get("anticheat_evidence",{}).is_empty())
		honest_kills+=int(clean["scoreboard"][5]["kills"])
		var changed: Array=team.duplicate(true)
		changed[5]["_ac_mode"]="RAGE"
		var dirty_job:=Batch.job(changed.slice(0,5),changed.slice(5,10),"MIRAGE",seed)
		var dirty: Dictionary=Sim.new().simulate_match({},"MIRAGE",seed,dirty_job["lobby"])
		assert(dirty.get("anticheat_evidence",{}).has(target))
		assert(not dirty["scoreboard"][5].has("_ac_mode"))
		cheat_kills+=int(dirty["scoreboard"][5]["kills"])
	assert(cheat_kills>honest_kills)
	# Automatic compensation for a verified violation, without a player report.
	var player: Dictionary=c["faceit_players"][405]
	player["_ac_mode"]="RAGE"
	c["day"]=1
	c["elo"]=625
	c["matches"]=1
	c["match_archive"]=[{"number":1,"delta":-25}]
	var result: Dictionary={"won":false,"elo_delta":-25,"anticheat_evidence":{target:{"mode":"RAGE","assisted":20}}}
	Mod.record_player_loss(c,{"ours":[{"id":"you"}],"theirs":[{"id":target}]},result)
	Mod.observe_anticheat(c,result,1,"player:main:1")
	Mod.observe_anticheat(c,result,1,"player:main:1")
	assert(not AC.confirmed(c,target,1))
	Mod.observe_anticheat(c,result,2,"background:2:42")
	assert(AC.confirmed(c,target,2))
	assert(not Mod.banned(c,target,2))
	c=JSON.parse_string(JSON.stringify(c))
	Mod.review(c,4)
	assert(Mod.banned(c,target,4))
	assert(int(c["elo"])==650)
	assert(int(Mod.state(c)["total_refunded_elo"])==25)
	assert(int(c["match_archive"][0]["elo_refunded"])==25)
	Mod.review(c,5)
	assert(int(c["elo"])==650)
	assert(Mod.personal_cases(c)[0]["elo_refund"]==25)
	# A high-performing honest opponent may receive complaints but cannot be banned.
	var honest: String=str(team[6]["id"])
	assert(Mod._submit(c,"you:main",honest,"CHEATING",5))
	assert(Mod._submit(c,"npc_0001",honest,"CHEATING",6))
	assert(Mod._submit(c,"npc_0002",honest,"CHEATING",6))
	Mod.review(c,12)
	assert(not Mod.banned(c,honest,12))
	assert(not AC.confirmed(c,honest,12))
	print("PASS: rare population, actual engine advantage, private evidence, delayed verdict, exact automatic refund, save/reload and honest-player protection; kills clean=",honest_kills," cheated=",cheat_kills)
	quit()
