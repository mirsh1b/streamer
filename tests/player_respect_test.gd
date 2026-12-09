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
	var low := Negotiation.evaluate(team,assignments,positions,prefs,{"seed":3,"style":"BALANCED"})
	team[0]["respect"] = 95.0
	var high := Negotiation.evaluate(team,assignments,positions,prefs,{"seed":3,"style":"BALANCED"})
	assert(float(high["friction"])<float(low["friction"]))
	assert(float(high["commitment"])>float(low["commitment"]))
	print("PASS respect: rookie, ladder thresholds, legacy, achievements, alt privacy, idempotent ranks and negotiation")
	quit()
