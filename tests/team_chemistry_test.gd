extends SceneTree
const Chemistry = preload("res://scripts/team_chemistry.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Parties = preload("res://scripts/npc_parties.gd")
const Data = preload("res://scripts/game_data.gd")

func _lobby() -> Dictionary:
	var lobby := {"ours":[],"theirs":[],"our_avg":1200.0,"enemy_avg":1200.0,"map":"MIRAGE"}
	for side in ["ours","theirs"]:
		for i in range(5):
			var id := "%s_%d"%[side,i]
			lobby[side].append({"id":id,"name":id,"skill":55.0,"elo":1200,"career_life":{"relations":{}}})
	return lobby

func _initialize() -> void:
	var c := Data.fresh_career()
	var lobby := _lobby()
	Chemistry.freeze(c,lobby,1)
	assert(Chemistry.team_mean(lobby["chemistry"]["scores"],0)==50.0)
	var result := Sim.new().simulate_match({},"MIRAGE",42,lobby)
	assert(not c.has(Chemistry.FIELD) and result["chemistry_evidence"].size()==20)
	var counts := {}
	var last := -1
	for round in result["rounds"]:
		last=-1
		var alive := [0,1,2,3,4,5,6,7,8,9]
		var helper := -1
		for event in round["events"]:
			if event["type"] in ["flash","grenade","assist"]: helper=int(event["actor"])
			# Utility emitted before a hit/miss describes that contact only; the
			# simulator resets its trade chain when either player disengages.
			if event["type"] in ["hit","miss"]:
				helper=-1
				last=-1
				continue
			if event["type"]!="kill": continue
			var actor := int(event["actor"])
			var victim := int(event["target"])
			for mate in alive:
				if mate!=victim and (mate<5)==(victim<5):
					var key := mini(mate,victim)*10+maxi(mate,victim)
					if not counts.has(key): counts[key]=[0,0,0]
					counts[key][0]+=1
			if bool(event.get("trade",false)) and last>=0:
				var key := mini(last,actor)*10+maxi(last,actor)
				if not counts.has(key): counts[key]=[0,0,0]
				counts[key][1]+=1
			if helper>=0:
				var key := mini(helper,actor)*10+maxi(helper,actor)
				if not counts.has(key): counts[key]=[0,0,0]
				counts[key][2]+=1
			helper=-1
			alive.erase(victim)
			last=victim
	for e in result["chemistry_evidence"]:
		assert(e.slice(2)==counts.get(int(e[0])*10+int(e[1]),[0,0,0]),"Pair evidence must match the round ledger")
	Chemistry.record(c,result,1)
	var graph: Dictionary=c[Chemistry.FIELD]
	assert(graph.size()==10)
	for id in graph:
		assert(graph[id].size()==4)
		for other in graph[id]:
			assert(graph[id][other]==graph[other][id] and graph[id][other][0]==1)
	assert(Chemistry.row(c,"ours_0","theirs_0").is_empty())
	var practice: Dictionary={}
	Chemistry.record_practice(practice,["practice_a","practice_b"],1,180)
	Chemistry.record_practice(practice,["practice_a","practice_b"],2,180)
	assert(practice["team_practice_links"]["practice_a"]["practice_b"]["total_minutes"]==360.0,"Lifetime team-practice minutes must not be lost when the live bonus saturates.")
	var before := graph.duplicate(true)
	Chemistry.record(c,result,1)
	assert(graph==before)
	for day in range(2,31):
		Chemistry.freeze(c,lobby,day)
		var match_result := Sim.new().simulate_match({},"MIRAGE",day+42,lobby)
		Chemistry.record(c,match_result,day)
	var row := Chemistry.row(c,"ours_0","ours_1")
	assert(row[0]==30 and row==Chemistry.row(c,"ours_1","ours_0"))
	assert(Chemistry.score(row,30)!=50.0)
	assert(absf(Chemistry.score(row,330)-50.0)<absf(Chemistry.score(row,30)-50.0))
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	Chemistry.normalize(restored)
	assert(restored[Chemistry.FIELD]==c[Chemistry.FIELD])
	assert(Chemistry.identity({"faceit_accounts":{"active":"alt"}},{"id":"you"})=="you@alt")
	assert(Chemistry.identity({"faceit_accounts":{"active":"alt"}},{"id":"you"},true)=="you")
	# Controlled strong/weak records establish the actual trade multiplier,
	# team coordination and deterministic replay effect, not just UI numbers.
	var strong := [30,20,50,80,100,30,95.0]
	var weak := [30,8,0,0,100,30,5.0]
	assert(Chemistry.score(strong,30)>Chemistry.score(weak,30))
	assert(Chemistry.factor(Chemistry.score(strong,30))>Chemistry.factor(Chemistry.score(weak,30)))
	var a: Dictionary=lobby["ours"][0]
	var b: Dictionary=lobby["ours"][1]
	Chemistry._store(graph,a["id"],b["id"],strong,30)
	var teamed := false
	for day in range(30,60):
		if not Parties.form([a,b],day,1080,c).is_empty(): teamed=true
	assert(teamed,"Repeated productive teammates can queue together without an artificial friendship")
	a["career_life"]["relations"][b["id"]]=-5
	assert(Parties.form([a,b],30,1080,c).is_empty(),"Chemistry cannot override a feud")
	a["career_life"]["relations"].clear()
	Chemistry.freeze(c,lobby,31)
	var hot := lobby.duplicate(true)
	Chemistry._store(graph,a["id"],b["id"],weak,30)
	Chemistry.freeze(c,lobby,31)
	var cold := lobby.duplicate(true)
	var hs := Sim.new()
	var cs := Sim.new()
	hs.start_match({},"MIRAGE",77,hot)
	cs.start_match({},"MIRAGE",77,cold)
	assert(hs._pair_factor(0,1)>cs._pair_factor(0,1))
	assert(hs.cohesion[0]>=cs.cohesion[0])
	var changed := 0
	for seed in range(10,30):
		if Sim.new().simulate_match({},"MIRAGE",seed,hot)["rounds"]!=Sim.new().simulate_match({},"MIRAGE",seed,cold)["rounds"]: changed+=1
	assert(changed>0,"Chemistry must influence actual simulation")
	var job := Batch.job(lobby["ours"],lobby["theirs"],"MIRAGE",99)
	Chemistry.freeze(c,job["lobby"],31)
	var jobs := [job,job.duplicate(true)]
	var serial := Batch.new().run(jobs,false)
	var parallel := Batch.new().run(jobs,true)
	assert(serial==parallel and serial.size()==2)
	assert(serial[0]["chemistry_evidence"].size()==20)
	assert(serial[0]["lobby"]["chemistry"]==job["lobby"]["chemistry"])
	for i in range(80):
		var other := "new_%d"%i
		Chemistry._store(graph,"ours_0",other,[1,0,0,0,2,31+i,50.0],31+i)
	assert(graph["ours_0"].size()==84,"All teammate chemistry links must survive; no 24-pair ceiling.")
	for id in graph:
		for other in graph[id]: assert(graph[id][other]==graph[other][id])
	Chemistry.prune(c,1000)
	assert(graph.size()==90 and graph["ours_0"].size()==84,"Valid old chemistry evidence must remain stored after a year.")
	print("PASS: symmetric NPC chemistry; exact event evidence; 30 maps; save round trip; worker parity; decay; unbounded lifetime graph; %d/20 changed match ledgers"%changed)
	quit()
