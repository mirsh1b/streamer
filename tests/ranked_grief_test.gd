extends SceneTree
const Grief=preload("res://scripts/ranked_grief.gd")
const Sim=preload("res://scripts/match_simulator.gd")
const Snapshot=preload("res://scripts/news_event_snapshot.gd")
const Special=preload("res://scripts/special_npc.gd")
const Incidents=preload("res://scripts/match_incidents.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var profiles: Array=[]
	for i in range(10):
		profiles.append({"id":"npc_gen_%d"%(10000+i),"name":"QA_%d"%i,"elo":1500,"skill":60.0,"matches":10,"grief_protected":false})
	profiles[0]["id"]=Special.ID
	profiles[0]["name"]=Special.NAME
	profiles[0]["development"]={"arthas_arc_elapsed":750}
	profiles[1]["npc_category"]="PRO"
	profiles[2]["career_life"]={"club":"QA club"}
	profiles[5]["grief_protected"]=true
	var lobby: Dictionary={"ours":profiles.slice(0,5),"theirs":profiles.slice(5,10),"our_avg":1500.0,"enemy_avg":1500.0,"ranked_grief_v1":true,"grief_day":751,"map":"MIRAGE"}
	var count:=0
	var targeted:=0
	var chosen_seed:=-1
	for seed_value in range(4000):
		var p:=Grief.plan(profiles,lobby,751,seed_value)
		assert(p==Grief.plan(profiles,lobby,751,seed_value))
		if p.is_empty(): continue
		count+=1
		var a:=int(p["actor"])
		var t:=int(p["target"])
		assert(a!=t and int(a>=5)==int(t>=5) and Grief.eligible(profiles[a]))
		if t==0:
			targeted+=1
			chosen_seed=seed_value
		else:
			assert(Grief.eligible(profiles[t]))
	assert(targeted>250 and targeted<400 and count<1500)
	assert(Grief.chance(750)>Grief.chance(100))
	var ordinary:=profiles.duplicate(true)
	ordinary[0]["id"]="you"
	var ordinary_count:=0
	for seed_value in range(4000):
		var event:=Grief.plan(ordinary,lobby,751,seed_value)
		if not event.is_empty():
			ordinary_count+=1
			var actor_index:=int(event["actor"])
			var target_index:=int(event["target"])
			assert(actor_index!=0 and target_index!=0)
			assert(Grief.eligible(ordinary[actor_index]) and Grief.eligible(ordinary[target_index]))
	assert(ordinary_count>50 and ordinary_count<160)
	var party_lobby:=lobby.duplicate()
	party_lobby["party_groups"]=[[Special.ID,profiles[3]["id"],profiles[4]["id"]]]
	for seed_value in range(200):
		var event:=Grief.plan(profiles,party_lobby,751,seed_value)
		assert(event.is_empty() or int(event["target"])!=0)
	var pro:=lobby.duplicate()
	pro["pro_tier"]="T1"
	for seed_value in range(100):
		assert(Grief.plan(profiles,pro,751,seed_value).is_empty())
	var all_pro:=profiles.duplicate(true)
	for p in all_pro: p["grief_protected"]=true
	assert(Grief.plan(all_pro,lobby,751,chosen_seed).is_empty())
	assert(not Grief.eligible({"id":"npc_alt_0004_1","grief_protected":false}))
	assert(not Grief.eligible({"id":"npc_gen_10000","grief_protected":false,"career_life":{"club":"T3 club"}}))
	assert(not Grief.eligible({"id":"npc_gen_10000"}))
	# Run the real round engine twice; only the sabotage event can alter its
	# inputs, not the initial scoreboard or stored career data.
	var sim:=Sim.new()
	sim.start_match({},"MIRAGE",chosen_seed,lobby)
	var plan:=sim.grief_plan.duplicate(true)
	assert(not plan.is_empty() and int(plan["target"])==0)
	var actor:=int(plan["actor"])
	for i in range(int(plan["round"])-1):
		sim.play_round()
		assert(not sim.result["scoreboard"][actor].has("grief_target"))
	sim.play_round()
	assert(sim.result["scoreboard"][actor]["grief_target"]==Special.ID)
	assert(sim.result["scoreboard"][0]["griefed_by"]==profiles[actor]["id"])
	assert(Grief.label(sim.result["scoreboard"][actor],true).contains(Special.NAME))
	while not sim.finished: sim.play_round()
	var card:=Snapshot.match_card(sim.result)
	assert(card["scoreboard"][actor]["grief_target"]==Special.ID)
	# An autonomous pro who is insulted cannot respond by deliberately throwing.
	var conflict:=Sim.new()
	conflict.start_match({},"MIRAGE",chosen_seed,lobby)
	conflict.resolve_incident({"target_index":1,"speaker_index":0,"side":0,"round":9},"GRIEF")
	assert(conflict.result["incidents"][0]["action"]=="FOCUS")
	for seed_value in range(1000):
		var incident: Dictionary={"speaker":"you","target":profiles[1]["id"],"round":9,"grief_forbidden":true}
		assert(not "GRIEF" in Incidents.choices(incident,seed_value))
		assert(Incidents.automatic(incident,seed_value)!="GRIEF")
	var replay:=Sim.new().simulate_match({},"MIRAGE",chosen_seed,lobby)
	assert(replay["scoreboard"]==sim.result["scoreboard"] and replay["rounds"]==sim.result["rounds"])
	var legacy:=lobby.duplicate()
	legacy.erase("ranked_grief_v1")
	var clean:=Sim.new().simulate_match({},"MIRAGE",chosen_seed,legacy)
	for row in clean["scoreboard"]: assert(not row.has("grief_target"))
	var post_profile: Dictionary={"id":Special.ID,"special_npc_joined_day":1,"elo":1800,"skill":95.0,"history":[{"day":751,"griefed_by":profiles[actor]["id"]}],"arthas_feed":{"stage":Special.arc_stage(750),"last_day":700}}
	Special.daily_post(post_profile,751)
	assert(post_profile["arthas_feed"]["posts"].size()==1)
	assert(post_profile["arthas_feed"]["posts"][0]["text"].contains("руинит"))
	print("PASS: confirmed ranked grief, pro immunity, deterministic rounds, archive label, actual EvilArthas reaction; targeted=",targeted," total=",count)
	quit(0)
