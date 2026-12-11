extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const AC = preload("res://scripts/faceit_anticheat.gd")
const Mod = preload("res://scripts/faceit_moderation.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _initialize() -> void:
	_population_and_effects()
	_report_regression()
	_evidence_dates_regression()
	var c:=Data.fresh_career()
	c["player_name"]="QA"
	for i in range(1000):
		c["faceit_players"].append({"id":"npc_%04d"%i,"name":"fictional%d.exe"%i,"elo":1100,"skill":45.0,"country":"EU","history":[],"matches":0})
	AC.initialize(c)
	var initial: int=c["faceit_players"].filter(func(p): return not AC.mode(p).is_empty()).size()
	assert(initial>=5 and initial<=10)
	var active_sum := 0
	for day in range(2,366):
		AC.daily(c,day)
		var count: int=c["faceit_players"].filter(func(p): return not AC.mode(p).is_empty()).size()
		assert(count>=0 and count<=10)
		active_sum+=count
	assert(float(active_sum)/364.0>=3.0 and float(active_sum)/364.0<=10.0)
	print("AC population 1000, annual average=",float(active_sum)/364.0)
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
	# A second offense is a fresh episode, not a recycled conviction.
	var expiry := Mod.ban_until(c,target,12)
	assert(expiry==49)
	player=Accounts.owner(c,target)
	assert(not AC.relapse_eligible(player,expiry+13))
	assert(AC.relapse_eligible(player,expiry+14))
	Mod.observe_anticheat(c,result,20,"during-ban")
	assert(not AC.confirmed(c,target,20))
	c["day"]=expiry+14
	player["_ac_mode"]="RAGE"
	Mod.observe_anticheat(c,result,expiry+14,"new-offense:1")
	assert(not AC.confirmed(c,target,expiry+14))
	assert(int(c["anticheat_evidence"][target]["matches"])==1)
	Mod.observe_anticheat(c,result,expiry+15,"new-offense:2")
	assert(AC.confirmed(c,target,expiry+15))
	c=JSON.parse_string(JSON.stringify(c))
	c["day"]=expiry+17
	Mod.review(c,expiry+17)
	assert(int(Accounts.owner(c,target)["_ac_convictions"])==2)
	assert(Mod.ban_until(c,target,expiry+17)==expiry+17+90)
	assert(int(c["elo"])==650 and int(Mod.state(c)["total_refunded_elo"])==25)
	print("PASS: post-ban fresh evidence, 90-day recidivism, no repeat refund")
	print("PASS: rare population, actual engine advantage, private evidence, delayed verdict, exact automatic refund, save/reload and honest-player protection; kills clean=",honest_kills," cheated=",cheat_kills)
	quit()

func _population_and_effects() -> void:
	var c := {"player_name":"AC_1300","day":1,"faceit_players":[]}
	for i in range(1155):
		c["faceit_players"].append({"id":"npc_%04d"%i,"population_slot":i,"npc_category":"FACEIT"})
	var new_eligible := 0
	for i in range(145):
		var p := {"id":"npc_%d"%(900155+i),"population_slot":1155+i,"npc_category":"FACEIT"}
		c["faceit_players"].append(p)
		new_eligible+=int(AC.eligible(p))
	assert(AC.population_cap(c)==13 and new_eligible>0 and new_eligible<145)
	var generation_eligible := 0
	for i in range(1000,1100):
		generation_eligible+=int(AC.eligible({"id":"npc_%04d"%i,"population_slot":5,"debut_day":30,"generation_v2":{},"npc_category":"FACEIT"}))
	assert(generation_eligible>0 and generation_eligible<100)
	assert(not AC.eligible({"id":"you","_ac_mode":"RAGE"}))
	assert(AC.mode({"id":"you","_ac_mode":"RAGE"}).is_empty())
	assert(not AC.eligible({"id":"npc_900155","public_handle":"real reference","_ac_mode":"RAGE"}))
	AC.initialize(c)
	var initial: int=c["faceit_players"].filter(func(p): return not AC.mode(p).is_empty()).size()
	assert(initial>=7 and initial<=13)
	var sum := 0
	for day in range(2,366):
		AC.daily(c,day)
		var active: int=c["faceit_players"].filter(func(p): return not AC.mode(p).is_empty()).size()
		assert(active<=13)
		sum+=active
	assert(float(sum)/364.0>=4.0)
	# Exercise the real random relapse path with a cohort in an otherwise
	# protected population. The ban and cooldown are hard constraints.
	var relapse := {"player_name":"AC_RELAPSE","day":1,"faceit_players":[],"anticheat_seeded_v1":true}
	for i in range(1000):
		var p := {"id":"npc_%d"%(900155+i),"public_handle":"reference"}
		if i<8:
			p.erase("public_handle")
			p["_ac_convictions"]=1
			p["_ac_banned_until"]=45
		relapse["faceit_players"].append(p)
	var returned := false
	for day in range(1,366):
		AC.daily(relapse,day)
		for p in relapse["faceit_players"].slice(0,8):
			if day<59: assert(AC.mode(p).is_empty())
			elif not AC.mode(p).is_empty(): returned=true
	assert(returned)
	var v := AC.EFFECTS_VERSION
	assert(AC.combat_bonus("WH",0,true,"RIFLE",v)>AC.combat_bonus("WH",4,true,"RIFLE",v))
	assert(AC.contact_multiplier("WH",0,true,v)>AC.contact_multiplier("AIM",0,true,v))
	assert(AC.headshot_probability(0.35,"AIM","RIFLE",v)>AC.headshot_probability(0.35,"WH","RIFLE",v))
	assert(AC.headshot_probability(0.35,"RAGE","RIFLE",v)>AC.headshot_probability(0.35,"AIM","RIFLE",v))
	assert(AC.combat_bonus("WH",0,true,"RIFLE",1)==24.0)
	assert(AC.contact_multiplier("WH",0,true,1)==1.0)
	assert(AC.headshot_probability(0.35,"AIM","RIFLE",1)==0.35)
	assert(AC.headshot_probability(0.35,"","RIFLE",v)==0.35)
	print("PASS: 1300 population cap, new roster and generations, protected identities, stochastic relapse, distinct effects and legacy replay; new eligible=",new_eligible," generation eligible=",generation_eligible," mean active=",float(sum)/364.0)

func _report_regression() -> void:
	var group: Array=[]
	var rows := {}
	for i in range(10):
		var id := "npc_%04d"%(400+i)
		group.append({"id":id})
		rows[id]={"kills":10,"deaths":10,"headshots":4,"rating":1.0}
	var suspect: String=group[5]["id"]
	rows[suspect]={"kills":36,"deaths":8,"headshots":34,"rating":2.1}
	assert(Mod.cheating_report_chance(rows[suspect])>0.0)
	assert(Mod.cheating_report_chance(rows[group[0]["id"]])==0.0)
	var rng := RandomNumberGenerator.new()
	var complaints := 0
	for seed in range(200):
		var c := Data.fresh_career()
		c["faceit_players"]=group.duplicate(true)
		rng.seed=seed
		if not Mod.observe_cheating_report(c,group,rows,1,rng): continue
		complaints+=1
		var cases: Dictionary=Mod.state(c)["cases"]
		assert(cases.size()==1)
		var report: Dictionary=cases.values()[0]
		assert(report["target"]==suspect and report["reason"]=="CHEATING")
		assert(group.slice(0,5).any(func(p): return p["id"]==report["reports"][0]["reporter"]))
		Mod.review(c,8)
		assert(not Mod.banned(c,suspect,8))
	assert(complaints>0 and complaints<60)
	print("PASS: autonomous opponent reports using public match stats, no false cheating bans; reports=",complaints)

func _evidence_dates_regression() -> void:
	var id := "npc_0405"
	var p := {"id":id,"_ac_mode":"RAGE"}
	var c := {"faceit_players":[p]}
	var evidence := {id:{"mode":"RAGE","assisted":20}}
	AC.collect(c,evidence,7,"a")
	AC.collect(c,evidence,7,"b")
	assert(not AC.confirmed(c,id,7))
	assert(not AC.confirmed(c,id,8),"Review date alone is not a second evidence day")
	AC.collect(c,evidence,6,"earlier-map")
	assert(not AC.confirmed(c,id,6))
	assert(AC.confirmed(c,id,7),"Out-of-order completion retains actual evidence dates")
	assert(AC.convict(c,p,id,8)==45)
	AC.collect(c,evidence,6,"late-replay")
	assert(not AC.confirmed(c,id,60))
