extends SceneTree
const C=preload("res://scripts/team_chemistry.gd")
const Sim=preload("res://scripts/match_simulator.gd")
const Parties=preload("res://scripts/npc_parties.gd")
const Batch=preload("res://scripts/npc_match_batch.gd")

func player(id: String) -> Dictionary:
	return {"id":id,"name":id,"skill":55.0,"elo":1200,"career_life":{"relations":{}}}

func lobby_for(players: Array) -> Dictionary:
	return {"ours":players.slice(0,5),"theirs":players.slice(5,10),"our_avg":1200.0,"enemy_avg":1200.0,"map":"MIRAGE"}

func _initialize() -> void:
	var c: Dictionary={}
	var players: Array=[]
	for i in range(10): players.append(player("chem_npc_%02d"%i))
	var lobby:=lobby_for(players)
	var totals: Array=[0,0,0,0]
	for day in range(1,101):
		C.freeze(c,lobby,day)
		var result:=Sim.new().simulate_match({},"MIRAGE",day*739391,lobby)
		assert(result["chemistry_evidence"].size()==20)
		for e in result["chemistry_evidence"]:
			for j in range(3): totals[j]+=int(e[j+2])
			totals[3]+=1
		C.record(c,result,day)
	var graph: Dictionary=c[C.FIELD]
	assert(graph.size()==10 and not graph.has("you"))
	var scores: Array=[]
	for id in graph:
		assert(graph[id].size()==4)
		for other in graph[id]:
			assert(graph[id][other]==graph[other][id] and int(graph[id][other][0])==100)
			if str(id)<str(other): scores.append(C.score(graph[id][other],100))
	scores.sort()
	assert(scores.size()==20)
	assert(float(scores[10])>=45.0 and float(scores[10])<=65.0,"Median must not inflate")
	assert(scores[0]<50.0 and scores[-1]>56.0,"Real matches should produce weak and productive pairs")
	print("PASS: 100 real NPC-only maps; min/median/max ",scores[0],"/",scores[10],"/",scores[-1]," evidence ",totals)
	# Bad/strong pairs with the same play count; no artificial win-based XP.
	var poor: Array=[30,25,0,0,450,100,C.observed(15,0,0)]
	var good: Array=[30,5,90,240,450,100,C.observed(15,3,8)]
	assert(C.score(poor,100)<43.0 and C.score(good,100)>65.0)
	assert(C.factor(C.score(poor,100))<1.0 and C.factor(C.score(good,100))>1.0)
	assert(C.observed(15,0.525,4.05)==50.0)
	assert(C.observed(30,0,0)<C.observed(15,0,0))
	var a: Dictionary=players[0]
	var b: Dictionary=players[1]
	var a_id: String=a["id"]
	var b_id: String=b["id"]
	# Friends remain friends, but the bad pair is less likely to opt in.
	a["career_life"]["relations"][b_id]=4
	b["career_life"]["relations"][a_id]=4
	C._store(graph,a_id,b_id,good,100)
	var strong_groups:=0
	var weak_groups:=0
	for day in range(100,130):
		if not Parties.form([a,b],day,1080,c).is_empty(): strong_groups+=1
	C._store(graph,a_id,b_id,poor,100)
	for day in range(100,130):
		assert(C.willing(c,a_id,b_id,day,4)==C.willing(c,b_id,a_id,day,4))
		if not Parties.form([a,b],day,1080,c).is_empty(): weak_groups+=1
	assert(strong_groups>0 and weak_groups<strong_groups)
	assert(Parties.friends(a,b))
	print("PASS: actual NPC party formation, strong ",strong_groups," vs weak ",weak_groups,"/30 days")
	# The same frozen match snapshot continues through a later career date.
	C.freeze(c,lobby,100)
	var snapshot: Dictionary=lobby["chemistry"].duplicate(true)
	assert(C.snapshot(c,lobby)==snapshot)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	C.normalize(restored)
	assert(restored[C.FIELD]==c[C.FIELD])
	# Migration preserves every observed count and cannot repeatedly rebase.
	var legacy: Dictionary={}
	C._store(legacy,a_id,b_id,[30,12,16,120,450,100,95.0],100)
	var old: Dictionary={C.FIELD:legacy,"day":100}
	C.normalize(old)
	var migrated:=C.row(old,a_id,b_id).duplicate()
	assert(migrated.slice(0,6)==[30,12,16,120,450,100])
	assert(float(migrated[6])<65.0)
	C.normalize(old)
	assert(C.row(old,a_id,b_id)==migrated)
	# A reunion after inactivity must not fully restore the previous evidence.
	C._store(graph,a_id,b_id,good,100)
	var old_quality:=float(good[6])
	C.freeze(c,lobby,300)
	var reunion:=Sim.new().simulate_match({},"MIRAGE",987654,lobby)
	C.record(c,reunion,300)
	assert(float(C.row(c,a_id,b_id)[6])<old_quality)
	assert(absf(C.score(good,300)-50.0)<absf(C.score(good,100)-50.0))
	print("PASS: legacy totals, one-time migration, snapshot, inactivity and reunion")
	quit()
