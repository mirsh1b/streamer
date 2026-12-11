extends SceneTree
const Respect = preload("res://scripts/player_respect.gd")
const Names = preload("res://scripts/npc_nicknames.gd")
const Negotiation = preload("res://scripts/role_negotiation.gd")
func _initialize() -> void:
	var c := {"day":1,"elo":650,"matches":0,"faceit_players":[]}
	assert(Respect.score(c)==0.0)
	var grinder := {"id":"npc_0999","elo":3500,"matches":2000}
	var top50 := Respect.score(c,grinder,50)
	var top10 := Respect.score(c,grinder,10)
	assert(top50<20.0 and top10>top50+10.0)
	var legend := {"id":"npc_%04d" % Names.NAMES.find("s1mple"),"name":"s1mple","elo":1800,"matches":20}
	assert(Respect.score(c,legend,500)>=94.0)
	var fake := {"id":"npc_20000","name":"s1mple","elo":1800,"matches":20}
	assert(Respect.score(c,fake,500)<20.0)
	c["annual_awards"]={"honors":{"you":{"titles":5,"t1_titles":3,"mvps":4,"t1_mvps":3,"top20":3,"top5":2,"number_one":1}}}
	var champion := Respect.score(c)
	assert(champion>=65.0)
	c["faceit_accounts"]={"active":"alt","own":{"main":{"data":{"elo":650,"matches":0}}},"npc":{}}
	assert(Respect.score(c)>=champion and Respect.score(c,{},0,true)<20.0)
	assert(Respect.party_bonus(90)>Respect.party_bonus(10))
	assert(Respect.selection_bonus(90)>Respect.selection_bonus(10))
	c["faceit_players"]=[grinder]
	Respect.refresh_ladder(c)
	var prior: Dictionary = c["respect_ladder"].duplicate(true)
	Respect.refresh_ladder(c)
	assert(prior==c["respect_ladder"])
	assert(int(prior[grinder["id"]]["best_rank"])==1)
	var team := [{"id":"you","name":"Human","respect":0.0},{"id":"npc_test","name":"Teammate","preferred_role":"AWP","skill":75.0,"role_skills":{"AWP":75.0,"ENTRY":70.0},"respect":50.0}]
	var assignments := {"you":"AWP","npc_test":"ENTRY"}
	var positions := {"you":"WINDOW","npc_test":"A SITE"}
	var prefs := {"you":"WINDOW","npc_test":"WINDOW"}
	var context := {"seed":3,"style":"BALANCED","requested_role":"AWP"}
	var low := Negotiation.evaluate(team,assignments,positions,prefs,context)
	team[0]["respect"] = 95.0
	var high := Negotiation.evaluate(team,assignments,positions,prefs,context)
	assert(float(high["friction"])<float(low["friction"]))
	assert(float(high["commitment"])>float(low["commitment"]))
	_test_exact_ladder()
	print("PASS respect: rookie, ladder thresholds, legacy, achievements, alt privacy, idempotent ranks and negotiation")
	quit()


func _test_exact_ladder() -> void:
	var c := {"player_name":"Probe","elo":2100,"matches":10,"faceit_players":[],"faceit_accounts":{"npc":{},"active":"main"}}
	for i in range(1153):
		c["faceit_players"].append({"id":"npc_%04d"%i,"elo":400+(i%21)*150,"matches":i%30})
		if i%17==0: c["faceit_players"][-1]["retired_day"]=20
	for i in range(30):
		var id := "npc_alt_%04d_1"%i
		c["faceit_accounts"]["npc"][id] = {"id":id,"elo":2100+i%5*325,"matches":i}
	var expected := {}
	for day in range(120):
		c["elo"] = 1000+day*20
		c["faceit_players"][day*7]["elo"] = 4000-day*2
		var ranked: Array = c["faceit_players"].filter(func(p): return not p.has("retired_day"))
		ranked.append_array(c["faceit_accounts"]["npc"].values())
		ranked.append({"id":Respect._public_key(c,c),"elo":c["elo"],"matches":c["matches"]})
		ranked.sort_custom(func(a,b): return int(a["elo"])>int(b["elo"]) if int(a["elo"])!=int(b["elo"]) else str(a["id"])<str(b["id"]))
		for i in range(10):
			var p: Dictionary = ranked[i]
			if int(p["matches"])<10: continue
			expected[p["id"]]={"best_rank":mini(int(expected.get(p["id"],{}).get("best_rank",11)),i+1)}
		Respect.refresh_ladder(c)
		assert(c["respect_ladder"]==expected,"Top ten diverged from complete Elo sort")
	print("PASS: 120 exact top-ten updates with ties, aliases and retired identities")
